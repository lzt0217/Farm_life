extends SceneTree

const FARM_SCENE := preload("res://scenes/world/farm_scene.tscn")
const SpringPetalsMinigame := preload("res://scripts/ui/spring_petals_minigame.gd")
const SummerRingTossMinigame := preload("res://scripts/ui/summer_ring_toss_minigame.gd")
const AutumnSortingMinigame := preload("res://scripts/ui/autumn_sorting_minigame.gd")
const WinterLanternMinigame := preload("res://scripts/ui/winter_lantern_minigame.gd")

const REPORT_PATH := "res://reports/economy/festival_minigame_balance.md"
const MODEL_DATA_PATH := "res://reports/economy/festival_minigame_balance.json"
const PLAYTEST_LOG_PATH := "user://festival_minigame_playtest_log.csv"
const TRIALS_PER_PROFILE := 2400
const NORMAL_DURATION_SPREAD_LIMIT := 10.0
const NORMAL_REWARD_SPREAD_LIMIT := 30.0
const SKILLED_REWARD_SPREAD_LIMIT := 50.0

const GAME_ORDER := ["spring_petals", "summer_ring_toss", "autumn_sorting", "winter_lantern_order"]
const GAME_NAMES := {
	"spring_petals": "Spring Petal Catch",
	"summer_ring_toss": "Summer Ring Toss",
	"autumn_sorting": "Harvest Sorting",
	"winter_lantern_order": "Winter Lantern Order",
}
const FIRST_REWARD_SCORE := {
	"spring_petals": 8,
	"summer_ring_toss": 7,
	"autumn_sorting": 10,
	"winter_lantern_order": 8,
}
const HIGH_REWARD_SCORE := {
	"spring_petals": 18,
	"summer_ring_toss": 16,
	"autumn_sorting": 25,
	"winter_lantern_order": 17,
}
const PROFILES := [
	{
		"id": "new",
		"name": "New",
		"spring_catch": 0.20,
		"summer_direct": 0.20,
		"summer_edge": 0.30,
		"summer_action": 2.30,
		"autumn_correct": 0.52,
		"autumn_action": 2.05,
		"winter_correct": 0.46,
		"winter_action": 1.40,
	},
	{
		"id": "normal",
		"name": "Normal",
		"spring_catch": 0.31,
		"summer_direct": 0.38,
		"summer_edge": 0.36,
		"summer_action": 1.75,
		"autumn_correct": 0.69,
		"autumn_action": 1.35,
		"winter_correct": 0.66,
		"winter_action": 1.10,
	},
	{
		"id": "skilled",
		"name": "Skilled",
		"spring_catch": 0.47,
		"summer_direct": 0.62,
		"summer_edge": 0.28,
		"summer_action": 1.08,
		"autumn_correct": 0.88,
		"autumn_action": 0.85,
		"winter_correct": 0.88,
		"winter_action": 0.78,
	},
]

var scene: Node
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	scene = FARM_SCENE.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var rows: Array[Dictionary] = []
	for game_id in GAME_ORDER:
		for profile in PROFILES:
			rows.append(_simulate_profile(str(game_id), profile))
	var playtest_rows := _read_playtest_rows()
	var playtest_summaries := _summarize_playtest_rows(playtest_rows, rows)
	_check_balance(rows)
	_check_calibration_contract(rows)
	_write_model_data(rows)
	_write_report(rows, playtest_rows.size(), playtest_summaries)
	scene.queue_free()
	await process_frame
	if failures.is_empty():
		print("Festival minigame balance benchmark written to %s" % ProjectSettings.globalize_path(REPORT_PATH))
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	quit(1)

func _simulate_profile(game_id: String, profile: Dictionary) -> Dictionary:
	var scores: Array[float] = []
	var durations: Array[float] = []
	var reward_values: Array[float] = []
	var completed_count := 0
	var first_reward_count := 0
	var high_reward_count := 0
	for trial in range(TRIALS_PER_PROFILE):
		var result := _simulate_trial(game_id, profile, trial + 1)
		var score := int(result.get("score", 0))
		scores.append(float(score))
		durations.append(float(result.get("duration", 0.0)))
		reward_values.append(float(_reward_value(_reward_for(game_id, score))))
		if bool(result.get("completed", false)):
			completed_count += 1
		if score >= int(FIRST_REWARD_SCORE[game_id]):
			first_reward_count += 1
		if score >= int(HIGH_REWARD_SCORE[game_id]):
			high_reward_count += 1
	return {
		"game": game_id,
		"profile": str(profile.get("id", "")),
		"profile_name": str(profile.get("name", "")),
		"score_mean": _mean(scores),
		"score_p20": _percentile(scores, 0.20),
		"score_p80": _percentile(scores, 0.80),
		"duration_mean": _mean(durations),
		"duration_p80": _percentile(durations, 0.80),
		"completion_rate": float(completed_count) / float(TRIALS_PER_PROFILE),
		"first_reward_rate": float(first_reward_count) / float(TRIALS_PER_PROFILE),
		"high_reward_rate": float(high_reward_count) / float(TRIALS_PER_PROFILE),
		"reward_mean": _mean(reward_values),
		"reward_p20": _percentile(reward_values, 0.20),
		"reward_p80": _percentile(reward_values, 0.80),
	}

func _simulate_trial(game_id: String, profile: Dictionary, trial: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = trial * 7919 + GAME_ORDER.find(game_id) * 104729 + str(profile.get("id", "")).hash()
	match game_id:
		"spring_petals":
			return _simulate_spring(profile, rng)
		"summer_ring_toss":
			return _simulate_summer(profile, rng)
		"autumn_sorting":
			return _simulate_autumn(profile, rng)
		"winter_lantern_order":
			return _simulate_winter(profile, rng)
	return {"score": 0, "duration": 0.0, "completed": false}

func _simulate_spring(profile: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	# Late spawns cannot reach the basket before the timer ends, so only reachable petals count.
	var fall_time := 2.05
	var reachable_petals := floori((SpringPetalsMinigame.GAME_DURATION - fall_time - 0.15) / SpringPetalsMinigame.SPAWN_INTERVAL) + 1
	var score := 0
	for _index in range(reachable_petals):
		var golden := rng.randf() < 0.12
		if rng.randf() < float(profile.get("spring_catch", 0.0)):
			score += 3 if golden else 1
	return {"score": score, "duration": SpringPetalsMinigame.GAME_DURATION, "completed": true}

func _simulate_summer(profile: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var score := 0
	for _ring in range(SummerRingTossMinigame.STARTING_RINGS):
		var roll := rng.randf()
		if roll < float(profile.get("summer_direct", 0.0)):
			score += 2 if rng.randf() < 0.34 else 3
		elif roll < float(profile.get("summer_direct", 0.0)) + float(profile.get("summer_edge", 0.0)):
			score += 1
	var duration := float(SummerRingTossMinigame.STARTING_RINGS) * (float(profile.get("summer_action", 0.0)) + SummerRingTossMinigame.THROW_DURATION)
	return {"score": score, "duration": minf(duration, SummerRingTossMinigame.GAME_DURATION), "completed": duration <= SummerRingTossMinigame.GAME_DURATION}

func _simulate_autumn(profile: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var score := 0
	var streak := 0
	var duration := 0.0
	var processed := 0
	while processed < AutumnSortingMinigame.ITEM_COUNT and duration + float(profile.get("autumn_action", 0.0)) <= AutumnSortingMinigame.GAME_DURATION:
		duration += float(profile.get("autumn_action", 0.0))
		if rng.randf() < float(profile.get("autumn_correct", 0.0)):
			streak += 1
			score += 2 + (1 if streak % 3 == 0 else 0)
		else:
			streak = 0
			score = maxi(score - 1, 0)
		processed += 1
	return {"score": score, "duration": duration, "completed": processed == AutumnSortingMinigame.ITEM_COUNT}

func _simulate_winter(profile: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var score := 0
	var streak := 0
	var progress := 0
	var duration := 0.0
	var action_time := float(profile.get("winter_action", 0.0))
	while progress < WinterLanternMinigame.LANTERN_COUNT and duration + action_time <= WinterLanternMinigame.GAME_DURATION:
		duration += action_time
		if rng.randf() < float(profile.get("winter_correct", 0.0)):
			progress += 1
			streak += 1
			score += 2 + (1 if streak % 4 == 0 else 0)
		else:
			streak = 0
			score = maxi(score - 1, 0)
			duration += WinterLanternMinigame.WRONG_TIME_PENALTY
	return {"score": score, "duration": minf(duration, WinterLanternMinigame.GAME_DURATION), "completed": progress == WinterLanternMinigame.LANTERN_COUNT}

func _reward_for(game_id: String, score: int) -> Dictionary:
	match game_id:
		"spring_petals": return scene._spring_petals_minigame_reward(score)
		"summer_ring_toss": return scene._summer_ring_toss_reward(score)
		"autumn_sorting": return scene._autumn_sorting_reward(score)
		"winter_lantern_order": return scene._winter_lantern_reward(score)
	return {}

func _reward_value(reward: Dictionary) -> int:
	var total := int(reward.get("gold", 0))
	for raw_item_id in reward.keys():
		var item_id := str(raw_item_id)
		if item_id == "gold":
			continue
		total += int(reward[raw_item_id]) * _item_value(item_id)
	return total

func _item_value(item_id: String) -> int:
	for crop_id in scene.CROP_DEFINITIONS.keys():
		var definition: Dictionary = scene.CROP_DEFINITIONS[crop_id]
		if str(definition.get("seed_item", "")) == item_id:
			return int(definition.get("seed_price", 0))
	if scene.FISHING_BAIT_PRODUCTS.has(item_id):
		return int((scene.FISHING_BAIT_PRODUCTS[item_id] as Dictionary).get("price", 0))
	match item_id:
		"fiber": return 4
		"quality_fertilizer": return 10
	return 0

func _check_balance(rows: Array[Dictionary]) -> void:
	var normal_rows := _rows_for_profile(rows, "normal")
	var skilled_rows := _rows_for_profile(rows, "skilled")
	var normal_durations := _column(normal_rows, "duration_mean")
	var normal_rewards := _column(normal_rows, "reward_mean")
	var skilled_rewards := _column(skilled_rows, "reward_mean")
	var duration_spread: float = float(normal_durations.max()) - float(normal_durations.min())
	var normal_reward_spread: float = float(normal_rewards.max()) - float(normal_rewards.min())
	var skilled_reward_spread: float = float(skilled_rewards.max()) - float(skilled_rewards.min())
	if duration_spread > NORMAL_DURATION_SPREAD_LIMIT:
		failures.append("Normal-player mean duration spread %.1fs exceeds %.1fs." % [duration_spread, NORMAL_DURATION_SPREAD_LIMIT])
	if normal_reward_spread > NORMAL_REWARD_SPREAD_LIMIT:
		failures.append("Normal-player expected reward spread %.1fG exceeds %.1fG." % [normal_reward_spread, NORMAL_REWARD_SPREAD_LIMIT])
	if skilled_reward_spread > SKILLED_REWARD_SPREAD_LIMIT:
		failures.append("Skilled-player expected reward spread %.1fG exceeds %.1fG." % [skilled_reward_spread, SKILLED_REWARD_SPREAD_LIMIT])
	for row in normal_rows:
		var game_name := str(GAME_NAMES.get(str(row.get("game", "")), "Unknown"))
		if float(row.get("completion_rate", 0.0)) < 0.75:
			failures.append("%s normal-player completion rate is below 75%%." % game_name)
		if float(row.get("first_reward_rate", 0.0)) < 0.65:
			failures.append("%s normal-player first reward rate is below 65%%." % game_name)
		if float(row.get("high_reward_rate", 0.0)) > 0.60:
			failures.append("%s high-tier reward is too common for normal players." % game_name)

func _check_calibration_contract(model_rows: Array[Dictionary]) -> void:
	var sample_rows: Array[Dictionary] = []
	for _index in range(5):
		sample_rows.append({
			"game_id": "spring_petals",
			"score": "13",
			"duration_seconds": "18.0",
			"mistakes": "18",
			"objective_completed": "true",
			"outcome": "reward",
			"input_method": "mouse",
		})
	var summaries := _summarize_playtest_rows(sample_rows, model_rows)
	if summaries.size() != 1 or str(summaries[0].get("closest_profile", "")) != "Normal" or not str(summaries[0].get("calibration", "")).begins_with("Catch"):
		failures.append("Festival playtest calibration contract failed.")
	if _parse_csv_line("one,\"two,three\",four").size() != 3:
		failures.append("Festival playtest CSV parser contract failed.")

func _write_report(rows: Array[Dictionary], playtest_sample_count: int, playtest_summaries: Array[Dictionary]) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://reports/economy"))
	var lines: Array[String] = [
		"# Festival Minigame Balance Benchmark",
		"",
		"Generated at: %s" % Time.get_datetime_string_from_system(false, true),
		"",
		"## Assumptions",
		"",
		"- %d deterministic trials are run for each game and player profile." % TRIALS_PER_PROFILE,
		"- New, Normal, and Skilled profiles vary catch/aim/decision accuracy and reaction time; these are modeled baselines, not telemetry from real players.",
		"- Spring excludes petals spawned too late to reach the basket. Summer includes aim time plus the real ring flight duration. Autumn and Winter use their real item/lantern counts and scoring rules.",
		"- Reward value uses seed shop prices, tackle shop bait prices, and conservative crafting-material values: Fiber 4G and Quality Fertilizer 10G.",
		"",
		"## Results",
		"",
		"| Game | Profile | Score Mean | Score P20-P80 | Time Mean | Time P80 | Complete | Tier 1 | High Tier | Reward Mean | Reward P20-P80 |",
		"| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
	]
	for row in rows:
		lines.append("| %s | %s | %.1f | %.0f-%.0f | %.1fs | %.1fs | %.0f%% | %.0f%% | %.0f%% | %.1fG | %.0f-%.0fG |" % [
			str(GAME_NAMES.get(str(row.get("game", "")), "Unknown")),
			str(row.get("profile_name", "")),
			float(row.get("score_mean", 0.0)),
			float(row.get("score_p20", 0.0)),
			float(row.get("score_p80", 0.0)),
			float(row.get("duration_mean", 0.0)),
			float(row.get("duration_p80", 0.0)),
			float(row.get("completion_rate", 0.0)) * 100.0,
			float(row.get("first_reward_rate", 0.0)) * 100.0,
			float(row.get("high_reward_rate", 0.0)) * 100.0,
			float(row.get("reward_mean", 0.0)),
			float(row.get("reward_p20", 0.0)),
			float(row.get("reward_p80", 0.0)),
		])
	lines.append("")
	lines.append("## Guardrails")
	lines.append("")
	lines.append("- Normal-player mean duration spread: at most %.0fs." % NORMAL_DURATION_SPREAD_LIMIT)
	lines.append("- Normal-player expected reward spread: at most %.0fG." % NORMAL_REWARD_SPREAD_LIMIT)
	lines.append("- Skilled-player expected reward spread: at most %.0fG." % SKILLED_REWARD_SPREAD_LIMIT)
	lines.append("- Normal-player completion rate must stay at or above 75%, first-tier reward access at or above 65%, and high-tier access at or below 60%.")
	lines.append("- Current thresholds pass." if failures.is_empty() else "- Current thresholds have warnings; see benchmark errors.")
	lines.append("")
	lines.append("## Real Playtest Calibration")
	lines.append("")
	lines.append("Source log: `%s`" % PLAYTEST_LOG_PATH)
	lines.append("")
	if playtest_sample_count <= 0:
		lines.append("No real festival minigame samples found yet. Finish or cancel festival minigames in a normal game session, then rerun this benchmark.")
	else:
		lines.append("Total real samples: %d" % playtest_sample_count)
		lines.append("")
		lines.append("| Game | Samples | Real Score | Real Time | Complete | Below Tier 1 | Mistakes | Input Mix | Closest Model | Model Score/Time | Suggested Calibration |")
		lines.append("| --- | ---: | ---: | ---: | ---: | ---: | ---: | --- | --- | ---: | --- |")
		for summary in playtest_summaries:
			lines.append("| %s | %d | %.1f | %.1fs | %.0f%% | %.0f%% | %.1f | %s | %s | %.1f / %.1fs | %s |" % [
				str(GAME_NAMES.get(str(summary.get("game", "")), "Unknown")),
				int(summary.get("samples", 0)),
				float(summary.get("score_mean", 0.0)),
				float(summary.get("duration_mean", 0.0)),
				float(summary.get("completion_rate", 0.0)) * 100.0,
				float(summary.get("below_reward_rate", 0.0)) * 100.0,
				float(summary.get("mistakes_mean", 0.0)),
				str(summary.get("input_mix", "-")),
				str(summary.get("closest_profile", "-")),
				float(summary.get("model_score", 0.0)),
				float(summary.get("model_duration", 0.0)),
				str(summary.get("calibration", "Collect more samples.")),
			])
		lines.append("")
		lines.append("Calibration values are directional estimates. Apply them only after at least 5 samples for one game, then rerun both the benchmark and a fresh playtest batch.")
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if file == null:
		failures.append("Could not write festival minigame balance report.")
		return
	file.store_string("\n".join(lines) + "\n")

func _write_model_data(rows: Array[Dictionary]) -> void:
	var file := FileAccess.open(MODEL_DATA_PATH, FileAccess.WRITE)
	if file == null:
		failures.append("Could not write festival minigame model data.")
		return
	file.store_string(JSON.stringify({
		"generated_at": Time.get_datetime_string_from_system(false, true),
		"trials_per_profile": TRIALS_PER_PROFILE,
		"rows": rows,
	}, "\t"))

func _read_playtest_rows() -> Array[Dictionary]:
	if not FileAccess.file_exists(PLAYTEST_LOG_PATH):
		return []
	var file := FileAccess.open(PLAYTEST_LOG_PATH, FileAccess.READ)
	if file == null or file.eof_reached():
		return []
	var headers := _parse_csv_line(file.get_line())
	var rows: Array[Dictionary] = []
	while not file.eof_reached():
		var line := file.get_line()
		if line.strip_edges().is_empty():
			continue
		var values := _parse_csv_line(line)
		var row := {}
		for index in range(headers.size()):
			row[str(headers[index])] = values[index] if index < values.size() else ""
		if GAME_ORDER.has(str(row.get("game_id", ""))):
			rows.append(row)
	return rows

func _summarize_playtest_rows(rows: Array[Dictionary], model_rows: Array[Dictionary]) -> Array[Dictionary]:
	var buckets := {}
	for row in rows:
		var game_id := str(row.get("game_id", ""))
		if not buckets.has(game_id):
			buckets[game_id] = {
				"samples": 0,
				"score_total": 0.0,
				"duration_total": 0.0,
				"mistakes_total": 0.0,
				"completed": 0,
				"below_reward": 0,
				"inputs": {},
			}
		var bucket: Dictionary = buckets[game_id]
		bucket["samples"] = int(bucket.get("samples", 0)) + 1
		bucket["score_total"] = float(bucket.get("score_total", 0.0)) + _csv_float(row.get("score", 0.0))
		bucket["duration_total"] = float(bucket.get("duration_total", 0.0)) + _csv_float(row.get("duration_seconds", 0.0))
		bucket["mistakes_total"] = float(bucket.get("mistakes_total", 0.0)) + _csv_float(row.get("mistakes", 0.0))
		bucket["completed"] = int(bucket.get("completed", 0)) + (1 if _csv_bool(row.get("objective_completed", false)) else 0)
		bucket["below_reward"] = int(bucket.get("below_reward", 0)) + (1 if str(row.get("outcome", "")) in ["below_reward", "cancelled"] else 0)
		var inputs: Dictionary = bucket.get("inputs", {})
		var input_method := str(row.get("input_method", "none"))
		inputs[input_method] = int(inputs.get(input_method, 0)) + 1
		bucket["inputs"] = inputs
		buckets[game_id] = bucket
	var summaries: Array[Dictionary] = []
	for game_id in GAME_ORDER:
		if not buckets.has(game_id):
			continue
		var bucket: Dictionary = buckets[game_id]
		var samples := maxi(int(bucket.get("samples", 0)), 1)
		var score_mean := float(bucket.get("score_total", 0.0)) / float(samples)
		var duration_mean := float(bucket.get("duration_total", 0.0)) / float(samples)
		var closest := _closest_model_row(str(game_id), score_mean, duration_mean, model_rows)
		var score_factor := score_mean / maxf(float(closest.get("score_mean", 0.0)), 0.1)
		var duration_factor := duration_mean / maxf(float(closest.get("duration_mean", 0.0)), 0.1)
		summaries.append({
			"game": game_id,
			"samples": samples,
			"score_mean": score_mean,
			"duration_mean": duration_mean,
			"mistakes_mean": float(bucket.get("mistakes_total", 0.0)) / float(samples),
			"completion_rate": float(bucket.get("completed", 0)) / float(samples),
			"below_reward_rate": float(bucket.get("below_reward", 0)) / float(samples),
			"input_mix": _input_mix_text(bucket.get("inputs", {}), samples),
			"closest_profile": str(closest.get("profile_name", "-")),
			"model_score": float(closest.get("score_mean", 0.0)),
			"model_duration": float(closest.get("duration_mean", 0.0)),
			"calibration": _calibration_text(str(game_id), str(closest.get("profile", "normal")), score_factor, duration_factor, samples),
		})
	return summaries

func _closest_model_row(game_id: String, score_mean: float, duration_mean: float, model_rows: Array[Dictionary]) -> Dictionary:
	var closest := {}
	var closest_distance := INF
	for row in model_rows:
		if str(row.get("game", "")) != game_id:
			continue
		var score_distance := absf(score_mean - float(row.get("score_mean", 0.0))) / maxf(float(HIGH_REWARD_SCORE.get(game_id, 1)), 1.0)
		var duration_distance := absf(duration_mean - float(row.get("duration_mean", 0.0))) / maxf(_game_duration(game_id), 1.0)
		var distance := score_distance + duration_distance
		if distance < closest_distance:
			closest_distance = distance
			closest = row
	return closest

func _calibration_text(game_id: String, profile_id: String, score_factor: float, duration_factor: float, samples: int) -> String:
	if samples < 5:
		return "Collect at least 5 samples before calibrating."
	var profile := _profile_by_id(profile_id)
	match game_id:
		"spring_petals":
			var old_catch := float(profile.get("spring_catch", 0.0))
			return "Catch %.2f -> %.2f" % [old_catch, clampf(old_catch * score_factor, 0.05, 0.95)]
		"summer_ring_toss":
			var old_direct := float(profile.get("summer_direct", 0.0))
			var old_action := float(profile.get("summer_action", 0.0))
			return "Direct %.2f -> %.2f; action %.2fs -> %.2fs" % [old_direct, clampf(old_direct * score_factor, 0.05, 0.95), old_action, clampf(old_action * duration_factor, 0.45, 3.0)]
		"autumn_sorting":
			var old_correct := float(profile.get("autumn_correct", 0.0))
			var old_action := float(profile.get("autumn_action", 0.0))
			return "Correct %.2f -> %.2f; action %.2fs -> %.2fs" % [old_correct, clampf(old_correct * score_factor, 0.05, 0.98), old_action, clampf(old_action * duration_factor, 0.45, 3.0)]
		"winter_lantern_order":
			var old_correct := float(profile.get("winter_correct", 0.0))
			var old_action := float(profile.get("winter_action", 0.0))
			return "Correct %.2f -> %.2f; action %.2fs -> %.2fs" % [old_correct, clampf(old_correct * score_factor, 0.05, 0.98), old_action, clampf(old_action * duration_factor, 0.35, 3.0)]
	return "Keep current model."

func _profile_by_id(profile_id: String) -> Dictionary:
	for profile in PROFILES:
		if str(profile.get("id", "")) == profile_id:
			return profile
	return PROFILES[1]

func _input_mix_text(inputs: Dictionary, samples: int) -> String:
	var parts: Array[String] = []
	for input_method in ["keyboard", "mouse", "mixed", "none"]:
		var count := int(inputs.get(input_method, 0))
		if count > 0:
			parts.append("%s %.0f%%" % [input_method, float(count) / float(samples) * 100.0])
	return ", ".join(parts) if not parts.is_empty() else "-"

func _game_duration(game_id: String) -> float:
	match game_id:
		"spring_petals": return SpringPetalsMinigame.GAME_DURATION
		"summer_ring_toss": return SummerRingTossMinigame.GAME_DURATION
		"autumn_sorting": return AutumnSortingMinigame.GAME_DURATION
		"winter_lantern_order": return WinterLanternMinigame.GAME_DURATION
	return 1.0

func _parse_csv_line(line: String) -> Array[String]:
	var values: Array[String] = []
	var current := ""
	var in_quotes := false
	var index := 0
	while index < line.length():
		var character := line[index]
		if character == "\"":
			if in_quotes and index + 1 < line.length() and line[index + 1] == "\"":
				current += "\""
				index += 1
			else:
				in_quotes = not in_quotes
		elif character == "," and not in_quotes:
			values.append(current)
			current = ""
		else:
			current += character
		index += 1
	values.append(current)
	return values

func _csv_bool(value: Variant) -> bool:
	return str(value).strip_edges().to_lower() in ["true", "1", "yes"]

func _csv_float(value: Variant) -> float:
	return 0.0 if str(value).strip_edges().is_empty() else float(value)

func _rows_for_profile(rows: Array[Dictionary], profile_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for row in rows:
		if str(row.get("profile", "")) == profile_id:
			result.append(row)
	return result

func _column(rows: Array[Dictionary], key: String) -> Array[float]:
	var result: Array[float] = []
	for row in rows:
		result.append(float(row.get(key, 0.0)))
	return result

func _mean(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var total := 0.0
	for value in values:
		total += value
	return total / float(values.size())

func _percentile(values: Array[float], fraction: float) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	var index := clampi(floori(fraction * float(sorted.size() - 1)), 0, sorted.size() - 1)
	return sorted[index]
