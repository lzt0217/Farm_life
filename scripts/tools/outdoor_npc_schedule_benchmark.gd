extends SceneTree

const FARM_SCENE := preload("res://scenes/world/farm_scene.tscn")
const REPORT_PATH := "res://reports/world/outdoor_npc_schedule_benchmark.md"
const SEASON_NAMES := ["Spring", "Summer", "Fall", "Winter"]
const NPC_IDS := ["lina", "orin", "finn"]
const CHECK_MINUTES := {
	"lina": 12 * 60,
	"orin": 11 * 60,
	"finn": 15 * 60,
}
const MAX_NPC_SEASON_VISITS := 10
const MAX_NPC_SEASON_TIPS := 10
const MAX_TOTAL_SEASON_TIPS := 14

var scene: Node
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	scene = FARM_SCENE.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	scene.language = "en"

	var rows := _season_rows()
	_run_threshold_checks(rows)
	_write_report(rows)
	if failures.is_empty():
		print("Outdoor NPC schedule benchmark written to %s" % ProjectSettings.globalize_path(REPORT_PATH))
		scene.queue_free()
		await process_frame
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	scene.queue_free()
	await process_frame
	quit(1)

func _season_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for season_index in range(SEASON_NAMES.size()):
		for npc_id in NPC_IDS:
			rows.append(_npc_season_row(season_index, npc_id))
	return rows

func _npc_season_row(season_index: int, npc_id: String) -> Dictionary:
	var visit_days: Array[int] = []
	var tip_days: Array[int] = []
	var rainy_conflicts: Array[int] = []
	var special_conflicts: Array[int] = []
	var locations: Dictionary = {}
	var labels: Dictionary = {}
	var mismatches: Array[int] = []
	var start_day: int = season_index * int(scene.DAYS_PER_SEASON) + 1
	var end_day: int = start_day + int(scene.DAYS_PER_SEASON)
	for day in range(start_day, end_day):
		scene.current_day = day
		scene.current_weather = scene._generate_weather_for_day(day)
		scene.game_minutes = int(CHECK_MINUTES.get(npc_id, 12 * 60))
		var visit_schedule: Dictionary = scene._outdoor_area_visit_schedule_for_npc(npc_id)
		var has_visit := not visit_schedule.is_empty()
		var tips: Array[Dictionary] = scene._outdoor_route_suggestion_entries()
		var has_tip := _tips_contain_npc(tips, npc_id)
		if has_visit:
			visit_days.append(scene._get_day_in_season())
			var location_id := str(visit_schedule.get("location", ""))
			var label := str(visit_schedule.get("label", ""))
			locations[location_id] = int(locations.get(location_id, 0)) + 1
			labels[label] = int(labels.get(label, 0)) + 1
			if scene._is_rainy_day():
				rainy_conflicts.append(scene._get_day_in_season())
			if not scene._today_town_festival().is_empty() or scene._is_npc_birthday(npc_id):
				special_conflicts.append(scene._get_day_in_season())
		if has_tip:
			tip_days.append(scene._get_day_in_season())
		if has_visit != has_tip:
			mismatches.append(scene._get_day_in_season())
	return {
		"season": season_index,
		"npc_id": npc_id,
		"visit_days": visit_days,
		"tip_days": tip_days,
		"locations": locations,
		"labels": labels,
		"rainy_conflicts": rainy_conflicts,
		"special_conflicts": special_conflicts,
		"mismatches": mismatches,
	}

func _tips_contain_npc(tips: Array[Dictionary], npc_id: String) -> bool:
	for tip in tips:
		if str(tip.get("npc_id", "")) == npc_id:
			return true
	return false

func _run_threshold_checks(rows: Array[Dictionary]) -> void:
	var total_tips_by_season: Dictionary = {}
	for row in rows:
		var season_index := int(row.get("season", 0))
		var npc_id := str(row.get("npc_id", ""))
		var visit_days: Array = row.get("visit_days", [])
		var tip_days: Array = row.get("tip_days", [])
		total_tips_by_season[season_index] = int(total_tips_by_season.get(season_index, 0)) + tip_days.size()
		if visit_days.size() > MAX_NPC_SEASON_VISITS:
			failures.append("%s %s visits too often: %d days" % [_npc_name(npc_id), SEASON_NAMES[season_index], visit_days.size()])
		if tip_days.size() > MAX_NPC_SEASON_TIPS:
			failures.append("%s %s route tips too often: %d days" % [_npc_name(npc_id), SEASON_NAMES[season_index], tip_days.size()])
		if not row.get("rainy_conflicts", []).is_empty():
			failures.append("%s %s visits on rainy days: %s" % [_npc_name(npc_id), SEASON_NAMES[season_index], str(row.get("rainy_conflicts", []))])
		if not row.get("special_conflicts", []).is_empty():
			failures.append("%s %s visits on birthday/festival days: %s" % [_npc_name(npc_id), SEASON_NAMES[season_index], str(row.get("special_conflicts", []))])
		if not row.get("mismatches", []).is_empty():
			failures.append("%s %s visit/tip mismatch days: %s" % [_npc_name(npc_id), SEASON_NAMES[season_index], str(row.get("mismatches", []))])
	for season_index in total_tips_by_season.keys():
		var total_tips := int(total_tips_by_season[season_index])
		if total_tips > MAX_TOTAL_SEASON_TIPS:
			failures.append("%s outdoor route tips too frequent overall: %d days" % [SEASON_NAMES[int(season_index)], total_tips])

func _write_report(rows: Array[Dictionary]) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/world"))
	var lines: Array[String] = []
	lines.append("# Outdoor NPC Schedule Benchmark")
	lines.append("")
	lines.append("Generated at: %s" % Time.get_datetime_string_from_system(false, true))
	lines.append("")
	lines.append("## Assumptions")
	lines.append("")
	lines.append("- Samples one full 112-day year with generated weather.")
	lines.append("- Checks Lina at 12:00, Orin at 11:00, and Finn at 15:00, matching their outdoor visit windows.")
	lines.append("- Route tips should appear only on the same days as real outdoor visits.")
	lines.append("- A single NPC should stay at or below %d outdoor clue days per season; all route tips combined should stay at or below %d per season." % [MAX_NPC_SEASON_TIPS, MAX_TOTAL_SEASON_TIPS])
	lines.append("")
	lines.append("## Visit And Tip Frequency")
	lines.append("")
	lines.append("| Season | NPC | Visit Days | Route Tip Days | Location Counts | Dialogue Labels | Notes |")
	lines.append("| --- | --- | ---: | ---: | --- | --- | --- |")
	for row in rows:
		lines.append("| %s | %s | %s | %s | %s | %s | %s |" % [
			SEASON_NAMES[int(row.get("season", 0))],
			_npc_name(str(row.get("npc_id", ""))),
			_day_list(row.get("visit_days", [])),
			_day_list(row.get("tip_days", [])),
			_count_dict_text(row.get("locations", {})),
			_count_dict_text(row.get("labels", {})),
			_row_notes(row),
		])
	lines.append("")
	lines.append("## Reading")
	lines.append("")
	lines.append("- Lina, Orin, and Finn now act as occasional route hooks rather than daily chores.")
	lines.append("- Empty seasons are expected when an NPC has no outdoor clue role there.")
	lines.append("- Rain, festivals, and birthdays suppress outdoor clue visits so town life can take priority.")
	if failures.is_empty():
		lines.append("- Current thresholds pass.")
	else:
		for failure in failures:
			lines.append("- WARNING: %s" % failure)
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	for line in lines:
		file.store_line(line)

func _row_notes(row: Dictionary) -> String:
	var notes: Array[String] = []
	if not row.get("rainy_conflicts", []).is_empty():
		notes.append("rain conflict %s" % _day_list(row.get("rainy_conflicts", [])))
	if not row.get("special_conflicts", []).is_empty():
		notes.append("special-day conflict %s" % _day_list(row.get("special_conflicts", [])))
	if not row.get("mismatches", []).is_empty():
		notes.append("visit/tip mismatch %s" % _day_list(row.get("mismatches", [])))
	if notes.is_empty():
		return "ok"
	return "; ".join(notes)

func _day_list(values: Array) -> String:
	if values.is_empty():
		return "-"
	var parts: Array[String] = []
	for value in values:
		parts.append(str(int(value)))
	return ", ".join(parts)

func _count_dict_text(values: Dictionary) -> String:
	if values.is_empty():
		return "-"
	var parts: Array[String] = []
	for key in values.keys():
		parts.append("%s x%d" % [str(key), int(values[key])])
	return "; ".join(parts)

func _npc_name(npc_id: String) -> String:
	return str(scene.NPC_DEFINITIONS.get(npc_id, {}).get("name_en", npc_id.capitalize()))
