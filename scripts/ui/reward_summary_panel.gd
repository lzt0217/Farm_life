class_name RewardSummaryPanel
extends Control

# 任务奖励结算面板只展示已经发放的奖励，避免 UI 面板直接修改背包或金币。
signal close_requested

const PANEL_SIZE := Vector2(430, 310)
const FISHING_PANEL_SIZE := Vector2(470, 382)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.26)
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.96)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.82, 0.84, 0.78, 1.0)
const REWARD_COLOR := Color("f1d86a")
const FISHING_WATER_COLOR := Color("234f73")
const FISHING_WATER_DARK_COLOR := Color("15324b")
const FISHING_BAR_BACK_COLOR := Color("1a2b2f")
const FISHING_BAR_FILL_COLOR := Color("57b7d8")
const LEGENDARY_COLOR := Color("ffd76a")
const LEGENDARY_GLOW_COLOR := Color("7fe9ff")
const QUALITY_STAR_COLOR := Color("f4d45d")
const QUALITY_STAR_EMPTY_COLOR := Color(0.42, 0.38, 0.28, 1.0)
const FISHING_FLY_DELAY := 0.18
const FISHING_FLY_DURATION := 0.82
const BUTTON_COLOR := Color("5d3b22")
const BUTTON_HOVER_COLOR := Color("7a4c27")

var language := "zh"
var title := ""
var subtitle := ""
var rewards: Array[String] = []
var info_lines: Array[String] = []
var display_mode := "reward"
var fishing_data: Dictionary = {}
var close_hovered := false
var opened_msec := 0

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)
	queue_redraw()

func set_language(next_language: String) -> void:
	language = next_language
	queue_redraw()

func open_panel(data: Dictionary) -> void:
	title = str(data.get("title", ""))
	subtitle = str(data.get("subtitle", ""))
	display_mode = str(data.get("mode", "reward"))
	var raw_fishing_data: Variant = data.get("fishing", {})
	fishing_data = raw_fishing_data if typeof(raw_fishing_data) == TYPE_DICTIONARY else {}
	rewards.clear()
	info_lines.clear()
	for raw_reward in data.get("rewards", []):
		rewards.append(str(raw_reward))
	for raw_line in data.get("lines", []):
		info_lines.append(str(raw_line))
	visible = true
	close_hovered = false
	opened_msec = Time.get_ticks_msec()
	set_process(display_mode == "fishing")
	queue_redraw()

func close_panel() -> void:
	visible = false
	close_hovered = false
	display_mode = "reward"
	fishing_data.clear()
	info_lines.clear()
	set_process(false)
	queue_redraw()

func _process(_delta: float) -> void:
	if not visible or display_mode != "fishing":
		set_process(false)
		return
	queue_redraw()
	if _fishing_animation_finished():
		set_process(false)

func _draw() -> void:
	if not visible:
		return

	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), OVERLAY_COLOR)
	var panel_rect := _get_panel_rect()
	if display_mode == "fishing":
		_draw_fishing_panel(panel_rect)
		return
	if display_mode == "info":
		_draw_info_panel(panel_rect)
		return
	draw_rect(panel_rect, PANEL_COLOR)
	draw_rect(panel_rect, BORDER_COLOR, false, 3.0)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 40), title, HORIZONTAL_ALIGNMENT_LEFT, 300, 26, BORDER_COLOR)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 68), subtitle, HORIZONTAL_ALIGNMENT_LEFT, 330, 15, MUTED_TEXT_COLOR)
	_draw_rewards(panel_rect)
	_draw_close_button(panel_rect)

func _draw_rewards(panel_rect: Rect2) -> void:
	var list_rect := Rect2(panel_rect.position + Vector2(24, 96), Vector2(panel_rect.size.x - 48, 136))
	draw_rect(list_rect, Color(0.12, 0.11, 0.08, 0.88))
	draw_rect(list_rect, Color(0.33, 0.30, 0.22), false, 1.0)

	if rewards.is_empty():
		draw_string(ThemeDB.fallback_font, list_rect.position + Vector2(14, 34), _text("没有额外奖励", "No extra rewards"), HORIZONTAL_ALIGNMENT_LEFT, 250, 17, MUTED_TEXT_COLOR)
		return

	for index in range(mini(rewards.size(), 6)):
		var row_y := 26 + index * 20
		draw_string(ThemeDB.fallback_font, list_rect.position + Vector2(18, row_y), rewards[index], HORIZONTAL_ALIGNMENT_LEFT, 300, 17, REWARD_COLOR)

func _draw_info_panel(panel_rect: Rect2) -> void:
	draw_rect(panel_rect, PANEL_COLOR)
	draw_rect(panel_rect, BORDER_COLOR, false, 3.0)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 40), title, HORIZONTAL_ALIGNMENT_LEFT, 300, 26, BORDER_COLOR)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 68), subtitle, HORIZONTAL_ALIGNMENT_LEFT, 330, 15, MUTED_TEXT_COLOR)
	var list_rect := Rect2(panel_rect.position + Vector2(24, 96), Vector2(panel_rect.size.x - 48, 148))
	draw_rect(list_rect, Color(0.12, 0.11, 0.08, 0.88))
	draw_rect(list_rect, Color(0.33, 0.30, 0.22), false, 1.0)
	if info_lines.is_empty():
		draw_string(ThemeDB.fallback_font, list_rect.position + Vector2(14, 34), _text("暂无说明", "No details yet"), HORIZONTAL_ALIGNMENT_LEFT, 240, 17, MUTED_TEXT_COLOR)
	else:
		for index in range(mini(info_lines.size(), 6)):
			draw_string(ThemeDB.fallback_font, list_rect.position + Vector2(18, 26 + index * 20), info_lines[index], HORIZONTAL_ALIGNMENT_LEFT, 300, 17, REWARD_COLOR)
	_draw_close_button(panel_rect)

func _draw_close_button(panel_rect: Rect2) -> void:
	var rect := _close_rect(panel_rect)
	draw_rect(rect, BUTTON_HOVER_COLOR if close_hovered else BUTTON_COLOR)
	draw_rect(rect, BORDER_COLOR, false, 1.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, 25), _text("收下 Enter", "Accept Enter"), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 16, 17, TEXT_COLOR)

func _draw_fishing_panel(panel_rect: Rect2) -> void:
	var legendary := bool(fishing_data.get("legendary", false))
	var border_color := LEGENDARY_COLOR if legendary else BORDER_COLOR
	draw_rect(panel_rect, Color(0.06, 0.08, 0.09, 0.97))
	if legendary:
		_draw_legendary_panel_glow(panel_rect)
	draw_rect(panel_rect, border_color, false, 3.0)
	draw_rect(Rect2(panel_rect.position + Vector2(2, 2), Vector2(panel_rect.size.x - 4, 68)), Color(0.13, 0.12, 0.08, 0.94) if legendary else Color(0.10, 0.18, 0.18, 0.92))
	var shown_title := _text("传说鱼现身", "Legendary Catch") if legendary else title
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 42), shown_title, HORIZONTAL_ALIGNMENT_LEFT, 280, 25, border_color)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 66), subtitle, HORIZONTAL_ALIGNMENT_LEFT, 320, 15, MUTED_TEXT_COLOR)

	var icon_rect := Rect2(panel_rect.position + Vector2(26, 88), Vector2(132, 112))
	_draw_fish_icon(icon_rect)
	_draw_fishing_stats(panel_rect)
	_draw_fishing_xp_bar(panel_rect)
	_draw_fishing_level_up_summary(panel_rect)
	_draw_fishing_badges(panel_rect)
	_draw_fish_to_bag_animation(panel_rect)
	_draw_close_button(panel_rect)

func _draw_fish_icon(rect: Rect2) -> void:
	var legendary := bool(fishing_data.get("legendary", false))
	draw_rect(rect, Color("2f2a15") if legendary else FISHING_WATER_DARK_COLOR)
	draw_rect(rect, LEGENDARY_COLOR if legendary else Color(0.37, 0.65, 0.76, 0.45), false, 1.0)
	if legendary:
		_draw_legendary_sparkles(rect)
	for wave_index in range(3):
		var y := rect.position.y + 24.0 + wave_index * 26.0
		draw_line(Vector2(rect.position.x + 12, y), Vector2(rect.position.x + rect.size.x - 12, y + 5), Color(0.55, 0.85, 0.95, 0.36), 2.0)
	var center := rect.position + rect.size * 0.5 + Vector2(4, 0)
	var body_color := _fish_icon_color()
	var body := PackedVector2Array([
		center + Vector2(-36, 0),
		center + Vector2(-12, -20),
		center + Vector2(30, -16),
		center + Vector2(44, 0),
		center + Vector2(30, 16),
		center + Vector2(-12, 20),
	])
	var tail := PackedVector2Array([
		center + Vector2(-36, 0),
		center + Vector2(-58, -18),
		center + Vector2(-54, 0),
		center + Vector2(-58, 18),
	])
	draw_colored_polygon(tail, body_color.darkened(0.18))
	draw_colored_polygon(body, body_color)
	draw_circle(center + Vector2(26, -5), 3.0, Color(0.04, 0.05, 0.05))
	draw_line(center + Vector2(-4, 15), center + Vector2(8, 4), body_color.lightened(0.35), 2.0)

func _draw_legendary_panel_glow(panel_rect: Rect2) -> void:
	var pulse := 0.45 + 0.25 * sin(float(Time.get_ticks_msec()) / 220.0)
	var glow_color := LEGENDARY_GLOW_COLOR
	glow_color.a = 0.12 + pulse * 0.08
	draw_rect(panel_rect.grow(5.0), glow_color, false, 2.0)
	draw_rect(panel_rect.grow(10.0), Color(LEGENDARY_COLOR, 0.08), false, 1.5)

func _draw_legendary_sparkles(rect: Rect2) -> void:
	var sparkle_color := LEGENDARY_COLOR
	for index in range(6):
		var offset := Vector2(18 + index * 18, 14 + (index % 3) * 24)
		var center := rect.position + offset
		var radius := 2.0 + float(index % 2)
		draw_line(center + Vector2(-radius, 0), center + Vector2(radius, 0), sparkle_color, 1.2)
		draw_line(center + Vector2(0, -radius), center + Vector2(0, radius), sparkle_color, 1.2)

func _draw_fishing_stats(panel_rect: Rect2) -> void:
	var start := panel_rect.position + Vector2(178, 100)
	var quality := str(fishing_data.get("quality", "normal"))
	var sell_price := int(fishing_data.get("sell_price", 0))
	var xp_gain := int(fishing_data.get("xp_gain", 0))
	draw_string(ThemeDB.fallback_font, start, _text("品质", "Quality"), HORIZONTAL_ALIGNMENT_LEFT, 72, 16, MUTED_TEXT_COLOR)
	_draw_quality_stars(start + Vector2(78, -18), quality)
	draw_string(ThemeDB.fallback_font, start + Vector2(0, 34), _text("售价预估", "Value"), HORIZONTAL_ALIGNMENT_LEFT, 90, 16, MUTED_TEXT_COLOR)
	draw_string(ThemeDB.fallback_font, start + Vector2(94, 34), "%dG" % sell_price, HORIZONTAL_ALIGNMENT_LEFT, 120, 18, REWARD_COLOR)
	draw_string(ThemeDB.fallback_font, start + Vector2(0, 66), _text("经验", "XP"), HORIZONTAL_ALIGNMENT_LEFT, 90, 16, MUTED_TEXT_COLOR)
	draw_string(ThemeDB.fallback_font, start + Vector2(94, 66), "+%d XP" % xp_gain, HORIZONTAL_ALIGNMENT_LEFT, 120, 18, FISHING_BAR_FILL_COLOR)

func _draw_quality_stars(position: Vector2, quality: String) -> void:
	var filled_count := 1
	if quality == "silver":
		filled_count = 2
	elif quality == "gold":
		filled_count = 3
	for index in range(3):
		var color := QUALITY_STAR_COLOR if index < filled_count else QUALITY_STAR_EMPTY_COLOR
		draw_string(ThemeDB.fallback_font, position + Vector2(index * 24, 22), "★", HORIZONTAL_ALIGNMENT_LEFT, 22, 22, color)

func _draw_fishing_xp_bar(panel_rect: Rect2) -> void:
	var xp_before := int(fishing_data.get("xp_before", 0))
	var xp_after := int(fishing_data.get("xp_after", xp_before))
	var xp_per_level := maxi(int(fishing_data.get("xp_per_level", 50)), 1)
	var level_after := int(floor(float(xp_after) / float(xp_per_level)))
	var before_progress := float(xp_before % xp_per_level) / float(xp_per_level)
	var after_progress := float(xp_after % xp_per_level) / float(xp_per_level)
	if xp_after >= (level_after + 1) * xp_per_level:
		after_progress = 1.0
	if int(floor(float(xp_after) / float(xp_per_level))) > int(floor(float(xp_before) / float(xp_per_level))):
		before_progress = 0.0
	var shown_progress := lerpf(before_progress, after_progress, _animation_ratio())
	var bar_rect := Rect2(panel_rect.position + Vector2(26, 222), Vector2(panel_rect.size.x - 52, 22))
	draw_string(ThemeDB.fallback_font, bar_rect.position + Vector2(0, -8), _text("钓鱼 Lv.%d" % level_after, "Fishing Lv.%d" % level_after), HORIZONTAL_ALIGNMENT_LEFT, 160, 16, MUTED_TEXT_COLOR)
	draw_string(ThemeDB.fallback_font, bar_rect.position + Vector2(bar_rect.size.x - 118, -8), "%d/%d XP" % [xp_after % xp_per_level, xp_per_level], HORIZONTAL_ALIGNMENT_RIGHT, 118, 16, MUTED_TEXT_COLOR)
	draw_rect(bar_rect, FISHING_BAR_BACK_COLOR)
	draw_rect(Rect2(bar_rect.position, Vector2(bar_rect.size.x * shown_progress, bar_rect.size.y)), FISHING_BAR_FILL_COLOR)
	draw_rect(bar_rect, Color(0.67, 0.86, 0.90, 0.8), false, 1.0)

func _draw_fishing_badges(panel_rect: Rect2) -> void:
	var badge_y := panel_rect.position.y + 296
	var badge_x := panel_rect.position.x + 26
	if bool(fishing_data.get("legendary", false)):
		badge_x = _draw_badge(Vector2(badge_x, badge_y), _text("传说鱼", "Legend"), Color("8a6820"))
	if bool(fishing_data.get("first_legendary", false)):
		badge_x = _draw_badge(Vector2(badge_x, badge_y), _text("首次", "First"), Color("2a6f80"))
	if bool(fishing_data.get("perfect", false)):
		badge_x = _draw_badge(Vector2(badge_x, badge_y), _text("完美捕获", "Perfect"), Color("4d7837"))
	if bool(fishing_data.get("treasure", false)):
		badge_x = _draw_badge(Vector2(badge_x, badge_y), _text("宝箱", "Treasure"), Color("73572a"))
	if bool(fishing_data.get("dropped", false)):
		_draw_badge(Vector2(badge_x, badge_y), _text("已掉落", "Dropped"), Color("7a3f34"))

func _draw_fishing_level_up_summary(panel_rect: Rect2) -> void:
	if not bool(fishing_data.get("level_up", false)):
		return
	var level_after := int(fishing_data.get("level_after", 0))
	var lines: Array = fishing_data.get("level_up_lines", []) as Array
	var rect := Rect2(panel_rect.position + Vector2(26, 252), Vector2(panel_rect.size.x - 52, 34))
	draw_rect(rect, Color(0.12, 0.18, 0.11, 0.92))
	draw_rect(rect, Color("7bd88f"), false, 1.2)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(10, 22), _text("钓鱼 Lv.%d 达成" % level_after, "Fishing Lv.%d reached" % level_after), HORIZONTAL_ALIGNMENT_LEFT, 128, 16, Color("7bd88f"))
	if lines.size() <= 1:
		return
	var benefit_text := str(lines[1])
	if lines.size() > 2:
		benefit_text = "%s  ·  %s" % [benefit_text, str(lines[2])]
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(142, 22), benefit_text, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 152, 14, MUTED_TEXT_COLOR)

func _draw_badge(position: Vector2, text: String, color: Color) -> float:
	var width := clampf(ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 24.0, 70.0, 132.0)
	var rect := Rect2(position, Vector2(width, 28))
	draw_rect(rect, color)
	draw_rect(rect, BORDER_COLOR, false, 1.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, 20), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 16, 15, TEXT_COLOR)
	return position.x + width + 8.0

func _draw_fish_to_bag_animation(panel_rect: Rect2) -> void:
	if bool(fishing_data.get("dropped", false)):
		return
	if not bool(fishing_data.get("fly_to_bag", true)):
		return
	var raw_progress := (float(Time.get_ticks_msec() - opened_msec) / 1000.0 - FISHING_FLY_DELAY) / FISHING_FLY_DURATION
	var progress := clampf(raw_progress, 0.0, 1.0)
	var icon_rect := Rect2(panel_rect.position + Vector2(26, 88), Vector2(132, 112))
	var start := icon_rect.position + icon_rect.size * 0.5 + Vector2(4, 0)
	var target := _bag_fly_target()
	_draw_bag_target(target, progress)
	if raw_progress < 0.0 or raw_progress > 1.0:
		return
	var lifted_mid := (start + target) * 0.5 + Vector2(0.0, -86.0)
	var position := _quadratic_bezier(start, lifted_mid, target, _ease_out_cubic(progress))
	var scale := lerpf(1.0, 0.48, progress)
	var alpha := 1.0 - maxf(progress - 0.74, 0.0) / 0.26
	_draw_mini_fish(position, scale, alpha)
	_draw_fly_trail(start, position, progress)

func _draw_bag_target(target: Vector2, progress: float) -> void:
	var alpha := 0.22 + 0.22 * sin(clampf(progress, 0.0, 1.0) * PI)
	var bag_color := Color(0.12, 0.13, 0.10, alpha + 0.34)
	var outline := BORDER_COLOR
	outline.a = 0.72
	var bag_rect := Rect2(target - Vector2(18, 12), Vector2(36, 28))
	draw_rect(bag_rect, bag_color)
	draw_rect(bag_rect, outline, false, 1.4)
	draw_arc(target + Vector2(0, -11), 10.0, PI, TAU, 18, outline, 1.5, true)
	if progress >= 0.72:
		var pulse_progress := clampf((progress - 0.72) / 0.28, 0.0, 1.0)
		var pulse_color := REWARD_COLOR
		pulse_color.a = 0.58 * (1.0 - pulse_progress)
		draw_arc(target, 18.0 + pulse_progress * 24.0, 0.0, TAU, 32, pulse_color, 2.0, true)

func _draw_mini_fish(position: Vector2, scale: float, alpha: float) -> void:
	var body_color := _fish_icon_color()
	body_color.a = alpha
	var tail_color := body_color.darkened(0.2)
	tail_color.a = alpha
	var body := PackedVector2Array([
		position + Vector2(-18, 0) * scale,
		position + Vector2(-6, -10) * scale,
		position + Vector2(15, -8) * scale,
		position + Vector2(22, 0) * scale,
		position + Vector2(15, 8) * scale,
		position + Vector2(-6, 10) * scale,
	])
	var tail := PackedVector2Array([
		position + Vector2(-18, 0) * scale,
		position + Vector2(-29, -9) * scale,
		position + Vector2(-27, 0) * scale,
		position + Vector2(-29, 9) * scale,
	])
	draw_colored_polygon(tail, tail_color)
	draw_colored_polygon(body, body_color)
	var eye_color := Color(0.03, 0.04, 0.04, alpha)
	draw_circle(position + Vector2(13, -3) * scale, maxf(1.4 * scale, 1.0), eye_color)

func _draw_fly_trail(start: Vector2, position: Vector2, progress: float) -> void:
	var trail_color := FISHING_BAR_FILL_COLOR
	trail_color.a = 0.28 * (1.0 - progress)
	draw_line(start.lerp(position, 0.45), position, trail_color, 2.0, true)

func _bag_fly_target() -> Vector2:
	var viewport_size := get_viewport_rect().size
	return Vector2(clampf(96.0, 42.0, viewport_size.x - 42.0), clampf(150.0, 42.0, viewport_size.y - 42.0))

func _fish_icon_color() -> Color:
	if bool(fishing_data.get("legendary", false)):
		return LEGENDARY_COLOR
	var quality := str(fishing_data.get("quality", "normal"))
	if quality == "gold":
		return Color("f1c04f")
	if quality == "silver":
		return Color("b9c9d6")
	return Color("6cc1d0")

func _animation_ratio() -> float:
	return clampf(float(Time.get_ticks_msec() - opened_msec) / 760.0, 0.0, 1.0)

func _fishing_animation_finished() -> bool:
	var elapsed := float(Time.get_ticks_msec() - opened_msec) / 1000.0
	var fly_end := FISHING_FLY_DELAY + FISHING_FLY_DURATION + 0.18
	return _animation_ratio() >= 1.0 and (not bool(fishing_data.get("fly_to_bag", true)) or elapsed >= fly_end)

func _ease_out_cubic(value: float) -> float:
	var inverse := 1.0 - clampf(value, 0.0, 1.0)
	return 1.0 - inverse * inverse * inverse

func _quadratic_bezier(start: Vector2, control: Vector2, end: Vector2, t: float) -> Vector2:
	var first := start.lerp(control, t)
	var second := control.lerp(end, t)
	return first.lerp(second, t)

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return

	var panel_rect := _get_panel_rect()
	if event is InputEventMouseMotion:
		close_hovered = _close_rect(panel_rect).has_point((event as InputEventMouseMotion).position)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _close_rect(panel_rect).has_point((event as InputEventMouseButton).position):
			close_requested.emit()
		accept_event()

func _get_panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	var panel_size := FISHING_PANEL_SIZE if display_mode == "fishing" else PANEL_SIZE
	return Rect2((viewport_size - panel_size) * 0.5, panel_size)

func _close_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 126, panel_rect.size.y - 58), Vector2(96, 36))

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en
