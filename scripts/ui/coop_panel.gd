class_name CoopPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

# 动物屋面板只负责展示动物状态并发出按钮请求；购买扣钱、喂食和存档由 FarmScene 处理。
signal feed_requested
signal stock_feed_requested
signal buy_requested
signal buy_duck_requested
signal buy_cow_requested
signal buy_goat_requested
signal upgrade_requested
signal rename_requested(chicken_index: int, next_name: String)
signal door_toggled
signal close_requested

const PANEL_SIZE := Vector2(760, 560)
const ROW_HEIGHT := 44.0
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.95)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.34)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.72, 0.74, 0.68, 1.0)
const ROW_COLOR := Color(0.14, 0.16, 0.13, 0.94)
const ROW_ALT_COLOR := Color(0.10, 0.12, 0.10, 0.94)
const BUTTON_COLOR := Color("5d3b22")
const DISABLED_COLOR := Color(0.25, 0.25, 0.23, 0.9)
const GOOD_COLOR := Color("6fb05a")
const WARN_COLOR := Color("d7b15b")
const BAD_COLOR := Color("c95b4b")

var language := "zh"
var font_scale := 1.0
var contrast_scale := 1.0
var colorblind_mode := 0
var coop_data := {}
var selected_index := -1
var is_renaming := false
var rename_text := ""
var buy_confirm_open := false
var buy_confirm_type := ""

func _ready() -> void:
	visible = false
	focus_mode = Control.FOCUS_ALL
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

func set_coop_data(next_data: Dictionary) -> void:
	coop_data = next_data.duplicate(true)
	if not _can_buy_current_type():
		buy_confirm_open = false
	var animals := _animal_rows()
	if animals.is_empty():
		selected_index = -1
		is_renaming = false
	elif selected_index < 0 or selected_index >= animals.size():
		selected_index = 0
	queue_redraw()

func open_panel() -> void:
	visible = true
	grab_focus()
	queue_redraw()

func close_panel() -> void:
	visible = false
	is_renaming = false
	buy_confirm_open = false
	buy_confirm_type = ""
	queue_redraw()

func _draw() -> void:
	if not visible:
		return
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), OVERLAY_COLOR)
	var panel_rect := _get_panel_rect()
	UI_THEME.draw_panel(self, panel_rect, PANEL_COLOR, BORDER_COLOR, contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 34), _panel_title(), 260, 25, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(22, 60), _summary_text(), panel_rect.size.x - 170, 15, _muted_color(), font_scale)
	_draw_house_scene(panel_rect)
	_draw_close_button(panel_rect)
	_draw_animal_rows(panel_rect)
	_draw_footer(panel_rect)
	_draw_buy_confirmation(panel_rect)

func _draw_close_button(panel_rect: Rect2) -> void:
	UI_THEME.draw_button(self, _get_close_rect(panel_rect), _text("关闭", "Close"), BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 15, Vector2(8, 22))

func _draw_house_scene(panel_rect: Rect2) -> void:
	var scene_rect := Rect2(panel_rect.position + Vector2(panel_rect.size.x - 268, 28), Vector2(138, 52))
	draw_rect(scene_rect, Color(0.12, 0.10, 0.07, 0.76))
	draw_rect(scene_rect, _accent_color(BORDER_COLOR), false, 1.0)
	var feed_ratio := clampf(float(coop_data.get("feed_stock", 0)) / maxf(float(coop_data.get("feed_capacity", 1)), 1.0), 0.0, 1.0)
	_draw_feed_trough(scene_rect.position + Vector2(12, 26), feed_ratio)
	if str(coop_data.get("building_type", "coop")) == "barn":
		_draw_bucket_tools(scene_rect.position + Vector2(58, 18))
		_draw_stall_mats(scene_rect.position + Vector2(96, 18))
	else:
		_draw_nest(scene_rect.position + Vector2(58, 18), bool(coop_data.get("pasture_door_open", false)))
		_draw_roost(scene_rect.position + Vector2(96, 17))
	var door_color := GOOD_COLOR if bool(coop_data.get("pasture_door_open", false)) else BAD_COLOR
	draw_rect(Rect2(scene_rect.position + Vector2(scene_rect.size.x - 18, 18), Vector2(8, 24)), door_color)
	draw_rect(Rect2(scene_rect.position + Vector2(scene_rect.size.x - 18, 18), Vector2(8, 24)), Color("2b241d"), false, 1.0)

func _draw_feed_trough(origin: Vector2, fill_ratio: float) -> void:
	draw_rect(Rect2(origin + Vector2(0, 7), Vector2(38, 10)), Color("704728"))
	draw_rect(Rect2(origin + Vector2(3, 4), Vector2(32, 7)), Color("5a3926"))
	var fill_width := roundi(30.0 * fill_ratio)
	if fill_width > 0:
		draw_rect(Rect2(origin + Vector2(4, 5), Vector2(fill_width, 4)), Color("d7b15b"))
	for x in [6, 14, 22, 30]:
		draw_line(origin + Vector2(x, 3), origin + Vector2(x - 4, 12), Color("f1d86a"), 1.0)

func _draw_nest(origin: Vector2, has_open_door: bool) -> void:
	draw_circle(origin + Vector2(11, 18), 12.0, Color("8e5b2e"))
	draw_circle(origin + Vector2(11, 16), 8.0, Color("d7b15b"))
	draw_circle(origin + Vector2(8, 15), 3.0, Color("f4ead0"))
	if has_open_door:
		draw_circle(origin + Vector2(15, 16), 3.0, Color("f1d86a"))

func _draw_roost(origin: Vector2) -> void:
	draw_line(origin + Vector2(0, 12), origin + Vector2(32, 12), Color("8d5a31"), 3.0)
	draw_line(origin + Vector2(6, 12), origin + Vector2(3, 24), Color("6b3f24"), 2.0)
	draw_line(origin + Vector2(26, 12), origin + Vector2(29, 24), Color("6b3f24"), 2.0)

func _draw_bucket_tools(origin: Vector2) -> void:
	draw_rect(Rect2(origin + Vector2(0, 12), Vector2(13, 15)), Color("5c6468"))
	draw_rect(Rect2(origin + Vector2(-1, 10), Vector2(15, 4)), Color("8d9aa0"))
	draw_line(origin + Vector2(24, 0), origin + Vector2(16, 27), Color("704728"), 2.0)
	draw_line(origin + Vector2(29, 2), origin + Vector2(30, 27), Color("704728"), 2.0)
	draw_rect(Rect2(origin + Vector2(21, -1), Vector2(8, 4)), Color("d7b15b"))
	draw_rect(Rect2(origin + Vector2(27, 25), Vector2(7, 4)), Color("5c6468"))

func _draw_stall_mats(origin: Vector2) -> void:
	for index in range(2):
		var x := index * 18
		draw_rect(Rect2(origin + Vector2(x, 11), Vector2(14, 15)), Color("8a6f4e"))
		draw_rect(Rect2(origin + Vector2(x + 2, 13), Vector2(10, 4)), Color("d7b15b"))

func _draw_animal_rows(panel_rect: Rect2) -> void:
	var animals := _animal_rows()
	if animals.is_empty():
		UI_THEME.draw_label(self, panel_rect.position + Vector2(28, 170), _text("这里还没有动物。", "No animals here yet."), panel_rect.size.x - 56, 18, _muted_color(), font_scale, HORIZONTAL_ALIGNMENT_CENTER)
		return
	for index in range(animals.size()):
		var animal: Dictionary = animals[index]
		var row_rect := _get_row_rect(panel_rect, index)
		UI_THEME.draw_list_row(self, row_rect, ROW_COLOR if index % 2 == 0 else ROW_ALT_COLOR, _mood_color(int(animal.get("mood", 0))), contrast_scale, colorblind_mode)
		if index == selected_index:
			draw_rect(row_rect.grow(1.0), _accent_color(BORDER_COLOR), false, 2.0)
		_draw_animal_icon(row_rect.position + Vector2(22, 20), int(animal.get("mood", 0)), str(animal.get("animal_type", "chicken")))
		UI_THEME.draw_label(self, row_rect.position + Vector2(50, 11), str(animal.get("name", "")), 140, 17, TEXT_COLOR, font_scale)
		UI_THEME.draw_label(self, row_rect.position + Vector2(50, 28), str(animal.get("mood_label", "")), 150, 13, _muted_color(), font_scale)
		_draw_badges(row_rect, animal)
		UI_THEME.draw_label(self, row_rect.position + Vector2(row_rect.size.x - 154, 16), str(animal.get("tomorrow_label", "")), 138, 15, _mood_color(int(animal.get("mood", 0))), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)

func _draw_badges(row_rect: Rect2, animal: Dictionary) -> void:
	var fed := bool(animal.get("fed", false))
	var petted := bool(animal.get("petted", false))
	UI_THEME.draw_intel_chip(self, Rect2(row_rect.position + Vector2(210, 8), Vector2(84, 24)), "condition" if fed else "known", _text("喂食", "Feed"), _text("已喂", "Fed") if fed else _text("未喂", "Hungry"), font_scale, contrast_scale, colorblind_mode, 10, MUTED_TEXT_COLOR)
	UI_THEME.draw_intel_chip(self, Rect2(row_rect.position + Vector2(302, 8), Vector2(92, 24)), "focus" if petted else "condition", _text("抚摸", "Pet"), _text("已摸", "Petted") if petted else _text("未摸", "No pet"), font_scale, contrast_scale, colorblind_mode, 10, MUTED_TEXT_COLOR)
	UI_THEME.draw_intel_chip(self, Rect2(row_rect.position + Vector2(402, 8), Vector2(116, 24)), _mood_intel_kind(int(animal.get("mood", 0))), _text("状态", "State"), str(animal.get("pasture_label", "%d" % int(animal.get("mood", 0)))), font_scale, contrast_scale, colorblind_mode, 10, MUTED_TEXT_COLOR)

func _mood_intel_kind(mood: int) -> String:
	if mood >= 70:
		return "focus"
	if mood >= 40:
		return "condition"
	return "known"

func _draw_footer(panel_rect: Rect2) -> void:
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, panel_rect.size.y - 106), _upgrade_summary_text(), panel_rect.size.x - 48, 15, _muted_color(), font_scale)
	if is_renaming:
		var input_rect := _get_rename_input_rect(panel_rect)
		UI_THEME.draw_panel(self, input_rect, Color(0.05, 0.06, 0.05, 0.96), BORDER_COLOR, contrast_scale, colorblind_mode)
		UI_THEME.draw_label(self, input_rect.position + Vector2(10, 8), rename_text, input_rect.size.x - 20, 16, TEXT_COLOR, font_scale)
	else:
		var hint := str(coop_data.get("capacity_hint", ""))
		if hint.is_empty():
			hint = _text("点击行选择动物；心情低落时即使喂食也可能停产。", "Click a row to select an animal; sad animals may skip produce.")
		UI_THEME.draw_label(self, panel_rect.position + Vector2(24, panel_rect.size.y - 78), hint, 430, 14, _muted_color(), font_scale)
	UI_THEME.draw_button(self, _get_rename_rect(panel_rect), _text("保存名字", "Save Name") if is_renaming else _text("重命名", "Rename"), BUTTON_COLOR if selected_index >= 0 else DISABLED_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 14, Vector2(8, 22))
	UI_THEME.draw_button(self, _get_door_rect(panel_rect), _door_button_label(), BUTTON_COLOR if bool(coop_data.get("can_toggle_door", true)) else DISABLED_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 12, Vector2(6, 19))
	UI_THEME.draw_button(self, _get_feed_rect(panel_rect), _text("喂食", "Feed"), BUTTON_COLOR if bool(coop_data.get("can_feed", false)) else DISABLED_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 15, Vector2(8, 22))
	UI_THEME.draw_button(self, _get_stock_feed_rect(panel_rect), _text("补草料", "Stock"), BUTTON_COLOR if bool(coop_data.get("can_stock_feed", false)) else DISABLED_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 14, Vector2(8, 22))
	UI_THEME.draw_button(self, _get_buy_rect(panel_rect), _primary_buy_label(), BUTTON_COLOR if bool(coop_data.get("can_buy", false)) else DISABLED_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 14, Vector2(8, 22))
	UI_THEME.draw_button(self, _get_buy_duck_rect(panel_rect), _secondary_buy_label(), BUTTON_COLOR if _can_buy_secondary_type() else DISABLED_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 14, Vector2(8, 22))
	UI_THEME.draw_button(self, _get_upgrade_rect(panel_rect), _text("升级", "Upgrade"), BUTTON_COLOR if bool(coop_data.get("can_upgrade", false)) else DISABLED_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 15, Vector2(8, 22))

func _draw_buy_confirmation(panel_rect: Rect2) -> void:
	if not buy_confirm_open:
		return
	var rect := _get_buy_confirm_panel_rect(panel_rect)
	UI_THEME.draw_panel(self, rect, Color(0.05, 0.06, 0.05, 0.98), BORDER_COLOR, contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, rect.position + Vector2(18, 30), _buy_confirm_title(), rect.size.x - 36, 20, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, rect.position + Vector2(18, 60), _buy_confirm_text(), rect.size.x - 36, 16, _muted_color(), font_scale)
	UI_THEME.draw_button(self, _get_buy_confirm_rect(panel_rect), _text("确认", "Confirm"), BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 15, Vector2(8, 22))
	UI_THEME.draw_button(self, _get_buy_cancel_rect(panel_rect), _text("取消", "Cancel"), DISABLED_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 15, Vector2(8, 22))

func _draw_animal_icon(center: Vector2, mood: int, animal_type: String) -> void:
	if animal_type == "duck":
		draw_circle(center, 14.0, Color("2b241d"))
		draw_circle(center, 11.0, Color("d8edf2"))
		draw_circle(center + Vector2(4, -8), 5.0, Color("d8edf2"))
		draw_circle(center + Vector2(6, -9), 1.1, Color("2b241d"))
		draw_polygon(PackedVector2Array([center + Vector2(10, -8), center + Vector2(17, -6), center + Vector2(10, -4)]), PackedColorArray([Color("e6a33f")]))
		draw_circle(center + Vector2(-8, -12), 2.2, _mood_color(mood))
		return
	if animal_type == "cow":
		draw_circle(center, 14.0, Color("2b241d"))
		draw_circle(center, 11.0, Color("f4efe4"))
		draw_circle(center + Vector2(-5, 0), 3.5, Color("6b4a3b"))
		draw_circle(center + Vector2(4, -5), 3.0, Color("6b4a3b"))
		draw_circle(center + Vector2(3, -9), 5.5, Color("f4efe4"))
		draw_circle(center + Vector2(5, -10), 1.1, Color("2b241d"))
		draw_polygon(PackedVector2Array([center + Vector2(-1, -14), center + Vector2(-6, -18), center + Vector2(-3, -11)]), PackedColorArray([Color("d3b780")]))
		draw_polygon(PackedVector2Array([center + Vector2(6, -14), center + Vector2(11, -18), center + Vector2(8, -11)]), PackedColorArray([Color("d3b780")]))
		draw_circle(center + Vector2(-8, -12), 2.2, _mood_color(mood))
		return
	if animal_type == "goat":
		draw_circle(center, 14.0, Color("2b241d"))
		draw_circle(center, 11.0, Color("d9d0bb"))
		draw_circle(center + Vector2(4, -9), 5.5, Color("b8aa8f"))
		draw_circle(center + Vector2(6, -10), 1.1, Color("2b241d"))
		draw_polygon(PackedVector2Array([center + Vector2(0, -14), center + Vector2(-5, -20), center + Vector2(3, -14)]), PackedColorArray([Color("d8c37a")]))
		draw_polygon(PackedVector2Array([center + Vector2(7, -14), center + Vector2(13, -20), center + Vector2(10, -13)]), PackedColorArray([Color("d8c37a")]))
		draw_circle(center + Vector2(-8, -12), 2.2, _mood_color(mood))
		return
	if animal_type == "sheep":
		draw_circle(center, 14.0, Color("2b241d"))
		draw_circle(center + Vector2(-5, 0), 8.0, Color("f2eee4"))
		draw_circle(center + Vector2(2, -3), 8.5, Color("f2eee4"))
		draw_circle(center + Vector2(6, -9), 5.2, Color("6f5b4a"))
		draw_circle(center + Vector2(8, -10), 1.1, Color("2b241d"))
		draw_circle(center + Vector2(-8, -12), 2.2, _mood_color(mood))
		return
	draw_circle(center, 14.0, Color("2b241d"))
	draw_circle(center, 11.0, Color("f2df9b"))
	draw_circle(center + Vector2(4, -8), 5.0, Color("f2df9b"))
	draw_circle(center + Vector2(6, -9), 1.1, Color("2b241d"))
	draw_circle(center + Vector2(1, -14), 2.0, Color("d95b48"))
	draw_polygon(PackedVector2Array([center + Vector2(10, -8), center + Vector2(16, -6), center + Vector2(10, -4)]), PackedColorArray([Color("e09a3b")]))
	draw_circle(center + Vector2(-8, -12), 2.2, _mood_color(mood))

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if is_renaming and event is InputEventKey and event.pressed:
		_handle_rename_key(event as InputEventKey)
		accept_event()
		return
	if buy_confirm_open and event is InputEventKey and event.pressed:
		var key_event := event as InputEventKey
		if key_event.keycode == KEY_ESCAPE:
			buy_confirm_open = false
			queue_redraw()
			accept_event()
			return
		if key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
			buy_confirm_open = false
			_emit_buy_confirmed()
			accept_event()
			return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_event := event as InputEventMouseButton
		var panel_rect := _get_panel_rect()
		if buy_confirm_open:
			if _get_buy_confirm_rect(panel_rect).has_point(mouse_event.position):
				buy_confirm_open = false
				_emit_buy_confirmed()
				accept_event()
				return
			if _get_buy_cancel_rect(panel_rect).has_point(mouse_event.position):
				buy_confirm_open = false
				queue_redraw()
				accept_event()
				return
			if not _get_buy_confirm_panel_rect(panel_rect).has_point(mouse_event.position):
				buy_confirm_open = false
				queue_redraw()
			accept_event()
			return
		if _get_close_rect(panel_rect).has_point(mouse_event.position):
			close_requested.emit()
			accept_event()
			return
		var clicked_row := _row_index_at(panel_rect, mouse_event.position)
		if clicked_row >= 0:
			selected_index = clicked_row
			is_renaming = false
			queue_redraw()
			accept_event()
			return
		if _get_rename_rect(panel_rect).has_point(mouse_event.position):
			if is_renaming:
				_submit_rename()
			elif selected_index >= 0:
				_begin_rename()
			accept_event()
			return
		if _get_door_rect(panel_rect).has_point(mouse_event.position):
			door_toggled.emit()
			accept_event()
			return
		if _get_feed_rect(panel_rect).has_point(mouse_event.position):
			feed_requested.emit()
			accept_event()
			return
		if _get_stock_feed_rect(panel_rect).has_point(mouse_event.position):
			stock_feed_requested.emit()
			accept_event()
			return
		if _get_buy_rect(panel_rect).has_point(mouse_event.position):
			if bool(coop_data.get("can_buy", false)):
				buy_confirm_type = str(coop_data.get("primary_buy_type", "chicken"))
				buy_confirm_open = true
				queue_redraw()
			accept_event()
			return
		if _get_buy_duck_rect(panel_rect).has_point(mouse_event.position):
			var secondary_type := _secondary_buy_type()
			if _can_buy_secondary_type():
				buy_confirm_type = secondary_type
				buy_confirm_open = true
				queue_redraw()
			accept_event()
			return
		if _get_upgrade_rect(panel_rect).has_point(mouse_event.position):
			upgrade_requested.emit()
			accept_event()
			return
		accept_event()

func _handle_rename_key(key_event: InputEventKey) -> void:
	if key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
		_submit_rename()
		return
	if key_event.keycode == KEY_ESCAPE:
		is_renaming = false
		queue_redraw()
		return
	if key_event.keycode == KEY_BACKSPACE:
		if not rename_text.is_empty():
			rename_text = rename_text.substr(0, rename_text.length() - 1)
			queue_redraw()
		return
	if key_event.unicode >= 32 and rename_text.length() < 16:
		rename_text += char(key_event.unicode)
		queue_redraw()

func _get_panel_rect() -> Rect2:
	return Rect2((get_viewport_rect().size - PANEL_SIZE) * 0.5, PANEL_SIZE)

func _get_close_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 104, 18), Vector2(78, 30))

func _get_feed_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 510, panel_rect.size.y - 58), Vector2(74, 34))

func _get_stock_feed_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 428, panel_rect.size.y - 58), Vector2(78, 34))

func _get_buy_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 342, panel_rect.size.y - 58), Vector2(70, 34))

func _get_buy_duck_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 264, panel_rect.size.y - 58), Vector2(70, 34))

func _get_upgrade_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 186, panel_rect.size.y - 58), Vector2(162, 34))

func _get_buy_confirm_panel_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(178, 188), Vector2(404, 152))

func _get_buy_confirm_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(332, 288), Vector2(96, 34))

func _get_buy_cancel_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(444, 288), Vector2(96, 34))

func _get_rename_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(24, panel_rect.size.y - 58), Vector2(112, 34))

func _get_door_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 112, 54), Vector2(88, 28))

func _get_rename_input_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(148, panel_rect.size.y - 58), Vector2(70, 34))

func _get_row_rect(panel_rect: Rect2, index: int) -> Rect2:
	return Rect2(panel_rect.position + Vector2(22, 92 + index * ROW_HEIGHT), Vector2(panel_rect.size.x - 44, ROW_HEIGHT - 6))

func _row_index_at(panel_rect: Rect2, point: Vector2) -> int:
	var animals := _animal_rows()
	for index in range(animals.size()):
		if _get_row_rect(panel_rect, index).has_point(point):
			return index
	return -1

func _begin_rename() -> void:
	var animals := _animal_rows()
	if selected_index < 0 or selected_index >= animals.size():
		return
	var animal: Dictionary = animals[selected_index]
	rename_text = str(animal.get("name", ""))
	is_renaming = true
	grab_focus()
	queue_redraw()

func _submit_rename() -> void:
	if selected_index < 0:
		return
	var cleaned := rename_text.strip_edges()
	if cleaned.is_empty():
		cleaned = _text("动物 %d" % [selected_index + 1], "Animal %d" % [selected_index + 1])
	rename_requested.emit(selected_index, cleaned)
	is_renaming = false
	queue_redraw()

func _summary_text() -> String:
	if str(coop_data.get("building_type", "coop")) == "barn":
		return _text(
			"Lv.%d  牛%d / 羊%d / 绵%d / 容量%d  草料%d/%d  纤维x%d" % [int(coop_data.get("level", 1)), int(coop_data.get("cow_count", 0)), int(coop_data.get("goat_count", 0)), int(coop_data.get("sheep_count", 0)), int(coop_data.get("max_count", 0)), int(coop_data.get("feed_stock", 0)), int(coop_data.get("feed_capacity", 0)), int(coop_data.get("feed_count", 0))],
			"Lv.%d  Cows %d / Goats %d / Sheep %d / Slots %d  Feed %d/%d  Fiber x%d" % [int(coop_data.get("level", 1)), int(coop_data.get("cow_count", 0)), int(coop_data.get("goat_count", 0)), int(coop_data.get("sheep_count", 0)), int(coop_data.get("max_count", 0)), int(coop_data.get("feed_stock", 0)), int(coop_data.get("feed_capacity", 0)), int(coop_data.get("feed_count", 0))]
		)
	return _text(
		"Lv.%d  鸡%d / 鸭%d / 容量%d  草料%d/%d  纤维x%d" % [int(coop_data.get("level", 1)), int(coop_data.get("chicken_count", 0)), int(coop_data.get("duck_count", 0)), int(coop_data.get("max_count", 0)), int(coop_data.get("feed_stock", 0)), int(coop_data.get("feed_capacity", 0)), int(coop_data.get("feed_count", 0))],
		"Lv.%d  Hens %d / Ducks %d / Slots %d  Feed %d/%d  Fiber x%d" % [int(coop_data.get("level", 1)), int(coop_data.get("chicken_count", 0)), int(coop_data.get("duck_count", 0)), int(coop_data.get("max_count", 0)), int(coop_data.get("feed_stock", 0)), int(coop_data.get("feed_capacity", 0)), int(coop_data.get("feed_count", 0))]
	)

func _upgrade_summary_text() -> String:
	if bool(coop_data.get("is_max_level", false)):
		return _text("建筑已满级：容量更大，心情更稳定，并启用自动喂食槽。", "Building maxed: larger capacity, steadier mood, and auto-feeder.")
	return str(coop_data.get("upgrade_label", ""))

func _door_button_label() -> String:
	if bool(coop_data.get("is_rainy", false)):
		return _text("雨天关门", "Rain Closed")
	return _text("关门", "Close Door") if bool(coop_data.get("pasture_door_open", false)) else _text("开门", "Open Door")

func _animal_rows() -> Array:
	if coop_data.has("animals"):
		return coop_data.get("animals", [])
	return coop_data.get("chickens", [])

func _buy_confirm_title() -> String:
	if buy_confirm_type == "cow":
		return _text("确认购买奶牛？", "Buy a cow?")
	if buy_confirm_type == "goat":
		return _text("确认购买牛棚动物？", "Buy a barn animal?")
	return _text("确认购买鸭子？", "Buy a duck?") if buy_confirm_type == "duck" else _text("确认购买小鸡？", "Buy a chick?")

func _buy_confirm_text() -> String:
	if buy_confirm_type == "cow":
		return str(coop_data.get("buy_cow_confirm_text", ""))
	if buy_confirm_type == "goat":
		return str(coop_data.get("buy_goat_confirm_text", ""))
	return str(coop_data.get("buy_duck_confirm_text", "")) if buy_confirm_type == "duck" else str(coop_data.get("buy_confirm_text", ""))

func _emit_buy_confirmed() -> void:
	match buy_confirm_type:
		"duck":
			buy_duck_requested.emit()
		"cow":
			buy_cow_requested.emit()
		"goat":
			buy_goat_requested.emit()
		_:
			buy_requested.emit()

func _can_buy_current_type() -> bool:
	match buy_confirm_type:
		"duck":
			return bool(coop_data.get("can_buy_duck", false))
		"cow":
			return bool(coop_data.get("can_buy_cow", false))
		"goat":
			return bool(coop_data.get("can_buy_goat", false))
		"chicken":
			return bool(coop_data.get("can_buy", false))
		_:
			return true

func _panel_title() -> String:
	return str(coop_data.get("title", _text("动物屋状态", "Animal House Status")))

func _primary_buy_label() -> String:
	if str(coop_data.get("primary_buy_type", "chicken")) == "cow":
		return _text("买牛", "Cow")
	return _text("买鸡", "Hen")

func _secondary_buy_label() -> String:
	if str(coop_data.get("building_type", "coop")) == "barn":
		return _text("买山羊/绵羊", "Goat/Sheep")
	return _text("买鸭", "Duck")

func _secondary_buy_type() -> String:
	return "goat" if str(coop_data.get("building_type", "coop")) == "barn" else "duck"

func _can_buy_secondary_type() -> bool:
	if _secondary_buy_type() == "goat":
		return bool(coop_data.get("can_buy_goat", false))
	return bool(coop_data.get("can_buy_duck", false))

func _mood_color(mood: int) -> Color:
	if mood >= 75:
		return GOOD_COLOR
	if mood >= 35:
		return WARN_COLOR
	return BAD_COLOR

func _accent_color(color: Color) -> Color:
	return UI_THEME.assist_color(color, contrast_scale, colorblind_mode)

func _muted_color() -> Color:
	return UI_THEME.contrast_color(MUTED_TEXT_COLOR, contrast_scale)

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en
