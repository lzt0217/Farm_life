class_name ChestPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

# 简易箱子面板只负责展示和发出转移请求，真正的物品增减由 FarmScene 统一处理。
signal transfer_requested(item_id: String, direction: String, amount: int)
signal rename_requested(next_name: String)
signal locate_requested(cell: Vector2i)
signal hover_item_changed(item_id: String, amount: int, screen_position: Vector2)
signal hover_item_cleared
signal close_requested

const PANEL_SIZE := Vector2(980, 500)
const ROW_HEIGHT := 34.0
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.95)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.38)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.72, 0.74, 0.68, 1.0)
const ROW_COLOR := Color(0.14, 0.16, 0.13, 0.94)
const ROW_ALT_COLOR := Color(0.10, 0.12, 0.10, 0.94)
const BUTTON_COLOR := Color("5d3b22")
const DISABLED_COLOR := Color(0.25, 0.25, 0.23, 0.9)

var language := "zh"
var font_scale := 1.0
var contrast_scale := 1.0
var colorblind_mode := 0
var item_ids: Array[String] = []
var item_names := {}
var inventory_data := {}
var chest_data := {}
var chest_name := ""
var chest_position := Vector2i.ZERO
var chest_summaries: Array = []
var inventory_used_slots := 0
var inventory_slot_limit := 0
var item_stack_limit := 0
var inventory_rows: Array = []
var chest_rows: Array = []
var list_rows: Array = []
var is_renaming := false
var rename_text := ""
var hover_item_id := ""
var panel_title_override := ""
var inventory_column_title := ""
var storage_column_title := ""
var storage_list_title := ""
var storage_list_hint := ""
var rename_enabled := true
var list_enabled := true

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

func set_items(next_item_ids: Array, next_item_names: Dictionary) -> void:
	item_ids.clear()
	for item_id in next_item_ids:
		item_ids.append(str(item_id))
	item_names = next_item_names
	queue_redraw()

func set_storage_data(next_inventory_data: Dictionary, next_chest_data: Dictionary) -> void:
	inventory_data = next_inventory_data
	chest_data = next_chest_data
	queue_redraw()

func set_chest_metadata(next_name: String, next_position: Vector2i, next_summaries: Array) -> void:
	chest_name = next_name
	chest_position = next_position
	chest_summaries = next_summaries
	if not is_renaming:
		rename_text = chest_name
	queue_redraw()

func set_inventory_limits(used_slots: int, slot_limit: int, stack_limit: int) -> void:
	inventory_used_slots = used_slots
	inventory_slot_limit = slot_limit
	item_stack_limit = stack_limit
	queue_redraw()

func set_panel_texts(title: String, inventory_title: String, storage_title: String, list_title := "", list_hint := "") -> void:
	panel_title_override = title
	inventory_column_title = inventory_title
	storage_column_title = storage_title
	storage_list_title = list_title
	storage_list_hint = list_hint
	queue_redraw()

func set_features(can_rename: bool, show_list: bool) -> void:
	rename_enabled = can_rename
	list_enabled = show_list
	if not rename_enabled:
		is_renaming = false
	queue_redraw()

func open_panel() -> void:
	visible = true
	is_renaming = false
	rename_text = chest_name
	queue_redraw()

func close_panel() -> void:
	visible = false
	is_renaming = false
	_clear_hover()
	queue_redraw()

func _draw() -> void:
	if not visible:
		return

	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), OVERLAY_COLOR)

	var panel_rect := _get_panel_rect()
	UI_THEME.draw_panel(self, panel_rect, PANEL_COLOR, BORDER_COLOR, contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 34), _format_title(), 500, 26, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 68), _text("点击 1 个，Shift+点击 5 个，Ctrl+点击全部。", "Click 1, Shift+click 5, Ctrl+click all."), 280, 15, _muted_color(), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(640, 68), _text("背包 %d/%d 格  堆叠 %d" % [inventory_used_slots, inventory_slot_limit, item_stack_limit], "Bag %d/%d slots  Stack %d" % [inventory_used_slots, inventory_slot_limit, item_stack_limit]), 230, 14, _muted_color(), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_close_button(panel_rect)
	if rename_enabled:
		_draw_rename_button(panel_rect)
	_draw_columns(panel_rect)
	if list_enabled:
		_draw_chest_list(panel_rect)

func _draw_close_button(panel_rect: Rect2) -> void:
	var close_rect := _get_close_rect(panel_rect)
	UI_THEME.draw_button(self, close_rect, _text("关闭", "Close"), BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 16, Vector2(12, 21))

func _draw_rename_button(panel_rect: Rect2) -> void:
	var rename_rect := _get_rename_rect(panel_rect)
	UI_THEME.draw_button(self, rename_rect, _text("重命名", "Rename"), BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 16, Vector2(10, 21))

	if is_renaming:
		var input_rect := _get_rename_input_rect(panel_rect)
		UI_THEME.draw_list_row(self, input_rect, Color(0.04, 0.05, 0.04, 0.96), BORDER_COLOR, contrast_scale, colorblind_mode)
		UI_THEME.draw_label(self, input_rect.position + Vector2(10, 22), rename_text + "|", input_rect.size.x - 20, 16, TEXT_COLOR, font_scale)

func _draw_columns(panel_rect: Rect2) -> void:
	inventory_rows.clear()
	chest_rows.clear()

	var left_rect := _get_column_rect(panel_rect, 0)
	var right_rect := _get_column_rect(panel_rect, 1)
	UI_THEME.draw_label(self, left_rect.position + Vector2(8, 24), _text("背包", "Inventory"), -1, 20, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, right_rect.position + Vector2(8, 24), _text("当前箱子", "Current Chest"), -1, 20, _accent_color(BORDER_COLOR), font_scale)

	for index in range(item_ids.size()):
		var item_id := item_ids[index]
		_draw_item_row(left_rect, index, item_id, int(inventory_data.get(item_id, 0)), "to_chest", inventory_rows)
		_draw_item_row(right_rect, index, item_id, int(chest_data.get(item_id, 0)), "to_inventory", chest_rows)

func _draw_chest_list(panel_rect: Rect2) -> void:
	list_rows.clear()
	var list_rect := _get_list_rect(panel_rect)
	UI_THEME.draw_label(self, list_rect.position + Vector2(8, 24), _text("箱子列表", "Chest List"), 126, 20, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, list_rect.position + Vector2(142, 24), _text("点击定位", "Click to locate"), 160, 13, _muted_color(), font_scale)
	for index in range(chest_summaries.size()):
		var summary: Dictionary = chest_summaries[index]
		var row_rect := Rect2(list_rect.position + Vector2(0, 42 + index * ROW_HEIGHT), Vector2(list_rect.size.x, ROW_HEIGHT - 5))
		var is_current := int(summary.get("x", -1)) == chest_position.x and int(summary.get("y", -1)) == chest_position.y
		UI_THEME.draw_list_row(self, row_rect, Color(0.20, 0.18, 0.10, 0.96) if is_current else (ROW_COLOR if index % 2 == 0 else ROW_ALT_COLOR), BORDER_COLOR if is_current else DISABLED_COLOR, contrast_scale, colorblind_mode)
		var line := "%s  (%d,%d)  x%d" % [
			str(summary.get("name", "")),
			int(summary.get("x", 0)),
			int(summary.get("y", 0)),
			int(summary.get("total_count", 0)),
		]
		UI_THEME.draw_label(self, row_rect.position + Vector2(8, 21), line, row_rect.size.x - 16, 15, TEXT_COLOR if is_current else _muted_color(), font_scale)
		list_rows.append({
			"cell": Vector2i(int(summary.get("x", 0)), int(summary.get("y", 0))),
			"rect": row_rect,
		})

func _draw_item_row(column_rect: Rect2, index: int, item_id: String, count: int, direction: String, rows: Array) -> void:
	var row_rect := Rect2(column_rect.position + Vector2(0, 42 + index * ROW_HEIGHT), Vector2(column_rect.size.x, ROW_HEIGHT - 5))
	var row_color := ROW_COLOR if index % 2 == 0 else ROW_ALT_COLOR
	UI_THEME.draw_list_row(self, row_rect, row_color, BORDER_COLOR if count > 0 else DISABLED_COLOR, contrast_scale, colorblind_mode)

	var item_name := str(item_names.get(item_id, item_id))
	UI_THEME.draw_label(self, row_rect.position + Vector2(10, 21), item_name, row_rect.size.x - 88, 16, TEXT_COLOR, font_scale)
	UI_THEME.draw_label(self, row_rect.position + Vector2(row_rect.size.x - 70, 21), "x%d" % count, 58, 16, TEXT_COLOR if count > 0 else _muted_color(), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)
	if count > 0:
		rows.append({
			"item_id": item_id,
			"direction": direction,
			"count": count,
			"rect": row_rect,
		})

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventMouseMotion:
		_update_hover((event as InputEventMouseMotion).position)
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_event := event as InputEventMouseButton
		var panel_rect := _get_panel_rect()
		if _get_close_rect(panel_rect).has_point(mouse_event.position):
			close_requested.emit()
			accept_event()
			return

		if rename_enabled and _get_rename_rect(panel_rect).has_point(mouse_event.position):
			is_renaming = true
			rename_text = chest_name
			queue_redraw()
			accept_event()
			return

		for row: Dictionary in inventory_rows + chest_rows:
			var row_rect: Rect2 = row.get("rect", Rect2())
			if row_rect.has_point(mouse_event.position):
				var amount := _transfer_amount_for_event(mouse_event, int(row.get("count", 0)))
				transfer_requested.emit(str(row.get("item_id", "")), str(row.get("direction", "")), amount)
				accept_event()
				return

		if list_enabled:
			for row: Dictionary in list_rows:
				var row_rect: Rect2 = row.get("rect", Rect2())
				if row_rect.has_point(mouse_event.position):
					locate_requested.emit(row.get("cell", Vector2i.ZERO))
					accept_event()
					return

		accept_event()

	if is_renaming and event is InputEventKey and event.pressed and not event.echo:
		var key_event := event as InputEventKey
		if key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
			_commit_rename()
		elif key_event.keycode == KEY_ESCAPE:
			is_renaming = false
			rename_text = chest_name
		elif key_event.keycode == KEY_BACKSPACE:
			rename_text = rename_text.substr(0, maxi(rename_text.length() - 1, 0))
		elif key_event.unicode > 0 and rename_text.length() < 18:
			rename_text += char(key_event.unicode)
		queue_redraw()
		accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_VISIBILITY_CHANGED:
		if not visible:
			_clear_hover()

func _update_hover(local_position: Vector2) -> void:
	for row: Dictionary in inventory_rows + chest_rows:
		var row_rect: Rect2 = row.get("rect", Rect2())
		if row_rect.has_point(local_position):
			var item_id := str(row.get("item_id", ""))
			hover_item_id = item_id
			hover_item_changed.emit(item_id, int(row.get("count", 0)), get_global_mouse_position())
			return
	_clear_hover()

func _clear_hover() -> void:
	if hover_item_id.is_empty():
		return
	hover_item_id = ""
	hover_item_cleared.emit()

func _get_panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	return Rect2((viewport_size - PANEL_SIZE) * 0.5, PANEL_SIZE)

func _get_close_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 104, 18), Vector2(78, 32))

func _get_rename_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 204, 18), Vector2(86, 32))

func _get_rename_input_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(318, 52), Vector2(260, 30))

func _get_column_rect(panel_rect: Rect2, column_index: int) -> Rect2:
	var column_width := 270.0 if list_enabled else 450.0
	return Rect2(panel_rect.position + Vector2(22 + column_index * (column_width + 18), 96), Vector2(column_width, panel_rect.size.y - 122))

func _get_list_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(608, 96), Vector2(350, panel_rect.size.y - 122))

func _transfer_amount_for_event(mouse_event: InputEventMouseButton, available_count: int) -> int:
	# Ctrl 用于快速清空当前堆叠，Shift 用于小批量转移；数量仍由 FarmScene 做最终校验。
	if mouse_event.ctrl_pressed:
		return available_count
	if mouse_event.shift_pressed:
		return mini(5, available_count)
	return 1

func _commit_rename() -> void:
	var clean_name := rename_text.strip_edges()
	if clean_name.is_empty():
		clean_name = chest_name
	is_renaming = false
	rename_requested.emit(clean_name.substr(0, 18))

func _format_title() -> String:
	if not panel_title_override.is_empty():
		return panel_title_override
	return "%s  (%d,%d)" % [chest_name if not chest_name.is_empty() else _text("简易箱子", "Simple Chest"), chest_position.x, chest_position.y]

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
