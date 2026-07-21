class_name CraftingPanel
extends Control

# 制作面板只负责展示配方和发出制作请求，资源扣除仍由 FarmScene 统一处理。
signal craft_requested(recipe_id: String)
signal place_requested(recipe_id: String)
signal close_requested

const PANEL_SIZE := Vector2(640, 390)
const ROW_HEIGHT := 64.0
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.94)
const OVERLAY_COLOR := Color(0.0, 0.0, 0.0, 0.38)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.72, 0.74, 0.68, 1.0)
const ROW_COLOR := Color(0.14, 0.16, 0.13, 0.94)
const ROW_ALT_COLOR := Color(0.10, 0.12, 0.10, 0.94)
const BUTTON_COLOR := Color("5d3b22")
const DISABLED_COLOR := Color(0.25, 0.25, 0.23, 0.9)
const LOCKED_COLOR := Color(0.09, 0.09, 0.10, 0.96)

var language := "zh"
var recipes: Array = []
var inventory_data := {}
var panel_title_zh := "制作台"
var panel_title_en := "Crafting Table"
var panel_hint_zh := "点击配方制作 1 个物品。"
var panel_hint_en := "Click a recipe to craft 1 item."
var show_place_buttons := true

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func set_language(next_language: String) -> void:
	language = next_language
	queue_redraw()

func set_recipes(next_recipes: Array) -> void:
	recipes = next_recipes
	queue_redraw()

func set_inventory_data(next_data: Dictionary) -> void:
	inventory_data = next_data
	queue_redraw()

func set_panel_mode(title_zh: String, title_en: String, hint_zh: String, hint_en: String, next_show_place_buttons: bool) -> void:
	panel_title_zh = title_zh
	panel_title_en = title_en
	panel_hint_zh = hint_zh
	panel_hint_en = hint_en
	show_place_buttons = next_show_place_buttons
	queue_redraw()

func open_panel() -> void:
	visible = true
	queue_redraw()

func close_panel() -> void:
	visible = false
	queue_redraw()

func _draw() -> void:
	if not visible:
		return

	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), OVERLAY_COLOR)

	var panel_rect := _get_panel_rect()
	draw_rect(panel_rect, PANEL_COLOR)
	draw_rect(panel_rect, BORDER_COLOR, false, 3.0)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(22, 34), _text(panel_title_zh, panel_title_en), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, BORDER_COLOR)
	draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(22, 60), _text(panel_hint_zh, panel_hint_en), HORIZONTAL_ALIGNMENT_LEFT, 420, 15, MUTED_TEXT_COLOR)
	_draw_close_button(panel_rect)
	_draw_rows(panel_rect)

func _draw_close_button(panel_rect: Rect2) -> void:
	var close_rect := _get_close_rect(panel_rect)
	draw_rect(close_rect, BUTTON_COLOR)
	draw_rect(close_rect, BORDER_COLOR, false, 1.0)
	draw_string(ThemeDB.fallback_font, close_rect.position + Vector2(12, 21), _text("关闭", "Close"), HORIZONTAL_ALIGNMENT_CENTER, close_rect.size.x - 24, 16, TEXT_COLOR)

func _draw_rows(panel_rect: Rect2) -> void:
	for index in range(recipes.size()):
		var recipe: Dictionary = recipes[index]
		var row_rect := _get_row_rect(panel_rect, index)
		var unlocked := _is_unlocked(recipe)
		var can_craft := unlocked and _can_craft(recipe)
		var row_color := ROW_COLOR if index % 2 == 0 else ROW_ALT_COLOR
		if not unlocked:
			row_color = LOCKED_COLOR
		draw_rect(row_rect, row_color)
		draw_rect(row_rect, BORDER_COLOR if can_craft else DISABLED_COLOR, false, 1.0)

		var name := str(recipe.get(language, recipe.get("en", "")))
		var description := _format_recipe_line(recipe)
		var count_text := _count_text(str(recipe.get("id", "")))
		if not unlocked:
			name = "%s  %s" % [_text("未解锁", "Locked"), name]
			description = _unlock_text(recipe)
		draw_string(ThemeDB.fallback_font, row_rect.position + Vector2(14, 23), name, HORIZONTAL_ALIGNMENT_LEFT, 210, 18, TEXT_COLOR if unlocked else MUTED_TEXT_COLOR)
		draw_string(ThemeDB.fallback_font, row_rect.position + Vector2(14, 47), description, HORIZONTAL_ALIGNMENT_LEFT, 330, 15, MUTED_TEXT_COLOR)
		draw_string(ThemeDB.fallback_font, row_rect.position + Vector2(350, 23), count_text, HORIZONTAL_ALIGNMENT_LEFT, 95, 15, MUTED_TEXT_COLOR)

		var button_rect := _get_craft_button_rect(row_rect)
		draw_rect(button_rect, BUTTON_COLOR if can_craft else DISABLED_COLOR)
		draw_string(ThemeDB.fallback_font, button_rect.position + Vector2(8, 24), _text("制作", "Craft") if unlocked else _text("未解锁", "Locked"), HORIZONTAL_ALIGNMENT_CENTER, button_rect.size.x - 16, 16, TEXT_COLOR)
		var recipe_id := str(recipe.get("id", ""))
		if show_place_buttons and not recipe_id.begins_with("tool_upgrade:") and not recipe_id.begins_with("fishing_rod_upgrade:"):
			var place_rect := _get_place_button_rect(row_rect)
			var can_place := _crafted_count(str(recipe.get("id", ""))) > 0
			draw_rect(place_rect, BUTTON_COLOR if can_place else DISABLED_COLOR)
			draw_string(ThemeDB.fallback_font, place_rect.position + Vector2(8, 24), _text("放置", "Place"), HORIZONTAL_ALIGNMENT_CENTER, place_rect.size.x - 16, 16, TEXT_COLOR)

func _format_recipe_line(recipe: Dictionary) -> String:
	var costs: Dictionary = recipe.get("cost", {})
	var parts: Array[String] = []
	for item_id in costs.keys():
		parts.append("%s %d" % [_item_name(str(item_id)), int(costs[item_id])])
	if recipe.has("effect_zh") or recipe.has("effect_en"):
		parts.append(_text(str(recipe.get("effect_zh", "")), str(recipe.get("effect_en", ""))))
	return " / ".join(parts)

func _can_craft(recipe: Dictionary) -> bool:
	if not _is_unlocked(recipe):
		return false
	var costs: Dictionary = recipe.get("cost", {})
	for resource in costs.keys():
		if int(inventory_data.get(resource, 0)) < int(costs[resource]):
			return false
	return true

func _is_unlocked(recipe: Dictionary) -> bool:
	return bool(recipe.get("unlocked", true))

func _unlock_text(recipe: Dictionary) -> String:
	return _text(str(recipe.get("unlock_zh", "需要先解锁配方")), str(recipe.get("unlock_en", "Unlock this recipe first")))

func _count_text(recipe_id: String) -> String:
	if recipe_id.begins_with("tool_upgrade:"):
		var tool_id := recipe_id.trim_prefix("tool_upgrade:")
		var tool_levels: Dictionary = inventory_data.get("tool_levels", {})
		return _text("等级：%d" % int(tool_levels.get(tool_id, 1)), "Level: %d" % int(tool_levels.get(tool_id, 1)))
	if recipe_id.begins_with("fishing_rod_upgrade:"):
		return _text("鱼竿 Lv.%d" % int(inventory_data.get("fishing_rod_level", 1)), "Rod Lv.%d" % int(inventory_data.get("fishing_rod_level", 1)))
	var cooked_counts: Dictionary = inventory_data.get("cooked_counts", {})
	if cooked_counts.has(recipe_id):
		return _text("已做：%d  有：%d" % [int(cooked_counts.get(recipe_id, 0)), _crafted_count(recipe_id)], "Cooked: %d  Own: %d" % [int(cooked_counts.get(recipe_id, 0)), _crafted_count(recipe_id)])
	return _text("拥有：%d" % _crafted_count(recipe_id), "Owned: %d" % _crafted_count(recipe_id))

func _crafted_count(recipe_id: String) -> int:
	var crafted_items: Dictionary = inventory_data.get("crafted_items", {})
	return int(crafted_items.get(recipe_id, 0))

func _item_name(item_id: String) -> String:
	var item_names: Dictionary = inventory_data.get("item_names", {})
	if item_names.has(item_id):
		return str(item_names[item_id])
	match item_id:
		"wood":
			return _text("木材", "Wood")
		"stone":
			return _text("石头", "Stone")
		"fiber":
			return _text("纤维", "Fiber")
		"gold":
			return _text("金币", "Gold")
		_:
			return item_id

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

		for index in range(recipes.size()):
			var row_rect := _get_row_rect(panel_rect, index)
			if row_rect.has_point(mouse_event.position):
				var recipe: Dictionary = recipes[index]
				if not _is_unlocked(recipe):
					accept_event()
					return
				if show_place_buttons and _get_place_button_rect(row_rect).has_point(mouse_event.position):
					if _crafted_count(str(recipe.get("id", ""))) > 0:
						place_requested.emit(str(recipe.get("id", "")))
				elif _can_craft(recipe):
					craft_requested.emit(str(recipe.get("id", "")))
				accept_event()
				return

		accept_event()

func _get_panel_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	return Rect2((viewport_size - PANEL_SIZE) * 0.5, PANEL_SIZE)

func _get_close_rect(panel_rect: Rect2) -> Rect2:
	return Rect2(panel_rect.position + Vector2(panel_rect.size.x - 104, 18), Vector2(78, 30))

func _get_row_rect(panel_rect: Rect2, index: int) -> Rect2:
	return Rect2(panel_rect.position + Vector2(22, 84 + index * ROW_HEIGHT), Vector2(panel_rect.size.x - 44, ROW_HEIGHT - 8))

func _get_craft_button_rect(row_rect: Rect2) -> Rect2:
	return Rect2(row_rect.position + Vector2(row_rect.size.x - 172, 12), Vector2(76, 32))

func _get_place_button_rect(row_rect: Rect2) -> Rect2:
	return Rect2(row_rect.position + Vector2(row_rect.size.x - 88, 12), Vector2(72, 32))

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en
