extends SceneTree

# 钓鱼难度基准：用共享追鱼条模拟器估算成功率和完美捕获率。
const FARM_SCENE := preload("res://scenes/world/farm_scene.tscn")
const FishingMinigameSimulator := preload("res://scripts/tools/fishing_minigame_simulator.gd")

const REPORT_PATH := "res://reports/economy/fishing_difficulty_benchmark.md"
const TRIALS_PER_CASE := 80

const PLAYER_PROFILES := [
	{"id": "beginner", "name": "Beginner Lv0 Rod1", "level": 0, "rod": 1, "tackle": ""},
	{"id": "mid", "name": "Mid Lv4 Rod2", "level": 4, "rod": 2, "tackle": "tackle_cork_bobber"},
	{"id": "late", "name": "Late Lv7 Rod3", "level": 7, "rod": 3, "tackle": "tackle_steady_bobber"},
]

const FISH_CASES := [
	{"id": "fish_pond_minnow", "day": 2, "weather": "sunny", "time": 10 * 60, "location": "farm_pond", "tag": "Common"},
	{"id": "fish_bluegill", "day": 2, "weather": "sunny", "time": 12 * 60, "location": "farm_pond", "tag": "Common"},
	{"id": "fish_carp", "day": 2, "weather": "sunny", "time": 12 * 60, "location": "town_pond", "tag": "Common"},
	{"id": "fish_anchovy", "day": 30, "weather": "sunny", "time": 13 * 60, "location": "beach", "tag": "Common"},
	{"id": "fish_lake_bass", "day": 30, "weather": "sunny", "time": 11 * 60, "location": "town_pond", "tag": "Seasonal"},
	{"id": "fish_rain_trout", "day": 3, "weather": "rain", "time": 12 * 60, "location": "river", "tag": "Weather"},
	{"id": "fish_tide_flounder", "day": 32, "weather": "sunny", "time": 15 * 60, "location": "beach", "tag": "Seasonal"},
	{"id": "fish_river_salmon", "day": 58, "weather": "sunny", "time": 12 * 60, "location": "river", "tag": "Rare"},
	{"id": "fish_coral_snapper", "day": 32, "weather": "sunny", "time": 14 * 60, "location": "beach", "tag": "Rare"},
	{"id": "fish_obsidian_eel", "day": 86, "weather": "sunny", "time": 18 * 60, "location": "underground_lake", "tag": "Rare"},
	{"id": "fish_thunder_king", "day": 4, "weather": "rain", "time": 14 * 60, "location": "river", "tag": "Legend"},
	{"id": "fish_sunset_marlin", "day": 32, "weather": "sunny", "time": 21 * 60, "location": "beach", "tag": "Legend"},
	{"id": "fish_cave_ghostfish", "day": 18, "weather": "sunny", "time": 16 * 60, "location": "underground_lake", "tag": "Legend"},
]

var scene: Node

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	scene = FARM_SCENE.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	scene.language = "en"

	var lines: Array[String] = []
	lines.append("# Fishing Difficulty Benchmark")
	lines.append("")
	lines.append("Generated at: %s" % Time.get_datetime_string_from_system(false, true))
	lines.append("")
	lines.append("## Assumptions")
	lines.append("")
	lines.append("- Each row runs %d simulated minigames with the real fish difficulty, behavior profile, rod level, fishing level, and tackle bonuses." % TRIALS_PER_CASE)
	lines.append("- The controller is a deterministic average-player model with reaction delay, small aim noise, and tap rhythm. It is a tuning yardstick, not a proof of real player skill.")
	lines.append("- Perfect rate means the fish never leaves the catch bar before success.")
	lines.append("- Legendary fish are included for feel testing, but should not be counted in stable daily income.")
	lines.append("")
	lines.append("## Summary")
	lines.append("")
	lines.append("| Fish | Type | Price | Behavior | Difficulty | Profile | Success % | Perfect % | Avg Time | Feel Note |")
	lines.append("| --- | --- | ---: | --- | ---: | --- | ---: | ---: | ---: | --- |")

	for fish_case in FISH_CASES:
		for profile in PLAYER_PROFILES:
			var result := _benchmark_case(fish_case, profile)
			lines.append("| %s (%s) | %s | %d | %s | %.2f | %s | %.1f | %.1f | %.1fs | %s |" % [
				str(result.get("fish_name", "")),
				str(profile.get("name", "")),
				str(result.get("tag", "")),
				int(result.get("price", 0)),
				str(result.get("behavior", "")),
				float(result.get("difficulty", 0.0)),
				str(result.get("profile", "")),
				float(result.get("success_rate", 0.0)),
				float(result.get("perfect_rate", 0.0)),
				float(result.get("avg_time", 0.0)),
				str(result.get("note", "")),
			])
	lines.append("")
	lines.append("## Tuning Warnings")
	lines.append("")
	lines.append("- Common fish should stay near full success for beginners, but their perfect rate should not be automatic.")
	lines.append("- Mid-value fish should become comfortable after rod or fishing-level growth.")
	lines.append("- Rare fish can have lower beginner success, but should become learnable with upgraded rods and tackle.")
	lines.append("- Legendary fish may remain punishing; their value is collection pressure, not stable income.")

	_write_report(lines)
	print("Fishing difficulty benchmark written to %s" % ProjectSettings.globalize_path(REPORT_PATH))
	scene.queue_free()
	await process_frame
	quit(0)

func _benchmark_case(fish_case: Dictionary, profile: Dictionary) -> Dictionary:
	_apply_case_state(fish_case, profile)
	var fish_id := str(fish_case.get("id", ""))
	var location_id := str(fish_case.get("location", "farm_pond"))
	var candidates: Array[String] = scene._available_fish_ids(location_id)
	if not candidates.has(fish_id):
		candidates.append(fish_id)
	var data := FishingMinigameSimulator.minigame_data(scene, fish_id, candidates, profile, _tackle_bar_bonus(str(profile.get("tackle", ""))), _tackle_escape_multiplier(str(profile.get("tackle", ""))))
	var successes := 0
	var perfects := 0
	var total_time := 0.0
	var danger_ticks := 0
	for trial_index in range(TRIALS_PER_CASE):
		var result := FishingMinigameSimulator.simulate_trial(data, int(profile.get("level", 0)), trial_index)
		if bool(result.get("success", false)):
			successes += 1
			total_time += float(result.get("time", 0.0))
		if bool(result.get("perfect", false)):
			perfects += 1
		danger_ticks += int(result.get("danger_ticks", 0))
	var success_rate := 100.0 * float(successes) / float(TRIALS_PER_CASE)
	var perfect_rate := 100.0 * float(perfects) / float(TRIALS_PER_CASE)
	var avg_time := total_time / float(maxi(successes, 1))
	return {
		"fish_name": scene._fish_name(fish_id),
		"tag": fish_case.get("tag", ""),
		"price": scene._fish_base_price(fish_id),
		"behavior": data.get("behavior", ""),
		"difficulty": data.get("difficulty", 0.0),
		"profile": FishingMinigameSimulator.profile_summary(data),
		"success_rate": success_rate,
		"perfect_rate": perfect_rate,
		"avg_time": avg_time,
		"note": _feel_note(success_rate, perfect_rate, danger_ticks),
	}

func _apply_case_state(fish_case: Dictionary, profile: Dictionary) -> void:
	scene.current_day = int(fish_case.get("day", 1))
	scene.current_weather = str(fish_case.get("weather", "sunny"))
	scene.game_minutes = int(fish_case.get("time", 9 * 60))
	scene.fishing_xp = int(profile.get("level", 0)) * scene.FISHING_XP_PER_LEVEL
	scene.fishing_rod_level = int(profile.get("rod", 1))
	scene.equipped_fishing_tackle_id = str(profile.get("tackle", ""))
	if not scene.equipped_fishing_tackle_id.is_empty():
		scene.crafted_items[scene.equipped_fishing_tackle_id] = 1
	match str(fish_case.get("location", "")):
		"river", "beach", "town_pond":
			scene.current_location = scene.LOCATION_TOWN
		"underground_lake":
			scene.current_location = scene.LOCATION_MINE
			scene.mine_map.set_floor(3)
		_:
			scene.current_location = scene.LOCATION_FARM

func _tackle_bar_bonus(tackle_id: String) -> float:
	return 0.055 if tackle_id == "tackle_cork_bobber" else 0.0

func _tackle_escape_multiplier(tackle_id: String) -> float:
	return 0.72 if tackle_id == "tackle_steady_bobber" else 1.0

func _feel_note(success_rate: float, perfect_rate: float, danger_ticks: int) -> String:
	if success_rate < 45.0:
		return "Very punishing"
	if success_rate < 70.0:
		return "Hard but learnable"
	if perfect_rate < 10.0:
		return "Stable catch, low perfect"
	if perfect_rate > 65.0:
		return "May be too easy"
	if danger_ticks > TRIALS_PER_CASE * 80:
		return "Often near escape"
	return "Healthy"

func _write_report(lines: Array[String]) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/economy"))
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	for line in lines:
		file.store_line(line)
