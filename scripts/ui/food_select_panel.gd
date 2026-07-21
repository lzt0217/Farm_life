class_name FoodSelectPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

# 料理选择面板只展示可食用料理并发出选择请求，真正的扣除和体力恢复由 FarmScene 处理。
signal food_selected(item_id: String)
signal close_requested

const PANEL_SIZE := Vector2(520, 310)
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.95)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.34)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.72, 0.74, 0.68, 1.0)
const ROW_COLOR := Color(0.14, 0.16, 0.13, 0.94)
const ROW_ALT_COLOR := Color(0.10, 0.12, 0.10, 0.94)
const BUTTON_COLOR := Color("5d3b22")
const ROW_HEIGHT := 58.0

var language := "zh"
var foods: Array[Dictionary] = []
var row_rects: Array[Dictionary] = []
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

func set_foods(next_foods: Array) -> void:
	foods.clear()
	for food in next_foods:
		if typeof(food) == TYPE_DICTIONARY:
			foods.append((food as Dictionary).duplicate(true))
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
	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 34), _text("选择料理", "Choose Food"), -1, 24, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 60), _text("点击一份料理食用。", "Click a meal to eat it."), 340, 15, _muted_color(), font_scale)
	_draw_close_button(panel_rect)
	_draw_food_rows(panel_rect)

func _draw_close_button(panel_rect: Rect2) -> void:
	var close_rect := _get_close_rect(panel_rect)
	UI_THEME.draw_button(self, close_rect, _text("关闭", "Close"), BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 15, Vector2(8, 22))

func _draw_food_rows(panel_rect: Rect2) -> void:
	row_rects.clear()
	if foods.is_empty():
		UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 142), _text("背包里没有可食用料理。", "No edible food in your bag."), panel_rect.size.x - 44, 17, _muted_color(), font_scale, HORIZONTAL_ALIGNMENT_CENTER)
		return

	for index in range(foods.size()):
		var food: Dictionary = foods[index]
		var row_rect := Rect2(panel_rect.position + Vector2(22, 88 + index * ROW_HEIGHT), Vector2(panel_rect.size.x - 44, ROW_HEIGHT - 8))
		row_rects.append({"item_id": str(food.get("id", "")), "rect": row_rect})
		UI_THEME.draw_list_row(self, row_rect, ROW_COLOR if index % 2 == 0 else ROW_ALT_COLOR, BORDER_COLOR, contrast_scale, colorblind_mode)
		_draw_food_icon(str(food.get("id", "")), row_rect)
		UI_THEME.draw_label(self, row_rect.position + Vector2(52, 22), str(food.get("name", "")), 180, 17, TEXT_COLOR, font_scale)
		UI_THEME.draw_label(self, row_rect.position + Vector2(52, 44), str(food.get("effect", "")), 300, 14, _muted_color(), font_scale)
		UI_THEME.draw_label(self, row_rect.position + Vector2(row_rect.size.x - 88, 31), "x%d" % int(food.get("count", 0)), 70, 16, TEXT_COLOR, font_scale, HORIZONTAL_ALIGNMENT_RIGHT)

func _draw_food_icon(item_id: String, row_rect: Rect2) -> void:
	var center := row_rect.position + Vector2(27, 27)
	match item_id:
		"field_salad":
			draw_circle(center, 15, Color("425c35"))
			draw_circle(center + Vector2(-5, -4), 5, Color("8fd46b"))
			draw_circle(center + Vector2(5, 3), 5, Color("d986df"))
		"root_stew":
			draw_circle(center, 15, Color("73452d"))
			draw_circle(center + Vector2(-4, -4), 4, Color("d0a96a"))
			draw_circle(center + Vector2(5, 2), 4, Color("e08b54"))
		"berry_tart":
			draw_circle(center, 15, Color("c5914a"))
			draw_circle(center + Vector2(-4, -4), 4, Color("d94f5f"))
			draw_circle(center + Vector2(5, -2), 4, Color("d94f5f"))
		"fish_skewer", "fish_skewer_silver", "fish_skewer_gold":
			draw_line(center + Vector2(-13, 11), center + Vector2(13, -12), Color("d9a45f"), 4.0)
			draw_set_transform(center + Vector2(-3, -1), 0.0, Vector2(1.35, 0.72))
			draw_circle(Vector2.ZERO, 7.0, Color("d68b5a"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"rain_trout_soup", "rain_trout_soup_silver", "rain_trout_soup_gold":
			draw_circle(center, 15, Color("5d8cb8"))
			draw_circle(center + Vector2(-5, -4), 4, Color("f2d6a3"))
			draw_circle(center + Vector2(6, 1), 4, Color("6fa7d8"))
		_:
			draw_circle(center, 14, Color("f1d86a"))

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_event := event as InputEventMouseButton
		var panel_rect := _get_panel_rect()
		if _get_close_rect(panel_rect).has_point(mouse_event.position):
			close_requested.emit()
			accept_event()
			return
		for row: Dictionary in row_rects:
			var row_rect: Rect2 = row.get("rect", Rect2())
			if row_rect.has_point(mouse_event.position):
				food_selected.emit(str(row.get("item_id", "")))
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
