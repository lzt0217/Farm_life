class_name ArtisanInputPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

signal input_selected(input_item_id: String)
signal close_requested

const PANEL_SIZE := Vector2(640, 480)
const PANEL_COLOR := Color(0.075, 0.085, 0.075, 0.97)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.38)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color("f5f2e8")
const MUTED_TEXT_COLOR := Color("aeb4a7")
const ROW_COLOR := Color("20251f")
const ROW_ALT_COLOR := Color("191d18")
const ROW_HOVER_COLOR := Color("354032")
const ROW_HEIGHT := 52.0

var language := "zh"
var station_id := ""
var station_name := ""
var options: Array[Dictionary] = []
var row_rects: Array[Dictionary] = []
var selected_index := 0
var hover_index := -1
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

func set_panel_data(data: Dictionary) -> void:
	station_id = str(data.get("station_id", ""))
	station_name = str(data.get("station_name", station_id))
	options.clear()
	for raw_option in data.get("options", []):
		if typeof(raw_option) == TYPE_DICTIONARY:
			options.append((raw_option as Dictionary).duplicate(true))
	selected_index = clampi(selected_index, 0, maxi(options.size() - 1, 0))
	hover_index = -1
	queue_redraw()

func open_panel() -> void:
	visible = true
	selected_index = clampi(selected_index, 0, maxi(options.size() - 1, 0))
	queue_redraw()

func close_panel() -> void:
	visible = false
	row_rects.clear()
	hover_index = -1
	queue_redraw()

func handle_key_event(event: InputEvent) -> bool:
	if not visible or not event.is_pressed() or event.is_echo():
		return false
	if event.is_action_pressed("ui_up"):
		selected_index = maxi(selected_index - 1, 0)
		queue_redraw()
		return true
	if event.is_action_pressed("ui_down"):
		selected_index = mini(selected_index + 1, maxi(options.size() - 1, 0))
		queue_redraw()
		return true
	if event.is_action_pressed("ui_accept") and not options.is_empty():
		input_selected.emit(str(options[selected_index].get("input_item", "")))
		return true
	return false

func _draw() -> void:
	if not visible:
		return
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), OVERLAY_COLOR)
	var panel_rect := _panel_rect(viewport_size)
	UI_THEME.draw_panel(self, panel_rect, PANEL_COLOR, BORDER_COLOR, contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 34), _text("选择加工原料", "Choose Ingredient"), panel_rect.size.x - 100, 23, _accent(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 61), station_name, panel_rect.size.x - 100, 15, _muted(), font_scale)
	_draw_close_button(panel_rect)
	_draw_rows(panel_rect)

func _draw_rows(panel_rect: Rect2) -> void:
	row_rects.clear()
	if options.is_empty():
		UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 132), _text("背包里没有可加工原料", "No suitable ingredients in your bag"), panel_rect.size.x - 48, 17, _muted(), font_scale, HORIZONTAL_ALIGNMENT_CENTER)
		return
	for index in range(options.size()):
		var option: Dictionary = options[index]
		var row_rect := Rect2(panel_rect.position + Vector2(24, 82 + index * ROW_HEIGHT), Vector2(panel_rect.size.x - 48, ROW_HEIGHT - 6))
		row_rects.append({"index": index, "input_item": str(option.get("input_item", "")), "rect": row_rect})
		var row_color := ROW_HOVER_COLOR if index == hover_index or index == selected_index else (ROW_COLOR if index % 2 == 0 else ROW_ALT_COLOR)
		UI_THEME.draw_list_row(self, row_rect, row_color, BORDER_COLOR, contrast_scale, colorblind_mode)
		_draw_station_icon(row_rect.position + Vector2(24, 23))
		var recipe_line := "%s  ->  %s" % [str(option.get("input_name", "")), str(option.get("output_name", ""))]
		UI_THEME.draw_label(self, row_rect.position + Vector2(48, 20), recipe_line, row_rect.size.x - 190, 16, TEXT_COLOR, font_scale)
		var detail := _text("库存 %d · %d 天" % [int(option.get("count", 0)), int(option.get("days", 1))], "Stock %d · %d day(s)" % [int(option.get("count", 0)), int(option.get("days", 1))])
		UI_THEME.draw_label(self, row_rect.position + Vector2(48, 39), detail, row_rect.size.x - 190, 13, _muted(), font_scale)
		UI_THEME.draw_label(self, row_rect.position + Vector2(row_rect.size.x - 126, 29), "%dG" % int(option.get("sell_price", 0)), 104, 17, _accent(Color("f1d86a")), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)

func _draw_station_icon(center: Vector2) -> void:
	var color := Color("9fbd68")
	match station_id:
		"cheese_press":
			color = Color("e8c96b")
		"loom":
			color = Color("d8e1d0")
		"fish_smoker":
			color = Color("75a9bc")
	draw_circle(center, 13, Color("3c2c25"))
	draw_circle(center, 10, _accent(color))
	draw_circle(center + Vector2(-3, -3), 2, Color(1, 1, 1, 0.45))

func _draw_close_button(panel_rect: Rect2) -> void:
	var rect := _close_rect(panel_rect)
	UI_THEME.draw_list_row(self, rect, Color("3b3026"), BORDER_COLOR, contrast_scale, colorblind_mode)
	var center := rect.get_center()
	draw_line(center + Vector2(-6, -6), center + Vector2(6, 6), TEXT_COLOR, 2.0)
	draw_line(center + Vector2(6, -6), center + Vector2(-6, 6), TEXT_COLOR, 2.0)

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		hover_index = -1
		for row in row_rects:
			if (row.get("rect", Rect2()) as Rect2).has_point((event as InputEventMouseMotion).position):
				hover_index = int(row.get("index", -1))
				break
		queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var position := (event as InputEventMouseButton).position
		var panel_rect := _panel_rect(get_viewport_rect().size)
		if _close_rect(panel_rect).has_point(position):
			close_requested.emit()
			accept_event()
			return
		for row in row_rects:
			if (row.get("rect", Rect2()) as Rect2).has_point(position):
				input_selected.emit(str(row.get("input_item", "")))
				accept_event()
				return
		accept_event()

func _panel_rect(viewport_size: Vector2) -> Rect2:
	var size := Vector2(minf(PANEL_SIZE.x, viewport_size.x - 32.0), minf(PANEL_SIZE.y, viewport_size.y - 32.0))
	return Rect2((viewport_size - size) * 0.5, size)

func _close_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 58, 18), Vector2(34, 30))

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en

func _accent(color: Color) -> Color:
	return UI_THEME.assist_color(color, contrast_scale, colorblind_mode)

func _muted() -> Color:
	return UI_THEME.contrast_color(MUTED_TEXT_COLOR, contrast_scale)
