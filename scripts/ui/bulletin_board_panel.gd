class_name BulletinBoardPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

# 公告板面板展示每日候选委托；选择和提交只发出意图，具体校验由 FarmScene 处理。
signal quest_selected(quest_id: String)
signal submit_requested
signal close_requested

const PANEL_SIZE := Vector2(700, 575)
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.95)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.34)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.82, 0.84, 0.78, 1.0)
const COMPLETE_COLOR := Color("7bd88f")
const BUTTON_COLOR := Color("5d3b22")
const BUTTON_HOVER_COLOR := Color("7a4c27")
const DISABLED_COLOR := Color(0.25, 0.25, 0.23, 0.9)
const FILTER_IDS := ["all", "gather", "crop", "mixed"]
const SORT_IDS := ["default", "gold", "friendship", "items"]

var language := "zh"
var font_scale := 1.0
var contrast_scale := 1.0
var colorblind_mode := 0
var board_data := {}
var hovered_button := ""
var hovered_quest_id := ""
var option_rows: Array[Dictionary] = []
var filter_mode := "all"
var sort_mode := "default"
var hall_confirm_open := false
var hall_confirm_data := {}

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

func set_board_data(next_data: Dictionary) -> void:
	board_data = next_data.duplicate(true)
	hall_confirm_data = board_data.get("hall_confirm", {}).duplicate(true)
	if hall_confirm_open and hall_confirm_data.is_empty():
		hall_confirm_open = false
	queue_redraw()

func open_panel() -> void:
	visible = true
	hovered_button = ""
	hovered_quest_id = ""
	hall_confirm_open = false
	queue_redraw()

func close_panel() -> void:
	visible = false
	hovered_button = ""
	hovered_quest_id = ""
	hall_confirm_open = false
	queue_redraw()

func _draw() -> void:
	if not visible:
		return

	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), OVERLAY_COLOR)
	var panel_rect := _get_panel_rect()
	UI_THEME.draw_panel(self, panel_rect, PANEL_COLOR, BORDER_COLOR, contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 40), _text("公告板", "Bulletin Board"), 260, 28, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 70), str(board_data.get("day_label", "")), 380, 15, _muted_color(), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(356, 70), str(board_data.get("reputation", "")), 320, 15, _accent_color(BORDER_COLOR), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 94), str(board_data.get("next_unlock", "")), 330, 13, _accent_color(Color("f1d86a")), font_scale)
	UI_THEME.draw_label(self, panel_rect.position + Vector2(356, 94), str(board_data.get("streak_preview", "")), 320, 13, _muted_color(), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_filter_sort_controls(panel_rect)
	_draw_options(panel_rect)
	_draw_buttons(panel_rect)
	_draw_hover_preview(panel_rect)
	if hall_confirm_open:
		_draw_hall_confirm_dialog(panel_rect)

func _draw_options(panel_rect: Rect2) -> void:
	option_rows.clear()
	var options := _visible_options()
	if options.is_empty():
		UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 198), _text("没有符合筛选的委托。", "No commissions match the filter."), 320, 18, _muted_color(), font_scale)
		return

	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 158), _text("选择今日委托", "Choose Today's Commission"), 360, 17, _accent_color(BORDER_COLOR), font_scale)
	var selected_id := str(board_data.get("selected_quest_id", ""))
	var completed := bool(board_data.get("completed", false))
	for index in range(mini(options.size(), 4)):
		var option: Dictionary = options[index]
		var quest_id := str(option.get("id", ""))
		var row_rect := Rect2(panel_rect.position + Vector2(24, 184 + index * 72), Vector2(panel_rect.size.x - 48, 62))
		var selected := quest_id == selected_id
		var hovered := quest_id == hovered_quest_id
		var row_color := Color(0.18, 0.15, 0.09, 0.95) if selected else Color(0.12, 0.11, 0.08, 0.88)
		if hovered and selected_id.is_empty():
			row_color = Color(0.16, 0.14, 0.10, 0.95)
		UI_THEME.draw_list_row(self, row_rect, row_color, COMPLETE_COLOR if completed and selected else BORDER_COLOR if selected else Color(0.33, 0.30, 0.22), contrast_scale, colorblind_mode)

		_draw_type_badge(row_rect.position + Vector2(14, 10), str(option.get("type_label", "")), str(option.get("type_key", "")))
		UI_THEME.draw_label(self, row_rect.position + Vector2(82, 22), str(option.get("title", "")), 230, 17, TEXT_COLOR, font_scale)
		UI_THEME.draw_label(self, row_rect.position + Vector2(14, 42), str(option.get("description", "")), 270, 13, _muted_color(), font_scale)
		UI_THEME.draw_intel_chip(self, Rect2(row_rect.position + Vector2(300, 14), Vector2(166, 18)), "condition", _text("进度", "Progress"), str(option.get("progress", "")), font_scale, contrast_scale, colorblind_mode, 10, MUTED_TEXT_COLOR)
		UI_THEME.draw_intel_chip(self, Rect2(row_rect.position + Vector2(300, 38), Vector2(166, 18)), "focus", _text("奖励", "Reward"), str(option.get("reward", "")), font_scale, contrast_scale, colorblind_mode, 10, MUTED_TEXT_COLOR)
		UI_THEME.draw_label(self, row_rect.position + Vector2(row_rect.size.x - 126, 43), str(option.get("deadline", "")), 108, 12, _accent_color(BORDER_COLOR), font_scale, HORIZONTAL_ALIGNMENT_RIGHT)
		_draw_recommend_badge(row_rect.position + Vector2(row_rect.size.x - 162, 8), str(option.get("recommend_label", "")), str(option.get("recommend_key", "")))
		_draw_option_tag(row_rect, selected, completed, not selected_id.is_empty())
		option_rows.append({"id": quest_id, "rect": row_rect})

func _draw_filter_sort_controls(panel_rect: Rect2) -> void:
	UI_THEME.draw_label(self, panel_rect.position + Vector2(24, 122), _text("筛选", "Filter"), 48, 13, _muted_color(), font_scale)
	var filter_x := 76.0
	for filter_id in FILTER_IDS:
		_draw_toggle_button(_filter_rect(panel_rect, filter_id, filter_x), _filter_label(filter_id), "filter:%s" % filter_id, filter_mode == filter_id)
		filter_x += 78.0

	UI_THEME.draw_label(self, panel_rect.position + Vector2(398, 122), _text("排序", "Sort"), 44, 13, _muted_color(), font_scale)
	var sort_x := 442.0
	for sort_id in SORT_IDS:
		_draw_toggle_button(_sort_rect(panel_rect, sort_id, sort_x), _sort_label(sort_id), "sort:%s" % sort_id, sort_mode == sort_id)
		sort_x += 60.0

func _draw_toggle_button(rect: Rect2, label: String, button_id: String, active: bool) -> void:
	var color := BUTTON_HOVER_COLOR if hovered_button == button_id else Color(0.15, 0.13, 0.10, 0.95)
	if active:
		color = Color(0.28, 0.22, 0.12, 0.98)
	UI_THEME.draw_button(self, rect, label, color, BORDER_COLOR if active else Color(0.33, 0.30, 0.22), _accent_color(BORDER_COLOR) if active else _muted_color(), font_scale, contrast_scale, colorblind_mode, 12, Vector2(6, 17))

# 鼠标悬停候选时显示完整需求、奖励拆分和完成后会触发的声望/连续奖励。
func _draw_hover_preview(panel_rect: Rect2) -> void:
	if hall_confirm_open:
		return
	var option := _hovered_option()
	if option.is_empty():
		return

	var mouse_position := get_viewport().get_mouse_position()
	var preview_size := Vector2(306, 164)
	var preview_position := mouse_position + Vector2(18, 18)
	if preview_position.x + preview_size.x > panel_rect.position.x + panel_rect.size.x - 16:
		preview_position.x = mouse_position.x - preview_size.x - 18
	if preview_position.y + preview_size.y > panel_rect.position.y + panel_rect.size.y - 74:
		preview_position.y = mouse_position.y - preview_size.y - 18
	var preview_rect := Rect2(preview_position, preview_size)

	UI_THEME.draw_panel(self, preview_rect, Color(0.07, 0.07, 0.06, 0.98), BORDER_COLOR, contrast_scale, colorblind_mode, 1.0)
	_draw_type_badge(preview_rect.position + Vector2(12, 10), str(option.get("type_label", "")), str(option.get("type_key", "")))
	UI_THEME.draw_label(self, preview_rect.position + Vector2(80, 26), str(option.get("title", "")), 190, 16, TEXT_COLOR, font_scale)

	var detail_lines: Array = option.get("detail_lines", [])
	for index in range(mini(detail_lines.size(), 5)):
		var color := _accent_color(Color("f1d86a")) if index == 1 else _recommend_color(str(option.get("recommend_key", ""))) if index == 2 else _accent_color(BORDER_COLOR) if index >= 3 else _muted_color()
		UI_THEME.draw_label(self, preview_rect.position + Vector2(14, 54 + index * 22), str(detail_lines[index]), preview_rect.size.x - 28, 13, color, font_scale)

# 绘制当前背包能否完成委托的推荐标记，帮助玩家快速判断接取成本。
func _draw_recommend_badge(position: Vector2, label: String, recommend_key: String) -> void:
	var badge_rect := Rect2(position, Vector2(66, 22))
	UI_THEME.draw_intel_chip(self, badge_rect, _recommend_kind(recommend_key), _text("推荐", "Fit"), label, font_scale, contrast_scale, colorblind_mode, 10, MUTED_TEXT_COLOR)

func _draw_hall_confirm_dialog(panel_rect: Rect2) -> void:
	var dialog_rect := _hall_confirm_rect(panel_rect)
	draw_rect(panel_rect, Color(0.0, 0.0, 0.0, 0.42))
	UI_THEME.draw_panel(self, dialog_rect, PANEL_COLOR.lightened(0.035), BORDER_COLOR, contrast_scale, colorblind_mode)
	UI_THEME.draw_label(self, dialog_rect.position + Vector2(24, 34), _text("确认提交旧会馆目标", "Confirm Old Hall Turn-In"), dialog_rect.size.x - 48, 23, _accent_color(BORDER_COLOR), font_scale)
	UI_THEME.draw_label(self, dialog_rect.position + Vector2(24, 62), str(hall_confirm_data.get("title", "")), dialog_rect.size.x - 48, 17, TEXT_COLOR, font_scale)
	UI_THEME.draw_label(self, dialog_rect.position + Vector2(24, 88), str(hall_confirm_data.get("warning", "")), dialog_rect.size.x - 48, 13, _accent_color(Color("f1d86a")), font_scale)

	var y := dialog_rect.position.y + 122.0
	y = _draw_hall_confirm_section(dialog_rect, y, _text("将扣除", "Will Remove"), hall_confirm_data.get("cost_lines", []), "condition")
	y = _draw_hall_confirm_section(dialog_rect, y + 8.0, _text("解锁奖励", "Unlocks"), hall_confirm_data.get("reward_lines", []), "focus")
	y = _draw_hall_confirm_section(dialog_rect, y + 8.0, _text("世界变化", "World Change"), hall_confirm_data.get("world_lines", []), "known")
	UI_THEME.draw_button(self, _hall_confirm_button_rect(dialog_rect, "cancel"), _text("取消", "Cancel"), BUTTON_HOVER_COLOR if hovered_button == "hall_cancel" else BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 14, Vector2(8, 21))
	UI_THEME.draw_button(self, _hall_confirm_button_rect(dialog_rect, "confirm"), _text("确认提交", "Confirm"), BUTTON_HOVER_COLOR if hovered_button == "hall_confirm" else BUTTON_COLOR, BORDER_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 14, Vector2(8, 21))

func _draw_hall_confirm_section(dialog_rect: Rect2, y: float, title: String, raw_lines: Array, kind: String) -> float:
	UI_THEME.draw_intel_chip(self, Rect2(Vector2(dialog_rect.position.x + 24, y), Vector2(104, 20)), kind, title, "", font_scale, contrast_scale, colorblind_mode, 10, MUTED_TEXT_COLOR)
	var lines: Array = raw_lines
	if lines.is_empty():
		lines = [_text("无", "None")]
	for index in range(mini(lines.size(), 3)):
		UI_THEME.draw_label(self, Vector2(dialog_rect.position.x + 142, y + 15.0 + float(index) * 19.0), str(lines[index]), dialog_rect.size.x - 170, 13, TEXT_COLOR if index == 0 else _muted_color(), font_scale)
	return y + 22.0 + float(mini(lines.size(), 3)) * 19.0

func _recommend_kind(recommend_key: String) -> String:
	match recommend_key:
		"ready":
			return "focus"
		"close":
			return "condition"
		_:
			return "known"

func _recommend_color(recommend_key: String) -> Color:
	match recommend_key:
		"ready":
			return COMPLETE_COLOR
		"close":
			return _accent_color(Color("f1d86a"))
		_:
			return Color("ff8a7a")

# 绘制委托类型短标签，让玩家不用读完描述也能判断偏采集还是偏种植。
func _draw_type_badge(position: Vector2, label: String, type_key: String) -> void:
	var badge_rect := Rect2(position, Vector2(58, 22))
	var color := _type_badge_color(type_key)
	UI_THEME.draw_badge(self, badge_rect, label, color, font_scale, contrast_scale, colorblind_mode)

# 类型颜色保持稳定，后续替换成 PNG 图标时也能沿用同一组 key。
func _type_badge_color(type_key: String) -> Color:
	match type_key:
		"wood":
			return Color("7bd88f")
		"stone":
			return Color("b8c0cc")
		"crop":
			return _accent_color(Color("f1d86a"))
		"mixed":
			return Color("d59cff")
		_:
			return _accent_color(BORDER_COLOR)

func _draw_option_tag(row_rect: Rect2, selected: bool, completed: bool, locked: bool) -> void:
	var label := _text("可接", "Available")
	var color := BORDER_COLOR
	if completed and selected:
		label = _text("已完成", "Done")
		color = COMPLETE_COLOR
	elif selected:
		label = _text("已接取", "Accepted")
		color = COMPLETE_COLOR
	elif locked:
		label = _text("未选择", "Skipped")
		color = MUTED_TEXT_COLOR
	UI_THEME.draw_label(self, row_rect.position + Vector2(row_rect.size.x - 92, 22), label, 74, 13, _accent_color(color), font_scale, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_buttons(panel_rect: Rect2) -> void:
	_draw_button(_button_rect(panel_rect, "submit"), _submit_label(), "submit", bool(board_data.get("can_submit", false)))
	_draw_button(_button_rect(panel_rect, "close"), _text("关闭", "Close"), "close", true)

func _draw_button(rect: Rect2, label: String, button_id: String, enabled: bool) -> void:
	var color := DISABLED_COLOR if not enabled else BUTTON_HOVER_COLOR if hovered_button == button_id else BUTTON_COLOR
	UI_THEME.draw_button(self, rect, label, color, BORDER_COLOR if enabled else DISABLED_COLOR, TEXT_COLOR, font_scale, contrast_scale, colorblind_mode, 16, Vector2(8, 25))

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventMouseMotion:
		var mouse_position := (event as InputEventMouseMotion).position
		hovered_button = _button_at(mouse_position)
		hovered_quest_id = "" if hall_confirm_open else _quest_at(mouse_position)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_position := (event as InputEventMouseButton).position
		if hall_confirm_open:
			match _button_at(mouse_position):
				"hall_confirm":
					hall_confirm_open = false
					submit_requested.emit()
				"hall_cancel":
					hall_confirm_open = false
					queue_redraw()
			accept_event()
			return
		var clicked_quest_id := _quest_at(mouse_position)
		if not clicked_quest_id.is_empty() and str(board_data.get("selected_quest_id", "")).is_empty():
			quest_selected.emit(clicked_quest_id)
		else:
			var button_id := _button_at(mouse_position)
			if button_id.begins_with("filter:"):
				filter_mode = button_id.trim_prefix("filter:")
				queue_redraw()
			elif button_id.begins_with("sort:"):
				sort_mode = button_id.trim_prefix("sort:")
				queue_redraw()
			else:
				match button_id:
					"submit":
						if bool(board_data.get("can_submit", false)):
							if _has_hall_confirm():
								hall_confirm_open = true
								queue_redraw()
							else:
								submit_requested.emit()
					"close":
						close_requested.emit()
		accept_event()

# 根据当前筛选和排序设置生成只用于显示的候选列表，不改变真实每日候选顺序。
func _visible_options() -> Array:
	var filtered: Array = []
	for raw_option in board_data.get("options", []):
		if typeof(raw_option) != TYPE_DICTIONARY:
			continue
		var option: Dictionary = raw_option
		if _option_matches_filter(option):
			filtered.append(option)
	if sort_mode != "default":
		filtered.sort_custom(_compare_options_for_sort)
	return filtered

func _option_matches_filter(option: Dictionary) -> bool:
	match filter_mode:
		"gather":
			return ["wood", "stone", "resource"].has(str(option.get("type_key", "")))
		"crop":
			return str(option.get("type_key", "")) == "crop"
		"mixed":
			return str(option.get("type_key", "")) == "mixed"
		_:
			return true

func _compare_options_for_sort(a: Dictionary, b: Dictionary) -> bool:
	match sort_mode:
		"gold":
			return int(a.get("gold_reward", 0)) > int(b.get("gold_reward", 0))
		"friendship":
			return int(a.get("friendship_reward", 0)) > int(b.get("friendship_reward", 0))
		"items":
			return int(a.get("item_reward_count", 0)) > int(b.get("item_reward_count", 0))
		_:
			return int(a.get("option_index", 0)) < int(b.get("option_index", 0))

func _hovered_option() -> Dictionary:
	if hovered_quest_id.is_empty():
		return {}
	for raw_option in _visible_options():
		var option: Dictionary = raw_option
		if str(option.get("id", "")) == hovered_quest_id:
			return option
	return {}

func _quest_at(position: Vector2) -> String:
	for row: Dictionary in option_rows:
		var row_rect: Rect2 = row.get("rect", Rect2())
		if row_rect.has_point(position):
			return str(row.get("id", ""))
	return ""

func _button_at(position: Vector2) -> String:
	var panel_rect := _get_panel_rect()
	if hall_confirm_open:
		var dialog_rect := _hall_confirm_rect(panel_rect)
		if _hall_confirm_button_rect(dialog_rect, "confirm").has_point(position):
			return "hall_confirm"
		if _hall_confirm_button_rect(dialog_rect, "cancel").has_point(position):
			return "hall_cancel"
		return ""
	for filter_id in FILTER_IDS:
		if _filter_rect(panel_rect, filter_id, 76.0 + FILTER_IDS.find(filter_id) * 78.0).has_point(position):
			return "filter:%s" % filter_id
	for sort_id in SORT_IDS:
		if _sort_rect(panel_rect, sort_id, 442.0 + SORT_IDS.find(sort_id) * 60.0).has_point(position):
			return "sort:%s" % sort_id
	for button_id in ["submit", "close"]:
		if _button_rect(panel_rect, button_id).has_point(position):
			return button_id
	return ""

func _filter_rect(panel_rect: Rect2, _filter_id: String, x: float) -> Rect2:
	return Rect2(panel_rect.position + Vector2(x, 108), Vector2(70, 24))

func _sort_rect(panel_rect: Rect2, _sort_id: String, x: float) -> Rect2:
	return Rect2(panel_rect.position + Vector2(x, 108), Vector2(54, 24))

func _button_rect(panel_rect: Rect2, button_id: String) -> Rect2:
	match button_id:
		"submit":
			return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 244, panel_rect.size.y - 62), Vector2(120, 38))
		_:
			return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 108, panel_rect.size.y - 62), Vector2(84, 38))

func _has_hall_confirm() -> bool:
	return not hall_confirm_data.is_empty()

func _hall_confirm_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(84, 96), Vector2(panel_rect.size.x - 168, 356))

func _hall_confirm_button_rect(dialog_rect: Rect2, button_id: String) -> Rect2:
	match button_id:
		"confirm":
			return Rect2(dialog_rect.position + Vector2(dialog_rect.size.x - 152, dialog_rect.size.y - 52), Vector2(124, 32))
		_:
			return Rect2(dialog_rect.position + Vector2(dialog_rect.size.x - 284, dialog_rect.size.y - 52), Vector2(116, 32))

func _submit_label() -> String:
	if bool(board_data.get("completed", false)):
		return _text("已完成", "Done")
	if _has_hall_confirm():
		return _text("提交会馆", "Turn In")
	if str(board_data.get("selected_quest_id", "")).is_empty():
		return _text("先接取", "Choose")
	return _text("提交", "Submit")

func _filter_label(filter_id: String) -> String:
	match filter_id:
		"gather":
			return _text("采集", "Gather")
		"crop":
			return _text("作物", "Crop")
		"mixed":
			return _text("混合", "Mixed")
		_:
			return _text("全部", "All")

func _sort_label(sort_id: String) -> String:
	match sort_id:
		"gold":
			return _text("金币", "Gold")
		"friendship":
			return _text("好感", "Bond")
		"items":
			return _text("种子", "Items")
		_:
			return _text("默认", "Default")

func _get_panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	return Rect2((viewport_size - PANEL_SIZE) * 0.5, PANEL_SIZE)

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
