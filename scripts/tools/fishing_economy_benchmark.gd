extends SceneTree

# 钓鱼经济基准：采样真实鱼表，并用共享追鱼条模拟器折算成功率。
const FARM_SCENE := preload("res://scenes/world/farm_scene.tscn")
const FishingMinigameSimulator := preload("res://scripts/tools/fishing_minigame_simulator.gd")

const REPORT_PATH := "res://reports/economy/fishing_economy_benchmark.md"
const SAMPLE_COUNT := 48
const DAY_STAMINA := 100
const QUALITY_EXPECTED_MULTIPLIER := 1.11
const TREASURE_EXPECTED_VALUE := 5.0
const SIM_TRIALS_PER_FISH := 32
const FISHING_SCENARIOS := [
	{"name": "Spring sunny farm pond Lv0", "day": 2, "weather": "sunny", "time": 9 * 60, "location": "farm_pond", "level": 0, "rod": 1, "bait": "", "cast": 1},
	{"name": "Spring rainy river Lv2 bait", "day": 3, "weather": "rain", "time": 12 * 60, "location": "river", "level": 2, "rod": 1, "bait": "fish_bait", "cast": 2},
	{"name": "Summer night beach Lv5 advanced bait", "day": 32, "weather": "sunny", "time": 21 * 60, "location": "beach", "level": 5, "rod": 2, "bait": "fish_bait_advanced", "cast": 3},
	{"name": "Winter town pond Lv6 advanced bait", "day": 86, "weather": "sunny", "time": 11 * 60, "location": "town_pond", "level": 6, "rod": 2, "bait": "fish_bait_advanced", "cast": 3},
	{"name": "Mine underground lake Lv5 magnet bait", "day": 18, "weather": "sunny", "time": 15 * 60, "location": "underground_lake", "level": 5, "rod": 2, "bait": "fish_bait_magnet", "cast": 2},
]
const WATER_RESEARCH_SCENARIOS := [
	{"name": "Research delta: rainy river", "research": "river", "day": 3, "weather": "rain", "time": 12 * 60, "location": "river", "level": 4, "rod": 2, "bait": "fish_bait", "cast": 2},
	{"name": "Research delta: night beach", "research": "beach", "day": 32, "weather": "sunny", "time": 21 * 60, "location": "beach", "level": 5, "rod": 2, "bait": "fish_bait_advanced", "cast": 3},
	{"name": "Research delta: underground lake", "research": "underground", "day": 18, "weather": "sunny", "time": 15 * 60, "location": "underground_lake", "level": 5, "rod": 2, "bait": "fish_bait_magnet", "cast": 2},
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
	lines.append("# Fishing Economy Daily Benchmark")
	lines.append("")
	lines.append("Generated at: %s" % Time.get_datetime_string_from_system(false, true))
	lines.append("")
	lines.append("## Assumptions")
	lines.append("")
	lines.append("- One focused activity day uses %d stamina." % DAY_STAMINA)
	lines.append("- Fishing samples use the real fish table, season, weather, time, rod level, fishing level, bait, and cast distance.")
	lines.append("- Fishing minigame success rate is approximated with the shared lightweight controller used by the difficulty benchmark.")
	lines.append("- Fish quality uses an expected %.2fx multiplier. Treasure is estimated at %.0fG per trigger. Bait uses shop price as cost." % [QUALITY_EXPECTED_MULTIPLIER, TREASURE_EXPECTED_VALUE])
	lines.append("- Legendary fish are excluded from stable daily income because each one is a one-time collection target.")
	lines.append("- Crop rows show net gold per tile per day. Animal rows assume fully cared animals. Mine rows are conservative reference values.")
	lines.append("")
	lines.append("## Fishing Scenarios")
	lines.append("")
	lines.append("| Scenario | Sampled Catch Mix | Gross/Cast | Net/Cast | Casts/Day | Daily Net | Note |")
	lines.append("| --- | --- | ---: | ---: | ---: | ---: | --- |")
	for scenario in FISHING_SCENARIOS:
		var result: Dictionary = _benchmark_fishing_scenario(scenario)
		lines.append("| %s | %s | %.1f | %.1f | %d | %.0f | %s |" % [
			str(result.get("name", "")),
			str(result.get("fish", "")),
			float(result.get("gross_per_cast", 0.0)),
			float(result.get("net_per_cast", 0.0)),
			int(result.get("casts_per_day", 0)),
			float(result.get("daily_net", 0.0)),
			str(result.get("note", "")),
		])
	lines.append("")
	lines.append("## Water Research Delta")
	lines.append("")
	lines.append("| Scenario | No Research Daily | Research Daily | Delta | Delta % | Research Mix | Note |")
	lines.append("| --- | ---: | ---: | ---: | ---: | --- | --- |")
	for scenario in WATER_RESEARCH_SCENARIOS:
		var no_research: Dictionary = _benchmark_fishing_scenario_expected(scenario)
		var with_research: Dictionary = _benchmark_fishing_scenario_expected(_scenario_with_research(scenario, str(scenario.get("research", ""))))
		var before_daily := float(no_research.get("daily_net", 0.0))
		var after_daily := float(with_research.get("daily_net", 0.0))
		var delta := after_daily - before_daily
		var delta_percent := 0.0 if is_zero_approx(before_daily) else delta / absf(before_daily) * 100.0
		lines.append("| %s | %.0f | %.0f | %.0f | %.1f%% | %s | %s |" % [
			str(scenario.get("name", "")),
			before_daily,
			after_daily,
			delta,
			delta_percent,
			str(with_research.get("fish", "")),
			_research_balance_note(delta_percent, after_daily),
		])
	lines.append("")
	lines.append("## Other Activity Baselines")
	lines.append("")
	lines.append("| Activity | Baseline | Daily Net | Note |")
	lines.append("| --- | --- | ---: | --- |")
	for row in _baseline_rows():
		lines.append("| %s | %s | %.0f | %s |" % [str(row.get("type", "")), str(row.get("name", "")), float(row.get("daily_net", 0.0)), str(row.get("note", ""))])
	lines.append("")
	lines.append("## Balance Notes")
	lines.append("")
	lines.append("- If early fishing is much stronger than a small turnip or potato loop, reduce common fish prices or raise trash rate first.")
	lines.append("- Midgame fishing can approach shallow or mid mine income, but should not reliably beat a mature animal setup.")
	lines.append("- Rare and legendary fish may create spikes, but their conditions, difficulty, and uniqueness should keep them out of stable daily income.")
	lines.append("- Water research should primarily improve intel quality. The delta rows should remain near zero; if researched routes gain stable income, check that research bonuses are not affecting catch weights.")

	_write_report(lines)
	print("Fishing economy benchmark written to %s" % ProjectSettings.globalize_path(REPORT_PATH))
	scene.queue_free()
	await process_frame
	quit(0)

func _benchmark_fishing_scenario(scenario: Dictionary) -> Dictionary:
	_apply_scenario_state(scenario)
	_apply_research_state(str(scenario.get("research_complete", "")))
	var location_id: String = str(scenario.get("location", "farm_pond"))
	var bait_id: String = str(scenario.get("bait", ""))
	var cast_quality: int = int(scenario.get("cast", 0))
	var candidates: Array[String] = scene._available_fish_ids(location_id)
	candidates = _stable_income_candidates(candidates)
	if candidates.is_empty():
		return {"name": scenario.get("name", ""), "fish": "-", "gross_per_cast": 0.0, "net_per_cast": 0.0, "casts_per_day": 0, "daily_net": 0.0, "note": "No fish for this condition"}

	var total_gross: float = 0.0
	var total_treasure: float = 0.0
	var total_success_rate: float = 0.0
	var caught_counts: Dictionary = {}
	var success_cache: Dictionary = {}
	var cell: Vector2i = _sample_cell_for_location(location_id)
	for sample_index in range(SAMPLE_COUNT):
		scene.current_day = int(scenario.get("day", 1)) + sample_index
		scene.game_minutes = int(scenario.get("time", 9 * 60)) + sample_index % 5
		var sample_cell := cell + _sample_cell_offset(location_id, sample_index)
		var fish_id: String = scene._select_caught_fish(candidates, sample_cell, bait_id, cast_quality)
		var success_rate: float = _success_rate_estimate(fish_id, candidates, scenario, success_cache)
		var gross: float = float(scene._fish_base_price(fish_id)) * QUALITY_EXPECTED_MULTIPLIER
		var treasure_chance: float = _treasure_chance_estimate(location_id, fish_id, bait_id)
		var trash_chance: float = _trash_chance_estimate(location_id, candidates, bait_id, cast_quality)
		total_gross += gross * (1.0 - trash_chance) * success_rate
		total_treasure += treasure_chance * TREASURE_EXPECTED_VALUE * success_rate
		total_success_rate += success_rate
		caught_counts[fish_id] = int(caught_counts.get(fish_id, 0)) + 1

	var gross_per_cast: float = (total_gross + total_treasure) / float(SAMPLE_COUNT)
	var bait_cost: float = float(_bait_price(bait_id))
	var net_per_cast: float = gross_per_cast - bait_cost
	var casts_per_day: int = floori(float(DAY_STAMINA) / float(scene._fishing_stamina_cost()))
	var daily_net: float = net_per_cast * float(casts_per_day)
	return {
		"name": scenario.get("name", ""),
		"fish": _caught_summary(caught_counts),
		"gross_per_cast": gross_per_cast,
		"net_per_cast": net_per_cast,
		"casts_per_day": casts_per_day,
		"daily_net": daily_net,
		"note": "Bait %.0fG/cast, %d candidates, %.0f%% success" % [bait_cost, candidates.size(), 100.0 * total_success_rate / float(SAMPLE_COUNT)],
	}

func _benchmark_fishing_scenario_expected(scenario: Dictionary) -> Dictionary:
	_apply_scenario_state(scenario)
	_apply_research_state(str(scenario.get("research_complete", "")))
	var location_id: String = str(scenario.get("location", "farm_pond"))
	var bait_id: String = str(scenario.get("bait", ""))
	var cast_quality: int = int(scenario.get("cast", 0))
	var candidates: Array[String] = _stable_income_candidates(scene._available_fish_ids(location_id))
	if candidates.is_empty():
		return {"name": scenario.get("name", ""), "fish": "-", "gross_per_cast": 0.0, "net_per_cast": 0.0, "casts_per_day": 0, "daily_net": 0.0, "note": "No fish for this condition"}

	var weighted_counts := _weighted_candidate_counts(candidates, location_id, bait_id, cast_quality)
	var total_weight := 0
	for raw_weight in weighted_counts.values():
		total_weight += int(raw_weight)
	if total_weight <= 0:
		return {"name": scenario.get("name", ""), "fish": "-", "gross_per_cast": 0.0, "net_per_cast": 0.0, "casts_per_day": 0, "daily_net": 0.0, "note": "No weighted fish for this condition"}

	var success_cache: Dictionary = {}
	var display_counts: Dictionary = {}
	var total_gross := 0.0
	var total_treasure := 0.0
	var weighted_success := 0.0
	var trash_chance: float = _trash_chance_estimate(location_id, candidates, bait_id, cast_quality)
	for fish_id in weighted_counts.keys():
		var weight := int(weighted_counts[fish_id])
		var probability := float(weight) / float(total_weight)
		var success_rate: float = _success_rate_estimate(str(fish_id), candidates, scenario, success_cache)
		var gross: float = float(scene._fish_base_price(str(fish_id))) * QUALITY_EXPECTED_MULTIPLIER
		var treasure_chance: float = _treasure_chance_estimate(location_id, str(fish_id), bait_id)
		total_gross += probability * gross * (1.0 - trash_chance) * success_rate
		total_treasure += probability * treasure_chance * TREASURE_EXPECTED_VALUE * success_rate
		weighted_success += probability * success_rate
		display_counts[str(fish_id)] = maxi(roundi(probability * float(SAMPLE_COUNT)), 1)

	var gross_per_cast: float = total_gross + total_treasure
	var bait_cost: float = float(_bait_price(bait_id))
	var net_per_cast: float = gross_per_cast - bait_cost
	var casts_per_day: int = floori(float(DAY_STAMINA) / float(scene._fishing_stamina_cost()))
	var daily_net: float = net_per_cast * float(casts_per_day)
	return {
		"name": scenario.get("name", ""),
		"fish": _caught_summary(display_counts),
		"gross_per_cast": gross_per_cast,
		"net_per_cast": net_per_cast,
		"casts_per_day": casts_per_day,
		"daily_net": daily_net,
		"note": "Expected weights, bait %.0fG/cast, %.0f%% success" % [bait_cost, 100.0 * weighted_success],
	}

func _weighted_candidate_counts(candidates: Array[String], location_id: String, bait_id: String, cast_quality: int) -> Dictionary:
	var counts: Dictionary = {}
	var bait_used := not bait_id.is_empty()
	for fish_id in candidates:
		var weight: int = scene._fish_selection_weight(fish_id, bait_id, cast_quality, location_id)
		var fish_price: int = scene._fish_base_price(fish_id)
		var fish_data: Dictionary = scene.FISH_DEFINITIONS.get(scene._base_fish_id_for_item(fish_id), {})
		if bait_used and fish_price >= 80 and not bool(fish_data.get("rare", false)):
			weight += 1
			if bait_id == scene.FISH_BAIT_ADVANCED:
				weight += 1
		if cast_quality > 0 and fish_price >= 90 and not bool(fish_data.get("rare", false)):
			weight += maxi(cast_quality - 1, 0)
		counts[fish_id] = maxi(weight, 1)
	return counts

func _apply_scenario_state(scenario: Dictionary) -> void:
	_clear_water_research_state()
	scene.current_day = int(scenario.get("day", 1))
	scene.current_weather = str(scenario.get("weather", "sunny"))
	scene.game_minutes = int(scenario.get("time", 9 * 60))
	scene.fishing_xp = int(scenario.get("level", 0)) * scene.FISHING_XP_PER_LEVEL
	scene.fishing_rod_level = int(scenario.get("rod", 1))
	match str(scenario.get("location", "")):
		"river", "beach", "town_pond":
			scene.current_location = scene.LOCATION_TOWN
		"underground_lake":
			scene.current_location = scene.LOCATION_MINE
			scene.mine_map.set_floor(3)
		_:
			scene.current_location = scene.LOCATION_FARM

func _apply_research_state(research_id: String) -> void:
	if research_id.is_empty():
		return
	scene.claimed_collection_rewards["water_research:%s" % research_id] = true

func _clear_water_research_state() -> void:
	for research_id in ["river", "beach", "underground"]:
		scene.claimed_collection_rewards.erase("water_research:%s" % research_id)

func _scenario_with_research(scenario: Dictionary, research_id: String) -> Dictionary:
	var result := scenario.duplicate(true)
	result["name"] = "%s researched" % str(scenario.get("name", ""))
	result["research_complete"] = research_id
	return result

func _research_balance_note(delta_percent: float, daily_net: float) -> String:
	var mature_animals := _animal_expected([125, 160, 210], 4)
	if delta_percent > 15.0:
		return "WATCH: research lift above 15%"
	if daily_net > mature_animals:
		return "WATCH: beats mature animal baseline"
	if delta_percent < -5.0:
		return "Lower than baseline; check sampling"
	return "OK: small tracking lift"

func _success_rate_estimate(fish_id: String, candidates: Array[String], scenario: Dictionary, cache: Dictionary) -> float:
	var cache_key := "%s:%d:%d:%s" % [fish_id, int(scenario.get("level", 0)), int(scenario.get("rod", 1)), str(scenario.get("bait", ""))]
	if cache.has(cache_key):
		return float(cache.get(cache_key, 1.0))
	_apply_scenario_state(scenario)
	var data := FishingMinigameSimulator.minigame_data(scene, fish_id, candidates, scenario)
	var success_rate := FishingMinigameSimulator.success_rate(data, int(scenario.get("level", 0)), SIM_TRIALS_PER_FISH)
	cache[cache_key] = success_rate
	return success_rate

func _sample_cell_for_location(location_id: String) -> Vector2i:
	match location_id:
		"town_pond":
			return Vector2i(3, 3)
		"river":
			return Vector2i(29, 8)
		"beach":
			return Vector2i(4, 17)
		"underground_lake":
			return Vector2i(13, 7)
		_:
			return Vector2i(32, 15)

func _sample_cell_offset(location_id: String, sample_index: int) -> Vector2i:
	match location_id:
		"town_pond":
			return Vector2i(sample_index % 4, (sample_index / 4) % 3)
		"river":
			return Vector2i(sample_index % 2, (sample_index / 2) % 8)
		"beach":
			return Vector2i(sample_index % 6, (sample_index / 6) % 2)
		"underground_lake":
			return Vector2i(sample_index % 2, (sample_index / 2) % 2)
		_:
			return Vector2i(sample_index % 4, (sample_index / 4) % 3)

func _treasure_chance_estimate(location_id: String, fish_id: String, bait_id: String) -> float:
	var chance: int = 8 + (scene._fishing_rod_level() - 1)
	chance += int(scene._fishing_location_tuning(location_id).get("treasure", 0))
	chance += int(scene._fish_tuning(fish_id).get("treasure", 0))
	chance += scene._fishing_bait_treasure_bonus(bait_id)
	return float(clampi(chance, 4, 24)) / 100.0

func _trash_chance_estimate(location_id: String, candidates: Array[String], bait_id: String, cast_quality: int) -> float:
	var chance := 8
	chance += int(scene._fishing_location_tuning(location_id).get("trash", 0))
	if candidates.has(scene.FISH_POND_MINNOW) or candidates.has(scene.FISH_BLUEGILL):
		chance += 1
	if candidates.has(scene.FISH_CATFISH) or candidates.has(scene.FISH_NIGHT_EEL):
		chance -= 2
	if not bait_id.is_empty():
		chance -= 3
	chance -= maxi(scene._fishing_rod_level() - 1, 0)
	chance -= clampi(cast_quality, 0, 3) * 2
	return float(clampi(chance, 3, 20)) / 100.0

func _stable_income_candidates(candidates: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for fish_id in candidates:
		if scene._is_legendary_fish(fish_id):
			continue
		result.append(fish_id)
	return result

func _bait_price(bait_id: String) -> int:
	if bait_id.is_empty():
		return 0
	return int((scene.FISHING_BAIT_PRODUCTS.get(bait_id, {}) as Dictionary).get("price", scene.FISHING_SHOP_BAIT_PRICE))

func _caught_summary(caught_counts: Dictionary) -> String:
	var parts: Array[String] = []
	for fish_id in caught_counts.keys():
		parts.append("%s %d" % [scene._fish_name(str(fish_id)), int(caught_counts[fish_id])])
	parts.sort()
	return ", ".join(parts.slice(0, 5))

func _baseline_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for crop_id in scene.CROP_ORDER:
		var seed_price: int = int(scene._crop_definition(crop_id).get("seed_price", 0))
		var sell_price: int = int(scene._crop_definition(crop_id).get("sell_price", 0))
		var growth_days: int = maxi(int(scene._crop_definition(crop_id).get("growth_days", 1)), 1)
		var daily_net: float = float(sell_price - seed_price) / float(growth_days)
		rows.append({"type": "Crops", "name": "%s tile" % scene._crop_name(crop_id), "daily_net": daily_net, "note": "Quality, watering stamina, and season-end risk not included"})
	rows.append({"type": "Crops", "name": "8-tile turnip loop", "daily_net": 8.0 * 5.0, "note": "Early small-field reference, about 5G/tile/day after seed cost"})
	rows.append({"type": "Animals", "name": "4 chickens Lv1", "daily_net": _animal_expected([45, 60, 80], 4), "note": "Fed and petted; normal/silver/gold estimated at 65/25/10"})
	rows.append({"type": "Animals", "name": "4 cows Lv1", "daily_net": _animal_expected([125, 160, 210], 4), "note": "Fed and petted; hay opportunity cost not included"})
	rows.append({"type": "Mine", "name": "Shallow stone/copper", "daily_net": 150.0, "note": "100 stamina, about 12 effective hits, stone/copper/small gem value"})
	rows.append({"type": "Mine", "name": "Mid iron/gem", "daily_net": 260.0, "note": "Rough estimate with better tool efficiency and deeper drops"})
	return rows

func _animal_expected(prices: Array[int], count: int) -> float:
	return float(count) * (float(prices[0]) * 0.65 + float(prices[1]) * 0.25 + float(prices[2]) * 0.10)

func _write_report(lines: Array[String]) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/economy"))
	var file: FileAccess = FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	for line in lines:
		file.store_line(line)
