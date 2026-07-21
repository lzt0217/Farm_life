extends Control

# 标题界面管理 3 个存档槽，并在覆盖旧存档前要求确认。
const FARM_SCENE := "res://scenes/world/farm_scene.tscn"
const SAVE_SLOT_COUNT := 3
const SAVE_PATH_TEMPLATE := "user://save_slot_%d.json"
const LEGACY_SAVE_PATH := "user://savegame.json"
const BG_A := Color("5e9f56")
const BG_B := Color("78b45e")
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.78)
const CARD_COLOR := Color(0.10, 0.12, 0.10, 0.88)
const BORDER_COLOR := Color("f1d86a")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.82, 0.84, 0.78, 1.0)
const BUTTON_COLOR := Color("5d3b22")
const BUTTON_HOVER_COLOR := Color("7a4c27")
const DISABLED_COLOR := Color(0.26, 0.26, 0.24, 1.0)
const CONFIRM_COLOR := Color(0.0, 0.0, 0.0, 0.52)

var buttons := []
var slot_summaries := []
var hovered_index := -1
var pending_overwrite_slot := -1
var pending_delete_slot := -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_refresh_slots()
	queue_redraw()

func _draw() -> void:
	_draw_background()
	var panel_rect := _get_panel_rect()
	draw_rect(panel_rect, PANEL_COLOR)
	draw_rect(panel_rect, BORDER_COLOR, false, 3.0)

	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(34, 54), "Farm Life", HORIZONTAL_ALIGNMENT_LEFT, -1, 42, BORDER_COLOR)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(38, 84), "选择一个存档槽，开始今天的农场生活。", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, MUTED_TEXT_COLOR)

	for slot_index in range(SAVE_SLOT_COUNT):
		_draw_slot_card(slot_index)

	_draw_quit_button()
	if _has_pending_confirm():
		_draw_confirm_dialog()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hovered_index = _button_index_at((event as InputEventMouseMotion).position)
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var index := _button_index_at((event as InputEventMouseButton).position)
		if index >= 0:
			_activate_button(index)
			accept_event()
	elif event is InputEventKey and event.pressed and not event.echo:
		if _has_pending_confirm() and event.keycode == KEY_ESCAPE:
			_clear_pending_confirm()
			_build_buttons()
			queue_redraw()
			accept_event()

func _refresh_slots() -> void:
	slot_summaries.clear()
	for slot in range(1, SAVE_SLOT_COUNT + 1):
		slot_summaries.append(_read_slot_summary(slot))
	_build_buttons()

func _build_buttons() -> void:
	buttons.clear()
	for slot in range(1, SAVE_SLOT_COUNT + 1):
		var card_rect := _slot_card_rect(slot - 1)
		var has_save := bool(slot_summaries[slot - 1].get("exists", false))
		buttons.append({
			"label": "新游戏",
			"action": "new",
			"slot": slot,
			"rect": Rect2(card_rect.position + Vector2(16, card_rect.size.y - 52), Vector2(78, 34)),
		})
		buttons.append({
			"label": "继续",
			"action": "continue",
			"slot": slot,
			"disabled": not has_save,
			"rect": Rect2(card_rect.position + Vector2(102, card_rect.size.y - 52), Vector2(62, 34)),
		})
		buttons.append({
			"label": "删除",
			"action": "delete",
			"slot": slot,
			"disabled": not has_save,
			"rect": Rect2(card_rect.position + Vector2(172, card_rect.size.y - 52), Vector2(62, 34)),
		})

	buttons.append({
		"label": "退出游戏",
		"action": "quit",
		"rect": _quit_button_rect(),
	})

	if pending_overwrite_slot >= 0:
		buttons.append({
			"label": "确认覆盖",
			"action": "confirm_overwrite",
			"slot": pending_overwrite_slot,
			"rect": _confirm_button_rect(0),
		})
		buttons.append({
			"label": "取消",
			"action": "cancel_overwrite",
			"rect": _confirm_button_rect(1),
		})
	elif pending_delete_slot >= 0:
		buttons.append({
			"label": "确认删除",
			"action": "confirm_delete",
			"slot": pending_delete_slot,
			"rect": _confirm_button_rect(0),
		})
		buttons.append({
			"label": "取消",
			"action": "cancel_delete",
			"rect": _confirm_button_rect(1),
		})

func _draw_background() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), BG_A)
	for y in range(0, int(viewport_size.y / 32.0) + 1):
		for x in range(0, int(viewport_size.x / 32.0) + 1):
			if (x + y) % 2 == 0:
				draw_rect(Rect2(Vector2(x * 32, y * 32), Vector2(32, 32)), BG_B)
	_draw_simple_field(viewport_size)

func _draw_simple_field(viewport_size: Vector2) -> void:
	var base_y := viewport_size.y - 145.0
	for x in range(0, int(viewport_size.x / 44.0) + 2):
		var center := Vector2(x * 44.0, base_y + sin(float(x)) * 8.0)
		draw_line(center + Vector2(0, 42), center + Vector2(0, 0), Color("3f7f38"), 4.0)
		draw_circle(center + Vector2(-9, 8), 8.0, Color("77c65d"))
		draw_circle(center + Vector2(9, 4), 8.0, Color("6abf59"))

func _draw_slot_card(slot_index: int) -> void:
	var rect := _slot_card_rect(slot_index)
	var summary: Dictionary = slot_summaries[slot_index]
	var has_save := bool(summary.get("exists", false))
	var slot_title := "存档槽 %d" % (slot_index + 1)
	var state_text := "已有存档" if has_save else "空槽位"

	draw_rect(rect, CARD_COLOR)
	draw_rect(rect, BORDER_COLOR if has_save else MUTED_TEXT_COLOR, false, 2.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(20, 30), slot_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, BORDER_COLOR)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(20, 56), state_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MUTED_TEXT_COLOR)

	var lines := _summary_lines(summary)
	for index in range(lines.size()):
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(20, 88 + index * 24), lines[index], HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 40, 16, TEXT_COLOR)

	for button_index in range(buttons.size()):
		if int(buttons[button_index].get("slot", -1)) == slot_index + 1:
			_draw_button(button_index)

func _draw_quit_button() -> void:
	for index in range(buttons.size()):
		if str(buttons[index].get("action", "")) == "quit":
			_draw_button(index)
			return

func _draw_button(index: int) -> void:
	var button: Dictionary = buttons[index]
	var rect: Rect2 = button.get("rect", Rect2())
	var disabled := bool(button.get("disabled", false))
	var color := BUTTON_HOVER_COLOR if index == hovered_index and not disabled else (DISABLED_COLOR if disabled else BUTTON_COLOR)
	var text_color := Color(0.55, 0.55, 0.55, 1.0) if disabled else TEXT_COLOR

	draw_rect(rect, color)
	draw_rect(rect, BORDER_COLOR if not disabled else Color(0.35, 0.35, 0.35, 1.0), false, 1.5)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, 25), str(button.get("label", "")), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 17, text_color)

func _draw_confirm_dialog() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), CONFIRM_COLOR)
	var rect := _confirm_rect()
	draw_rect(rect, PANEL_COLOR)
	draw_rect(rect, BORDER_COLOR, false, 3.0)
	var is_delete := pending_delete_slot >= 0
	var title := "删除存档槽 %d？" % pending_delete_slot if is_delete else "覆盖存档槽 %d？" % pending_overwrite_slot
	var body := "删除后这个槽位会变为空槽位，此操作不能撤销。" if is_delete else "这个槽位已有进度。确认后会用新的农场覆盖它。"
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(26, 40), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, BORDER_COLOR)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(26, 72), body, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 52, 16, TEXT_COLOR)

	for index in range(buttons.size()):
		var action := str(buttons[index].get("action", ""))
		if action == "confirm_overwrite" or action == "cancel_overwrite" or action == "confirm_delete" or action == "cancel_delete":
			_draw_button(index)

func _activate_button(index: int) -> void:
	var button: Dictionary = buttons[index]
	if bool(button.get("disabled", false)):
		return

	match str(button.get("action", "")):
		"new":
			_request_new_game(int(button.get("slot", 1)))
		"continue":
			_continue_game(int(button.get("slot", 1)))
		"delete":
			_request_delete_slot(int(button.get("slot", 1)))
		"confirm_overwrite":
			_start_new_game(int(button.get("slot", 1)))
		"cancel_overwrite":
			_clear_pending_confirm()
			_build_buttons()
			queue_redraw()
		"confirm_delete":
			_delete_slot(int(button.get("slot", 1)))
		"cancel_delete":
			_clear_pending_confirm()
			_build_buttons()
			queue_redraw()
		"quit":
			get_tree().quit()

func _request_new_game(slot: int) -> void:
	if FileAccess.file_exists(_save_path_for_slot(slot)):
		pending_delete_slot = -1
		pending_overwrite_slot = slot
		_build_buttons()
		queue_redraw()
		return
	_start_new_game(slot)

func _start_new_game(slot: int) -> void:
	_clear_pending_confirm()
	get_tree().set_meta("active_save_slot", slot)
	get_tree().set_meta("load_save_on_start", false)
	get_tree().change_scene_to_file(FARM_SCENE)

func _continue_game(slot: int) -> void:
	get_tree().set_meta("active_save_slot", slot)
	get_tree().set_meta("load_save_on_start", true)
	get_tree().change_scene_to_file(FARM_SCENE)

func _request_delete_slot(slot: int) -> void:
	pending_overwrite_slot = -1
	pending_delete_slot = slot
	_build_buttons()
	queue_redraw()

func _delete_slot(slot: int) -> void:
	var path := _save_path_for_slot(slot)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	elif slot == 1 and FileAccess.file_exists(LEGACY_SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(LEGACY_SAVE_PATH))

	_clear_pending_confirm()
	_refresh_slots()
	queue_redraw()

func _read_slot_summary(slot: int) -> Dictionary:
	var path := _save_path_for_slot(slot)
	if not FileAccess.file_exists(path) and slot == 1 and FileAccess.file_exists(LEGACY_SAVE_PATH):
		path = LEGACY_SAVE_PATH
	if not FileAccess.file_exists(path):
		return {"exists": false}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"exists": false}

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"exists": false}

	var data: Dictionary = parsed
	var seed_total := int(data.get("turnip_seeds", 0))
	if typeof(data.get("seed_counts", null)) == TYPE_DICTIONARY:
		seed_total = 0
		var seed_counts: Dictionary = data.get("seed_counts", {})
		for crop_id in seed_counts.keys():
			seed_total += int(seed_counts[crop_id])
	return {
		"exists": true,
		"day": int(data.get("current_day", 1)),
		"gold": int(data.get("gold", 0)),
		"seeds": seed_total,
		"time": _format_save_time(int(data.get("game_minutes", 6 * 60))),
	}

func _summary_lines(summary: Dictionary) -> Array[String]:
	if not bool(summary.get("exists", false)):
		return ["还没有农场记录", "从这里开始新的第一天"]

	return [
		"第 %d 天  %s" % [int(summary.get("day", 1)), str(summary.get("time", "06:00"))],
		"金币：%d" % int(summary.get("gold", 0)),
		"种子总数：%d" % int(summary.get("seeds", 0)),
	]

func _format_save_time(minutes: int) -> String:
	var display_minutes := minutes
	if display_minutes >= 24 * 60:
		display_minutes -= 24 * 60
	return "%02d:%02d" % [display_minutes / 60, display_minutes % 60]

func _save_path_for_slot(slot: int) -> String:
	return SAVE_PATH_TEMPLATE % clampi(slot, 1, SAVE_SLOT_COUNT)

func _has_pending_confirm() -> bool:
	return pending_overwrite_slot >= 0 or pending_delete_slot >= 0

func _clear_pending_confirm() -> void:
	pending_overwrite_slot = -1
	pending_delete_slot = -1

func _get_panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	return Rect2(Vector2(54, viewport_size.y * 0.5 - 250), Vector2(844, 500))

func _slot_card_rect(slot_index: int) -> Rect2:
	var panel_rect := _get_panel_rect()
	return Rect2(panel_rect.position + Vector2(30 + slot_index * 270, 120), Vector2(250, 260))

func _quit_button_rect() -> Rect2:
	var panel_rect := _get_panel_rect()
	return Rect2(panel_rect.position + Vector2(30, 410), Vector2(150, 36))

func _confirm_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	return Rect2((viewport_size - Vector2(480, 190)) * 0.5, Vector2(480, 190))

func _confirm_button_rect(index: int) -> Rect2:
	var rect := _confirm_rect()
	return Rect2(rect.position + Vector2(96 + index * 154, 124), Vector2(128, 34))

func _button_index_at(position: Vector2) -> int:
	for index in range(buttons.size()):
		var button_rect: Rect2 = buttons[index].get("rect", Rect2())
		if button_rect.has_point(position):
			return index
	return -1
