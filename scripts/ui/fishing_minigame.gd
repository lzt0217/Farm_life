class_name FishingMinigame
extends Control

signal bite_started
signal completed(success: bool, perfect: bool, treasure_caught: bool, elapsed_time: float)
signal feedback_requested(kind: String, text: String)

const PANEL_COLOR := Color(0.055, 0.075, 0.09, 0.94)
const BORDER_COLOR := Color("7db8d9")
const TEXT_COLOR := Color("f3ead8")
const MUTED_TEXT_COLOR := Color("b8c6cc")
const BAR_BG_COLOR := Color(0.04, 0.045, 0.05, 0.95)
const CATCH_BAR_COLOR := Color("6bd17a")
const CATCH_BAR_LOST_COLOR := Color("ff8a7a")
const PROGRESS_COLOR := Color("f1d86a")
const FISH_COLOR := Color("88d7ff")
const BOBBER_COLOR := Color("e8f2ff")
const BOBBER_RED := Color("e85b5b")
const TREASURE_COLOR := Color("f1b85b")
const TREASURE_PROGRESS_COLOR := Color("f1d86a")
const DANGER_PROGRESS_THRESHOLD := 0.18
const FishingMinigameSimulator := preload("res://scripts/tools/fishing_minigame_simulator.gd")

const PHASE_WAITING := "waiting"
const PHASE_HOOKED := "hooked"

var language := "zh"
var use_key_label := "空格"
var fish_name := ""
var location_id := "farm_pond"
var location_name := ""
var difficulty := 1.0
var rod_level := 1
var catch_bar_bonus := 0.0
var skill_bar_bonus := 0.0
var tackle_bar_bonus := 0.0
var escape_loss_multiplier := 1.0
var treasure_speed_bonus := 0.0
var wait_remaining := 0.8
var hook_elapsed := 0.0
var hook_duration := 11.0
var catch_progress := 0.36
var phase := PHASE_WAITING
var bobber_time := 0.0
var font_scale := 1.0
var contrast_scale := 1.0
var colorblind_mode := 0
var behavior := "smooth"
var behavior_intensity := 1.0
var behavior_speed := 1.0
var behavior_pause := 0.28
var behavior_burst := 0.18
var behavior_bias := 0.0
var behavior_reverse := 0.22
var is_rare_fish := false
var treasure_available := false
var treasure_position := 0.5
var treasure_progress := 0.0
var treasure_caught := false
var struggle_feedback_timer := 0.0
var debug_overlay_enabled := false
var debug_fish_id := ""
var debug_base_price := 0
var debug_success_rate := -1.0
var debug_estimated_value := 0

var fish_position := 0.5
var fish_target := 0.5
var fish_move_timer := 0.0
var fish_rest_timer := 0.0
var catch_bar_center := 0.68
var catch_bar_velocity := 0.0
var catch_bar_height := 0.26
var is_fish_covered := false
var perfect_tracking := true
var danger_feedback_sent := false
var danger_flash_time := 0.0
var rare_intro_time := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(true)

func open_minigame(data: Dictionary) -> void:
	# 一次小游戏只负责手感和成功/失败，鱼获结算仍由世界场景统一处理。
	language = str(data.get("language", language))
	use_key_label = str(data.get("use_key", use_key_label))
	fish_name = str(data.get("fish_name", ""))
	debug_overlay_enabled = bool(data.get("debug_overlay", false))
	debug_fish_id = str(data.get("fish_id", ""))
	debug_base_price = int(data.get("base_price", 0))
	debug_success_rate = float(data.get("success_rate_estimate", -1.0))
	debug_estimated_value = int(data.get("estimated_value", 0))
	location_id = str(data.get("location_id", location_id))
	location_name = str(data.get("location_name", ""))
	behavior = str(data.get("behavior", "smooth"))
	behavior_intensity = clampf(float(data.get("behavior_intensity", 1.0)), 0.55, 1.45)
	_apply_behavior_profile(data.get("behavior_profile", {}))
	is_rare_fish = bool(data.get("is_rare", false))
	treasure_available = bool(data.get("treasure_available", false))
	treasure_position = clampf(float(data.get("treasure_position", 0.5)), 0.12, 0.88)
	treasure_progress = 0.0
	treasure_caught = false
	struggle_feedback_timer = 0.0
	difficulty = clampf(float(data.get("difficulty", 1.0)), 0.75, 1.8)
	rod_level = clampi(int(data.get("rod_level", 1)), 1, 3)
	catch_bar_bonus = float(rod_level - 1) * 0.045
	skill_bar_bonus = clampf(float(data.get("skill_bar_bonus", 0.0)), 0.0, 0.08)
	tackle_bar_bonus = clampf(float(data.get("tackle_bar_bonus", 0.0)), 0.0, 0.08)
	escape_loss_multiplier = clampf(float(data.get("escape_loss_multiplier", 1.0)), 0.55, 1.0)
	treasure_speed_bonus = clampf(float(data.get("treasure_speed_bonus", 0.0)), 0.0, 0.20)
	wait_remaining = clampf(float(data.get("wait_time", 0.8)), 0.35, 1.6)
	var novice_ease := _novice_ease()
	hook_duration = clampf(float(data.get("duration", 11.0)) - difficulty * 1.2 + novice_ease * 1.2, 8.0, 12.5)
	catch_progress = 0.36 + novice_ease * 0.08
	hook_elapsed = 0.0
	bobber_time = 0.0
	danger_feedback_sent = false
	danger_flash_time = 0.0
	rare_intro_time = 0.0
	phase = PHASE_WAITING
	_reset_tracking_state()
	visible = true
	queue_redraw()

func _apply_behavior_profile(raw_profile: Variant) -> void:
	# 每条鱼的个性参数来自世界鱼表；缺字段时回退到原有手感。
	var profile: Dictionary = raw_profile if typeof(raw_profile) == TYPE_DICTIONARY else {}
	behavior_speed = clampf(float(profile.get("speed", 1.0)), 0.65, 1.55)
	behavior_pause = clampf(float(profile.get("pause", 0.28)), 0.0, 0.75)
	behavior_burst = clampf(float(profile.get("burst", 0.18)), 0.0, 0.60)
	behavior_bias = clampf(float(profile.get("bias", 0.0)), -0.45, 0.45)
	behavior_reverse = clampf(float(profile.get("reverse", 0.22)), 0.0, 0.60)

func close_minigame() -> void:
	visible = false
	queue_redraw()

func is_active() -> bool:
	return visible

func force_finish(success: bool) -> void:
	if not visible:
		return
	_finish(success)

func force_finish_with_quality(success: bool, perfect: bool) -> void:
	if not visible:
		return
	perfect_tracking = perfect
	_finish(success)

func set_theme_preferences(next_font_scale: float, next_contrast_scale: float, next_colorblind_mode: int) -> void:
	font_scale = clampf(next_font_scale, 0.85, 1.35)
	contrast_scale = clampf(next_contrast_scale, 0.9, 1.4)
	colorblind_mode = next_colorblind_mode
	queue_redraw()

func set_accessibility_preferences(next_font_scale: float, next_contrast_scale: float, next_colorblind_mode: int) -> void:
	set_theme_preferences(next_font_scale, next_contrast_scale, next_colorblind_mode)

func set_debug_overlay_enabled(enabled: bool) -> void:
	debug_overlay_enabled = enabled
	queue_redraw()

func _process(delta: float) -> void:
	if not visible:
		return
	bobber_time += delta
	if phase == PHASE_WAITING:
		wait_remaining -= delta
		if wait_remaining <= 0.0:
			phase = PHASE_HOOKED
			hook_elapsed = 0.0
			catch_progress = 0.36
			_reset_tracking_state()
			if is_rare_fish:
				rare_intro_time = 1.1
				feedback_requested.emit("fishing_rare_intro", _text("稀有鱼上钩！", "Rare fish!"))
			bite_started.emit()
	elif phase == PHASE_HOOKED:
		_update_hooked(delta)
	if rare_intro_time > 0.0:
		rare_intro_time = maxf(rare_intro_time - delta, 0.0)
	queue_redraw()

func _reset_tracking_state() -> void:
	fish_position = 0.48
	fish_target = 0.48
	fish_move_timer = 0.0
	fish_rest_timer = 0.0
	struggle_feedback_timer = 0.0
	catch_bar_velocity = 0.0
	# 鱼竿升级会扩大捕获条，让钓鱼成长直接体现在手感上。
	var novice_ease := _novice_ease()
	catch_bar_height = clampf(0.30 - difficulty * 0.055 + catch_bar_bonus + skill_bar_bonus + tackle_bar_bonus + novice_ease * 0.055, 0.17, 0.46)
	catch_bar_center = fish_position
	is_fish_covered = true
	perfect_tracking = true

func _update_hooked(delta: float) -> void:
	hook_elapsed += delta
	_update_fish_motion(delta)
	_update_catch_bar(delta)
	is_fish_covered = _catch_bar_contains_fish()
	if is_fish_covered:
		var catch_gain_bonus := 0.035 if behavior == "dart" else 0.0
		catch_progress += (0.24 - difficulty * 0.025 + catch_gain_bonus + _novice_ease() * 0.035) * delta
	else:
		perfect_tracking = false
		catch_progress -= (0.16 + difficulty * 0.045 - _novice_ease() * 0.035) * escape_loss_multiplier * delta
		_update_struggle_feedback(delta)
	_update_treasure_progress(delta)
	catch_progress = clampf(catch_progress, 0.0, 1.0)
	_update_danger_feedback(delta)
	if catch_progress >= 1.0:
		_finish(true)
	elif catch_progress <= 0.0 or hook_elapsed >= hook_duration:
		_finish(false)

func _update_fish_motion(delta: float) -> void:
	fish_move_timer -= delta
	fish_rest_timer = maxf(fish_rest_timer - delta, 0.0)
	if fish_move_timer <= 0.0:
		_choose_next_fish_target()
	var fish_speed := _fish_behavior_speed()
	if fish_rest_timer > 0.0:
		fish_speed *= 0.28
	fish_position = move_toward(fish_position, fish_target, fish_speed * delta)
	if behavior == "sink":
		fish_position = clampf(fish_position + (0.05 + difficulty * 0.025) * delta, 0.06, 0.94)
	elif behavior == "float":
		fish_position = clampf(fish_position - (0.035 + difficulty * 0.018) * delta, 0.06, 0.94)

func _choose_next_fish_target() -> void:
	# 鱼类行为只影响目标、停顿和速度，结算仍交给主场景统一处理。
	var wave := absf(sin((bobber_time + difficulty * 2.7) * (2.2 + difficulty)))
	var dart := absf(sin((bobber_time + 0.31) * (5.3 + difficulty * 1.4)))
	var bias := behavior_bias
	var reverse_pull := (behavior_reverse - 0.22) * 0.36 * sin(bobber_time * (3.1 + difficulty))
	var burst_scale := 1.0 + behavior_burst
	match behavior:
		"dart":
			var direction := -1.0 if sin(bobber_time * 3.7) < 0.0 else 1.0
			var dart_span := (0.10 + dart * 0.16 * burst_scale) * behavior_intensity
			fish_target = clampf(fish_position + direction * dart_span + bias + reverse_pull, 0.06, 0.94)
			fish_move_timer = clampf((0.34 + dart * 0.34) / (behavior_intensity * behavior_speed), 0.26, 0.90)
			fish_rest_timer = behavior_pause * 1.10 if dart < 0.50 + behavior_pause * 0.20 else behavior_pause * 0.35
		"sink":
			var up_surge := (0.22 + behavior_burst * 0.30) * behavior_intensity if dart > 0.78 - behavior_burst * 0.18 else 0.0
			fish_target = clampf(0.18 + wave * 0.72 - up_surge + bias + reverse_pull, 0.06, 0.94)
			fish_move_timer = clampf((0.34 + (1.0 - difficulty * 0.14) + dart * 0.30) / (behavior_intensity * behavior_speed), 0.20, 1.02)
			fish_rest_timer = behavior_pause * 0.26 if dart < behavior_pause else 0.0
		"float":
			var dip := (0.20 + behavior_burst * 0.24) * behavior_intensity if dart > 0.82 - behavior_burst * 0.15 else 0.0
			fish_target = clampf(0.08 + wave * 0.55 + dip + bias + reverse_pull, 0.06, 0.94)
			fish_move_timer = clampf((0.28 + dart * 0.38) / (behavior_intensity * behavior_speed), 0.18, 0.92)
			fish_rest_timer = behavior_pause * 0.22 if dart < behavior_pause else 0.0
		"current":
			var current_pull := sin(bobber_time * (4.2 + difficulty)) * (0.18 + behavior_burst * 0.18) * behavior_intensity
			fish_target = clampf(0.46 + current_pull + (dart - 0.5) * 0.34 * behavior_intensity + bias + reverse_pull, 0.06, 0.94)
			fish_move_timer = clampf((0.16 + wave * 0.36) / (behavior_intensity * behavior_speed), 0.12, 0.62)
			fish_rest_timer = behavior_pause * 0.18 if dart < behavior_pause * 0.8 else 0.0
		"trash":
			fish_target = clampf(0.25 + wave * 0.50, 0.12, 0.86)
			fish_move_timer = clampf(0.48 + dart * 0.42, 0.32, 1.0)
			fish_rest_timer = 0.16
		_:
			var smooth_span := 0.56 + difficulty * 0.10
			fish_target = clampf(0.18 + fmod((wave * smooth_span + dart * (0.18 + behavior_burst * 0.20)) * behavior_intensity, 0.64) + bias + reverse_pull, 0.06, 0.94)
			fish_move_timer = clampf((0.35 + (1.0 - difficulty * 0.18) + dart * 0.35) / (behavior_intensity * behavior_speed), 0.20, 1.05)
			fish_rest_timer = behavior_pause * 0.30 if dart < behavior_pause else 0.0

func _fish_behavior_speed() -> float:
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

func _novice_ease() -> float:
	# 只给最低难度鱼额外容错，让入门鱼更像练手目标，而不抬高稀有鱼收益。
	if difficulty > 0.95:
		return 0.0
	return clampf((0.95 - difficulty) / 0.20, 0.0, 1.0)

func _update_catch_bar(delta: float) -> void:
	var gravity := 1.32 + difficulty * 0.15
	var lift := 2.35 - difficulty * 0.16
	catch_bar_velocity += gravity * delta
	if Input.is_action_pressed("use_tool"):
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

func _catch_bar_contains_fish() -> bool:
	var half_height := catch_bar_height * 0.5
	return fish_position >= catch_bar_center - half_height and fish_position <= catch_bar_center + half_height

func _update_treasure_progress(delta: float) -> void:
	if not treasure_available or treasure_caught:
		return
	var half_height := catch_bar_height * 0.5
	var covered := treasure_position >= catch_bar_center - half_height and treasure_position <= catch_bar_center + half_height
	if covered:
		treasure_progress += (0.34 + 0.06 * float(rod_level - 1) + treasure_speed_bonus) * delta
	else:
		treasure_progress -= 0.12 * delta
	treasure_progress = clampf(treasure_progress, 0.0, 1.0)
	if treasure_progress >= 1.0:
		treasure_caught = true
		feedback_requested.emit("fishing_treasure_chime", _text("宝箱锁定", "Treasure locked"))

func _update_struggle_feedback(delta: float) -> void:
	# 追鱼条没有罩住鱼时按行为播放短促挣扎音，避免每帧触发造成噪音。
	struggle_feedback_timer -= delta
	if struggle_feedback_timer > 0.0:
		return
	struggle_feedback_timer = 0.46 if behavior == "dart" or behavior == "current" else 0.62
	feedback_requested.emit(_struggle_feedback_kind(), "")

func _struggle_feedback_kind() -> String:
	if is_rare_fish:
		return "fishing_struggle_rare"
	match behavior:
		"dart":
			return "fishing_struggle_dart"
		"sink":
			return "fishing_struggle_sink"
		"float":
			return "fishing_struggle_float"
		"current":
			return "fishing_struggle_current"
		"trash":
			return "fishing_trash_struggle"
		_:
			return "fishing_struggle_smooth"

func _update_danger_feedback(delta: float) -> void:
	if phase != PHASE_HOOKED:
		return
	danger_flash_time = maxf(danger_flash_time - delta, 0.0)
	if catch_progress <= DANGER_PROGRESS_THRESHOLD:
		danger_flash_time = maxf(danger_flash_time, 0.12)
		if not danger_feedback_sent:
			danger_feedback_sent = true
			feedback_requested.emit("fishing_escape_warning", "")
	elif catch_progress >= DANGER_PROGRESS_THRESHOLD + 0.10:
		danger_feedback_sent = false

func _finish(success: bool) -> void:
	if not success:
		feedback_requested.emit("fishing_line_break", _text("断线！", "Line snap!"))
	visible = false
	completed.emit(success, perfect_tracking and success, treasure_caught and success, hook_elapsed)
	queue_redraw()

func _draw() -> void:
	if not visible:
		return
	var panel_rect := _panel_rect()
	var border_color := _danger_color() if _is_escape_danger() else BORDER_COLOR
	UITheme.draw_panel(self, panel_rect, PANEL_COLOR, border_color, contrast_scale, colorblind_mode, 3.0)
	if _is_escape_danger():
		_draw_escape_danger_overlay(panel_rect)
	_draw_bobber(panel_rect)
	_draw_text(panel_rect)
	if phase == PHASE_HOOKED:
		_draw_tracking_game(panel_rect)
	else:
		_draw_waiting_pulse(panel_rect)
	_draw_debug_overlay(panel_rect)

func _panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	var size := Vector2(500, 246)
	return Rect2(Vector2((viewport_size.x - size.x) * 0.5, viewport_size.y - size.y - 96.0), size)

func _draw_bobber(panel_rect: Rect2) -> void:
	var center := panel_rect.position + Vector2(74, 82)
	var shake_strength := 2.0 if phase == PHASE_WAITING else 5.0
	if _is_escape_danger():
		shake_strength = 9.0
	var shake := Vector2(sin(bobber_time * 13.0), cos(bobber_time * 9.5)) * shake_strength
	if _is_escape_danger():
		shake.y += 8.0 + sin(bobber_time * 18.0) * 4.0
	var bobber_center := center + shake
	_draw_water_context(center)
	draw_line(bobber_center + Vector2(0, -42), bobber_center + Vector2(0, -8), UITheme.accent_color(BORDER_COLOR, contrast_scale, colorblind_mode), 2.0)
	draw_circle(bobber_center, 18.0, UITheme.panel_color(BOBBER_COLOR, contrast_scale))
	var bobber_red := _danger_color() if _is_escape_danger() else BOBBER_RED
	draw_circle(bobber_center + Vector2(0, 7), 11.0, UITheme.accent_color(bobber_red, contrast_scale, colorblind_mode))
	draw_arc(bobber_center, 27.0, 0.25, PI - 0.25, 24, Color(0.45, 0.78, 0.95, 0.28), 3.0)
	if phase == PHASE_HOOKED:
		draw_circle(bobber_center + Vector2(25, -22), 5.0 + sin(bobber_time * 10.0) * 1.5, UITheme.accent_color(Color("f1d86a"), contrast_scale, colorblind_mode))

func _draw_text(panel_rect: Rect2) -> void:
	var title := _text("等待咬钩...", "Waiting for a bite...")
	var hint := _water_feedback_hint()
	if phase == PHASE_HOOKED:
		title = _text("咬钩了！", "Bite!")
		hint = _text("按住 %s 上升，松开下落；让绿色条罩住鱼" % use_key_label, "Hold %s to rise, release to fall; keep the fish inside" % use_key_label)
	if not fish_name.is_empty():
		title = "%s  %s" % [title, fish_name]
	if not location_name.is_empty():
		title = "%s  %s" % [location_name, title]
	var title_color := _rare_fish_color() if is_rare_fish and phase == PHASE_HOOKED else TEXT_COLOR
	if rare_intro_time > 0.0:
		var flash_rect := Rect2(panel_rect.position + Vector2(124, 31), Vector2(252, 28))
		draw_rect(flash_rect, Color(_rare_fish_color(), 0.16 + 0.18 * absf(sin(bobber_time * 16.0))), true)
		draw_rect(flash_rect, Color(_rare_fish_color(), 0.74), false, 2.0)
	UITheme.draw_label(self, panel_rect.position + Vector2(128, 42), title, 330.0, 20, title_color, font_scale)
	UITheme.draw_label(self, panel_rect.position + Vector2(128, 74), hint, 330.0, 15, MUTED_TEXT_COLOR, font_scale)
	if phase == PHASE_HOOKED:
		var badge_color := _rare_fish_color() if is_rare_fish else FISH_COLOR
		UITheme.draw_badge(self, Rect2(panel_rect.position + Vector2(332, 36), Vector2(96, 24)), _behavior_label(), badge_color, font_scale, contrast_scale, colorblind_mode, 12)

func _draw_waiting_pulse(panel_rect: Rect2) -> void:
	var bar_rect := Rect2(panel_rect.position + Vector2(128, 132), Vector2(316, 22))
	draw_rect(bar_rect, UITheme.panel_color(BAR_BG_COLOR, contrast_scale))
	var pulse_x := bar_rect.position.x + fmod(bobber_time * 86.0, bar_rect.size.x)
	draw_line(Vector2(pulse_x, bar_rect.position.y), Vector2(pulse_x, bar_rect.end.y), Color(_water_highlight_color(), 0.42), 2.0)
	draw_rect(bar_rect, UITheme.accent_color(BORDER_COLOR, contrast_scale, colorblind_mode), false, 1.0)

func _draw_tracking_game(panel_rect: Rect2) -> void:
	var track_rect := Rect2(panel_rect.position + Vector2(132, 108), Vector2(72, 112))
	draw_rect(track_rect, UITheme.panel_color(BAR_BG_COLOR, contrast_scale))
	var track_border := _danger_color() if _is_escape_danger() else BORDER_COLOR
	draw_rect(track_rect, UITheme.accent_color(track_border, contrast_scale, colorblind_mode), false, 2.0)
	_draw_treasure_marker(track_rect)
	_draw_catch_bar(track_rect)
	_draw_fish_marker(track_rect)
	_draw_catch_progress(panel_rect, track_rect)

func _draw_catch_bar(track_rect: Rect2) -> void:
	var top_y := track_rect.position.y + track_rect.size.y * (catch_bar_center - catch_bar_height * 0.5)
	var rect := Rect2(Vector2(track_rect.position.x + 8, top_y), Vector2(track_rect.size.x - 16, track_rect.size.y * catch_bar_height))
	var color := CATCH_BAR_COLOR if is_fish_covered else Color("4f8f67")
	draw_rect(rect, Color(UITheme.accent_color(color, contrast_scale, colorblind_mode), 0.42))
	draw_rect(rect, UITheme.accent_color(color, contrast_scale, colorblind_mode), false, 2.0)

func _draw_fish_marker(track_rect: Rect2) -> void:
	var fish_y := track_rect.position.y + track_rect.size.y * fish_position
	var center := Vector2(track_rect.position.x + track_rect.size.x * 0.5, fish_y)
	var base_color := _rare_fish_color() if is_rare_fish else FISH_COLOR
	var fish_color := UITheme.accent_color(base_color, contrast_scale, colorblind_mode)
	if is_rare_fish:
		var glow := Color(fish_color, 0.18 + 0.16 * absf(sin(bobber_time * 9.0)))
		draw_circle(center, 15.0 + 3.0 * absf(sin(bobber_time * 7.0)), glow)
	draw_circle(center, 8.0, fish_color)
	draw_polygon(PackedVector2Array([
		center + Vector2(8, 0),
		center + Vector2(18, -8),
		center + Vector2(18, 8),
	]), PackedColorArray([fish_color, fish_color, fish_color]))
	draw_circle(center + Vector2(-3, -2), 1.5, Color(0.05, 0.07, 0.08))

func _draw_treasure_marker(track_rect: Rect2) -> void:
	if not treasure_available:
		return
	var y := track_rect.position.y + track_rect.size.y * treasure_position
	var icon_rect := Rect2(Vector2(track_rect.position.x - 22, y - 8), Vector2(16, 14))
	var chest_color := UITheme.accent_color(TREASURE_COLOR, contrast_scale, colorblind_mode)
	draw_rect(icon_rect, Color(chest_color, 0.26 if treasure_caught else 0.72))
	draw_rect(icon_rect, chest_color, false, 1.5)
	draw_line(icon_rect.position + Vector2(2, 5), icon_rect.position + Vector2(14, 5), Color(0.18, 0.10, 0.04, 0.85), 1.0)
	if not treasure_caught:
		var progress_rect := Rect2(icon_rect.position + Vector2(0, icon_rect.size.y + 3), Vector2(icon_rect.size.x, 3))
		draw_rect(progress_rect, Color(0.02, 0.02, 0.02, 0.7))
		draw_rect(Rect2(progress_rect.position, Vector2(progress_rect.size.x * treasure_progress, progress_rect.size.y)), UITheme.accent_color(TREASURE_PROGRESS_COLOR, contrast_scale, colorblind_mode))

func _draw_catch_progress(panel_rect: Rect2, track_rect: Rect2) -> void:
	var progress_rect := Rect2(Vector2(track_rect.end.x + 34, track_rect.position.y), Vector2(210, 22))
	draw_rect(progress_rect, UITheme.panel_color(BAR_BG_COLOR, contrast_scale))
	var fill_color := PROGRESS_COLOR if catch_progress >= 0.25 else CATCH_BAR_LOST_COLOR
	draw_rect(Rect2(progress_rect.position, Vector2(progress_rect.size.x * catch_progress, progress_rect.size.y)), UITheme.accent_color(fill_color, contrast_scale, colorblind_mode))
	draw_rect(progress_rect, UITheme.accent_color(BORDER_COLOR, contrast_scale, colorblind_mode), false, 1.0)
	var label := _text("捕获进度", "Catch progress")
	UITheme.draw_label(self, progress_rect.position + Vector2(0, -10), label, progress_rect.size.x, 12, MUTED_TEXT_COLOR, font_scale)

	var state_text := _text("覆盖中", "Covered") if is_fish_covered else _text("鱼在挣脱", "Fish escaping")
	var state_color := CATCH_BAR_COLOR if is_fish_covered else CATCH_BAR_LOST_COLOR
	if _is_escape_danger():
		state_text = _text("快挣脱了！", "Almost gone!")
		state_color = _danger_color()
	UITheme.draw_badge(self, Rect2(progress_rect.position + Vector2(0, 38), Vector2(112, 24)), state_text, state_color, font_scale, contrast_scale, colorblind_mode, 12)
	if treasure_available:
		var treasure_text := _text("宝箱已拿到", "Treasure kept") if treasure_caught else _text("宝箱 %.0f%%" % (treasure_progress * 100.0), "Treasure %.0f%%" % (treasure_progress * 100.0))
		UITheme.draw_badge(self, Rect2(progress_rect.position + Vector2(120, 38), Vector2(112, 24)), treasure_text, TREASURE_COLOR, font_scale, contrast_scale, colorblind_mode, 12)

func _behavior_label() -> String:
	match behavior:
		"dart":
			return _text("冲刺", "Dart")
		"sink":
			return _text("下沉", "Sink")
		"float":
			return _text("上浮", "Float")
		"current":
			return _text("急流", "Current")
		"trash":
			return _text("漂浮", "Drift")
		_:
			return _text("平稳", "Smooth")

func _draw_debug_overlay(panel_rect: Rect2) -> void:
	if not debug_overlay_enabled:
		return
	# 仅在调试构建显示实战调参信息，方便边试玩边校准鱼种手感。
	var overlay_rect := Rect2(panel_rect.position + Vector2(306, 104), Vector2(172, 116))
	var border := Color("f1d86a") if is_rare_fish else Color("8cc8e8")
	UITheme.draw_panel(self, overlay_rect, Color(0.025, 0.032, 0.038, 0.90), border, contrast_scale, colorblind_mode, 1.5)
	var sim_data := _debug_sim_data()
	var success_text := "-" if debug_success_rate < 0.0 else "%.0f%%" % (debug_success_rate * 100.0)
	var value_text := "%dG" % debug_estimated_value if debug_estimated_value > 0 else "%dG" % debug_base_price
	var fish_label := fish_name if not fish_name.is_empty() else debug_fish_id
	var lines: Array[String] = [
		"DBG %s" % fish_label,
		"Diff %.2f  %s" % [difficulty, behavior],
		"Bar %.2f  Rod Lv.%d" % [catch_bar_height, rod_level],
		"Success %s  Value %s" % [success_text, value_text],
		"Gain %.3f  Loss %.3f" % [
			FishingMinigameSimulator.catch_gain_rate(sim_data),
			FishingMinigameSimulator.escape_loss_rate(sim_data),
		],
		"Move %s" % FishingMinigameSimulator.profile_summary(sim_data),
	]
	var line_y := overlay_rect.position.y + 11.0
	for line in lines:
		UITheme.draw_label(self, Vector2(overlay_rect.position.x + 8.0, line_y), line, overlay_rect.size.x - 16.0, 10, TEXT_COLOR, 0.82)
		line_y += 17.0

func _debug_sim_data() -> Dictionary:
	return {
		"difficulty": difficulty,
		"behavior": behavior,
		"behavior_intensity": behavior_intensity,
		"behavior_speed": behavior_speed,
		"behavior_pause": behavior_pause,
		"behavior_burst": behavior_burst,
		"behavior_bias": behavior_bias,
		"behavior_reverse": behavior_reverse,
		"rod_level": rod_level,
		"skill_bar_bonus": skill_bar_bonus,
		"tackle_bar_bonus": tackle_bar_bonus,
		"escape_loss_multiplier": escape_loss_multiplier,
	}

func _is_escape_danger() -> bool:
	return phase == PHASE_HOOKED and catch_progress <= DANGER_PROGRESS_THRESHOLD

func _rare_fish_color() -> Color:
	var pulse := 0.55 + 0.45 * absf(sin(bobber_time * 10.0))
	return FISH_COLOR.lerp(TREASURE_COLOR, 0.72 + 0.20 * pulse)

func _danger_color() -> Color:
	var pulse := 0.55 + 0.45 * absf(sin(bobber_time * 12.0))
	return CATCH_BAR_LOST_COLOR.lerp(Color("ffd1a6"), pulse * 0.35)

func _draw_escape_danger_overlay(panel_rect: Rect2) -> void:
	var pulse := 0.22 + 0.14 * absf(sin(bobber_time * 11.0))
	draw_rect(panel_rect.grow(-3.0), Color(_danger_color(), pulse), false, 4.0)
	draw_rect(Rect2(panel_rect.position, Vector2(panel_rect.size.x, 4.0)), Color(_danger_color(), pulse + 0.10), true)

func _draw_water_context(center: Vector2) -> void:
	# 浮漂旁的水纹跟随当前水域变化，补足抛竿后的生态反馈。
	var base_color := _water_base_color()
	var highlight_color := _water_highlight_color()
	draw_circle(center + Vector2(0, 16), 36.0, Color(base_color, 0.20))
	match location_id:
		"river":
			for index in range(4):
				var x := center.x - 34.0 + float(index) * 22.0 + fmod(bobber_time * 18.0, 22.0)
				draw_line(Vector2(x, center.y - 2), Vector2(x + 6, center.y + 34), Color(highlight_color, 0.42), 2.0)
		"beach":
			for index in range(3):
				var y := center.y + 1.0 + float(index) * 13.0
				var wave_x := sin(bobber_time * 2.4 + float(index)) * 5.0
				draw_arc(Vector2(center.x + wave_x, y), 26.0, 0.06, PI - 0.06, 24, Color(highlight_color, 0.46), 2.0)
			draw_rect(Rect2(center + Vector2(-36, 35), Vector2(72, 5)), Color("d8c27a", 0.22))
		"town_pond":
			for index in range(3):
				var radius := 18.0 + float(index) * 9.0 + sin(bobber_time * 2.0 + float(index)) * 2.0
				draw_arc(center + Vector2(0, 16), radius, 0.25, PI - 0.25, 28, Color(highlight_color, 0.34), 2.0)
		_:
			for index in range(3):
				var radius := 16.0 + float(index) * 10.0 + sin(bobber_time * 1.8 + float(index)) * 1.5
				draw_arc(center + Vector2(0, 16), radius, 0.20, PI - 0.20, 28, Color(highlight_color, 0.30), 2.0)

func _water_base_color() -> Color:
	match location_id:
		"river":
			return UITheme.panel_color(Color("3f8ec4"), contrast_scale)
		"beach":
			return UITheme.panel_color(Color("71c8d5"), contrast_scale)
		"town_pond":
			return UITheme.panel_color(Color("4f9bc8"), contrast_scale)
		_:
			return UITheme.panel_color(Color("4e9ad0"), contrast_scale)

func _water_highlight_color() -> Color:
	match location_id:
		"river":
			return UITheme.accent_color(Color("b8ebff"), contrast_scale, colorblind_mode)
		"beach":
			return UITheme.accent_color(Color("e8fbff"), contrast_scale, colorblind_mode)
		"town_pond":
			return UITheme.accent_color(Color("9bdaf4"), contrast_scale, colorblind_mode)
		_:
			return UITheme.accent_color(Color("7cc9f2"), contrast_scale, colorblind_mode)

func _water_feedback_hint() -> String:
	match location_id:
		"river":
			return _text("水流会带动浮漂，注意连续细小抖动", "The current pulls the bobber; watch for quick ripples")
		"beach":
			return _text("浪线靠近浮漂后，咬钩会更明显", "When the surf reaches the bobber, the bite stands out")
		"town_pond":
			return _text("池塘水面较稳，留意浮漂突然下沉", "The pond is calm; watch for a sudden dip")
		_:
			return _text("浮漂抖动后准备收线", "Watch the bobber for a bite")

func _text(zh: String, en: String) -> String:
	return en if language == "en" else zh
