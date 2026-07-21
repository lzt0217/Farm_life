class_name FeedbackLayer
extends Control

# 反馈层集中处理飘字和短音效，让玩法逻辑只需要发出“发生了什么”。
const FLOAT_DURATION := 0.9
const FLOAT_RISE := 34.0
const FONT_SIZE := 16
const SUCCESS_COLOR := Color("f1d86a")
const ACTION_COLOR := Color("b7e6ff")
const ERROR_COLOR := Color("ff8a7a")
const SAVE_COLOR := Color("d0c2ff")
const RARE_COLOR := Color("9ee7ff")
const MINE_STONE_COLOR := Color("c7c0aa")
const MINE_ORE_COLOR := Color("f0a35b")
const MINE_GEM_COLOR := Color("7ff0d0")
const MINE_LADDER_COLOR := Color("f1d86a")
const MINE_TRANSITION_COLOR := Color("10151f")
const FISHING_CAST_COLOR := Color("8ed4ff")
const FISHING_BITE_COLOR := Color("f1d86a")
const FISHING_CATCH_COLOR := Color("7bd88f")
const FISHING_STRUGGLE_COLOR := Color("b7e6ff")
const FISHING_TREASURE_COLOR := Color("ffd27a")
const FISHING_TRASH_COLOR := Color("9aa0a6")
const FISHING_PREVIEW_TILE_SIZE := 34.0
const FISHING_CAST_ARC_DURATION := 0.34
const FISHING_CAST_SPLASH_DURATION := 0.24
const FISHING_BOBBER_WAIT_MIN_FAKE_BITE_INTERVAL := 0.85
const FISHING_BOBBER_PULSE_DURATION := 0.28
const LOCATION_TITLE_DURATION := 1.25

var floating_texts: Array = []
var audio_player: AudioStreamPlayer
var generator: AudioStreamGenerator
var volume_scale := 1.0
var screen_flash_time := 0.0
var screen_flash_duration := 0.0
var screen_flash_kind := ""
var location_title_text := ""
var location_subtitle_text := ""
var location_title_time := 0.0
var cast_preview_visible := false
var cast_preview_start := Vector2.ZERO
var cast_preview_target := Vector2.ZERO
var cast_preview_power := 0.0
var cast_preview_distance := 1
var cast_preview_valid := true
var cast_arc_active := false
var cast_arc_start := Vector2.ZERO
var cast_arc_target := Vector2.ZERO
var cast_arc_age := 0.0
var cast_arc_duration := FISHING_CAST_ARC_DURATION
var cast_arc_splash_played := false
var bobber_wait_active := false
var bobber_wait_position := Vector2.ZERO
var bobber_wait_age := 0.0
var bobber_wait_duration := 1.0
var bobber_wait_distance := 1
var bobber_wait_rare := false
var bobber_wait_ecology_glow := false
var bobber_wait_fake_times: Array[float] = []
var bobber_wait_triggered_fake_count := 0
var bobber_pulse_time := 0.0
var bobber_pulse_kind := ""
var bobber_pulse_strength := 1.0
var line_break_active := false
var line_break_position := Vector2.ZERO
var line_break_age := 0.0
var line_break_duration := 0.75

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = true
	_setup_audio()
	set_process(true)

func _exit_tree() -> void:
	if audio_player != null:
		audio_player.stop()
		audio_player.stream = null

func play_feedback(kind: String, screen_position: Vector2, text: String) -> void:
	if not text.is_empty():
		_add_floating_text(kind, screen_position, text)
	_play_tone(kind)

func show_fishing_cast_preview(start_screen: Vector2, target_screen: Vector2, power: float, distance: int, valid: bool = true) -> void:
	# 蓄力期间持续更新目标水格、浮漂预览和力度条，让玩家松手前知道会抛到哪里。
	cast_preview_visible = true
	cast_preview_start = start_screen
	cast_preview_target = target_screen
	cast_preview_power = clampf(power, 0.0, 1.0)
	cast_preview_distance = max(distance, 1)
	cast_preview_valid = valid
	queue_redraw()

func hide_fishing_cast_preview() -> void:
	if not cast_preview_visible:
		return
	cast_preview_visible = false
	queue_redraw()

func play_fishing_cast_arc(start_screen: Vector2, target_screen: Vector2) -> void:
	# 松开后播放短抛物线和落水涟漪，不阻塞真实钓鱼逻辑。
	cast_arc_active = true
	cast_arc_start = start_screen
	cast_arc_target = target_screen
	cast_arc_age = 0.0
	cast_arc_duration = FISHING_CAST_ARC_DURATION
	cast_arc_splash_played = false
	queue_redraw()

func start_fishing_bobber_wait(target_screen: Vector2, wait_time: float, cast_distance: int, rare: bool = false, ecology_glow: bool = false) -> void:
	# 浮漂入水后的等待表现只做视觉节奏，不改变真正的咬钩时间。
	bobber_wait_active = true
	bobber_wait_position = target_screen
	bobber_wait_age = 0.0
	bobber_wait_duration = maxf(wait_time, 0.2)
	bobber_wait_distance = max(cast_distance, 1)
	bobber_wait_rare = rare
	bobber_wait_ecology_glow = ecology_glow
	bobber_wait_triggered_fake_count = 0
	bobber_pulse_time = 0.0
	bobber_pulse_kind = ""
	bobber_pulse_strength = 1.0
	bobber_wait_fake_times = _build_bobber_fake_bite_times(bobber_wait_duration, bobber_wait_distance, bobber_wait_rare)
	queue_redraw()

func clear_fishing_bobber_wait() -> void:
	if not bobber_wait_active and bobber_pulse_time <= 0.0:
		return
	bobber_wait_active = false
	bobber_wait_ecology_glow = false
	bobber_pulse_time = 0.0
	bobber_pulse_kind = ""
	bobber_wait_fake_times.clear()
	queue_redraw()

func play_fishing_false_bite(strength: float = 1.0) -> void:
	_start_bobber_pulse("false_bite", clampf(strength, 0.6, 1.6))
	_play_tone("fishing_false_bite")

func play_fishing_bite_pulse(rare: bool = false) -> void:
	var strength := 1.85 if rare else 1.35
	_start_bobber_pulse("bite", strength)
	_play_tone("fishing_rare_bite" if rare else "fishing_bite")

func play_fishing_line_break(target_screen: Vector2) -> void:
	# 失败后短暂显示断线和浮漂下沉，让“鱼挣脱”有明确收尾。
	line_break_active = true
	line_break_position = target_screen
	line_break_age = 0.0
	clear_fishing_bobber_wait()
	_play_tone("fishing_line_break")
	queue_redraw()

func play_screen_flash(kind: String = "mine_descend", duration: float = 0.28) -> void:
	screen_flash_kind = kind
	# 用短暂暗闪表现矿洞下层转场，不打断角色状态和自动化测试。
	screen_flash_kind = kind
	screen_flash_duration = maxf(duration, 0.01)
	screen_flash_time = screen_flash_duration
	_play_tone(kind)
	queue_redraw()

func play_location_transition(title: String, subtitle: String = "") -> void:
	location_title_text = title
	location_subtitle_text = subtitle
	location_title_time = LOCATION_TITLE_DURATION
	play_screen_flash("location_transition", 0.34)
	queue_redraw()

func _process(delta: float) -> void:
	if screen_flash_time > 0.0:
		screen_flash_time = maxf(screen_flash_time - delta, 0.0)
	if location_title_time > 0.0:
		location_title_time = maxf(location_title_time - delta, 0.0)
	if cast_arc_active:
		cast_arc_age += delta
		var arc_progress := clampf(cast_arc_age / maxf(cast_arc_duration, 0.01), 0.0, 1.0)
		if not cast_arc_splash_played and arc_progress >= 0.92:
			cast_arc_splash_played = true
			_play_tone("fishing_splash")
		if cast_arc_age >= cast_arc_duration + FISHING_CAST_SPLASH_DURATION:
			cast_arc_active = false
	if bobber_wait_active:
		bobber_wait_age += delta
		_update_bobber_fake_bites()
	if bobber_pulse_time > 0.0:
		bobber_pulse_time = maxf(bobber_pulse_time - delta, 0.0)
	if line_break_active:
		line_break_age += delta
		if line_break_age >= line_break_duration:
			line_break_active = false
	for index in range(floating_texts.size() - 1, -1, -1):
		var item: Dictionary = floating_texts[index]
		item["age"] = float(item.get("age", 0.0)) + delta
		if float(item["age"]) >= FLOAT_DURATION:
			floating_texts.remove_at(index)
		else:
			floating_texts[index] = item
	queue_redraw()

func _draw() -> void:
	_draw_screen_flash()
	_draw_location_transition_title()
	_draw_fishing_cast_preview()
	_draw_fishing_cast_arc()
	_draw_fishing_bobber_wait()
	_draw_fishing_line_break()
	for item in floating_texts:
		var age := float(item.get("age", 0.0))
		var progress := clampf(age / FLOAT_DURATION, 0.0, 1.0)
		var base_position: Vector2 = item.get("position", Vector2.ZERO)
		var position := base_position + Vector2(0.0, -FLOAT_RISE * progress)
		var color: Color = item.get("color", SUCCESS_COLOR)
		color.a = 1.0 - progress

		var text := str(item.get("text", ""))
		var kind := str(item.get("kind", "action"))
		var font_size := FONT_SIZE + 3 if _is_spark_feedback(kind) else FONT_SIZE
		var width := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if _is_spark_feedback(kind):
			_draw_rare_flash(position, progress, color)
		draw_string(ThemeDB.fallback_font, position - Vector2(width * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _add_floating_text(kind: String, screen_position: Vector2, text: String) -> void:
	floating_texts.append({
		"kind": kind,
		"text": text,
		"position": screen_position,
		"age": 0.0,
		"color": _color_for_kind(kind),
	})
	queue_redraw()

func _draw_rare_flash(position: Vector2, progress: float, color: Color) -> void:
	# 稀有矿物和额外掉落使用短暂星形闪光，和普通采矿飘字拉开层级。
	var flash_color := color
	flash_color.a = 0.85 * (1.0 - progress)
	var radius := 8.0 + 14.0 * progress
	draw_circle(position + Vector2(0, -8), 4.0 + 4.0 * (1.0 - progress), Color(1.0, 1.0, 1.0, flash_color.a * 0.55))
	draw_line(position + Vector2(-radius, -8), position + Vector2(radius, -8), flash_color, 2.0)
	draw_line(position + Vector2(0, -8 - radius), position + Vector2(0, -8 + radius), flash_color, 2.0)

func _draw_screen_flash() -> void:
	if screen_flash_time <= 0.0 or screen_flash_duration <= 0.0:
		return
	var progress := clampf(screen_flash_time / screen_flash_duration, 0.0, 1.0)
	var flash_color := MINE_TRANSITION_COLOR
	if screen_flash_kind == "location_transition":
		flash_color = Color("f6efe2")
	flash_color.a = 0.34 * progress
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), flash_color, true)

func _draw_location_transition_title() -> void:
	if location_title_time <= 0.0 or location_title_text.is_empty():
		return
	var progress := 1.0 - clampf(location_title_time / LOCATION_TITLE_DURATION, 0.0, 1.0)
	var fade_in := clampf(progress / 0.22, 0.0, 1.0)
	var fade_out := clampf(location_title_time / 0.34, 0.0, 1.0)
	var alpha := minf(fade_in, fade_out)
	var viewport_size := get_viewport_rect().size
	var center := Vector2(viewport_size.x * 0.5, viewport_size.y * 0.22)
	var title_size := 24
	var title_width := ThemeDB.fallback_font.get_string_size(location_title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	var title_color := Color("fff7d6")
	title_color.a = 0.94 * alpha
	var shadow_color := Color(0.05, 0.07, 0.08, 0.48 * alpha)
	var drift := Vector2(0.0, -8.0 + 8.0 * fade_in)
	draw_string(ThemeDB.fallback_font, center + drift - Vector2(title_width * 0.5, -2.0), location_title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, shadow_color)
	draw_string(ThemeDB.fallback_font, center + drift - Vector2(title_width * 0.5, 0.0), location_title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, title_color)
	if not location_subtitle_text.is_empty():
		var subtitle_size := 13
		var subtitle_width := ThemeDB.fallback_font.get_string_size(location_subtitle_text, HORIZONTAL_ALIGNMENT_LEFT, -1, subtitle_size).x
		var subtitle_color := Color("d5f6ff")
		subtitle_color.a = 0.78 * alpha
		draw_string(ThemeDB.fallback_font, center + drift + Vector2(-subtitle_width * 0.5, 24.0), location_subtitle_text, HORIZONTAL_ALIGNMENT_LEFT, -1, subtitle_size, subtitle_color)

func _draw_fishing_cast_preview() -> void:
	if not cast_preview_visible:
		return
	var preview_color := FISHING_CAST_COLOR if cast_preview_valid else ERROR_COLOR
	var soft_color := preview_color
	soft_color.a = 0.24
	var line_color := preview_color
	line_color.a = 0.66
	_draw_dashed_line(cast_preview_start, cast_preview_target, line_color, 2.0, 8.0, 6.0)
	_draw_cast_target_marker(preview_color, soft_color)
	_draw_cast_bobber(cast_preview_target, preview_color, 1.0)
	_draw_cast_power_bar(preview_color)

func _draw_fishing_cast_arc() -> void:
	if not cast_arc_active:
		return
	var progress := clampf(cast_arc_age / maxf(cast_arc_duration, 0.01), 0.0, 1.0)
	if progress < 1.0:
		var mid := (cast_arc_start + cast_arc_target) * 0.5 + Vector2(0.0, -42.0)
		var bobber_position := _quadratic_bezier(cast_arc_start, mid, cast_arc_target, progress)
		var trail_color := FISHING_CAST_COLOR
		trail_color.a = 0.38 * (1.0 - progress)
		draw_line(cast_arc_start.lerp(bobber_position, 0.55), bobber_position, trail_color, 2.0, true)
		_draw_cast_bobber(bobber_position, FISHING_CAST_COLOR, 1.0 - progress * 0.25)
		return
	var splash_progress := clampf((cast_arc_age - cast_arc_duration) / FISHING_CAST_SPLASH_DURATION, 0.0, 1.0)
	_draw_cast_splash(cast_arc_target, splash_progress)

func _draw_fishing_bobber_wait() -> void:
	if not bobber_wait_active and bobber_pulse_time <= 0.0:
		return
	var position := bobber_wait_position + _bobber_wait_offset()
	var water_color := FISHING_CAST_COLOR
	if bobber_wait_ecology_glow:
		water_color = MINE_GEM_COLOR
	water_color.a = 0.20
	var sway_radius := 7.0 + float(bobber_wait_distance) * 1.7
	draw_arc(position + Vector2(0.0, 3.0), sway_radius, 0.1 * PI, 0.9 * PI, 24, water_color, 1.2, true)
	draw_arc(position + Vector2(0.0, 3.0), sway_radius + 5.0, 1.1 * PI, 1.9 * PI, 24, water_color, 1.0, true)
	if bobber_pulse_time > 0.0:
		_draw_bobber_pulse(position)
	_draw_cast_bobber(position, _bobber_wait_color(), 1.0)

func _draw_fishing_line_break() -> void:
	if not line_break_active:
		return
	var progress := clampf(line_break_age / maxf(line_break_duration, 0.01), 0.0, 1.0)
	var alpha := 1.0 - progress
	var break_color := ERROR_COLOR
	break_color.a = 0.85 * alpha
	var sink_position := line_break_position + Vector2(sin(progress * TAU * 1.4) * 5.0, 8.0 + 34.0 * progress)
	var upper_line_start := line_break_position + Vector2(-20.0, -42.0)
	var upper_line_end := line_break_position + Vector2(-4.0, -15.0 - 12.0 * progress)
	var lower_line_start := line_break_position + Vector2(5.0, -8.0 + 16.0 * progress)
	var lower_line_end := sink_position + Vector2(0.0, -8.0)
	draw_line(upper_line_start, upper_line_end, break_color, 2.0, true)
	draw_line(lower_line_start, lower_line_end, break_color, 2.0, true)
	draw_arc(line_break_position + Vector2(0.0, 6.0), 12.0 + 20.0 * progress, 0.0, TAU, 32, break_color, 2.0, true)
	_draw_cast_bobber(sink_position, ERROR_COLOR, alpha)

func _draw_cast_target_marker(preview_color: Color, soft_color: Color) -> void:
	var target_rect := Rect2(cast_preview_target - Vector2.ONE * FISHING_PREVIEW_TILE_SIZE * 0.5, Vector2.ONE * FISHING_PREVIEW_TILE_SIZE)
	draw_rect(target_rect, soft_color, true)
	draw_rect(target_rect, preview_color, false, 2.0)
	var ring_color := preview_color
	ring_color.a = 0.55
	draw_arc(cast_preview_target, 18.0 + 4.0 * cast_preview_power, 0.0, TAU, 36, ring_color, 2.0, true)

func _draw_cast_bobber(position: Vector2, color: Color, alpha_scale: float) -> void:
	var shadow := Color(0.04, 0.10, 0.14, 0.28 * alpha_scale)
	draw_ellipse(position + Vector2(0.0, 9.0), 8.0, 2.5, shadow)
	var top := Color(1.0, 0.20, 0.16, 0.96 * alpha_scale)
	var bottom := Color(1.0, 1.0, 1.0, 0.92 * alpha_scale)
	draw_circle(position + Vector2(0.0, -3.0), 5.0, top)
	draw_circle(position + Vector2(0.0, 3.0), 5.0, bottom)
	draw_line(position + Vector2(-5.0, 0.0), position + Vector2(5.0, 0.0), color, 1.5, true)

func _draw_cast_power_bar(color: Color) -> void:
	var bar_size := Vector2(48.0, 7.0)
	var bar_position := cast_preview_target + Vector2(-bar_size.x * 0.5, FISHING_PREVIEW_TILE_SIZE * 0.5 + 10.0)
	var back_color := Color(0.03, 0.06, 0.09, 0.56)
	draw_rect(Rect2(bar_position, bar_size), back_color, true)
	var fill_color := FISHING_CAST_COLOR.lerp(FISHING_TREASURE_COLOR, cast_preview_power)
	if not cast_preview_valid:
		fill_color = ERROR_COLOR
	draw_rect(Rect2(bar_position, Vector2(bar_size.x * cast_preview_power, bar_size.y)), fill_color, true)
	draw_rect(Rect2(bar_position, bar_size), color, false, 1.0)
	var distance_text := "x%d" % cast_preview_distance
	var text_size := ThemeDB.fallback_font.get_string_size(distance_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	var text_color := Color(1.0, 1.0, 1.0, 0.86)
	draw_string(ThemeDB.fallback_font, bar_position + Vector2((bar_size.x - text_size.x) * 0.5, -3.0), distance_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, text_color)

func _draw_cast_splash(position: Vector2, progress: float) -> void:
	var splash_color := FISHING_CAST_COLOR
	splash_color.a = 0.78 * (1.0 - progress)
	draw_arc(position, 6.0 + 18.0 * progress, 0.0, TAU, 32, splash_color, 2.0, true)
	draw_arc(position, 12.0 + 22.0 * progress, 0.15 * PI, 0.85 * PI, 20, splash_color, 1.4, true)
	draw_arc(position, 12.0 + 22.0 * progress, 1.15 * PI, 1.85 * PI, 20, splash_color, 1.4, true)

func _draw_bobber_pulse(position: Vector2) -> void:
	var progress := 1.0 - clampf(bobber_pulse_time / FISHING_BOBBER_PULSE_DURATION, 0.0, 1.0)
	var pulse_color := FISHING_BITE_COLOR if bobber_pulse_kind == "bite" else FISHING_CAST_COLOR
	if bobber_wait_ecology_glow:
		pulse_color = MINE_GEM_COLOR
	if bobber_wait_rare and bobber_pulse_kind == "bite":
		pulse_color = FISHING_TREASURE_COLOR
	pulse_color.a = (0.88 if bobber_pulse_kind == "bite" else 0.52) * (1.0 - progress)
	var radius := (8.0 + 24.0 * progress) * bobber_pulse_strength
	draw_arc(position + Vector2(0.0, 4.0), radius, 0.0, TAU, 36, pulse_color, 2.0, true)
	draw_line(position + Vector2(-7.0 * bobber_pulse_strength, 1.0), position + Vector2(7.0 * bobber_pulse_strength, 1.0), pulse_color, 2.0, true)
	if bobber_pulse_kind == "bite":
		draw_line(position + Vector2(0.0, -12.0 * bobber_pulse_strength), position + Vector2(0.0, -24.0 * bobber_pulse_strength), pulse_color, 2.0, true)

func _draw_dashed_line(start: Vector2, end: Vector2, color: Color, width: float, dash_length: float, gap_length: float) -> void:
	var vector := end - start
	var length := vector.length()
	if length <= 0.01:
		return
	var direction := vector / length
	var cursor := 0.0
	while cursor < length:
		var segment_end := minf(cursor + dash_length, length)
		draw_line(start + direction * cursor, start + direction * segment_end, color, width, true)
		cursor += dash_length + gap_length

func _quadratic_bezier(start: Vector2, control: Vector2, end: Vector2, t: float) -> Vector2:
	var first := start.lerp(control, t)
	var second := control.lerp(end, t)
	return first.lerp(second, t)

func _build_bobber_fake_bite_times(wait_time: float, cast_distance: int, rare: bool) -> Array[float]:
	var fake_count := 1 if cast_distance <= 2 else 2
	if rare:
		fake_count = 2
	if wait_time < 1.35:
		fake_count = 0
	var result: Array[float] = []
	for index in range(fake_count):
		var ratio := 0.34 + float(index) * 0.22
		var fake_time := clampf(wait_time * ratio + float(cast_distance) * 0.05, 0.38, wait_time - 0.38)
		if result.is_empty() or fake_time - result.back() >= FISHING_BOBBER_WAIT_MIN_FAKE_BITE_INTERVAL:
			result.append(fake_time)
	return result

func _update_bobber_fake_bites() -> void:
	while bobber_wait_triggered_fake_count < bobber_wait_fake_times.size():
		var fake_time := float(bobber_wait_fake_times[bobber_wait_triggered_fake_count])
		if bobber_wait_age < fake_time:
			return
		bobber_wait_triggered_fake_count += 1
		play_fishing_false_bite(0.85 + float(bobber_wait_distance) * 0.12)

func _start_bobber_pulse(kind: String, strength: float) -> void:
	bobber_pulse_kind = kind
	bobber_pulse_strength = strength
	bobber_pulse_time = FISHING_BOBBER_PULSE_DURATION
	queue_redraw()

func _bobber_wait_offset() -> Vector2:
	if not bobber_wait_active:
		return Vector2.ZERO
	var sway := 1.8 + float(bobber_wait_distance) * 0.35
	if bobber_wait_ecology_glow:
		sway += 0.6
	var pulse_jolt := 0.0
	if bobber_pulse_time > 0.0:
		var pulse_progress := 1.0 - clampf(bobber_pulse_time / FISHING_BOBBER_PULSE_DURATION, 0.0, 1.0)
		pulse_jolt = -sin(pulse_progress * PI) * 5.0 * bobber_pulse_strength
	return Vector2(sin(bobber_wait_age * 4.6) * sway, sin(bobber_wait_age * 7.2) * 1.2 + pulse_jolt)

func _bobber_wait_color() -> Color:
	if bobber_pulse_kind == "bite" and bobber_pulse_time > 0.0:
		return FISHING_TREASURE_COLOR if bobber_wait_rare else FISHING_BITE_COLOR
	if bobber_wait_ecology_glow:
		return MINE_GEM_COLOR
	return FISHING_CAST_COLOR

func _is_spark_feedback(kind: String) -> bool:
	return kind == "rare" or kind == "mine_ladder" or kind == "mine_gem_break" or kind == "fishing_treasure_chime" or kind == "community_hall"

func _setup_audio() -> void:
	# 无界面检查时不初始化音频，避免 AudioStreamGeneratorPlayback 在退出时残留。
	if DisplayServer.get_name() == "headless":
		return

	generator = AudioStreamGenerator.new()
	generator.mix_rate = 22050.0
	generator.buffer_length = 0.12

	audio_player = AudioStreamPlayer.new()
	audio_player.stream = generator
	audio_player.volume_db = -14.0
	add_child(audio_player)
	audio_player.play()

func set_volume_scale(next_volume_scale: float) -> void:
	volume_scale = clampf(next_volume_scale, 0.0, 1.0)
	if audio_player != null:
		audio_player.volume_db = linear_to_db(maxf(volume_scale, 0.0001)) - 14.0

func _play_tone(kind: String) -> void:
	if audio_player == null or generator == null:
		return
	if volume_scale <= 0.0:
		return
	if not audio_player.playing:
		audio_player.play()

	var playback := audio_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return

	var tone := _tone_for_kind(kind)
	var frequency := float(tone.get("frequency", 440.0))
	var duration := float(tone.get("duration", 0.07))
	var volume := float(tone.get("volume", 0.22))
	var frame_count := mini(int(generator.mix_rate * duration), playback.get_frames_available())
	if frame_count <= 0:
		return

	for frame in range(frame_count):
		var time := float(frame) / generator.mix_rate
		var fade := 1.0 - float(frame) / float(frame_count)
		var sample := sin(time * TAU * frequency) * volume * fade
		playback.push_frame(Vector2(sample, sample))

func _tone_for_kind(kind: String) -> Dictionary:
	match kind:
		"error":
			return {"frequency": 150.0, "duration": 0.10, "volume": 0.18}
		"save":
			return {"frequency": 660.0, "duration": 0.09, "volume": 0.17}
		"coin":
			return {"frequency": 880.0, "duration": 0.08, "volume": 0.20}
		"rare":
			return {"frequency": 1180.0, "duration": 0.12, "volume": 0.24}
		"sleep":
			return {"frequency": 330.0, "duration": 0.16, "volume": 0.16}
		"mine_stone_break":
			return {"frequency": 240.0, "duration": 0.08, "volume": 0.21}
		"mine_ore_break":
			return {"frequency": 430.0, "duration": 0.09, "volume": 0.22}
		"mine_gem_break":
			return {"frequency": 1040.0, "duration": 0.12, "volume": 0.24}
		"mine_ladder":
			return {"frequency": 760.0, "duration": 0.14, "volume": 0.23}
		"mine_descend":
			return {"frequency": 190.0, "duration": 0.18, "volume": 0.18}
		"location_transition":
			return {"frequency": 280.0, "duration": 0.10, "volume": 0.14}
		"fishing_cast_pond":
			return {"frequency": 390.0, "duration": 0.09, "volume": 0.16}
		"fishing_cast_river":
			return {"frequency": 460.0, "duration": 0.08, "volume": 0.17}
		"fishing_cast_beach":
			return {"frequency": 320.0, "duration": 0.11, "volume": 0.17}
		"fishing_cast_cave":
			return {"frequency": 610.0, "duration": 0.12, "volume": 0.16}
		"fishing_cast":
			return {"frequency": 360.0, "duration": 0.09, "volume": 0.16}
		"fishing_splash":
			return {"frequency": 520.0, "duration": 0.08, "volume": 0.15}
		"fishing_false_bite":
			return {"frequency": 680.0, "duration": 0.045, "volume": 0.12}
		"fishing_rare_bite":
			return {"frequency": 1320.0, "duration": 0.13, "volume": 0.25}
		"fishing_rare_intro":
			return {"frequency": 1560.0, "duration": 0.16, "volume": 0.24}
		"fishing_escape_warning":
			return {"frequency": 260.0, "duration": 0.09, "volume": 0.18}
		"fishing_line_break":
			return {"frequency": 120.0, "duration": 0.18, "volume": 0.20}
		"fishing_bite_pond":
			return {"frequency": 1020.0, "duration": 0.10, "volume": 0.24}
		"fishing_bite_river":
			return {"frequency": 1180.0, "duration": 0.08, "volume": 0.25}
		"fishing_bite_beach":
			return {"frequency": 940.0, "duration": 0.12, "volume": 0.24}
		"fishing_bite_cave":
			return {"frequency": 1260.0, "duration": 0.12, "volume": 0.23}
		"fishing_bite":
			return {"frequency": 1040.0, "duration": 0.10, "volume": 0.24}
		"fishing_catch":
			return {"frequency": 920.0, "duration": 0.13, "volume": 0.23}
		"fishing_legendary_catch":
			return {"frequency": 1760.0, "duration": 0.22, "volume": 0.27}
		"fishing_struggle_smooth":
			return {"frequency": 560.0, "duration": 0.045, "volume": 0.12}
		"fishing_struggle_dart":
			return {"frequency": 1320.0, "duration": 0.035, "volume": 0.15}
		"fishing_struggle_sink":
			return {"frequency": 230.0, "duration": 0.075, "volume": 0.15}
		"fishing_struggle_float":
			return {"frequency": 720.0, "duration": 0.06, "volume": 0.12}
		"fishing_struggle_current":
			return {"frequency": 980.0, "duration": 0.04, "volume": 0.14}
		"fishing_struggle_rare":
			return {"frequency": 1520.0, "duration": 0.052, "volume": 0.17}
		"fishing_treasure_chime":
			return {"frequency": 1480.0, "duration": 0.14, "volume": 0.23}
		"fishing_trash_bite":
			return {"frequency": 115.0, "duration": 0.16, "volume": 0.20}
		"fishing_trash_struggle":
			return {"frequency": 180.0, "duration": 0.09, "volume": 0.13}
		_:
			return {"frequency": 520.0, "duration": 0.07, "volume": 0.18}

func _color_for_kind(kind: String) -> Color:
	match kind:
		"error":
			return ERROR_COLOR
		"save":
			return SAVE_COLOR
		"coin":
			return SUCCESS_COLOR
		"rare":
			return RARE_COLOR
		"mine_stone_break":
			return MINE_STONE_COLOR
		"mine_ore_break":
			return MINE_ORE_COLOR
		"mine_gem_break":
			return MINE_GEM_COLOR
		"mine_ladder":
			return MINE_LADDER_COLOR
		"location_transition":
			return Color("fff7d6")
		"fishing_cast_pond":
			return Color("8ed4ff")
		"fishing_cast_river":
			return Color("9be8ff")
		"fishing_cast_beach":
			return Color("b9f0ec")
		"fishing_cast_cave":
			return MINE_GEM_COLOR
		"fishing_cast":
			return FISHING_CAST_COLOR
		"fishing_splash":
			return FISHING_CAST_COLOR
		"fishing_false_bite":
			return FISHING_CAST_COLOR
		"fishing_rare_bite":
			return FISHING_TREASURE_COLOR
		"fishing_rare_intro":
			return FISHING_TREASURE_COLOR
		"fishing_escape_warning", "fishing_line_break":
			return ERROR_COLOR
		"fishing_bite_pond":
			return FISHING_BITE_COLOR
		"fishing_bite_river":
			return Color("d5f6ff")
		"fishing_bite_beach":
			return Color("fff0b5")
		"fishing_bite_cave":
			return MINE_GEM_COLOR
		"fishing_bite":
			return FISHING_BITE_COLOR
		"fishing_catch":
			return FISHING_CATCH_COLOR
		"fishing_legendary_catch":
			return FISHING_TREASURE_COLOR
		"fishing_struggle_smooth", "fishing_struggle_dart", "fishing_struggle_sink", "fishing_struggle_float", "fishing_struggle_current":
			return FISHING_STRUGGLE_COLOR
		"fishing_struggle_rare":
			return FISHING_TREASURE_COLOR
		"fishing_treasure_chime":
			return FISHING_TREASURE_COLOR
		"fishing_trash_bite", "fishing_trash_struggle":
			return FISHING_TRASH_COLOR
		_:
			return ACTION_COLOR
