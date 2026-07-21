class_name FestivalActivityPanel
extends Control

signal option_selected(option_id: String)
signal close_requested

const PANEL_SIZE := Vector2(610, 470)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.30)
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.96)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.82, 0.84, 0.78, 1.0)
const REWARD_COLOR := Color("f1d86a")
const BUTTON_COLOR := Color("5d3b22")
const BUTTON_HOVER_COLOR := Color("7a4c27")
const DISABLED_COLOR := Color(0.25, 0.25, 0.23, 0.9)

var language := "zh"
var festival_data := {}
var options: Array[Dictionary] = []
var hovered_button := ""
var hovered_option_id := ""
var option_rows: Array[Dictionary] = []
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
	contrast_scale = clampf(next_contrast_scale, 0.85, 1.6)
	colorblind_mode = next_colorblind_mode
	queue_redraw()

func set_activity_data(next_data: Dictionary) -> void:
	festival_data = next_data.duplicate(true)
	options.clear()
	for raw_option in next_data.get("options", []):
		if typeof(raw_option) == TYPE_DICTIONARY:
			options.append((raw_option as Dictionary).duplicate(true))
	queue_redraw()

func open_panel() -> void:
	visible = true
	hovered_button = ""
	hovered_option_id = ""
	queue_redraw()

func close_panel() -> void:
	visible = false
	hovered_button = ""
	hovered_option_id = ""
	queue_redraw()

func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), OVERLAY_COLOR)
	var panel_rect := _get_panel_rect()
	draw_rect(panel_rect, PANEL_COLOR)
	draw_rect(panel_rect, BORDER_COLOR, false, 3.0)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 38), str(festival_data.get("title", "")), HORIZONTAL_ALIGNMENT_LEFT, 360, 25, BORDER_COLOR)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 66), str(festival_data.get("subtitle", "")), HORIZONTAL_ALIGNMENT_LEFT, 470, 15, MUTED_TEXT_COLOR)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 94), str(festival_data.get("summary", "")), HORIZONTAL_ALIGNMENT_LEFT, 540, 15, TEXT_COLOR)
	_draw_score_hint(panel_rect)
	_draw_options(panel_rect)
	_draw_buttons(panel_rect)

func _draw_score_hint(panel_rect: Rect2) -> void:
	var hint_rect := Rect2(panel_rect.position + Vector2(24, 124), Vector2(panel_rect.size.x - 48, 48))
	draw_rect(hint_rect, Color(0.13, 0.11, 0.08, 0.90))
	draw_rect(hint_rect, Color(0.33, 0.30, 0.22), false, 1.0)
	draw_string(ThemeDB.fallback_font, hint_rect.position + Vector2(14, 21), _text("评分", "Score"), HORIZONTAL_ALIGNMENT_LEFT, 56, 15, REWARD_COLOR)
	draw_string(ThemeDB.fallback_font, hint_rect.position + Vector2(78, 21), str(festival_data.get("score_hint", "")), HORIZONTAL_ALIGNMENT_LEFT, hint_rect.size.x - 92, 15, MUTED_TEXT_COLOR)
	draw_string(ThemeDB.fallback_font, hint_rect.position + Vector2(14, 40), str(festival_data.get("base_reward", "")), HORIZONTAL_ALIGNMENT_LEFT, hint_rect.size.x - 28, 13, REWARD_COLOR)

func _draw_options(panel_rect: Rect2) -> void:
	option_rows.clear()
	if options.is_empty():
		draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(30, 218), _text("今天没有可提交项目。", "No entries available today."), HORIZONTAL_ALIGNMENT_LEFT, 320, 17, MUTED_TEXT_COLOR)
		return
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 198), _text("选择活动项目", "Choose Activity Entry"), HORIZONTAL_ALIGNMENT_LEFT, 260, 17, BORDER_COLOR)
	for index in range(mini(options.size(), 4)):
		var option := options[index]
		var option_id := str(option.get("id", ""))
		var enabled := bool(option.get("enabled", true))
		var row_rect := Rect2(panel_rect.position + Vector2(24, 222 + index * 54), Vector2(panel_rect.size.x - 48, 46))
		var row_color := Color(0.15, 0.13, 0.09, 0.95)
		if not enabled:
			row_color = Color(0.10, 0.10, 0.09, 0.72)
		elif hovered_option_id == option_id:
			row_color = Color(0.20, 0.16, 0.10, 0.98)
		draw_rect(row_rect, row_color)
		draw_rect(row_rect, BORDER_COLOR if enabled else Color(0.30, 0.30, 0.28), false, 1.0)
		draw_string(ThemeDB.fallback_font, row_rect.position + Vector2(14, 19), str(option.get("label", "")), HORIZONTAL_ALIGNMENT_LEFT, 230, 16, TEXT_COLOR if enabled else MUTED_TEXT_COLOR)
		draw_string(ThemeDB.fallback_font, row_rect.position + Vector2(14, 38), str(option.get("detail", "")), HORIZONTAL_ALIGNMENT_LEFT, 320, 12, MUTED_TEXT_COLOR)
		draw_string(ThemeDB.fallback_font, row_rect.position + Vector2(row_rect.size.x - 166, 20), str(option.get("score_text", "")), HORIZONTAL_ALIGNMENT_RIGHT, 150, 15, REWARD_COLOR if enabled else MUTED_TEXT_COLOR)
		option_rows.append({"id": option_id, "rect": row_rect, "enabled": enabled})

func _draw_buttons(panel_rect: Rect2) -> void:
	_draw_button(_button_rect(panel_rect, "close"), _text("稍后再说", "Later"), "close", true)

func _draw_button(rect: Rect2, label: String, button_id: String, enabled: bool) -> void:
	var color := DISABLED_COLOR if not enabled else BUTTON_HOVER_COLOR if hovered_button == button_id else BUTTON_COLOR
	draw_rect(rect, color)
	draw_rect(rect, BORDER_COLOR if enabled else DISABLED_COLOR, false, 1.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, 25), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 16, 17, TEXT_COLOR)

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		_update_hover((event as InputEventMouseMotion).position)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_position := (event as InputEventMouseButton).position
		for row in option_rows:
			var row_data: Dictionary = row
			var rect: Rect2 = row_data.get("rect", Rect2())
			if bool(row_data.get("enabled", false)) and rect.has_point(mouse_position):
				option_selected.emit(str(row_data.get("id", "")))
				accept_event()
				return
		if _button_rect(_get_panel_rect(), "close").has_point(mouse_position):
			close_requested.emit()
			accept_event()
			return

func _update_hover(mouse_position: Vector2) -> void:
	var next_hovered_button := ""
	var next_hovered_option := ""
	if _button_rect(_get_panel_rect(), "close").has_point(mouse_position):
		next_hovered_button = "close"
	for row in option_rows:
		var row_data: Dictionary = row
		var rect: Rect2 = row_data.get("rect", Rect2())
		if bool(row_data.get("enabled", false)) and rect.has_point(mouse_position):
			next_hovered_option = str(row_data.get("id", ""))
	if next_hovered_button != hovered_button or next_hovered_option != hovered_option_id:
		hovered_button = next_hovered_button
		hovered_option_id = next_hovered_option
		queue_redraw()

func _get_panel_rect() -> Rect2:
	return Rect2((get_viewport_rect().size - PANEL_SIZE) * 0.5, PANEL_SIZE)

func _button_rect(panel_rect: Rect2, button_id: String) -> Rect2:
	match button_id:
		"close":
			return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 166, panel_rect.size.y - 62), Vector2(132, 40))
		_:
			return Rect2()

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en
