class_name StatusHud
extends Control

# 顶部状态 HUD 只负责展示当天状态，避免把操作说明塞进主界面。
const PANEL_SIZE := Vector2(500, 212)
const TRACKER_SIZE := Vector2(300, 112)
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.78)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.82, 0.84, 0.78, 1.0)
const GOLD_COLOR := Color("f1d86a")
const STAMINA_COLOR := Color("6bd17a")
const MINE_HEALTH_COLOR := Color("e05b53")
const RAIN_COLOR := Color("78b7f2")
const COMPLETE_COLOR := Color("7bd88f")
const BAR_BG_COLOR := Color(0.05, 0.06, 0.05, 0.9)
const MINE_MINIMAP_SIZE := Vector2(184, 62)

var language := "zh"
var status_data := {}
var font_scale := 1.0
var contrast_scale := 1.0
var colorblind_mode := 0

func _ready() -> void:
	custom_minimum_size = Vector2(PANEL_SIZE.x + TRACKER_SIZE.x + 12.0, PANEL_SIZE.y)
	queue_redraw()

func set_language(next_language: String) -> void:
	language = next_language
	queue_redraw()

func set_status_data(next_data: Dictionary) -> void:
	status_data = next_data
	queue_redraw()

func set_accessibility_preferences(next_font_scale: float, next_contrast_scale := 1.0, next_colorblind_mode := 0) -> void:
	font_scale = clampf(next_font_scale, 0.85, 1.25)
	contrast_scale = clampf(next_contrast_scale, 0.9, 1.4)
	colorblind_mode = clampi(next_colorblind_mode, 0, 2)
	queue_redraw()

func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, PANEL_SIZE)
	draw_rect(rect, _contrast_color(PANEL_COLOR))
	draw_rect(rect, _assist_color(BORDER_COLOR), false, 3.0)

	var title := _text("第 %d 天" % int(status_data.get("current_day", 1)), "Day %d" % int(status_data.get("current_day", 1)))
	var calendar := "%s  %s  %s" % [str(status_data.get("calendar", "")), str(status_data.get("time", "")), str(status_data.get("day_phase", ""))]
	var slot_text := _text("槽 %d" % int(status_data.get("save_slot", 1)), "Slot %d" % int(status_data.get("save_slot", 1)))
	draw_string(ThemeDB.fallback_font, Vector2(18, 30), title, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size(24), _assist_color(BORDER_COLOR))
	draw_string(ThemeDB.fallback_font, Vector2(126, 29), calendar, HORIZONTAL_ALIGNMENT_LEFT, 330, _font_size(18), TEXT_COLOR)
	draw_string(ThemeDB.fallback_font, Vector2(422, 29), slot_text, HORIZONTAL_ALIGNMENT_LEFT, 70, _font_size(16), MUTED_TEXT_COLOR)

	_draw_stamina_bar()
	_draw_mine_minimap()
	_draw_calendar_warning()
	_draw_resource_line()
	_draw_hint_line()
	_draw_message()
	_draw_board_tracker()
	_draw_clean_overlay()

func _draw_clean_overlay() -> void:
	var rect := Rect2(Vector2.ZERO, PANEL_SIZE)
	draw_rect(rect, _contrast_color(PANEL_COLOR))
	draw_rect(rect, _assist_color(BORDER_COLOR), false, 3.0)

	var title := _text("第 %d 天" % int(status_data.get("current_day", 1)), "Day %d" % int(status_data.get("current_day", 1)))
	var calendar := "%s  %s  %s" % [str(status_data.get("calendar", "")), str(status_data.get("time", "")), str(status_data.get("day_phase", ""))]
	var slot_text := _text("槽 %d" % int(status_data.get("save_slot", 1)), "Slot %d" % int(status_data.get("save_slot", 1)))
	draw_string(ThemeDB.fallback_font, Vector2(18, 30), title, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size(24), _assist_color(BORDER_COLOR))
	draw_string(ThemeDB.fallback_font, Vector2(126, 29), calendar, HORIZONTAL_ALIGNMENT_LEFT, 330, _font_size(18), TEXT_COLOR)
	draw_string(ThemeDB.fallback_font, Vector2(422, 29), slot_text, HORIZONTAL_ALIGNMENT_LEFT, 70, _font_size(16), MUTED_TEXT_COLOR)

	var stamina := int(status_data.get("stamina", 0))
	var max_stamina := maxi(int(status_data.get("max_stamina", 1)), 1)
	var bar_rect := Rect2(Vector2(18, 48), Vector2(270, 15))
	var fill_width := bar_rect.size.x * clampf(float(stamina) / float(max_stamina), 0.0, 1.0)
	draw_rect(bar_rect, BAR_BG_COLOR)
	draw_rect(Rect2(bar_rect.position, Vector2(fill_width, bar_rect.size.y)), _assist_color(STAMINA_COLOR))
	draw_rect(bar_rect, Color(0, 0, 0, 0.35), false, 1.0)
	draw_string(ThemeDB.fallback_font, bar_rect.position + Vector2(8, 14), _text("体力 %d/%d" % [stamina, max_stamina], "Stamina %d/%d" % [stamina, max_stamina]), HORIZONTAL_ALIGNMENT_LEFT, bar_rect.size.x, 14, Color("182016"))

	var mine_floor := int(status_data.get("mine_floor", 0))
	if mine_floor > 0:
		var mine_health := int(status_data.get("mine_health", 0))
		var mine_max_health := maxi(int(status_data.get("mine_max_health", 1)), 1)
		var health_rect := Rect2(Vector2(18, 66), Vector2(270, 15))
		var health_fill := health_rect.size.x * clampf(float(mine_health) / float(mine_max_health), 0.0, 1.0)
		draw_rect(health_rect, BAR_BG_COLOR)
		draw_rect(Rect2(health_rect.position, Vector2(health_fill, health_rect.size.y)), _assist_color(MINE_HEALTH_COLOR))
		draw_rect(health_rect, Color(0, 0, 0, 0.35), false, 1.0)
		draw_string(ThemeDB.fallback_font, health_rect.position + Vector2(8, 13), _text("矿洞生命 %d/%d" % [mine_health, mine_max_health], "Mine Health %d/%d" % [mine_health, mine_max_health]), HORIZONTAL_ALIGNMENT_LEFT, health_rect.size.x, 13, Color("241414"))

	var days_left_text := str(status_data.get("season_days_left", ""))
	var warning_text := str(status_data.get("season_warning", ""))
	var season_line := days_left_text if warning_text.is_empty() else "%s  ·  %s" % [days_left_text, warning_text]
	draw_string(ThemeDB.fallback_font, Vector2(18, 88), season_line, HORIZONTAL_ALIGNMENT_LEFT, 430, _font_size(15), Color("f0b35a") if not warning_text.is_empty() else MUTED_TEXT_COLOR)

	var weather_line := str(status_data.get("weather", ""))
	if bool(status_data.get("is_rainy", false)):
		weather_line = "%s  ·  %s" % [weather_line, _text("雨天自动浇水", "Rain auto-waters")]
	var mine_warning := str(status_data.get("mine_warning", ""))
	if not mine_warning.is_empty():
		weather_line = "%s  ·  %s" % [_text("矿洞 B%d" % mine_floor, "Mine B%d" % mine_floor), mine_warning]
		var mine_elevator := str(status_data.get("mine_elevator", ""))
		if not mine_elevator.is_empty():
			weather_line = "%s  ·  %s" % [weather_line, mine_elevator]
	draw_string(ThemeDB.fallback_font, Vector2(18, 106), weather_line, HORIZONTAL_ALIGNMENT_LEFT, 462, _font_size(15), _assist_color(RAIN_COLOR) if bool(status_data.get("is_rainy", false)) else MUTED_TEXT_COLOR)
	draw_string(ThemeDB.fallback_font, Vector2(18, 126), str(status_data.get("schedule", "")), HORIZONTAL_ALIGNMENT_LEFT, 462, _font_size(15), MUTED_TEXT_COLOR)

	var gold := int(status_data.get("gold", 0))
	var used_slots := int(status_data.get("inventory_used_slots", 0))
	var slot_limit := int(status_data.get("inventory_slot_limit", 0))
	var seeds := int(status_data.get("seed_total", status_data.get("turnip_seeds", 0)))
	var crops := int(status_data.get("crop_total", status_data.get("inventory_turnips", 0)))
	var wood := int(status_data.get("wood", 0))
	var stone := int(status_data.get("stone", 0))
	var fiber := int(status_data.get("fiber", 0))
	var farming_level := int(status_data.get("farming_level", 0))
	var farming_xp := int(status_data.get("farming_xp", 0))
	var farming_xp_next := maxi(int(status_data.get("farming_xp_next", 1)), 1)
	var farming_progress := farming_xp % farming_xp_next
	var resource_line := _text("金币 %d  包 %d/%d  种 %d 作 %d  木%d 石%d 草%d  农业 Lv.%d %d/%d" % [gold, used_slots, slot_limit, seeds, crops, wood, stone, fiber, farming_level, farming_progress, farming_xp_next], "Gold %d  Bag %d/%d  Seeds %d Crops %d  W%d S%d F%d  Farm Lv.%d %d/%d" % [gold, used_slots, slot_limit, seeds, crops, wood, stone, fiber, farming_level, farming_progress, farming_xp_next])
	draw_string(ThemeDB.fallback_font, Vector2(18, 150), resource_line, HORIZONTAL_ALIGNMENT_LEFT, 462, _font_size(16), _assist_color(GOLD_COLOR))

	var use_key := str(status_data.get("use_key", "Space"))
	var inventory_key := str(status_data.get("inventory_key", "I"))
	var cycle_seed_key := str(status_data.get("cycle_seed_key", "T"))
	var selected_seed_name := str(status_data.get("selected_seed_name", ""))
	var selected_seed_count := int(status_data.get("selected_seed_count", 0))
	var tool_summary := str(status_data.get("tool_summary", ""))
	var hint_line := _text("%s 使用    %s 种子：%s x%d    %s 背包" % [use_key, cycle_seed_key, selected_seed_name, selected_seed_count, inventory_key], "%s Use    %s Seed: %s x%d    %s Bag" % [use_key, cycle_seed_key, selected_seed_name, selected_seed_count, inventory_key])
	if not tool_summary.is_empty():
		hint_line = "%s    %s" % [hint_line, tool_summary]
	draw_string(ThemeDB.fallback_font, Vector2(18, 182), hint_line, HORIZONTAL_ALIGNMENT_LEFT, 462, _font_size(15), MUTED_TEXT_COLOR)

	var message := str(status_data.get("status_message", ""))
	if not message.is_empty():
		draw_string(ThemeDB.fallback_font, Vector2(306, 142) if mine_floor > 0 else Vector2(306, 67), message, HORIZONTAL_ALIGNMENT_LEFT, 150, _font_size(16), TEXT_COLOR)

func _draw_stamina_bar() -> void:
	var stamina := int(status_data.get("stamina", 0))
	var max_stamina := maxi(int(status_data.get("max_stamina", 1)), 1)
	var bar_rect := Rect2(Vector2(18, 48), Vector2(270, 15))
	var fill_width := bar_rect.size.x * clampf(float(stamina) / float(max_stamina), 0.0, 1.0)

	draw_rect(bar_rect, BAR_BG_COLOR)
	draw_rect(Rect2(bar_rect.position, Vector2(fill_width, bar_rect.size.y)), _assist_color(STAMINA_COLOR))
	draw_rect(bar_rect, Color(0, 0, 0, 0.35), false, 1.0)
	draw_string(
		ThemeDB.fallback_font,
		bar_rect.position + Vector2(8, 14),
		_text("体力 %d/%d" % [stamina, max_stamina], "Stamina %d/%d" % [stamina, max_stamina]),
		HORIZONTAL_ALIGNMENT_LEFT,
		bar_rect.size.x,
		14,
		Color("182016")
	)
	var mine_floor := int(status_data.get("mine_floor", 0))
	if mine_floor <= 0:
		return
	var mine_health := int(status_data.get("mine_health", 0))
	var mine_max_health := maxi(int(status_data.get("mine_max_health", 1)), 1)
	var health_rect := Rect2(Vector2(18, 66), Vector2(270, 15))
	var health_fill := health_rect.size.x * clampf(float(mine_health) / float(mine_max_health), 0.0, 1.0)
	draw_rect(health_rect, BAR_BG_COLOR)
	draw_rect(Rect2(health_rect.position, Vector2(health_fill, health_rect.size.y)), _assist_color(MINE_HEALTH_COLOR))
	draw_rect(health_rect, Color(0, 0, 0, 0.35), false, 1.0)
	draw_string(
		ThemeDB.fallback_font,
		health_rect.position + Vector2(8, 13),
		_text("矿洞生命 %d/%d" % [mine_health, mine_max_health], "Mine Health %d/%d" % [mine_health, mine_max_health]),
		HORIZONTAL_ALIGNMENT_LEFT,
		health_rect.size.x,
		13,
		Color("241414")
	)

func _draw_mine_minimap() -> void:
	# 矿洞小地图只绘制已探索格子，未探索区域保持暗色背景。
	var mine_floor := int(status_data.get("mine_floor", 0))
	if mine_floor <= 0:
		return
	var data: Dictionary = status_data.get("mine_minimap", {})
	if data.is_empty():
		return
	var width := maxi(int(data.get("width", 0)), 1)
	var height := maxi(int(data.get("height", 0)), 1)
	var rect := Rect2(Vector2(306, 138), MINE_MINIMAP_SIZE)
	draw_rect(rect, _contrast_color(Color(0.025, 0.028, 0.03, 0.92)))
	draw_rect(rect, _assist_color(Color(0.36, 0.34, 0.27, 0.95)), false, 1.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, 14), _text("小地图", "Map"), HORIZONTAL_ALIGNMENT_LEFT, 70, _font_size(10), MUTED_TEXT_COLOR)
	var map_rect := Rect2(rect.position + Vector2(6, 18), rect.size - Vector2(12, 24))
	var cell_size := floorf(minf(map_rect.size.x / float(width), map_rect.size.y / float(height)))
	if cell_size <= 0.0:
		return
	var map_size := Vector2(cell_size * width, cell_size * height)
	var map_origin := map_rect.position + (map_rect.size - map_size) * 0.5
	_draw_minimap_cells(data.get("walls", []), map_origin, cell_size, Color(0.18, 0.18, 0.18, 0.95))
	_draw_minimap_cells(data.get("walkable", []), map_origin, cell_size, Color(0.50, 0.45, 0.35, 0.95))
	_draw_minimap_marker(data.get("exit", {}), map_origin, cell_size, Color("78b7f2"))
	_draw_minimap_marker(data.get("elevator", {}), map_origin, cell_size, Color("f1d86a"))
	_draw_minimap_marker(data.get("ladder", {}), map_origin, cell_size, Color("b98243"))
	_draw_minimap_marker(data.get("player", {}), map_origin, cell_size, Color("7bd88f"), 1.25)

func _draw_minimap_cells(cells: Variant, map_origin: Vector2, cell_size: float, color: Color) -> void:
	if typeof(cells) != TYPE_ARRAY:
		return
	for raw_cell in cells:
		if typeof(raw_cell) != TYPE_DICTIONARY:
			continue
		var cell: Dictionary = raw_cell
		var position := map_origin + Vector2(float(int(cell.get("x", 0))) * cell_size, float(int(cell.get("y", 0))) * cell_size)
		draw_rect(Rect2(position, Vector2(cell_size, cell_size)), _assist_color(color))

func _draw_minimap_marker(raw_cell: Variant, map_origin: Vector2, cell_size: float, color: Color, scale := 1.0) -> void:
	if typeof(raw_cell) != TYPE_DICTIONARY:
		return
	var cell: Dictionary = raw_cell
	if not cell.has("x") or not cell.has("y"):
		return
	var center := map_origin + Vector2((float(int(cell.get("x", 0))) + 0.5) * cell_size, (float(int(cell.get("y", 0))) + 0.5) * cell_size)
	draw_circle(center, maxf(cell_size * 0.45 * scale, 2.0), _assist_color(color))

func _draw_resource_line() -> void:
	var y := 150.0
	var gold := int(status_data.get("gold", 0))
	var seeds := int(status_data.get("seed_total", status_data.get("turnip_seeds", 0)))
	var crops := int(status_data.get("crop_total", status_data.get("inventory_turnips", 0)))
	var box := int(status_data.get("sell_box_total", status_data.get("sell_box_turnips", 0)))
	var income := int(status_data.get("last_income", 0))
	var wood := int(status_data.get("wood", 0))
	var stone := int(status_data.get("stone", 0))
	var fiber := int(status_data.get("fiber", 0))
	var used_slots := int(status_data.get("inventory_used_slots", 0))
	var slot_limit := int(status_data.get("inventory_slot_limit", 0))
	var farming_level := int(status_data.get("farming_level", 0))
	var farming_xp := int(status_data.get("farming_xp", 0))
	var farming_xp_next := maxi(int(status_data.get("farming_xp_next", 1)), 1)
	var farming_progress := farming_xp % farming_xp_next
	var line := _text(
		"金币 %d  包 %d/%d  种 %d 作 %d  木%d 石%d 草%d  农业 Lv.%d %d/%d" % [gold, used_slots, slot_limit, seeds, crops, wood, stone, fiber, farming_level, farming_progress, farming_xp_next],
		"Gold %d  Bag %d/%d  Seeds %d Crops %d  W%d S%d F%d  Farm Lv.%d %d/%d" % [gold, used_slots, slot_limit, seeds, crops, wood, stone, fiber, farming_level, farming_progress, farming_xp_next]
	)
	draw_string(ThemeDB.fallback_font, Vector2(18, y), line, HORIZONTAL_ALIGNMENT_LEFT, 462, _font_size(16), _assist_color(GOLD_COLOR))

func _draw_calendar_warning() -> void:
	var days_left_text := str(status_data.get("season_days_left", ""))
	var warning_text := str(status_data.get("season_warning", ""))
	var line := days_left_text
	if not warning_text.is_empty():
		line = "%s  ·  %s" % [days_left_text, warning_text]
	var color := Color("f0b35a") if not warning_text.is_empty() else MUTED_TEXT_COLOR
	draw_string(ThemeDB.fallback_font, Vector2(18, 88), line, HORIZONTAL_ALIGNMENT_LEFT, 430, _font_size(15), color)
	var weather_line := str(status_data.get("weather", ""))
	if bool(status_data.get("is_rainy", false)):
		weather_line = "%s  ·  %s" % [weather_line, _text("雨天自动浇水", "Rain auto-waters")]
	var mine_warning := str(status_data.get("mine_warning", ""))
	if not mine_warning.is_empty():
		weather_line = "%s  ·  %s" % [_text("矿洞 B%d" % int(status_data.get("mine_floor", 0)), "Mine B%d" % int(status_data.get("mine_floor", 0))), mine_warning]
	if not mine_warning.is_empty():
		var mine_elevator := str(status_data.get("mine_elevator", ""))
		if not mine_elevator.is_empty():
			weather_line = "%s  ·  %s" % [weather_line, mine_elevator]
	draw_string(ThemeDB.fallback_font, Vector2(18, 106), weather_line, HORIZONTAL_ALIGNMENT_LEFT, 462, _font_size(15), _assist_color(RAIN_COLOR) if bool(status_data.get("is_rainy", false)) else MUTED_TEXT_COLOR)
	var schedule_line := str(status_data.get("schedule", ""))
	var schedule_color := MUTED_TEXT_COLOR
	draw_string(ThemeDB.fallback_font, Vector2(18, 126), schedule_line, HORIZONTAL_ALIGNMENT_LEFT, 462, _font_size(15), schedule_color)
	var crab_pot_alert := str(status_data.get("crab_pot_alert", ""))
	if not crab_pot_alert.is_empty():
		var icon_rect := Rect2(Vector2(18, 132), Vector2(22, 18))
		_draw_crab_pot_icon(icon_rect, maxi(int(status_data.get("ready_crab_pot_total", 0)), 1))
		draw_string(ThemeDB.fallback_font, Vector2(46, 146), crab_pot_alert, HORIZONTAL_ALIGNMENT_LEFT, 434, _font_size(14), _assist_color(Color("8fd6c5")))

func _draw_hint_line() -> void:
	var placing_item := str(status_data.get("placing_item", ""))
	var inventory_key := str(status_data.get("inventory_key", "I"))
	var use_key := str(status_data.get("use_key", "Space"))
	var cycle_seed_key := str(status_data.get("cycle_seed_key", "T"))
	var selected_seed_name := str(status_data.get("selected_seed_name", ""))
	var selected_seed_count := int(status_data.get("selected_seed_count", 0))
	var cancel_place_key := str(status_data.get("cancel_place_key", "Q"))
	var rotate_place_key := str(status_data.get("rotate_place_key", "Z"))
	var placing_direction := str(status_data.get("placing_direction", ""))
	var tool_summary := str(status_data.get("tool_summary", ""))
	if not placing_item.is_empty():
		var place_line := _text(
			"%s 放置%s %s    %s 旋转    %s 取消" % [use_key, placing_item, placing_direction, rotate_place_key, cancel_place_key],
			"%s Place %s %s    %s Rotate    %s Cancel" % [use_key, placing_item, placing_direction, rotate_place_key, cancel_place_key]
		)
		draw_string(ThemeDB.fallback_font, Vector2(18, 182), place_line, HORIZONTAL_ALIGNMENT_LEFT, 462, _font_size(15), MUTED_TEXT_COLOR)
		return

	var line := _text(
		"%s 使用    %s 种子：%s x%d    %s 背包" % [use_key, cycle_seed_key, selected_seed_name, selected_seed_count, inventory_key],
		"%s Use    %s Seed: %s x%d    %s Bag" % [use_key, cycle_seed_key, selected_seed_name, selected_seed_count, inventory_key]
	)
	if not tool_summary.is_empty():
		line = "%s    %s" % [line, tool_summary]
	draw_string(ThemeDB.fallback_font, Vector2(18, 182), line, HORIZONTAL_ALIGNMENT_LEFT, 462, _font_size(15), MUTED_TEXT_COLOR)

func _draw_message() -> void:
	var message := str(status_data.get("status_message", ""))
	if message.is_empty():
		return

	var message_position := Vector2(306, 142) if int(status_data.get("mine_floor", 0)) > 0 else Vector2(306, 67)
	draw_string(ThemeDB.fallback_font, message_position, message, HORIZONTAL_ALIGNMENT_LEFT, 150, _font_size(16), TEXT_COLOR)

func _draw_board_tracker() -> void:
	var tracker: Dictionary = status_data.get("board_tracker", {})
	if tracker.is_empty():
		return

	var completed := bool(tracker.get("completed", false))
	var rect := Rect2(Vector2(PANEL_SIZE.x + 12, 0), Vector2(TRACKER_SIZE.x, 42.0) if completed else TRACKER_SIZE)
	draw_rect(rect, _contrast_color(Color(0.08, 0.09, 0.08, 0.84)))
	draw_rect(rect, _assist_color(BORDER_COLOR), false, 2.0)
	if completed:
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(14, 26), _text("公告板委托已完成", "Board commission complete"), HORIZONTAL_ALIGNMENT_LEFT, 190, _font_size(16), _assist_color(COMPLETE_COLOR))
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(204, 26), str(tracker.get("deadline", "")), HORIZONTAL_ALIGNMENT_RIGHT, 82, _font_size(13), _assist_color(Color("f1d86a")))
		return

	draw_string(ThemeDB.fallback_font, rect.position + Vector2(14, 24), _text("追踪：公告板", "Tracked: Board"), HORIZONTAL_ALIGNMENT_LEFT, 150, _font_size(16), _assist_color(BORDER_COLOR))
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(160, 24), str(tracker.get("deadline", "")), HORIZONTAL_ALIGNMENT_RIGHT, 126, _font_size(13), _assist_color(Color("f1d86a")))
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(14, 50), str(tracker.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, 270, _font_size(16), TEXT_COLOR)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(14, 74), str(tracker.get("progress", "")), HORIZONTAL_ALIGNMENT_LEFT, 270, _font_size(13), MUTED_TEXT_COLOR)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(14, 96), str(tracker.get("reward", "")), HORIZONTAL_ALIGNMENT_LEFT, 270, _font_size(12), _assist_color(GOLD_COLOR))

func _draw_crab_pot_icon(rect: Rect2, ready_count: int) -> void:
	var pulse := 0.55 + 0.45 * sin(float(Time.get_ticks_msec()) / 260.0)
	var body_rect := Rect2(rect.position + Vector2(3, 6), Vector2(16, 10))
	var lid_rect := Rect2(rect.position + Vector2(5, 3), Vector2(12, 4))
	draw_rect(body_rect, _assist_color(Color("6b4a2f")), true)
	draw_rect(body_rect, _assist_color(Color("d0a15a")), false, 1.2)
	draw_rect(lid_rect, _assist_color(Color("9b6a3c")), true)
	draw_line(body_rect.position + Vector2(2, 2), body_rect.end - Vector2(2, 2), _assist_color(Color("2f2117")), 1.0)
	draw_line(Vector2(body_rect.end.x - 2, body_rect.position.y + 2), Vector2(body_rect.position.x + 2, body_rect.end.y - 2), _assist_color(Color("2f2117")), 1.0)
	var glow_color := _assist_color(Color("fff3b0"))
	glow_color.a = 0.18 + pulse * 0.24
	draw_arc(rect.get_center(), 14.0 + pulse * 3.0, 0.0, TAU, 24, glow_color, 1.4, true)
	if ready_count > 1:
		draw_circle(rect.position + Vector2(18, 4), 5.0, _assist_color(Color("fff3b0")))
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(15, 8), str(mini(ready_count, 9)), HORIZONTAL_ALIGNMENT_CENTER, 8, _font_size(8), Color("3a2a1d"))

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en

func _font_size(base_size: int) -> int:
	return int(round(float(base_size) * font_scale))

func _contrast_color(color: Color) -> Color:
	var adjusted := color
	adjusted.r = clampf((adjusted.r - 0.5) * contrast_scale + 0.5, 0.0, 1.0)
	adjusted.g = clampf((adjusted.g - 0.5) * contrast_scale + 0.5, 0.0, 1.0)
	adjusted.b = clampf((adjusted.b - 0.5) * contrast_scale + 0.5, 0.0, 1.0)
	return adjusted

func _assist_color(color: Color) -> Color:
	var adjusted := _contrast_color(color)
	if colorblind_mode == 1:
		var luminance := adjusted.get_luminance()
		adjusted.g = clampf(maxf(adjusted.g, luminance * 0.85), 0.0, 1.0)
		adjusted.b = clampf(maxf(adjusted.b, luminance * 0.72), 0.0, 1.0)
	elif colorblind_mode == 2:
		var luminance := adjusted.get_luminance()
		adjusted.r = clampf(maxf(adjusted.r, luminance * 0.9), 0.0, 1.0)
		adjusted.g = clampf(maxf(adjusted.g, luminance * 0.78), 0.0, 1.0)
	return adjusted
