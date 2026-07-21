class_name SettingsPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

# 设置面板展示每个功能的按键，并让玩家点击条目后按新键完成重绑定。
signal close_requested
signal preference_toggled(preference_id: String)
signal volume_changed(volume_id: String, value: int)
signal visual_changed(visual_id: String, value: int)
signal accessibility_changed(accessibility_id: String, value: int)
signal apply_requested
signal reset_requested
signal discard_requested

const PANEL_SIZE := Vector2(700, 650)
const UNSAVED_DIALOG_SIZE := Vector2(440, 190)
const ROW_HEIGHT := 28.0
const SECTION_HEIGHT := 30.0
const TAB_TOP := 84.0
const TAB_HEIGHT := 34.0
const CONTENT_TOP := 126.0
const CONTENT_BOTTOM_MARGIN := 76.0
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.94)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.45)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.72, 0.74, 0.68, 1.0)
const ROW_COLOR := Color(0.14, 0.16, 0.13, 0.9)
const ROW_ALT_COLOR := Color(0.10, 0.12, 0.10, 0.9)
const ACTIVE_ROW_COLOR := Color(0.30, 0.24, 0.11, 0.95)
const BUTTON_COLOR := Color("5d3b22")

var language := "zh"
var action_definitions: Array = []
var bindings := {}
var preferences := {}
var waiting_action := ""
var active_tab := "keys"
var scroll_offset := 0.0
var dragging_slider_id := ""
var unsaved_dialog_visible := false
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

func set_action_definitions(next_definitions: Array) -> void:
	action_definitions = next_definitions
	queue_redraw()

func set_bindings(next_bindings: Dictionary) -> void:
	bindings = next_bindings
	queue_redraw()

func set_preferences(next_preferences: Dictionary) -> void:
	preferences = next_preferences
	queue_redraw()

func set_accessibility_preferences(next_font_scale: float, next_contrast_scale := 1.0, next_colorblind_mode := 0) -> void:
	font_scale = clampf(next_font_scale, 0.85, 1.25)
	contrast_scale = clampf(next_contrast_scale, 0.9, 1.4)
	colorblind_mode = clampi(next_colorblind_mode, 0, 2)
	queue_redraw()

func toggle_panel() -> void:
	visible = not visible
	waiting_action = ""
	active_tab = "keys"
	scroll_offset = 0.0
	queue_redraw()

func open_panel() -> void:
	visible = true
	waiting_action = ""
	active_tab = "keys"
	scroll_offset = 0.0
	queue_redraw()

func close_panel() -> void:
	visible = false
	waiting_action = ""
	unsaved_dialog_visible = false
	queue_redraw()

func show_unsaved_dialog() -> void:
	unsaved_dialog_visible = true
	waiting_action = ""
	dragging_slider_id = ""
	queue_redraw()

func hide_unsaved_dialog() -> void:
	unsaved_dialog_visible = false
	queue_redraw()

func is_waiting_for_key() -> bool:
	return not waiting_action.is_empty()

func get_waiting_action() -> String:
	return waiting_action

func finish_rebind() -> void:
	waiting_action = ""
	queue_redraw()

func _draw() -> void:
	if not visible:
		return

	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), OVERLAY_COLOR)

	var panel_rect := _get_panel_rect()
	UI_THEME.draw_panel(self, panel_rect, PANEL_COLOR, BORDER_COLOR, contrast_scale, colorblind_mode)

	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 34), _text("设置", "Settings"), -1, 26, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 60), _text("点击功能行改键；滚轮浏览更多设置。", "Click an action to rebind; scroll for more settings."), 540, 15, _muted_color(), font_scale)

	_draw_close_button(panel_rect)
	_draw_tabs(panel_rect)
	_clamp_scroll()
	_draw_scroll_content(panel_rect)
	_draw_scrollbar(panel_rect)
	_draw_footer_buttons(panel_rect)
	if unsaved_dialog_visible:
		_draw_unsaved_dialog()

func _draw_close_button(panel_rect: Rect2) -> void:
	var close_rect := _get_close_rect(panel_rect)
	UI_THEME.draw_button(self, close_rect, _text("关闭", "Close"), BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 16, Vector2(16, 21))

func _draw_footer_buttons(panel_rect: Rect2) -> void:
	for button_id in ["reset", "cancel", "apply"]:
		var button_rect := _get_footer_button_rect(panel_rect, button_id)
		var button_color := Color("7f5a2a") if button_id == "apply" else BUTTON_COLOR
		UI_THEME.draw_button(self, button_rect, _footer_button_label(button_id), button_color, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 16, Vector2(10, 22))

func _draw_tabs(panel_rect: Rect2) -> void:
	for tab_id in _tab_ids():
		var tab_rect := _get_tab_rect(panel_rect, tab_id)
		var active := tab_id == active_tab
		UI_THEME.draw_list_row(self, tab_rect, ACTIVE_ROW_COLOR if active else BUTTON_COLOR, BORDER_COLOR, contrast_scale, colorblind_mode)
		UI_THEME.draw_label(self, tab_rect.position + Vector2(8, 23), _tab_label(tab_id), tab_rect.size.x - 16, 16, TEXT_COLOR if active else _accent_color(BORDER_COLOR), font_scale, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_unsaved_dialog() -> void:
	var dialog_rect := _get_unsaved_dialog_rect()
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.0, 0.0, 0.0, 0.36))
	UI_THEME.draw_panel(self, dialog_rect, Color(0.10, 0.11, 0.09, 0.98), BORDER_COLOR, contrast_scale, colorblind_mode, 2.0)
	UI_THEME.draw_label(self, dialog_rect.position + Vector2(22, 36), _text("设置尚未保存", "Unsaved Settings"), dialog_rect.size.x - 44, 22, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, dialog_rect.position + Vector2(22, 72), _text("应用更改、放弃更改，还是返回继续调整？", "Apply changes, discard them, or return to settings?"), dialog_rect.size.x - 44, 16, TEXT_COLOR, font_scale)
	for button_id in ["apply", "discard", "back"]:
		var button_rect := _get_unsaved_button_rect(button_id)
		var button_color := Color("7f5a2a") if button_id == "apply" else BUTTON_COLOR
		UI_THEME.draw_button(self, button_rect, _unsaved_button_label(button_id), button_color, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 16, Vector2(8, 22))

func _draw_scroll_content(panel_rect: Rect2) -> void:
	var clip_rect := _get_content_clip_rect(panel_rect)
	draw_rect(clip_rect, Color(0.04, 0.05, 0.04, 0.18))
	match active_tab:
		"keys":
			_draw_rows(panel_rect)
		"interface":
			_draw_preferences(panel_rect)
		"volume":
			_draw_volume_settings(panel_rect)
		"display":
			_draw_visual_settings(panel_rect)
		"accessibility":
			_draw_accessibility_settings(panel_rect)

func _draw_rows(panel_rect: Rect2) -> void:
	_draw_section_title(panel_rect, _text("按键设置", "Key Bindings"), 0.0)
	for index in range(action_definitions.size()):
		var action_data: Dictionary = action_definitions[index]
		var action := str(action_data.get("action", ""))
		var row_rect := _get_setting_row_rect(panel_rect, index)
		if not _is_visible_in_content(panel_rect, row_rect):
			continue
		var function_name := str(action_data.get(language, action_data.get("en", action)))
		var key_label := _get_row_key_label(action)

		_draw_setting_row(row_rect, function_name, index, 360.0, action == waiting_action)
		_draw_key_button(row_rect, key_label)

func _draw_preferences(panel_rect: Rect2) -> void:
	_draw_section_title(panel_rect, _text("界面设置", "Interface"), 0.0)
	for index in range(_preference_ids().size()):
		var preference_id := str(_preference_ids()[index])
		var row_rect := _get_setting_row_rect(panel_rect, index)
		if not _is_visible_in_content(panel_rect, row_rect):
			continue
		_draw_setting_row(row_rect, _preference_label(preference_id), index, 360.0)
		if preference_id == "language":
			var current_language := str(preferences.get("language", language))
			_draw_option_button(row_rect, _language_option_label(current_language))
		else:
			_draw_toggle(row_rect, bool(preferences.get(preference_id, true)))

func _draw_volume_settings(panel_rect: Rect2) -> void:
	_draw_section_title(panel_rect, _text("音量设置", "Volume"), 0.0)
	for index in range(_volume_ids().size()):
		var volume_id := str(_volume_ids()[index])
		var row_rect := _get_setting_row_rect(panel_rect, index)
		if not _is_visible_in_content(panel_rect, row_rect):
			continue
		var value := int(preferences.get(volume_id, 100))
		_draw_setting_row(row_rect, _volume_label(volume_id), index)
		_draw_slider(row_rect, value, 0, 100)

func _draw_visual_settings(panel_rect: Rect2) -> void:
	_draw_section_title(panel_rect, _text("画面设置", "Display"), 0.0)
	for index in range(_visual_ids().size()):
		var visual_id := str(_visual_ids()[index])
		var row_rect := _get_setting_row_rect(panel_rect, index)
		if not _is_visible_in_content(panel_rect, row_rect):
			continue
		_draw_setting_row(row_rect, _visual_label(visual_id), index)
		if _visual_is_toggle(visual_id):
			_draw_toggle(row_rect, bool(preferences.get(visual_id, false)))
		elif visual_id == "window_resolution_index":
			var resolution_index := clampi(int(preferences.get(visual_id, 1)), 0, _window_resolution_labels().size() - 1)
			_draw_option_button(row_rect, _window_resolution_labels()[resolution_index])
		else:
			var range := _visual_range(visual_id)
			var value := int(preferences.get(visual_id, int(range.x)))
			_draw_slider(row_rect, value, int(range.x), int(range.y))

func _draw_accessibility_settings(panel_rect: Rect2) -> void:
	_draw_section_title(panel_rect, _text("辅助功能", "Accessibility"), 0.0)
	for index in range(_accessibility_ids().size()):
		var accessibility_id := str(_accessibility_ids()[index])
		var row_rect := _get_setting_row_rect(panel_rect, index)
		if not _is_visible_in_content(panel_rect, row_rect):
			continue
		_draw_setting_row(row_rect, _accessibility_label(accessibility_id), index)
		if _accessibility_is_toggle(accessibility_id):
			_draw_toggle(row_rect, bool(preferences.get(accessibility_id, false)))
		elif accessibility_id == "prompt_mode":
			var mode := int(preferences.get(accessibility_id, 0))
			_draw_option_button(row_rect, _prompt_mode_label(mode))
		elif accessibility_id == "colorblind_mode":
			var mode := int(preferences.get(accessibility_id, 0))
			_draw_option_button(row_rect, _colorblind_mode_label(mode))
		else:
			var range := _accessibility_range(accessibility_id)
			var value := int(preferences.get(accessibility_id, int(range.x)))
			_draw_slider(row_rect, value, int(range.x), int(range.y))

func _draw_setting_row(row_rect: Rect2, label: String, index: int, label_width := 250.0, active := false) -> void:
	# 设置页签的每一行共用同一种底色、文字位置和选中态。
	var row_color := ACTIVE_ROW_COLOR if active else (ROW_COLOR if index % 2 == 0 else ROW_ALT_COLOR)
	UI_THEME.draw_list_row(self, row_rect, row_color, BORDER_COLOR, contrast_scale, colorblind_mode, 0.0)
	UI_THEME.draw_label(self, row_rect.position + Vector2(14, 20), label, label_width, 16, TEXT_COLOR, font_scale)

func _draw_key_button(row_rect: Rect2, label: String) -> void:
	var button_rect := _get_key_button_rect(row_rect)
	UI_THEME.draw_label(self, button_rect.position + Vector2(8, 16), label, button_rect.size.x - 16, 13, _accent_color(BORDER_COLOR), font_scale, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_toggle(row_rect: Rect2, enabled: bool) -> void:
	var toggle_rect := _get_option_button_rect(row_rect)
	UI_THEME.draw_button(self, toggle_rect, _text("开", "On") if enabled else _text("关", "Off"), Color("3f7f4c") if enabled else Color("4a4a48"), BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 13, Vector2(8, 16))

func _draw_option_button(row_rect: Rect2, label: String) -> void:
	var button_rect := _get_option_button_rect(row_rect)
	UI_THEME.draw_button(self, button_rect, label, BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 13, Vector2(8, 16))

func _draw_slider(row_rect: Rect2, value: int, min_value: int, max_value: int) -> void:
	var slider_rect := _get_slider_rect(row_rect)
	var denominator := maxf(float(max_value - min_value), 1.0)
	var fill_width := slider_rect.size.x * clampf(float(value - min_value) / denominator, 0.0, 1.0)
	draw_rect(slider_rect, _panel_color(Color(0.05, 0.06, 0.05, 0.9)))
	draw_rect(Rect2(slider_rect.position, Vector2(fill_width, slider_rect.size.y)), _accent_color(Color("6bd17a")))
	draw_rect(slider_rect, _accent_color(BORDER_COLOR), false, 1.0)
	UI_THEME.draw_label(self, row_rect.position + Vector2(548, 20), "%d%%" % value, 86, 16, _accent_color(BORDER_COLOR), font_scale, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_section_title(panel_rect: Rect2, title: String, content_y: float) -> void:
	var position := panel_rect.position + Vector2(22, CONTENT_TOP + content_y - scroll_offset + 20)
	var title_rect := Rect2(position - Vector2(0, 18), Vector2(panel_rect.size.x - 44, SECTION_HEIGHT))
	if not _is_visible_in_content(panel_rect, title_rect):
		return
	UI_THEME.draw_label(self, position, title, 240, 17, _accent_color(BORDER_COLOR), font_scale)

func _draw_scrollbar(panel_rect: Rect2) -> void:
	var max_scroll := _max_scroll()
	if max_scroll <= 0.0:
		return
	var clip_rect := _get_content_clip_rect(panel_rect)
	var bar_rect := Rect2(Vector2(panel_rect.position.x + panel_rect.size.x - 18, clip_rect.position.y), Vector2(6, clip_rect.size.y))
	var thumb_height := maxf(36.0, bar_rect.size.y * clip_rect.size.y / _content_height())
	var thumb_y := bar_rect.position.y + (bar_rect.size.y - thumb_height) * (scroll_offset / max_scroll)
	draw_rect(bar_rect, Color(0.04, 0.04, 0.04, 0.65))
	draw_rect(Rect2(Vector2(bar_rect.position.x, thumb_y), Vector2(bar_rect.size.x, thumb_height)), _accent_color(BORDER_COLOR))

func _get_row_key_label(action: String) -> String:
	if action == waiting_action:
		return _text("按新按键...", "Press a key...")

	var label := str(bindings.get(action, ""))
	if label.is_empty():
		return _text("未绑定", "Unbound")
	return label

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if unsaved_dialog_visible:
		_handle_unsaved_dialog_input(event)
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_event := event as InputEventMouseButton
		var panel_rect := _get_panel_rect()
		if _get_close_rect(panel_rect).has_point(mouse_event.position):
			close_requested.emit()
			accept_event()
			return
		for button_id in ["reset", "cancel", "apply"]:
			if _get_footer_button_rect(panel_rect, button_id).has_point(mouse_event.position):
				if button_id == "reset":
					reset_requested.emit()
				elif button_id == "apply":
					apply_requested.emit()
				else:
					close_requested.emit()
				accept_event()
				return

		for tab_id in _tab_ids():
			if _get_tab_rect(panel_rect, tab_id).has_point(mouse_event.position):
				active_tab = tab_id
				waiting_action = ""
				dragging_slider_id = ""
				scroll_offset = 0.0
				queue_redraw()
				accept_event()
				return

		if _get_content_clip_rect(panel_rect).has_point(mouse_event.position):
			_handle_active_tab_click(panel_rect, mouse_event.position)
			accept_event()
			return

		accept_event()
	elif event is InputEventMouseButton and not event.pressed:
		dragging_slider_id = ""
	elif event is InputEventMouseMotion and not dragging_slider_id.is_empty():
		var panel_rect := _get_panel_rect()
		_emit_dragging_slider(panel_rect, (event as InputEventMouseMotion).position)
		accept_event()
		return
	elif event is InputEventMouseButton and event.pressed:
		var mouse_event := event as InputEventMouseButton
		if not _get_content_clip_rect(_get_panel_rect()).has_point(mouse_event.position):
			return
		if mouse_event.button_index == MOUSE_BUTTON_WHEEL_UP:
			scroll_offset -= ROW_HEIGHT * 2.0
		elif mouse_event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			scroll_offset += ROW_HEIGHT * 2.0
		_clamp_scroll()
		queue_redraw()
		accept_event()

func _handle_unsaved_dialog_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_event := event as InputEventMouseButton
		for button_id in ["apply", "discard", "back"]:
			if _get_unsaved_button_rect(button_id).has_point(mouse_event.position):
				if button_id == "apply":
					unsaved_dialog_visible = false
					apply_requested.emit()
				elif button_id == "discard":
					unsaved_dialog_visible = false
					discard_requested.emit()
				else:
					hide_unsaved_dialog()
				accept_event()
				return
		accept_event()
	elif event is InputEventMouseButton or event is InputEventMouseMotion:
		accept_event()

func _handle_active_tab_click(panel_rect: Rect2, mouse_position: Vector2) -> void:
	match active_tab:
		"keys":
			for index in range(action_definitions.size()):
				if _get_setting_row_rect(panel_rect, index).has_point(mouse_position):
					var action_data: Dictionary = action_definitions[index]
					waiting_action = str(action_data.get("action", ""))
					queue_redraw()
					return
		"interface":
			for index in range(_preference_ids().size()):
				var preference_id := str(_preference_ids()[index])
				if _get_setting_row_rect(panel_rect, index).has_point(mouse_position):
					preference_toggled.emit(preference_id)
					return
		"volume":
			for index in range(_volume_ids().size()):
				var volume_id := str(_volume_ids()[index])
				var row_rect := _get_setting_row_rect(panel_rect, index)
				if row_rect.has_point(mouse_position):
					dragging_slider_id = volume_id
					_emit_slider_from_mouse(row_rect, volume_id, mouse_position, 0, 100, volume_changed)
					return
		"display":
			for index in range(_visual_ids().size()):
				var visual_id := str(_visual_ids()[index])
				var row_rect := _get_setting_row_rect(panel_rect, index)
				if row_rect.has_point(mouse_position):
					if _visual_is_toggle(visual_id):
						preference_toggled.emit(visual_id)
					elif visual_id == "window_resolution_index":
						var next_resolution := (int(preferences.get(visual_id, 1)) + 1) % _window_resolution_labels().size()
						visual_changed.emit(visual_id, next_resolution)
					else:
						var range := _visual_range(visual_id)
						dragging_slider_id = visual_id
						_emit_slider_from_mouse(row_rect, visual_id, mouse_position, int(range.x), int(range.y), visual_changed)
					return
		"accessibility":
			for index in range(_accessibility_ids().size()):
				var accessibility_id := str(_accessibility_ids()[index])
				var row_rect := _get_setting_row_rect(panel_rect, index)
				if row_rect.has_point(mouse_position):
					if _accessibility_is_toggle(accessibility_id) or _accessibility_is_option(accessibility_id):
						_emit_accessibility_button(accessibility_id)
					else:
						var range := _accessibility_range(accessibility_id)
						dragging_slider_id = accessibility_id
						_emit_slider_from_mouse(row_rect, accessibility_id, mouse_position, int(range.x), int(range.y), accessibility_changed)
					return

func _emit_dragging_slider(panel_rect: Rect2, mouse_position: Vector2) -> void:
	if active_tab == "volume":
		for index in range(_volume_ids().size()):
			var volume_id := str(_volume_ids()[index])
			if volume_id == dragging_slider_id:
				_emit_slider_from_mouse(_get_setting_row_rect(panel_rect, index), volume_id, mouse_position, 0, 100, volume_changed)
				return
	if active_tab == "display":
		for index in range(_visual_ids().size()):
			var visual_id := str(_visual_ids()[index])
			if visual_id == dragging_slider_id:
				var range := _visual_range(visual_id)
				_emit_slider_from_mouse(_get_setting_row_rect(panel_rect, index), visual_id, mouse_position, int(range.x), int(range.y), visual_changed)
				return
	if active_tab == "accessibility":
		for index in range(_accessibility_ids().size()):
			var accessibility_id := str(_accessibility_ids()[index])
			if accessibility_id == dragging_slider_id:
				var range := _accessibility_range(accessibility_id)
				_emit_slider_from_mouse(_get_setting_row_rect(panel_rect, index), accessibility_id, mouse_position, int(range.x), int(range.y), accessibility_changed)
				return

func _get_panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	return Rect2((viewport_size - PANEL_SIZE) * 0.5, PANEL_SIZE)

func _get_close_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 112, 18), Vector2(86, 30))

func _get_footer_button_rect(panel_rect: Rect2, button_id: String) -> Rect2:
	var y := panel_rect.position.y + panel_rect.size.y - 48.0
	match button_id:
		"reset":
			return Rect2(Vector2(panel_rect.position.x + 22.0, y), Vector2(150, 30))
		"cancel":
			return Rect2(Vector2(panel_rect.position.x + panel_rect.size.x - 218.0, y), Vector2(86, 30))
		"apply":
			return Rect2(Vector2(panel_rect.position.x + panel_rect.size.x - 112.0, y), Vector2(86, 30))
		_:
			return Rect2()

func _get_tab_rect(panel_rect: Rect2, tab_id: String) -> Rect2:
	var tabs := _tab_ids()
	var index := tabs.find(tab_id)
	if index < 0:
		return Rect2()
	var gap := 8.0
	var total_width := panel_rect.size.x - 44.0
	var tab_width := (total_width - gap * float(tabs.size() - 1)) / float(tabs.size())
	return Rect2(panel_rect.position + Vector2(22.0 + float(index) * (tab_width + gap), TAB_TOP), Vector2(tab_width, TAB_HEIGHT))

func _get_unsaved_dialog_rect() -> Rect2:
	return Rect2((get_viewport_rect().size - UNSAVED_DIALOG_SIZE) * 0.5, UNSAVED_DIALOG_SIZE)

func _get_unsaved_button_rect(button_id: String) -> Rect2:
	var dialog_rect := _get_unsaved_dialog_rect()
	var y := dialog_rect.position.y + dialog_rect.size.y - 54.0
	match button_id:
		"apply":
			return Rect2(Vector2(dialog_rect.position.x + 22.0, y), Vector2(118, 32))
		"discard":
			return Rect2(Vector2(dialog_rect.position.x + 161.0, y), Vector2(118, 32))
		"back":
			return Rect2(Vector2(dialog_rect.position.x + 300.0, y), Vector2(118, 32))
		_:
			return Rect2()

func _get_setting_row_rect(panel_rect: Rect2, index: int) -> Rect2:
	return Rect2(panel_rect.position + Vector2(22, CONTENT_TOP + SECTION_HEIGHT + index * ROW_HEIGHT - scroll_offset), Vector2(panel_rect.size.x - 44, ROW_HEIGHT - 2))

func _get_key_button_rect(row_rect: Rect2) -> Rect2:
	return Rect2(row_rect.position + Vector2(474, 4), Vector2(160, 20))

func _get_option_button_rect(row_rect: Rect2) -> Rect2:
	return Rect2(row_rect.position + Vector2(548, 4), Vector2(86, 20))

func _get_slider_rect(row_rect: Rect2) -> Rect2:
	return Rect2(row_rect.position + Vector2(292, 8), Vector2(236, 12))

func _get_content_clip_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(22, CONTENT_TOP), Vector2(panel_rect.size.x - 44, panel_rect.size.y - CONTENT_TOP - CONTENT_BOTTOM_MARGIN))

func _content_height() -> float:
	match active_tab:
		"keys":
			return SECTION_HEIGHT + action_definitions.size() * ROW_HEIGHT
		"interface":
			return SECTION_HEIGHT + _preference_ids().size() * ROW_HEIGHT
		"volume":
			return SECTION_HEIGHT + _volume_ids().size() * ROW_HEIGHT
		"display":
			return SECTION_HEIGHT + _visual_ids().size() * ROW_HEIGHT
		"accessibility":
			return SECTION_HEIGHT + _accessibility_ids().size() * ROW_HEIGHT
		_:
			return SECTION_HEIGHT

func _max_scroll() -> float:
	var visible_height := _get_content_clip_rect(_get_panel_rect()).size.y
	return maxf(_content_height() - visible_height, 0.0)

func _clamp_scroll() -> void:
	scroll_offset = clampf(scroll_offset, 0.0, _max_scroll())

func _is_visible_in_content(panel_rect: Rect2, rect: Rect2) -> bool:
	var clip_rect := _get_content_clip_rect(panel_rect)
	return rect.position.y >= clip_rect.position.y and rect.position.y + rect.size.y <= clip_rect.position.y + clip_rect.size.y

func _emit_slider_from_mouse(row_rect: Rect2, setting_id: String, mouse_position: Vector2, min_value: int, max_value: int, changed_signal: Signal) -> void:
	# 滑条点击和拖动共用这一段取值逻辑，避免不同设置页签出现计算差异。
	var slider_rect := _get_slider_rect(row_rect)
	var ratio := clampf((mouse_position.x - slider_rect.position.x) / slider_rect.size.x, 0.0, 1.0)
	var value := int(round(lerpf(float(min_value), float(max_value), ratio)))
	changed_signal.emit(setting_id, value)

func _emit_accessibility_button(accessibility_id: String) -> void:
	if accessibility_id == "prompt_mode":
		var next_mode := (int(preferences.get(accessibility_id, 0)) + 1) % 3
		accessibility_changed.emit(accessibility_id, next_mode)
	elif accessibility_id == "colorblind_mode":
		var next_mode := (int(preferences.get(accessibility_id, 0)) + 1) % 3
		accessibility_changed.emit(accessibility_id, next_mode)
	else:
		accessibility_changed.emit(accessibility_id, 0 if bool(preferences.get(accessibility_id, false)) else 1)

func _volume_ids() -> Array[String]:
	return ["master_volume", "sfx_volume", "rain_volume"]

func _volume_label(volume_id: String) -> String:
	match volume_id:
		"master_volume":
			return _text("主音量", "Master Volume")
		"sfx_volume":
			return _text("音效音量", "SFX Volume")
		"rain_volume":
			return _text("雨声音量", "Rain Volume")
		_:
			return volume_id

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en

func _font_size(base_size: int) -> int:
	return UI_THEME.font_size(base_size, font_scale)

func _panel_color(color: Color) -> Color:
	return UI_THEME.contrast_color(color, contrast_scale)

func _accent_color(color: Color) -> Color:
	return UI_THEME.assist_color(color, contrast_scale, colorblind_mode)

func _button_color(color: Color) -> Color:
	return UI_THEME.assist_color(color, contrast_scale, colorblind_mode)

func _muted_color() -> Color:
	return UI_THEME.contrast_color(MUTED_TEXT_COLOR, contrast_scale)

func _tab_ids() -> Array[String]:
	return ["keys", "interface", "volume", "display", "accessibility"]

func _tab_label(tab_id: String) -> String:
	match tab_id:
		"keys":
			return _text("按键", "Keys")
		"interface":
			return _text("界面", "Interface")
		"volume":
			return _text("音量", "Volume")
		"display":
			return _text("画面", "Display")
		"accessibility":
			return _text("辅助", "Access")
		_:
			return tab_id

func _preference_ids() -> Array[String]:
	return ["language", "show_board_tracker"]

func _preference_label(preference_id: String) -> String:
	match preference_id:
		"language":
			return _text("HUD 语言", "HUD Language")
		"show_board_tracker":
			return _text("显示公告板追踪", "Show Board Tracker")
		_:
			return preference_id

func _language_option_label(language_id: String) -> String:
	return "中文" if language_id == "zh" else "English"

func _visual_ids() -> Array[String]:
	return ["window_resolution_index", "fullscreen_enabled", "vsync_enabled", "rain_darkness", "rain_density", "hud_scale"]

func _visual_label(visual_id: String) -> String:
	match visual_id:
		"rain_darkness":
			return _text("雨天暗度", "Rain Darkness")
		"rain_density":
			return _text("雨丝密度", "Rain Density")
		"hud_scale":
			return _text("HUD 缩放", "HUD Scale")
		"fullscreen_enabled":
			return _text("全屏显示", "Fullscreen")
		"vsync_enabled":
			return _text("垂直同步", "VSync")
		"window_resolution_index":
			return _text("窗口分辨率", "Window Size")
		_:
			return visual_id

func _visual_range(visual_id: String) -> Vector2i:
	match visual_id:
		"rain_darkness":
			return Vector2i(0, 150)
		"rain_density":
			return Vector2i(25, 150)
		"hud_scale":
			return Vector2i(80, 120)
		_:
			return Vector2i(0, 100)

func _visual_is_toggle(visual_id: String) -> bool:
	return visual_id == "fullscreen_enabled" or visual_id == "vsync_enabled"

func _visual_is_option(visual_id: String) -> bool:
	return visual_id == "window_resolution_index"

func _window_resolution_labels() -> Array[String]:
	return ["960 x 540", "1280 x 720", "1600 x 900", "1920 x 1080"]

func _accessibility_ids() -> Array[String]:
	return ["font_scale", "prompt_font_scale", "ui_contrast", "reduce_rain_motion", "disable_rain_darkening", "prompt_mode", "colorblind_mode"]

func _accessibility_label(accessibility_id: String) -> String:
	match accessibility_id:
		"font_scale":
			return _text("HUD 字体缩放", "HUD Font Scale")
		"prompt_font_scale":
			return _text("提示字体缩放", "Prompt Font Scale")
		"ui_contrast":
			return _text("UI 对比度", "UI Contrast")
		"reduce_rain_motion":
			return _text("减少雨效运动", "Reduce Rain Motion")
		"disable_rain_darkening":
			return _text("禁用雨天变暗", "Disable Rain Darkening")
		"prompt_mode":
			return _text("交互提示模式", "Prompt Mode")
		"colorblind_mode":
			return _text("色弱辅助", "Color Assist")
		_:
			return accessibility_id

func _accessibility_range(accessibility_id: String) -> Vector2i:
	match accessibility_id:
		"font_scale":
			return Vector2i(85, 125)
		"prompt_font_scale":
			return Vector2i(85, 135)
		"ui_contrast":
			return Vector2i(90, 140)
		_:
			return Vector2i(0, 100)

func _accessibility_is_toggle(accessibility_id: String) -> bool:
	return accessibility_id == "reduce_rain_motion" or accessibility_id == "disable_rain_darkening"

func _accessibility_is_option(accessibility_id: String) -> bool:
	return accessibility_id == "prompt_mode" or accessibility_id == "colorblind_mode"

func _prompt_mode_label(mode: int) -> String:
	match mode:
		1:
			return _text("简化", "Simple")
		2:
			return _text("常驻", "Always")
		_:
			return _text("普通", "Normal")

func _colorblind_mode_label(mode: int) -> String:
	match mode:
		1:
			return _text("红绿色弱", "Red-Green")
		2:
			return _text("蓝黄色弱", "Blue-Yellow")
		_:
			return _text("关闭", "Off")

func _footer_button_label(button_id: String) -> String:
	match button_id:
		"reset":
			return _text("恢复默认", "Defaults")
		"cancel":
			return _text("取消", "Cancel")
		"apply":
			return _text("应用", "Apply")
		_:
			return button_id

func _unsaved_button_label(button_id: String) -> String:
	match button_id:
		"apply":
			return _text("应用", "Apply")
		"discard":
			return _text("放弃", "Discard")
		"back":
			return _text("返回设置", "Back")
		_:
			return button_id
