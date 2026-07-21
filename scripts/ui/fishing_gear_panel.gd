class_name FishingGearPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

# 钓具面板只负责选择当前鱼饵和当前装备浮标，具体背包数量与钓鱼效果由 FarmScene 管理。
signal bait_selected(bait_id: String)
signal tackle_selected(tackle_id: String)
signal close_requested

const PANEL_SIZE := Vector2(560, 660)
const PANEL_COLOR := Color(0.07, 0.09, 0.10, 0.96)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.34)
const BORDER_COLOR := Color("7fb7d3")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.70, 0.76, 0.78, 1.0)
const ROW_COLOR := Color(0.12, 0.16, 0.17, 0.94)
const ROW_ALT_COLOR := Color(0.09, 0.12, 0.13, 0.94)
const SELECTED_COLOR := Color(0.16, 0.29, 0.24, 0.96)
const DISABLED_COLOR := Color(0.11, 0.11, 0.11, 0.82)
const BUTTON_COLOR := Color("28546a")
const ROW_HEIGHT := 60.0

var language := "zh"
var gear_data := {}
var row_rects: Array[Dictionary] = []
var close_rect := Rect2()
var font_scale := 1.0
var contrast_scale := 1.0
var colorblind_mode := 0

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func set_language(next_language: String) -> void:
	language = next_language
	queue_redraw()

func set_accessibility_preferences(next_font_scale: float, next_contrast_scale := 1.0, next_colorblind_mode := 0) -> void:
	font_scale = clampf(next_font_scale, 0.85, 1.25)
	contrast_scale = clampf(next_contrast_scale, 0.9, 1.4)
	colorblind_mode = clampi(next_colorblind_mode, 0, 2)
	queue_redraw()

func set_gear_data(next_data: Dictionary) -> void:
	gear_data = next_data.duplicate(true)
	queue_redraw()

func open_panel() -> void:
	visible = true
	queue_redraw()

func close_panel() -> void:
	visible = false
	row_rects.clear()
	queue_redraw()

func _draw() -> void:
	if not visible:
		return

	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), OVERLAY_COLOR)
	var panel_rect := _get_panel_rect()
	UI_THEME.draw_panel(self, panel_rect, PANEL_COLOR, BORDER_COLOR, contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 34), _text("鱼饵与浮标", "Bait & Tackle"), -1, 24, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 60), _text("鱼饵槽决定抛竿消耗哪种鱼饵；鱼竿同一时间只能装备一个浮标。", "The bait slot decides which bait is consumed; the rod equips one bobber at a time."), panel_rect.size.x - 144, 15, _muted_color(), font_scale)
	close_rect = _get_close_rect(panel_rect)
	UI_THEME.draw_button(self, close_rect, _text("关闭", "Close"), BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 15, Vector2(8, 22))
	_draw_bait_rows(panel_rect)
	_draw_tackle_rows(panel_rect)

func _draw_bait_rows(panel_rect: Rect2) -> void:
	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 100), _text("鱼饵槽", "Bait Slot"), 180, 17, _accent_color(BORDER_COLOR), font_scale)
	var bait_rows: Array = gear_data.get("bait_options", [])
	for index in range(bait_rows.size()):
		var row: Dictionary = bait_rows[index]
		var row_rect := Rect2(panel_rect.position + Vector2(22, 126 + index * ROW_HEIGHT), Vector2(panel_rect.size.x - 44, ROW_HEIGHT - 8))
		row_rects.append({"type": "bait", "bait_id": str(row.get("id", "")), "rect": row_rect, "unlocked": bool(row.get("unlocked", true))})
		_draw_option_row(row_rect, row, index)

func _draw_tackle_rows(panel_rect: Rect2) -> void:
	# 鱼饵类型会继续扩展，浮标区根据鱼饵行数动态下移，避免行数变化时重叠。
	var bait_rows: Array = gear_data.get("bait_options", [])
	var tackle_title_y := 126.0 + float(bait_rows.size()) * ROW_HEIGHT + 8.0
	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, tackle_title_y), _text("浮标槽", "Bobber Slot"), 180, 17, _accent_color(BORDER_COLOR), font_scale)
	var tackle_rows: Array = gear_data.get("tackle_options", [])
	for index in range(tackle_rows.size()):
		var row: Dictionary = tackle_rows[index]
		var row_rect := Rect2(panel_rect.position + Vector2(22, tackle_title_y + 26.0 + index * ROW_HEIGHT), Vector2(panel_rect.size.x - 44, ROW_HEIGHT - 8))
		row_rects.append({"type": "tackle", "tackle_id": str(row.get("id", "")), "rect": row_rect, "unlocked": bool(row.get("unlocked", true))})
		_draw_option_row(row_rect, row, index)

func _draw_option_row(row_rect: Rect2, row: Dictionary, index: int) -> void:
	var unlocked := bool(row.get("unlocked", true))
	var selected := bool(row.get("selected", false))
	var fill := SELECTED_COLOR if selected else ROW_COLOR if index % 2 == 0 else ROW_ALT_COLOR
	if not unlocked:
		fill = DISABLED_COLOR
	UI_THEME.draw_list_row(self, row_rect, fill, BORDER_COLOR if selected else Color(0.28, 0.36, 0.38), contrast_scale, colorblind_mode)
	_draw_icon(str(row.get("id", "")), row_rect.position + Vector2(27, 26), selected, unlocked)
	UI_THEME.draw_label(self, row_rect.position + Vector2(56, 22), str(row.get("name", "")), 180, 17, TEXT_COLOR if unlocked else _muted_color(), font_scale)
	UI_THEME.draw_label(self, row_rect.position + Vector2(56, 43), str(row.get("detail", "")), 330, 13, _muted_color(), font_scale)
	var status_text := str(row.get("status", ""))
	var badge := _text("已装备", "Equipped") if selected else _text("选择", "Choose") if unlocked else status_text if not status_text.is_empty() else _text("未拥有", "Missing")
	if row.has("count") and int(row.get("count", 0)) > 0:
		badge = "%s  x%d" % [badge, int(row.get("count", 0))]
	UI_THEME.draw_badge(self, Rect2(row_rect.position + Vector2(row_rect.size.x - 104, 15), Vector2(86, 24)), badge, BORDER_COLOR if unlocked else MUTED_TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 12)

func _draw_icon(item_id: String, center: Vector2, selected: bool, unlocked: bool) -> void:
	var base_color := _accent_color(BORDER_COLOR) if unlocked else _muted_color()
	if item_id.is_empty() or item_id == "none":
		draw_circle(center, 15, Color(base_color.r, base_color.g, base_color.b, 0.14))
		draw_line(center + Vector2(-8, 8), center + Vector2(8, -8), base_color, 2.0)
		return
	if item_id.contains("bait_magnet"):
		draw_arc(center + Vector2(0, 1), 12.0, PI * 0.15, PI * 0.85, 18, Color("d85050") if unlocked else Color("4a4540"), 4.0)
		draw_arc(center + Vector2(0, 1), 12.0, PI * 1.15, PI * 1.85, 18, Color("6fb5ff") if unlocked else Color("4a4540"), 4.0)
		draw_circle(center + Vector2(-9, 6), 3.0, Color("f1d86a") if selected else Color("c8c8c8"))
		draw_circle(center + Vector2(9, 6), 3.0, Color("f1d86a") if selected else Color("c8c8c8"))
		return
	if item_id.contains("bait_advanced"):
		draw_line(center + Vector2(-11, 10), center + Vector2(10, -12), Color("8b6ee8") if unlocked else Color("45403c"), 5.0)
		draw_circle(center + Vector2(-10, 10), 5.0, Color("63c5d8") if unlocked else Color("77706a"))
		draw_circle(center + Vector2(10, -12), 4.0, Color("f1d86a") if selected else Color("bda7f4"))
		return
	if item_id.contains("bait"):
		draw_line(center + Vector2(-10, 10), center + Vector2(10, -12), Color("e7c16a") if unlocked else Color("45403c"), 5.0)
		draw_circle(center + Vector2(-10, 10), 5.0, Color("d88b5a") if unlocked else Color("77706a"))
		draw_circle(center + Vector2(10, -12), 4.0, Color("f0d27f") if unlocked else Color("77706a"))
		return
	if item_id.contains("treasure"):
		draw_rect(Rect2(center - Vector2(13, 9), Vector2(26, 18)), Color("8f6232") if unlocked else Color("4a4540"))
		draw_rect(Rect2(center - Vector2(10, 5), Vector2(20, 10)), Color("d8b15f") if selected else Color("a47a42"))
		return
	if item_id.contains("steady"):
		draw_circle(center, 14, Color("486b7c") if unlocked else Color("3a3a3a"))
		draw_line(center + Vector2(-8, 0), center + Vector2(8, 0), Color("d8f0f4"), 2.0)
		return
	draw_circle(center, 14, Color("b96d42") if unlocked else Color("45403c"))
	draw_circle(center, 7, Color("f1d6a0") if unlocked else Color("77706a"))

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_event := event as InputEventMouseButton
		if close_rect.has_point(mouse_event.position):
			close_requested.emit()
			accept_event()
			return
		for row: Dictionary in row_rects:
			var row_rect: Rect2 = row.get("rect", Rect2())
			if not row_rect.has_point(mouse_event.position):
				continue
			if str(row.get("type", "")) == "bait":
				if bool(row.get("unlocked", true)):
					bait_selected.emit(str(row.get("bait_id", "")))
			elif bool(row.get("unlocked", true)):
				tackle_selected.emit(str(row.get("tackle_id", "")))
			accept_event()
			return
		accept_event()

func _get_panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	return Rect2((viewport_size - PANEL_SIZE) * 0.5, PANEL_SIZE)

func _get_close_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 104, 18), Vector2(78, 30))

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en

func _accent_color(color: Color) -> Color:
	return UI_THEME.assist_color(color, contrast_scale, colorblind_mode)

func _muted_color() -> Color:
	return UI_THEME.contrast_color(MUTED_TEXT_COLOR, contrast_scale)
