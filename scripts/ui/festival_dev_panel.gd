class_name FestivalDevPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

signal game_requested(game_id: String)
signal close_requested
signal export_requested
signal clear_requested

const PANEL_SIZE := Vector2(650, 470)
const GAME_COLORS := [Color("82bd79"), Color("5e9fc2"), Color("d68a43"), Color("9cb7cb")]

var language := "zh"
var entries: Array[Dictionary] = []
var selected_index := 0
var hovered_index := -1
var close_hovered := false
var export_hovered := false
var clear_hovered := false
var footer_focus := -1
var clear_confirmation_visible := false
var confirm_hovered := false
var cancel_hovered := false
var action_message_zh := ""
var action_message_en := ""
var row_rects: Array[Rect2] = []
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

func set_entries(next_entries: Array) -> void:
	entries.clear()
	for raw_entry in next_entries:
		if typeof(raw_entry) == TYPE_DICTIONARY:
			entries.append((raw_entry as Dictionary).duplicate(true))
	selected_index = clampi(selected_index, 0, maxi(entries.size() - 1, 0))
	queue_redraw()

func set_action_message(zh: String, en: String) -> void:
	action_message_zh = zh
	action_message_en = en
	queue_redraw()

func open_panel() -> void:
	visible = true
	selected_index = clampi(selected_index, 0, maxi(entries.size() - 1, 0))
	hovered_index = -1
	close_hovered = false
	export_hovered = false
	clear_hovered = false
	footer_focus = -1
	clear_confirmation_visible = false
	queue_redraw()

func close_panel() -> void:
	visible = false
	hovered_index = -1
	close_hovered = false
	export_hovered = false
	clear_hovered = false
	footer_focus = -1
	clear_confirmation_visible = false
	queue_redraw()

func cancel_pending_action() -> bool:
	if not clear_confirmation_visible:
		return false
	clear_confirmation_visible = false
	confirm_hovered = false
	cancel_hovered = false
	queue_redraw()
	return true

func handle_key_event(event: InputEvent) -> bool:
	if not visible or not event.is_pressed() or event.is_echo():
		return false
	if clear_confirmation_visible:
		if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
			footer_focus = 1 if footer_focus == 0 else 0
			queue_redraw()
			return true
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("use_tool"):
			if footer_focus == 1:
				clear_requested.emit()
				clear_confirmation_visible = false
			else:
				cancel_pending_action()
			return true
		return false
	if event.is_action_pressed("ui_up") or event.is_action_pressed("move_up"):
		if footer_focus >= 0:
			footer_focus = -1
			selected_index = maxi(entries.size() - 1, 0)
		else:
			selected_index = wrapi(selected_index - 1, 0, maxi(entries.size(), 1))
		queue_redraw()
		return true
	if event.is_action_pressed("ui_down") or event.is_action_pressed("move_down"):
		if footer_focus >= 0:
			footer_focus = wrapi(footer_focus + 1, 0, 2)
		elif selected_index >= entries.size() - 1:
			footer_focus = 0
		else:
			selected_index += 1
		queue_redraw()
		return true
	if footer_focus >= 0 and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		footer_focus = 1 if footer_focus == 0 else 0
		queue_redraw()
		return true
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("use_tool"):
		if footer_focus == 0:
			export_requested.emit()
		elif footer_focus == 1:
			_open_clear_confirmation()
		else:
			_request_selected_game()
		return true
	return false

func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.01, 0.015, 0.02, 0.76))
	var panel_rect := _panel_rect()
	UI_THEME.draw_panel(self, panel_rect, Color("172229"), Color("78b7c8"), contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 38), _text("节日开发选择器", "Festival Dev Selector"), 330, 25, Color("d7eef0"), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 66), _sample_summary(), 460, 14, Color("a9c2c8"), font_scale)
	_draw_close_button(panel_rect)
	_draw_rows(panel_rect)
	_draw_batch_actions(panel_rect)
	_draw_clear_confirmation(panel_rect)

func _draw_rows(panel_rect: Rect2) -> void:
	row_rects.clear()
	var origin := panel_rect.position + Vector2(24, 90)
	for index in range(entries.size()):
		var entry: Dictionary = entries[index]
		var rect := Rect2(origin + Vector2(0, index * 66), Vector2(panel_rect.size.x - 48, 58))
		row_rects.append(rect)
		var active := selected_index == index
		var hovered := hovered_index == index
		var row_color := Color("24343c").lightened(0.08) if active or hovered else Color("24343c")
		UI_THEME.draw_list_row(self, rect, row_color, GAME_COLORS[index % GAME_COLORS.size()], contrast_scale, colorblind_mode, 2.0 if active else 1.0)
		_draw_game_mark(rect.position + Vector2(23, 29), index)
		UI_THEME.draw_label(self, rect.position + Vector2(46, 23), str(entry.get("name_zh" if language == "zh" else "name_en", entry.get("id", ""))), 225, 17, Color("f3ead8"), font_scale)
		var date_text := str(entry.get("date_zh" if language == "zh" else "date_en", ""))
		var status_text := str(entry.get("status_zh" if language == "zh" else "status_en", ""))
		UI_THEME.draw_label(self, rect.position + Vector2(46, 45), "%s  |  %s" % [date_text, status_text], 238, 12, Color("a9c2c8"), font_scale)
		var metrics_text := str(entry.get("metrics_zh" if language == "zh" else "metrics_en", ""))
		var profile_text := str(entry.get("profile_zh" if language == "zh" else "profile_en", ""))
		if metrics_text.is_empty():
			metrics_text = _text("暂无实测", "No playtests")
		if profile_text.is_empty():
			profile_text = _text("样本 %d" % int(entry.get("samples", 0)), "N %d" % int(entry.get("samples", 0)))
		UI_THEME.draw_label(self, rect.position + Vector2(292, 23), metrics_text, 205, 14, Color("d7eef0"), font_scale)
		UI_THEME.draw_label(self, rect.position + Vector2(292, 45), profile_text, 205, 12, Color("a9c2c8"), font_scale)
		UI_THEME.draw_button(self, _play_rect(rect), _text("试玩", "Play"), Color("28586b").lightened(0.12) if active or hovered else Color("28586b"), Color("78b7c8"), Color("f3ead8"), font_scale, contrast_scale, colorblind_mode, 14, Vector2(8, 23))

func _draw_game_mark(center: Vector2, index: int) -> void:
	var color: Color = GAME_COLORS[index % GAME_COLORS.size()]
	match index:
		0:
			draw_circle(center, 10.0, color)
			draw_circle(center + Vector2(0, -5), 4.0, Color("f0d071"))
		1:
			draw_arc(center, 10.0, 0.0, TAU, 20, color, 3.0)
		2:
			draw_rect(Rect2(center + Vector2(-10, -7), Vector2(20, 15)), color)
			draw_line(center + Vector2(-8, -9), center + Vector2(8, -9), Color("f0d071"), 2.0)
		_:
			draw_rect(Rect2(center + Vector2(-8, -11), Vector2(16, 22)), color)
			draw_circle(center, 4.0, Color("f4da79"))

func _draw_close_button(panel_rect: Rect2) -> void:
	UI_THEME.draw_button(self, _close_rect(panel_rect), _text("关闭", "Close"), Color("28586b").lightened(0.12) if close_hovered else Color("28586b"), Color("78b7c8"), Color("f3ead8"), font_scale, contrast_scale, colorblind_mode, 14, Vector2(8, 23))

func _draw_batch_actions(panel_rect: Rect2) -> void:
	var message := _text(action_message_zh, action_message_en)
	if not message.is_empty():
		UI_THEME.draw_label(self, panel_rect.position + Vector2(24, panel_rect.size.y - 24), message, 350, 12, Color("a9c2c8"), font_scale)
	UI_THEME.draw_button(self, _export_rect(panel_rect), _text("导出备份", "Export"), Color("28586b").lightened(0.14) if export_hovered or footer_focus == 0 else Color("28586b"), Color("78b7c8"), Color("f3ead8"), font_scale, contrast_scale, colorblind_mode, 13, Vector2(8, 22))
	UI_THEME.draw_button(self, _clear_rect(panel_rect), _text("清空批次", "Clear Batch"), Color("70433e").lightened(0.12) if clear_hovered or footer_focus == 1 else Color("70433e"), Color("d88979"), Color("f3ead8"), font_scale, contrast_scale, colorblind_mode, 13, Vector2(8, 22))

func _draw_clear_confirmation(panel_rect: Rect2) -> void:
	if not clear_confirmation_visible:
		return
	draw_rect(panel_rect, Color(0.0, 0.0, 0.0, 0.64))
	var rect := _confirmation_rect(panel_rect)
	UI_THEME.draw_panel(self, rect, Color("20282c"), Color("d88979"), contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, rect.position + Vector2(20, 34), _text("清空当前实测批次？", "Clear current playtest batch?"), rect.size.x - 40, 20, Color("f3ead8"), font_scale)
	UI_THEME.draw_label(self, rect.position + Vector2(20, 62), _text("此操作不会删除已导出的备份。", "Exported backups will not be removed."), rect.size.x - 40, 13, Color("a9c2c8"), font_scale)
	UI_THEME.draw_button(self, _confirm_cancel_rect(rect), _text("取消", "Cancel"), Color("28586b").lightened(0.12) if cancel_hovered or footer_focus == 0 else Color("28586b"), Color("78b7c8"), Color("f3ead8"), font_scale, contrast_scale, colorblind_mode, 13, Vector2(8, 22))
	UI_THEME.draw_button(self, _confirm_clear_rect(rect), _text("确认清空", "Clear"), Color("70433e").lightened(0.12) if confirm_hovered or footer_focus == 1 else Color("70433e"), Color("d88979"), Color("f3ead8"), font_scale, contrast_scale, colorblind_mode, 13, Vector2(8, 22))

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		if clear_confirmation_visible:
			_update_confirmation_hover((event as InputEventMouseMotion).position)
			accept_event()
			return
		_update_hover((event as InputEventMouseMotion).position)
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_position := (event as InputEventMouseButton).position
		if clear_confirmation_visible:
			var confirmation_rect := _confirmation_rect(_panel_rect())
			if _confirm_cancel_rect(confirmation_rect).has_point(mouse_position):
				cancel_pending_action()
			elif _confirm_clear_rect(confirmation_rect).has_point(mouse_position):
				clear_confirmation_visible = false
				clear_requested.emit()
			accept_event()
			return
		if _close_rect(_panel_rect()).has_point(mouse_position):
			close_requested.emit()
		elif _export_rect(_panel_rect()).has_point(mouse_position):
			export_requested.emit()
		elif _clear_rect(_panel_rect()).has_point(mouse_position):
			_open_clear_confirmation()
		else:
			for index in range(row_rects.size()):
				if row_rects[index].has_point(mouse_position):
					selected_index = index
					_request_selected_game()
					break
		accept_event()

func _update_hover(mouse_position: Vector2) -> void:
	var next_hovered := -1
	for index in range(row_rects.size()):
		if row_rects[index].has_point(mouse_position):
			next_hovered = index
			break
	var next_close_hovered := _close_rect(_panel_rect()).has_point(mouse_position)
	var next_export_hovered := _export_rect(_panel_rect()).has_point(mouse_position)
	var next_clear_hovered := _clear_rect(_panel_rect()).has_point(mouse_position)
	if next_hovered != hovered_index or next_close_hovered != close_hovered or next_export_hovered != export_hovered or next_clear_hovered != clear_hovered:
		hovered_index = next_hovered
		close_hovered = next_close_hovered
		export_hovered = next_export_hovered
		clear_hovered = next_clear_hovered
		if hovered_index >= 0:
			selected_index = hovered_index
			footer_focus = -1
		elif export_hovered:
			footer_focus = 0
		elif clear_hovered:
			footer_focus = 1
		queue_redraw()

func _update_confirmation_hover(mouse_position: Vector2) -> void:
	var rect := _confirmation_rect(_panel_rect())
	var next_cancel := _confirm_cancel_rect(rect).has_point(mouse_position)
	var next_confirm := _confirm_clear_rect(rect).has_point(mouse_position)
	if next_cancel != cancel_hovered or next_confirm != confirm_hovered:
		cancel_hovered = next_cancel
		confirm_hovered = next_confirm
		if cancel_hovered:
			footer_focus = 0
		elif confirm_hovered:
			footer_focus = 1
		queue_redraw()

func _open_clear_confirmation() -> void:
	clear_confirmation_visible = true
	footer_focus = 0
	confirm_hovered = false
	cancel_hovered = false
	queue_redraw()

func _request_selected_game() -> void:
	if selected_index < 0 or selected_index >= entries.size():
		return
	game_requested.emit(str(entries[selected_index].get("id", "")))

func _sample_summary() -> String:
	var total := 0
	for entry in entries:
		total += int(entry.get("samples", 0))
	return _text("本地实测样本：%d", "Local playtest samples: %d") % total

func _panel_rect() -> Rect2:
	return Rect2((get_viewport_rect().size - PANEL_SIZE) * 0.5, PANEL_SIZE)

func _play_rect(row_rect: Rect2) -> Rect2:
	return Rect2(row_rect.end - Vector2(94, 48), Vector2(78, 38))

func _close_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.end - Vector2(112, panel_rect.size.y - 16), Vector2(88, 38))

func _export_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.end - Vector2(238, 54), Vector2(104, 36))

func _clear_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.end - Vector2(126, 54), Vector2(102, 36))

func _confirmation_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.get_center() - Vector2(190, 78), Vector2(380, 156))

func _confirm_cancel_rect(rect: Rect2) -> Rect2:
	return Rect2(rect.end - Vector2(218, 52), Vector2(92, 34))

func _confirm_clear_rect(rect: Rect2) -> Rect2:
	return Rect2(rect.end - Vector2(116, 52), Vector2(92, 34))

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en
