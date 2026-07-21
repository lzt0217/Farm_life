extends SceneTree

const FARM_SCENE := preload("res://scenes/world/farm_scene.tscn")

const REPORT_PATH := "res://reports/world/outdoor_daily_value_benchmark.md"
const SAMPLE_DAYS := 28
const QUALITY_EXPECTED_MULTIPLIER := 1.08
const FISHING_SUCCESS_ESTIMATE := {
	"common": 0.90,
	"seasonal": 0.78,
	"weather": 0.72,
	"night": 0.70,
	"rare": 0.55,
}

var scene: Node
var failures: Array[String] = []
var route_reward_rows: Array[Dictionary] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	scene = FARM_SCENE.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	scene.language = "en"

	var rows: Array[Dictionary] = []
	for location_id in [scene.LOCATION_FOREST, scene.LOCATION_BEACH]:
		rows.append_array(_location_rows(location_id))
	_append_cave_forage_summary()
	_run_threshold_checks(rows)
	_write_report(rows)
	if failures.is_empty():
		print("Outdoor daily value benchmark written to %s" % ProjectSettings.globalize_path(REPORT_PATH))
		scene.queue_free()
		await process_frame
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	scene.queue_free()
	await process_frame
	quit(1)

func _location_rows(location_id: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var forage_value := _average_daily_forage_value(location_id)
	var fish_location_id: String = scene.FISH_LOCATION_BEACH if location_id == scene.LOCATION_BEACH else scene.FISH_LOCATION_RIVER
	var fishing_value := _expected_fishing_net_per_cast(location_id, fish_location_id)
	var route_distance := _route_distance_reference(location_id)
	rows.append(_row(location_id, "Forage only", forage_value, 0, route_distance, "daily sweep, no stamina cost"))
	for casts in [2, 4]:
		var total := forage_value + fishing_value * float(casts)
		rows.append(_row(location_id, "Forage + %d casts" % casts, total, casts * scene._fishing_stamina_cost(), route_distance, "small detour fishing stop"))
	return rows

func _average_daily_forage_value(location_id: String) -> float:
	var total := 0.0
	var route_reward_days := 0
	var route_reward_value := 0.0
	for day in range(1, SAMPLE_DAYS + 1):
		scene.current_day = day
		scene.current_weather = scene.WEATHER_RAIN if day % 7 == 0 else scene.WEATHER_SUNNY
		scene.game_minutes = 10 * 60
		scene.forest_forage_items = scene._roll_daily_forage_for_map(scene.LOCATION_FOREST)
		scene.beach_forage_items = scene._roll_daily_forage_for_map(scene.LOCATION_BEACH)
		scene._apply_daily_forage_events()
		var result: Dictionary = scene.forest_forage_items if location_id == scene.LOCATION_FOREST else scene.beach_forage_items
		var route_summary := _route_reward_summary_for_sample(location_id, result)
		if int(route_summary.get("count", 0)) > 0:
			route_reward_days += 1
			route_reward_value += float(route_summary.get("value", 0.0))
		for item_id in result.values():
			total += float(scene._forage_sell_price(str(item_id)))
	route_reward_rows.append({
		"location": location_id,
		"days": route_reward_days,
		"avg_value": route_reward_value / float(SAMPLE_DAYS),
		"active_day_avg": 0.0 if route_reward_days <= 0 else route_reward_value / float(route_reward_days),
	})
	return total / float(SAMPLE_DAYS)

func _route_reward_summary_for_sample(location_id: String, result: Dictionary) -> Dictionary:
	var count := 0
	var value := 0.0
	var reward_cells: Array[Vector2i] = []
	if location_id == scene.LOCATION_FOREST:
		reward_cells = [
			scene.forest_map.FOREST_BRIDGE_CELL + Vector2i(3, 0),
			scene.forest_map.FOREST_LOOKOUT_CELL,
		]
	else:
		reward_cells = [scene.beach_map.BEACH_TIDE_END_CELL]
	for cell in reward_cells:
		var item_id := str(result.get(scene._forage_cell_key(cell), ""))
		if item_id.is_empty():
			continue
		count += 1
		value += float(scene._forage_sell_price(item_id))
	return {"count": count, "value": value}

func _append_cave_forage_summary() -> void:
	var events := {scene.OutdoorDiscoveryService.FOREST_CAVE_ALCOVE_UNLOCKED: true}
	var active_days := 0
	var total_value := 0.0
	for day in range(1, SAMPLE_DAYS + 1):
		var previous_day_rainy: bool = day > 1 and scene._generate_weather_for_day(day - 1) == scene.WEATHER_RAIN
		var season_index: int = clampi((day - 1) / scene.DAYS_PER_SEASON, 0, 3)
		var item_id: String = scene.OutdoorDiscoveryService.cave_forage_item(events, day, season_index, previous_day_rainy)
		if item_id.is_empty():
			continue
		active_days += 1
		total_value += float(scene._forage_sell_price(item_id))
	route_reward_rows.append({
		"location": scene.LOCATION_FOREST_CAVE,
		"days": active_days,
		"avg_value": total_value / float(SAMPLE_DAYS),
		"active_day_avg": 0.0 if active_days <= 0 else total_value / float(active_days),
	})

func _expected_fishing_net_per_cast(location_id: String, fish_location_id: String) -> float:
	var total := 0.0
	var samples := 0
	for day in range(1, SAMPLE_DAYS + 1):
		scene.current_day = day
		scene.current_weather = scene.WEATHER_RAIN if day % 7 == 0 else scene.WEATHER_SUNNY
		scene.game_minutes = 12 * 60
		scene.current_location = scene.LOCATION_BEACH if location_id == scene.LOCATION_BEACH else scene.LOCATION_FOREST
		var candidates: Array[String] = _stable_income_candidates(scene._available_fish_ids(fish_location_id))
		if candidates.is_empty():
			continue
		var sample_total := 0.0
		var weight_total := 0
		for fish_id in candidates:
			var weight: int = scene._fish_selection_weight(fish_id, "", 1, fish_location_id)
			var category := _fish_category(fish_id)
			var success := float(FISHING_SUCCESS_ESTIMATE.get(category, 0.72))
			sample_total += float(scene._fish_base_price(fish_id)) * QUALITY_EXPECTED_MULTIPLIER * success * float(weight)
			weight_total += weight
		if weight_total > 0:
			total += sample_total / float(weight_total)
			samples += 1
	return 0.0 if samples <= 0 else total / float(samples)

func _stable_income_candidates(candidates: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for fish_id in candidates:
		var base_id: String = scene._base_fish_id_for_item(fish_id)
		var fish_data: Dictionary = scene.FISH_DEFINITIONS.get(base_id, {})
		if bool(fish_data.get("legendary", false)):
			continue
		result.append(fish_id)
	return result

func _fish_category(fish_id: String) -> String:
	var base_id: String = scene._base_fish_id_for_item(fish_id)
	var fish_data: Dictionary = scene.FISH_DEFINITIONS.get(base_id, {})
	if bool(fish_data.get("rare", false)):
		return "rare"
	return str(fish_data.get("category", "common"))

func _row(location_id: String, route: String, expected_gold: float, stamina: int, distance: int, note: String) -> Dictionary:
	return {
		"location": location_id,
		"route": route,
		"expected_gold": expected_gold,
		"stamina": stamina,
		"distance": distance,
		"gold_per_stamina": 0.0 if stamina <= 0 else expected_gold / float(stamina),
		"note": note,
	}

func _route_distance_reference(location_id: String) -> int:
	if location_id == scene.LOCATION_BEACH:
		return 26
	return 32

func _run_threshold_checks(rows: Array[Dictionary]) -> void:
	for row in rows:
		var route := str(row.get("route", ""))
		var location_id := str(row.get("location", ""))
		var value := float(row.get("expected_gold", 0.0))
		if route == "Forage only":
			if value < 85.0:
				failures.append("%s forage-only route is too weak: %.0fG" % [location_id, value])
			if value > 240.0:
				failures.append("%s forage-only route is too strong: %.0fG" % [location_id, value])
		else:
			if value > 440.0:
				failures.append("%s %s is likely too mandatory: %.0fG" % [location_id, route, value])
	for row in route_reward_rows:
		var location_id := str(row.get("location", ""))
		var avg_value := float(row.get("avg_value", 0.0))
		var days := int(row.get("days", 0))
		if location_id == scene.LOCATION_FOREST_CAVE:
			if avg_value > 35.0:
				failures.append("forest cave forage expected value is too high: %.0fG/day" % avg_value)
			if days > 12:
				failures.append("forest cave forage appears too frequently: %d/%d days" % [days, SAMPLE_DAYS])
			continue
		if avg_value > 55.0:
			failures.append("%s route reward expected value is too high: %.0fG/day" % [location_id, avg_value])
		if days > 20:
			failures.append("%s route reward appears too frequently: %d/%d days" % [location_id, days, SAMPLE_DAYS])

func _write_report(rows: Array[Dictionary]) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/world"))
	var lines: Array[String] = []
	lines.append("# Outdoor Daily Value Benchmark")
	lines.append("")
	lines.append("Generated at: %s" % Time.get_datetime_string_from_system(false, true))
	lines.append("")
	lines.append("## Assumptions")
	lines.append("")
	lines.append("- Samples %d days with current seasons and weekly rain." % SAMPLE_DAYS)
	lines.append("- Forage uses real daily forage rolls plus the current route-memory event overrides.")
	lines.append("- Fishing rows estimate a small optional stop at the local outdoor water table, excluding legendary fish.")
	lines.append("- Route distance is the average forage route distance from the outdoor pacing report, used as a fatigue/readability reference rather than stamina cost.")
	lines.append("")
	lines.append("## Daily Route Value")
	lines.append("")
	lines.append("| Area | Route | Expected Gold | Stamina | Gold/Stamina | Route Distance | Note |")
	lines.append("| --- | --- | ---: | ---: | ---: | ---: | --- |")
	for row in rows:
		lines.append("| %s | %s | %.0f | %d | %.1f | %d | %s |" % [
			_location_name(str(row.get("location", ""))),
			str(row.get("route", "")),
			float(row.get("expected_gold", 0.0)),
			int(row.get("stamina", 0)),
			float(row.get("gold_per_stamina", 0.0)),
			int(row.get("distance", 0)),
			str(row.get("note", "")),
		])
	lines.append("")
	lines.append("## Reference Baselines")
	lines.append("")
	lines.append("| Activity | Stable Daily Net | Note |")
	lines.append("| --- | ---: | --- |")
	lines.append("| 8-tile early crop loop | 40 | After seed cost, before quality variance |")
	lines.append("| Shallow mine run | 150 | Conservative 100 stamina reference |")
	lines.append("| Mid mine run | 260 | Better tool/deeper drop reference |")
	lines.append("| 4 chickens cared | 212 | Animal system estimate from existing benchmarks |")
	lines.append("")
	lines.append("## Route Reward Hooks")
	lines.append("")
	lines.append("| Area | Reward Days | Avg Gold/Day | Avg Gold/Active Day | Note |")
	lines.append("| --- | ---: | ---: | ---: | --- |")
	for row in route_reward_rows:
		lines.append("| %s | %d/%d | %.0f | %.0f | %s |" % [
			_location_name(str(row.get("location", ""))),
			int(row.get("days", 0)),
			SAMPLE_DAYS,
			float(row.get("avg_value", 0.0)),
			float(row.get("active_day_avg", 0.0)),
			_route_reward_note(str(row.get("location", ""))),
		])
	lines.append("")
	lines.append("## Reading")
	lines.append("")
	lines.append("- Forage-only should feel like a useful errand, not the best daily income by itself.")
	lines.append("- Adding 2-4 casts can be a good route choice, but should not beat dedicated fishing or mining without spending stamina/time.")
	lines.append("- If a row exceeds about 440G, it risks becoming a mandatory daily loop for early players.")
	lines.append("- Route reward hooks should stay below about 55G/day and below 20 active days per 28-day sample.")
	if failures.is_empty():
		lines.append("- Current thresholds pass.")
	else:
		for failure in failures:
			lines.append("- WARNING: %s" % failure)
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	for line in lines:
		file.store_line(line)

func _location_name(location_id: String) -> String:
	if location_id == scene.LOCATION_BEACH:
		return "Beach"
	if location_id == scene.LOCATION_FOREST_CAVE:
		return "Forest Cave"
	return "Forest"

func _route_reward_note(location_id: String) -> String:
	if location_id == scene.LOCATION_FOREST_CAVE:
		return "tool-gated low-frequency underground forage"
	if location_id == scene.LOCATION_FOREST:
		return "old bridge/lookout"
	return "tide-line end"
