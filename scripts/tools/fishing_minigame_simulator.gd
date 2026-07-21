extends RefCounted

# 钓鱼基准共享模拟器：经济和难度报告共用同一套追鱼条估算公式。
const FRAME_DELTA := 1.0 / 60.0
const MAX_FRAMES := 60 * 14

static func minigame_data(scene: Node, fish_id: String, candidates: Array[String], context: Dictionary, tackle_bar_bonus := 0.0, escape_loss_multiplier := 1.0) -> Dictionary:
	var behavior_profile: Dictionary = scene._fish_behavior_profile(fish_id)
	return {
		"difficulty": clampf(scene._fishing_difficulty(fish_id, candidates), 0.75, 1.8),
		"behavior": scene._fish_behavior(fish_id),
		"behavior_intensity": clampf(scene._fish_behavior_intensity(fish_id), 0.55, 1.45),
		"behavior_speed": clampf(float(behavior_profile.get("speed", 1.0)), 0.65, 1.55),
		"behavior_pause": clampf(float(behavior_profile.get("pause", 0.28)), 0.0, 0.75),
		"behavior_burst": clampf(float(behavior_profile.get("burst", 0.18)), 0.0, 0.60),
		"behavior_bias": clampf(float(behavior_profile.get("bias", 0.0)), -0.45, 0.45),
		"behavior_reverse": clampf(float(behavior_profile.get("reverse", 0.22)), 0.0, 0.60),
		"rod_level": clampi(int(context.get("rod", 1)), 1, 3),
		"skill_bar_bonus": clampf(scene._fishing_skill_bar_bonus(), 0.0, 0.08),
		"tackle_bar_bonus": clampf(tackle_bar_bonus, 0.0, 0.08),
		"escape_loss_multiplier": clampf(escape_loss_multiplier, 0.55, 1.0),
	}

static func success_rate(data: Dictionary, level: int, trials: int) -> float:
	var successes := 0
	for trial_index in range(maxi(trials, 1)):
		if bool(simulate_trial(data, level, trial_index).get("success", false)):
			successes += 1
	return clampf(float(successes) / float(maxi(trials, 1)), 0.0, 1.0)

static func simulate_trial(data: Dictionary, level: int, trial_index: int) -> Dictionary:
	var difficulty := float(data.get("difficulty", 1.0))
	var behavior := str(data.get("behavior", "smooth"))
	var behavior_intensity := float(data.get("behavior_intensity", 1.0))
	var behavior_speed := float(data.get("behavior_speed", 1.0))
	var behavior_pause := float(data.get("behavior_pause", 0.28))
	var behavior_burst := float(data.get("behavior_burst", 0.18))
	var behavior_bias := float(data.get("behavior_bias", 0.0))
	var behavior_reverse := float(data.get("behavior_reverse", 0.22))
	var novice_ease := novice_ease(difficulty)
	var catch_bar_height := catch_bar_height(data)
	var catch_bar_center := 0.48
	var catch_bar_velocity := 0.0
	var catch_progress := 0.36 + novice_ease * 0.08
	var fish_position := 0.48
	var previous_fish_position := fish_position
	var fish_target := 0.48
	var fish_move_timer := 0.0
	var fish_rest_timer := 0.0
	var hook_elapsed := 0.0
	var hook_duration := clampf(11.0 - difficulty * 1.2 + novice_ease * 1.2, 8.0, 12.5)
	var bobber_time := float(trial_index % 17) * 0.091 + float(trial_index / 17) * 0.037
	var perfect := true
	var danger_ticks := 0
	var press := false
	var desired_press := false
	var response_timer := controller_response_time(level, difficulty, trial_index)
	var tap_timer := 0.0
	var aim_margin := clampf(0.012 + difficulty * 0.006 - float(level) * 0.001, 0.008, 0.026)
	var aim_noise := clampf(0.030 - float(level) * 0.002 + difficulty * 0.006, 0.012, 0.045)
	var control_bias := clampf((difficulty - 1.0) * 0.012, -0.01, 0.018)
	for frame_index in range(MAX_FRAMES):
		var delta := FRAME_DELTA
		hook_elapsed += delta
		bobber_time += delta
		fish_move_timer -= delta
		fish_rest_timer = maxf(fish_rest_timer - delta, 0.0)
		if fish_move_timer <= 0.0:
			var target_result := choose_next_fish_target({
				"bobber_time": bobber_time,
				"difficulty": difficulty,
				"behavior": behavior,
				"behavior_intensity": behavior_intensity,
				"behavior_speed": behavior_speed,
				"behavior_pause": behavior_pause,
				"behavior_burst": behavior_burst,
				"behavior_bias": behavior_bias,
				"behavior_reverse": behavior_reverse,
				"fish_position": fish_position,
			})
			fish_target = float(target_result.get("target", fish_target))
			fish_move_timer = float(target_result.get("move_timer", fish_move_timer))
			fish_rest_timer = float(target_result.get("rest_timer", fish_rest_timer))
		var fish_speed := fish_behavior_speed(difficulty, behavior, behavior_intensity, behavior_speed)
		if fish_rest_timer > 0.0:
			fish_speed *= 0.28
		fish_position = move_toward(fish_position, fish_target, fish_speed * delta)
		if behavior == "sink":
			fish_position = clampf(fish_position + (0.05 + difficulty * 0.025) * delta, 0.06, 0.94)
		elif behavior == "float":
			fish_position = clampf(fish_position - (0.035 + difficulty * 0.018) * delta, 0.06, 0.94)

		var fish_velocity := (fish_position - previous_fish_position) / delta
		previous_fish_position = fish_position
		var lead_time := clampf(0.06 + float(level) * 0.008 - difficulty * 0.006, 0.035, 0.12)
		var observed_fish := clampf(fish_position + fish_velocity * lead_time + sin((bobber_time + float(trial_index) * 0.17) * 8.4) * aim_noise, 0.0, 1.0)
		var next_desired := observed_fish < catch_bar_center - aim_margin + control_bias
		if next_desired != desired_press:
			desired_press = next_desired
			response_timer = controller_response_time(level, difficulty, trial_index + frame_index)
		response_timer -= delta
		if response_timer <= 0.0:
			press = desired_press
		tap_timer += delta
		if tap_timer > 0.24 + float((trial_index + frame_index) % 5) * 0.015:
			tap_timer = 0.0
			if absf(fish_position - catch_bar_center) < catch_bar_height * 0.18:
				press = not press if sin(bobber_time * 12.0) > 0.64 else press

		var gravity := 1.32 + difficulty * 0.15
		var lift := 2.35 - difficulty * 0.16
		catch_bar_velocity += gravity * delta
		if press:
			catch_bar_velocity -= lift * delta
		catch_bar_velocity *= pow(0.22, delta)
		catch_bar_center += catch_bar_velocity * delta
		var half_height := catch_bar_height * 0.5
		if catch_bar_center < half_height:
			catch_bar_center = half_height
			catch_bar_velocity = maxf(catch_bar_velocity, 0.0) * 0.28
		elif catch_bar_center > 1.0 - half_height:
			catch_bar_center = 1.0 - half_height
			catch_bar_velocity = minf(catch_bar_velocity, 0.0) * 0.28

		var covered := fish_position >= catch_bar_center - half_height and fish_position <= catch_bar_center + half_height
		if covered:
			catch_progress += catch_gain_rate(data) * delta
		else:
			perfect = false
			catch_progress -= escape_loss_rate(data) * delta
		catch_progress = clampf(catch_progress, 0.0, 1.0)
		if catch_progress <= 0.18:
			danger_ticks += 1
		if catch_progress >= 1.0:
			return {"success": true, "perfect": perfect, "time": hook_elapsed, "danger_ticks": danger_ticks}
		if catch_progress <= 0.0 or hook_elapsed >= hook_duration:
			return {"success": false, "perfect": false, "time": hook_elapsed, "danger_ticks": danger_ticks}
	return {"success": false, "perfect": false, "time": hook_elapsed, "danger_ticks": danger_ticks}

static func choose_next_fish_target(state: Dictionary) -> Dictionary:
	var bobber_time := float(state.get("bobber_time", 0.0))
	var difficulty := float(state.get("difficulty", 1.0))
	var behavior := str(state.get("behavior", "smooth"))
	var behavior_intensity := float(state.get("behavior_intensity", 1.0))
	var behavior_speed := float(state.get("behavior_speed", 1.0))
	var behavior_pause := float(state.get("behavior_pause", 0.28))
	var behavior_burst := float(state.get("behavior_burst", 0.18))
	var behavior_bias := float(state.get("behavior_bias", 0.0))
	var behavior_reverse := float(state.get("behavior_reverse", 0.22))
	var fish_position := float(state.get("fish_position", 0.48))
	var wave := absf(sin((bobber_time + difficulty * 2.7) * (2.2 + difficulty)))
	var dart := absf(sin((bobber_time + 0.31) * (5.3 + difficulty * 1.4)))
	var reverse_pull := (behavior_reverse - 0.22) * 0.36 * sin(bobber_time * (3.1 + difficulty))
	var burst_scale := 1.0 + behavior_burst
	match behavior:
		"dart":
			var direction := -1.0 if sin(bobber_time * 3.7) < 0.0 else 1.0
			var dart_span := (0.10 + dart * 0.16 * burst_scale) * behavior_intensity
			return {"target": clampf(fish_position + direction * dart_span + behavior_bias + reverse_pull, 0.06, 0.94), "move_timer": clampf((0.34 + dart * 0.34) / (behavior_intensity * behavior_speed), 0.26, 0.90), "rest_timer": behavior_pause * 1.10 if dart < 0.50 + behavior_pause * 0.20 else behavior_pause * 0.35}
		"sink":
			var up_surge := (0.22 + behavior_burst * 0.30) * behavior_intensity if dart > 0.78 - behavior_burst * 0.18 else 0.0
			return {"target": clampf(0.18 + wave * 0.72 - up_surge + behavior_bias + reverse_pull, 0.06, 0.94), "move_timer": clampf((0.34 + (1.0 - difficulty * 0.14) + dart * 0.30) / (behavior_intensity * behavior_speed), 0.20, 1.02), "rest_timer": behavior_pause * 0.26 if dart < behavior_pause else 0.0}
		"float":
			var dip := (0.20 + behavior_burst * 0.24) * behavior_intensity if dart > 0.82 - behavior_burst * 0.15 else 0.0
			return {"target": clampf(0.08 + wave * 0.55 + dip + behavior_bias + reverse_pull, 0.06, 0.94), "move_timer": clampf((0.28 + dart * 0.38) / (behavior_intensity * behavior_speed), 0.18, 0.92), "rest_timer": behavior_pause * 0.22 if dart < behavior_pause else 0.0}
		"current":
			var current_pull := sin(bobber_time * (4.2 + difficulty)) * (0.18 + behavior_burst * 0.18) * behavior_intensity
			return {"target": clampf(0.46 + current_pull + (dart - 0.5) * 0.34 * behavior_intensity + behavior_bias + reverse_pull, 0.06, 0.94), "move_timer": clampf((0.16 + wave * 0.36) / (behavior_intensity * behavior_speed), 0.12, 0.62), "rest_timer": behavior_pause * 0.18 if dart < behavior_pause * 0.8 else 0.0}
		"trash":
			return {"target": clampf(0.25 + wave * 0.50, 0.12, 0.86), "move_timer": clampf(0.48 + dart * 0.42, 0.32, 1.0), "rest_timer": 0.16}
		_:
			var smooth_span := 0.56 + difficulty * 0.10
			return {"target": clampf(0.18 + fmod((wave * smooth_span + dart * (0.18 + behavior_burst * 0.20)) * behavior_intensity, 0.64) + behavior_bias + reverse_pull, 0.06, 0.94), "move_timer": clampf((0.35 + (1.0 - difficulty * 0.18) + dart * 0.35) / (behavior_intensity * behavior_speed), 0.20, 1.05), "rest_timer": behavior_pause * 0.30 if dart < behavior_pause else 0.0}

static func fish_behavior_speed(difficulty: float, behavior: String, behavior_intensity: float, behavior_speed: float) -> float:
	var base_speed := (0.34 + difficulty * 0.34) * behavior_intensity * behavior_speed
	match behavior:
		"dart":
			return base_speed * 0.96
		"sink":
			return base_speed * 1.05
		"float":
			return base_speed * 0.92
		"current":
			return base_speed * 1.18
		"trash":
			return base_speed * 0.72
		_:
			return base_speed

static func catch_bar_height(data: Dictionary) -> float:
	var difficulty := float(data.get("difficulty", 1.0))
	var catch_bar_bonus := float(int(data.get("rod_level", 1)) - 1) * 0.045
	var ease := novice_ease(difficulty)
	return clampf(0.30 - difficulty * 0.055 + catch_bar_bonus + float(data.get("skill_bar_bonus", 0.0)) + float(data.get("tackle_bar_bonus", 0.0)) + ease * 0.055, 0.17, 0.46)

static func catch_gain_rate(data: Dictionary) -> float:
	var difficulty := float(data.get("difficulty", 1.0))
	var behavior := str(data.get("behavior", "smooth"))
	var catch_gain_bonus := 0.035 if behavior == "dart" else 0.0
	return 0.24 - difficulty * 0.025 + catch_gain_bonus + novice_ease(difficulty) * 0.035

static func escape_loss_rate(data: Dictionary) -> float:
	var difficulty := float(data.get("difficulty", 1.0))
	return (0.16 + difficulty * 0.045 - novice_ease(difficulty) * 0.035) * float(data.get("escape_loss_multiplier", 1.0))

static func novice_ease(difficulty: float) -> float:
	if difficulty > 0.95:
		return 0.0
	return clampf((0.95 - difficulty) / 0.20, 0.0, 1.0)

static func controller_response_time(level: int, difficulty: float, salt: int) -> float:
	var base := clampf(0.18 + difficulty * 0.035 - float(level) * 0.008, 0.08, 0.24)
	return base + float(abs(salt * 37) % 6) * 0.012

static func profile_summary(data: Dictionary) -> String:
	return "spd %.2f / pause %.2f / burst %.2f" % [
		float(data.get("behavior_speed", 1.0)),
		float(data.get("behavior_pause", 0.0)),
		float(data.get("behavior_burst", 0.0)),
	]
