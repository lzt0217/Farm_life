extends SceneTree

const FARM_SCENE := preload("res://scenes/world/farm_scene.tscn")
const REPORT_PATH := "res://reports/world/seasonal_content_benchmark.md"
const SEASON_NAMES := ["Spring", "Summer", "Fall", "Winter"]
const NPC_IDS := ["mira", "toma", "lina", "orin", "finn"]
const EXPECTED_FORAGE := ["spring_flower", "coral", "autumn_chestnut", "winter_sea_glass"]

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
	var rows: Array[Dictionary] = []
	for season_index in range(SEASON_NAMES.size()):
		rows.append(_season_row(season_index))
	_check_rows(rows)
	_write_report(rows)
	scene.queue_free()
	await process_frame
	if failures.is_empty():
		print("Seasonal content benchmark written to %s" % ProjectSettings.globalize_path(REPORT_PATH))
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)

func _season_row(season_index: int) -> Dictionary:
	scene.current_day = season_index * int(scene.DAYS_PER_SEASON) + 15
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 12 * 60
	var crop_ids: Array[String] = scene._season_crop_ids(season_index)
	var fish_ids: Array[String] = []
	var seasonal_fish_ids: Array[String] = []
	for raw_fish_id in scene.FISH_DEFINITIONS.keys():
		var fish_id := str(raw_fish_id)
		var fish_data: Dictionary = scene.FISH_DEFINITIONS[fish_id]
		var seasons: Array = fish_data.get("seasons", [])
		if not seasons.has(season_index):
			continue
		fish_ids.append(fish_id)
		if seasons.size() < SEASON_NAMES.size():
			seasonal_fish_ids.append(fish_id)
	var festivals: Array[String] = []
	var festival_focus: Array[String] = []
	for raw_festival in scene.TOWN_FESTIVAL_DEFINITIONS:
		var festival: Dictionary = raw_festival
		if int(festival.get("season", -1)) != season_index:
			continue
		festivals.append(str(festival.get("title_en", "")))
		festival_focus.append(", ".join((festival.get("submit_requires", {}) as Dictionary).keys()))
	var forage_ids := _season_forage_ids(season_index)
	var dialogue_signatures: Array[String] = []
	for npc_id in NPC_IDS:
		var dialogue := str(scene._seasonal_npc_dialogue_text(npc_id))
		if not dialogue.is_empty():
			dialogue_signatures.append("%s:%s" % [npc_id, dialogue])
	return {
		"season": season_index,
		"crops": crop_ids,
		"fish": fish_ids,
		"seasonal_fish": seasonal_fish_ids,
		"forage": forage_ids,
		"festivals": festivals,
		"festival_focus": festival_focus,
		"dialogues": dialogue_signatures,
		"mira_dialogue": str(scene._seasonal_npc_dialogue_text("mira")),
	}

func _season_forage_ids(season_index: int) -> Array[String]:
	var found: Dictionary = {}
	var first_day := season_index * int(scene.DAYS_PER_SEASON) + 1
	for day_offset in range(int(scene.DAYS_PER_SEASON)):
		scene.current_day = first_day + day_offset
		for weather in [scene.WEATHER_SUNNY, scene.WEATHER_RAIN]:
			scene.current_weather = weather
			for location_id in [scene.LOCATION_FOREST, scene.LOCATION_BEACH]:
				var items: Dictionary = scene._roll_daily_forage_for_map(location_id)
				for item_id in items.values():
					found[str(item_id)] = true
	var result: Array[String] = []
	for item_id in found.keys():
		result.append(str(item_id))
	result.sort()
	return result

func _check_rows(rows: Array[Dictionary]) -> void:
	var crop_signatures: Dictionary = {}
	var fish_signatures: Dictionary = {}
	var dialogue_signatures: Dictionary = {}
	for row in rows:
		var season_index := int(row.get("season", 0))
		var season_name: String = SEASON_NAMES[season_index]
		var crops: Array = row.get("crops", [])
		var fish: Array = row.get("fish", [])
		var seasonal_fish: Array = row.get("seasonal_fish", [])
		var forage: Array = row.get("forage", [])
		var festivals: Array = row.get("festivals", [])
		var dialogues: Array = row.get("dialogues", [])
		if crops.is_empty():
			failures.append("%s has no outdoor crop" % season_name)
		if seasonal_fish.size() < 2:
			failures.append("%s needs at least two season-sensitive fish" % season_name)
		if not forage.has(EXPECTED_FORAGE[season_index]):
			failures.append("%s is missing signature forage %s" % [season_name, EXPECTED_FORAGE[season_index]])
		if festivals.size() != 1:
			failures.append("%s should have exactly one formal festival" % season_name)
		if dialogues.size() != NPC_IDS.size():
			failures.append("%s seasonal NPC dialogue coverage is incomplete" % season_name)
		crop_signatures[",".join(crops)] = true
		fish_signatures[",".join(fish)] = true
		dialogue_signatures[str(row.get("mira_dialogue", ""))] = true
	if crop_signatures.size() != SEASON_NAMES.size():
		failures.append("Season crop tables are not distinct across all four seasons")
	if fish_signatures.size() != SEASON_NAMES.size():
		failures.append("Season fish tables are not distinct across all four seasons")
	if dialogue_signatures.size() != SEASON_NAMES.size():
		failures.append("Mira's planning dialogue is not distinct across all four seasons")

func _write_report(rows: Array[Dictionary]) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/world"))
	var lines: Array[String] = []
	lines.append("# Seasonal Content Benchmark")
	lines.append("")
	lines.append("Generated at: %s" % Time.get_datetime_string_from_system(false, true))
	lines.append("")
	lines.append("This baseline checks that seasons change playable content, not only map tint.")
	lines.append("")
	lines.append("| Season | Outdoor Crops | Seasonal Fish | Signature Forage | Festival | Submission Focus | NPC Lines |")
	lines.append("| --- | --- | ---: | --- | --- | --- | ---: |")
	for row in rows:
		lines.append("| %s | %s | %d | %s | %s | %s | %d/%d |" % [
			SEASON_NAMES[int(row.get("season", 0))],
			_pretty_list(row.get("crops", [])),
			(row.get("seasonal_fish", []) as Array).size(),
			_pretty_list(row.get("forage", [])),
			_pretty_list(row.get("festivals", [])),
			_pretty_list(row.get("festival_focus", [])),
			(row.get("dialogues", []) as Array).size(),
			NPC_IDS.size(),
		])
	lines.append("")
	lines.append("## Guardrails")
	lines.append("")
	lines.append("- Every season must retain at least one outdoor crop and two season-sensitive fish.")
	lines.append("- Spring flower, summer coral, fall chestnut, and winter sea glass act as route signatures.")
	lines.append("- Every season must have one formal festival with a submission target.")
	lines.append("- Crop tables, fish tables, and Mira's seasonal planning line must differ across all four seasons.")
	lines.append("- Current thresholds pass." if failures.is_empty() else "- Current thresholds have warnings; see errors from the benchmark run.")
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	for line in lines:
		file.store_line(line)

func _pretty_list(values: Array) -> String:
	if values.is_empty():
		return "-"
	var parts: Array[String] = []
	for value in values:
		parts.append(str(value))
	return ", ".join(parts)
