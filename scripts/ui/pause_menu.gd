class_name PauseMenu
extends Control

# 暂停菜单只发出按钮意图，具体保存、读档和场景切换由 FarmScene 处理。
signal resume_requested
signal save_requested
signal load_requested
signal settings_requested
signal title_requested

const PANEL_SIZE := Vector2(340, 330)
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.92)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.48)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.82, 0.84, 0.78, 1.0)
const BUTTON_COLOR := Color("5d3b22")
const BUTTON_HOVER_COLOR := Color("7a4c27")

var language := "zh"
var buttons := []
var hovered_index := -1

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_buttons()
	queue_redraw()

func set_language(next_language: String) -> void:
	language = next_language
	_build_buttons()
	queue_redraw()

func open_menu() -> void:
	visible = true
	hovered_index = -1
	queue_redraw()

func close_menu() -> void:
	visible = false
	hovered_index = -1
	queue_redraw()

func _draw() -> void:
	if not visible:
		return

	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), OVERLAY_COLOR)
	var panel_rect := _get_panel_rect()
	draw_rect(panel_rect, PANEL_COLOR)
	draw_rect(panel_rect, BORDER_COLOR, false, 3.0)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 38), _text("暂停", "Paused"), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, BORDER_COLOR)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 64), _text("今天先喘口气。", "Take a small breath."), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, MUTED_TEXT_COLOR)

	for index in range(buttons.size()):
		_draw_button(index)

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventMouseMotion:
		hovered_index = _button_index_at((event as InputEventMouseMotion).position)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var index := _button_index_at((event as InputEventMouseButton).position)
		if index >= 0:
			_activate_button(index)
			accept_event()

func _build_buttons() -> void:
	buttons = [
		{"label": _text("继续游戏", "Resume"), "action": "resume"},
		{"label": _text("保存游戏", "Save Game"), "action": "save"},
		{"label": _text("读取存档", "Load Game"), "action": "load"},
		{"label": _text("设置", "Settings"), "action": "settings"},
		{"label": _text("返回标题", "Title Screen"), "action": "title"},
	]

func _draw_button(index: int) -> void:
	var rect := _button_rect(index)
	var color := BUTTON_HOVER_COLOR if index == hovered_index else BUTTON_COLOR
	draw_rect(rect, color)
	draw_rect(rect, BORDER_COLOR, false, 1.5)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, 27), str(buttons[index].get("label", "")), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 18, TEXT_COLOR)

func _activate_button(index: int) -> void:
	match str(buttons[index].get("action", "")):
		"resume":
			resume_requested.emit()
		"save":
			save_requested.emit()
		"load":
			load_requested.emit()
		"settings":
			settings_requested.emit()
		"title":
			title_requested.emit()

func _get_panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	return Rect2((viewport_size - PANEL_SIZE) * 0.5, PANEL_SIZE)

func _button_rect(index: int) -> Rect2:
	var panel_rect := _get_panel_rect()
	return Rect2(panel_rect.position + Vector2(34, 92 + index * 44), Vector2(272, 32))

func _button_index_at(position: Vector2) -> int:
	for index in range(buttons.size()):
		if _button_rect(index).has_point(position):
			return index
	return -1

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en
