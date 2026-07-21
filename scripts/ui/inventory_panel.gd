class_name InventoryPanel
extends Control

const UI_THEME := preload("res://scripts/ui/ui_theme.gd")

# 背包面板只展示当前资源，实际数据由 FarmScene 持有。
signal place_requested(item_id: String)
signal eat_requested(item_id: String)
signal hover_item_changed(item_id: String, amount: int, screen_position: Vector2)
signal hover_item_cleared

const PANEL_SIZE := Vector2(396, 460)
const GRID_COLUMNS := 4
const GRID_ROWS := 3
const SLOT_SIZE := 72.0
const SLOT_GAP := 8.0
const GRID_ORIGIN := Vector2(18, 86)
const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.90)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.72, 0.74, 0.68, 1.0)
const SLOT_COLOR := Color(0.15, 0.13, 0.10, 0.96)
const EMPTY_SLOT_COLOR := Color(0.07, 0.08, 0.07, 0.86)
const PLACEABLE_BORDER := Color("f1d86a")

const ITEM_ORDER := [
	"turnip_seeds",
	"potato_seeds",
	"strawberry_seeds",
	"inventory_turnips",
	"inventory_turnips_silver",
	"inventory_turnips_gold",
	"inventory_potatoes",
	"inventory_potatoes_silver",
	"inventory_potatoes_gold",
	"inventory_strawberries",
	"inventory_strawberries_silver",
	"inventory_strawberries_gold",
	"wood",
	"stone",
	"fiber",
	"copper_ore",
	"iron_ore",
	"gemstone",
	"basic_fertilizer",
	"quality_fertilizer",
	"fish_bait",
	"fish_bait_advanced",
	"fish_bait_magnet",
	"crab_pot_river_crab",
	"crab_pot_shrimp",
	"crab_pot_clam",
	"crab_pot_crayfish",
	"field_salad",
	"field_salad_silver",
	"field_salad_gold",
	"root_stew",
	"root_stew_silver",
	"root_stew_gold",
	"berry_tart",
	"berry_tart_silver",
	"berry_tart_gold",
	"fish_skewer",
	"fish_skewer_silver",
	"fish_skewer_gold",
	"seafood_skewer",
	"seafood_skewer_silver",
	"seafood_skewer_gold",
	"rain_trout_soup",
	"rain_trout_soup_silver",
	"rain_trout_soup_gold",
	"egg",
	"egg_silver",
	"egg_gold",
	"duck_egg",
	"duck_egg_silver",
	"duck_egg_gold",
	"milk",
	"milk_silver",
	"milk_gold",
	"goat_milk",
	"goat_milk_silver",
	"goat_milk_gold",
	"wool",
	"wool_silver",
	"wool_gold",
	"fish_bluegill",
	"fish_bluegill_silver",
	"fish_bluegill_gold",
	"fish_carp",
	"fish_carp_silver",
	"fish_carp_gold",
	"fish_catfish",
	"fish_catfish_silver",
	"fish_catfish_gold",
	"fish_pond_minnow",
	"fish_pond_minnow_silver",
	"fish_pond_minnow_gold",
	"fish_town_perch",
	"fish_town_perch_silver",
	"fish_town_perch_gold",
	"fish_rain_trout",
	"fish_rain_trout_silver",
	"fish_rain_trout_gold",
	"fish_night_eel",
	"fish_night_eel_silver",
	"fish_night_eel_gold",
	"wood_fence",
	"stone_path",
	"simple_chest",
	"fiber_decor",
	"crab_pot",
	"reinforced_crab_pot",
]
const PLACEABLE_ITEMS := ["wood_fence", "stone_path", "simple_chest", "fiber_decor", "crab_pot", "reinforced_crab_pot"]
const FOOD_ITEMS := ["field_salad", "field_salad_silver", "field_salad_gold", "root_stew", "root_stew_silver", "root_stew_gold", "berry_tart", "berry_tart_silver", "berry_tart_gold", "fish_skewer", "fish_skewer_silver", "fish_skewer_gold", "seafood_skewer", "seafood_skewer_silver", "seafood_skewer_gold", "rain_trout_soup", "rain_trout_soup_silver", "rain_trout_soup_gold"]

var language := "zh"
var inventory_data := {}
var slot_rows: Array = []
var hover_item_id := ""
var font_scale := 1.0
var contrast_scale := 1.0
var colorblind_mode := 0

func _ready() -> void:
	custom_minimum_size = PANEL_SIZE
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

func set_inventory_data(next_data: Dictionary) -> void:
	inventory_data = next_data
	queue_redraw()

func toggle_panel() -> void:
	visible = not visible
	if not visible:
		_clear_hover()
	queue_redraw()

func _draw() -> void:
	if not visible:
		return

	var rect := Rect2(Vector2.ZERO, PANEL_SIZE)
	UI_THEME.draw_panel(self, rect, PANEL_COLOR, BORDER_COLOR, contrast_scale, colorblind_mode)
	_draw_clean_header()
	_draw_grid()
	_draw_clean_footer()

func _draw_clean_header() -> void:
	UI_THEME.draw_label(self, Vector2(18, 30), _text("背包", "Inventory"), -1, 22, _accent_color(BORDER_COLOR), font_scale)
	var capacity := _text(
		"%d/%d 格  堆叠 %d" % [
			int(inventory_data.get("inventory_used_slots", 0)),
			int(inventory_data.get("inventory_slot_limit", GRID_COLUMNS * GRID_ROWS)),
			int(inventory_data.get("item_stack_limit", 99)),
		],
		"%d/%d slots  Stack %d" % [
			int(inventory_data.get("inventory_used_slots", 0)),
			int(inventory_data.get("inventory_slot_limit", GRID_COLUMNS * GRID_ROWS)),
			int(inventory_data.get("item_stack_limit", 99)),
		]
	)
	UI_THEME.draw_label(self, Vector2(18, 56), capacity, 220, 15, _muted_color(), font_scale)
	UI_THEME.draw_label(self, Vector2(250, 30), _text("金币 %d" % int(inventory_data.get("gold", 0)), "Gold %d" % int(inventory_data.get("gold", 0))), 110, 16, _accent_color(Color("f1d86a")), font_scale)
	UI_THEME.draw_label(self, Vector2(250, 54), _text("槽 %d" % int(inventory_data.get("save_slot", 1)), "Slot %d" % int(inventory_data.get("save_slot", 1))), 110, 14, _muted_color(), font_scale)

func _draw_clean_footer() -> void:
	var y := 362.0
	UI_THEME.draw_label(self, Vector2(18, y), _text("出售箱作物：%d" % int(inventory_data.get("sell_box_total", 0)), "Sell Box: %d" % int(inventory_data.get("sell_box_total", 0))), 168, 15, _muted_color(), font_scale)
	UI_THEME.draw_label(self, Vector2(202, y), _text("昨晚收入：%d" % int(inventory_data.get("last_income", 0)), "Income: +%d" % int(inventory_data.get("last_income", 0))), 160, 15, _muted_color(), font_scale)
	UI_THEME.draw_label(self, Vector2(18, y + 30), _text("金色边框成品可点击放置", "Gold border = placeable"), 350, 14, _muted_color(), font_scale)
	UI_THEME.draw_label(self, Vector2(18, y + 56), _text("按 I 关闭", "Press I to close"), 350, 14, _muted_color(), font_scale)

func _draw_header() -> void:
	UI_THEME.draw_label(self, Vector2(18, 30), _text("背包", "Inventory"), -1, 22, _accent_color(BORDER_COLOR), font_scale)
	var capacity := _text(
		"%d/%d 格  堆叠 %d" % [
			int(inventory_data.get("inventory_used_slots", 0)),
			int(inventory_data.get("inventory_slot_limit", GRID_COLUMNS * GRID_ROWS)),
			int(inventory_data.get("item_stack_limit", 99)),
		],
		"%d/%d slots  Stack %d" % [
			int(inventory_data.get("inventory_used_slots", 0)),
			int(inventory_data.get("inventory_slot_limit", GRID_COLUMNS * GRID_ROWS)),
			int(inventory_data.get("item_stack_limit", 99)),
		]
	)
	UI_THEME.draw_label(self, Vector2(18, 56), capacity, 220, 15, _muted_color(), font_scale)
	UI_THEME.draw_label(self, Vector2(250, 30), _text("金币 %d" % int(inventory_data.get("gold", 0)), "Gold %d" % int(inventory_data.get("gold", 0))), 110, 16, _accent_color(Color("f1d86a")), font_scale)
	UI_THEME.draw_label(self, Vector2(250, 54), _text("存档 %d" % int(inventory_data.get("save_slot", 1)), "Slot %d" % int(inventory_data.get("save_slot", 1))), 110, 14, _muted_color(), font_scale)

func _draw_grid() -> void:
	slot_rows.clear()
	var filled_items := _get_filled_items()
	for slot_index in range(GRID_COLUMNS * GRID_ROWS):
		var slot_rect := _slot_rect(slot_index)
		var has_item := slot_index < filled_items.size()
		UI_THEME.draw_list_row(self, slot_rect, SLOT_COLOR if has_item else EMPTY_SLOT_COLOR, BORDER_COLOR, contrast_scale, colorblind_mode)

		if not has_item:
			continue

		var item: Dictionary = filled_items[slot_index]
		var item_id := str(item.get("id", ""))
		var count := int(item.get("count", 0))
		var is_placeable := PLACEABLE_ITEMS.has(item_id)
		var is_food := FOOD_ITEMS.has(item_id)
		slot_rows.append({"item_id": item_id, "count": count, "rect": slot_rect, "placeable": is_placeable, "food": is_food})
		if is_placeable:
			draw_rect(slot_rect.grow(-2), _accent_color(PLACEABLE_BORDER), false, 2.0)
		elif is_food:
			draw_rect(slot_rect.grow(-2), _accent_color(Color("79d6a5")), false, 2.0)

		_draw_item_icon(item_id, slot_rect)
		UI_THEME.draw_label(self, slot_rect.position + Vector2(6, 17), _short_name(item_id), slot_rect.size.x - 12, 13, TEXT_COLOR, font_scale)
		UI_THEME.draw_label(self, slot_rect.position + Vector2(8, 62), "x%d" % count, slot_rect.size.x - 14, 15, TEXT_COLOR, font_scale, HORIZONTAL_ALIGNMENT_RIGHT)

func _draw_footer() -> void:
	var y := 362.0
	UI_THEME.draw_label(self, Vector2(18, y), _text("出售箱作物：%d" % int(inventory_data.get("sell_box_total", 0)), "Sell Box: %d" % int(inventory_data.get("sell_box_total", 0))), 168, 15, _muted_color(), font_scale)
	UI_THEME.draw_label(self, Vector2(202, y), _text("昨晚收入：%d" % int(inventory_data.get("last_income", 0)), "Income: +%d" % int(inventory_data.get("last_income", 0))), 160, 15, _muted_color(), font_scale)
	UI_THEME.draw_label(self, Vector2(18, y + 30), _text("金色边框成品可点击放置", "Gold border = placeable"), 350, 14, _muted_color(), font_scale)
	UI_THEME.draw_label(self, Vector2(18, y + 56), _text("按 I 关闭", "Press I to close"), 350, 14, _muted_color(), font_scale)

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return

	if event is InputEventMouseMotion:
		_update_hover((event as InputEventMouseMotion).position)
		return

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mouse_event := event as InputEventMouseButton
		for row: Dictionary in slot_rows:
			var row_rect: Rect2 = row.get("rect", Rect2())
			if row_rect.has_point(mouse_event.position):
				var item_id := str(row.get("item_id", ""))
				if bool(row.get("placeable", false)) and _item_count(item_id) > 0:
					place_requested.emit(item_id)
				elif bool(row.get("food", false)) and _item_count(item_id) > 0:
					eat_requested.emit(item_id)
				accept_event()
				return

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT or what == NOTIFICATION_VISIBILITY_CHANGED:
		if not visible:
			_clear_hover()

func _update_hover(local_position: Vector2) -> void:
	for row: Dictionary in slot_rows:
		var row_rect: Rect2 = row.get("rect", Rect2())
		if row_rect.has_point(local_position):
			var item_id := str(row.get("item_id", ""))
			if item_id != hover_item_id:
				hover_item_id = item_id
			hover_item_changed.emit(item_id, int(row.get("count", 0)), get_global_mouse_position())
			return
	_clear_hover()

func _clear_hover() -> void:
	if hover_item_id.is_empty():
		return
	hover_item_id = ""
	hover_item_cleared.emit()

func _get_filled_items() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item_id in ITEM_ORDER:
		var count := _item_count(item_id)
		if count <= 0:
			continue
		result.append({"id": item_id, "count": count})
	return result

func _item_count(item_id: String) -> int:
	match item_id:
		"turnip_seeds":
			return int(inventory_data.get("turnip_seeds", 0))
		"potato_seeds":
			return int(inventory_data.get("potato_seeds", 0))
		"strawberry_seeds":
			return int(inventory_data.get("strawberry_seeds", 0))
		"pasture_grass_seeds":
			return int(inventory_data.get("pasture_grass_seeds", 0))
		"inventory_turnips":
			return int(inventory_data.get("inventory_turnips", 0))
		"inventory_turnips_silver", "inventory_turnips_gold":
			return int(_crafted_count(item_id))
		"inventory_potatoes":
			return int(inventory_data.get("inventory_potatoes", 0))
		"inventory_potatoes_silver", "inventory_potatoes_gold":
			return int(_crafted_count(item_id))
		"inventory_strawberries":
			return int(inventory_data.get("inventory_strawberries", 0))
		"inventory_strawberries_silver", "inventory_strawberries_gold":
			return int(_crafted_count(item_id))
		"wood":
			return int(inventory_data.get("wood", 0))
		"stone":
			return int(inventory_data.get("stone", 0))
		"fiber":
			return int(inventory_data.get("fiber", 0))
		"copper_ore":
			return int(inventory_data.get("copper_ore", 0))
		"iron_ore":
			return int(inventory_data.get("iron_ore", 0))
		"gemstone":
			return int(inventory_data.get("gemstone", 0))
		"egg", "egg_silver", "egg_gold", "duck_egg", "duck_egg_silver", "duck_egg_gold", "milk", "milk_silver", "milk_gold", "goat_milk", "goat_milk_silver", "goat_milk_gold", "wool", "wool_silver", "wool_gold":
			return int(_crafted_count(item_id))
		_:
			var crafted_items: Dictionary = inventory_data.get("crafted_items", {})
			return int(crafted_items.get(item_id, 0))

func _crafted_count(item_id: String) -> int:
	var crafted_items: Dictionary = inventory_data.get("crafted_items", {})
	return int(crafted_items.get(item_id, 0))

func _slot_rect(slot_index: int) -> Rect2:
	var column := slot_index % GRID_COLUMNS
	var row := slot_index / GRID_COLUMNS
	return Rect2(GRID_ORIGIN + Vector2(column, row) * (SLOT_SIZE + SLOT_GAP), Vector2(SLOT_SIZE, SLOT_SIZE))

func _short_name(item_id: String) -> String:
	var clean_zh := {
		"turnip_seeds": "萝种",
		"potato_seeds": "土种",
		"strawberry_seeds": "莓种",
		"pasture_grass_seeds": "牧草",
		"inventory_turnips": "萝卜",
		"inventory_turnips_silver": "银萝",
		"inventory_turnips_gold": "金萝",
		"inventory_potatoes": "土豆",
		"inventory_potatoes_silver": "银土",
		"inventory_potatoes_gold": "金土",
		"inventory_strawberries": "草莓",
		"inventory_strawberries_silver": "银莓",
		"inventory_strawberries_gold": "金莓",
		"wood": "木材",
		"stone": "石头",
		"fiber": "纤维",
		"copper_ore": "铜矿",
		"iron_ore": "铁矿",
		"gemstone": "宝石",
		"egg": "鸡蛋",
		"egg_silver": "银蛋",
		"egg_gold": "金蛋",
		"duck_egg": "鸭蛋",
		"duck_egg_silver": "银鸭蛋",
		"duck_egg_gold": "金鸭蛋",
		"milk": "牛奶",
		"milk_silver": "银牛奶",
		"milk_gold": "金牛奶",
		"goat_milk": "羊奶",
		"goat_milk_silver": "银羊奶",
		"goat_milk_gold": "金羊奶",
		"wool": "羊毛",
		"wool_silver": "银羊毛",
		"wool_gold": "金羊毛",
		"wood_fence": "木栅栏",
		"stone_path": "石路",
		"simple_chest": "箱子",
		"fiber_decor": "纤维饰",
		"crab_pot": "蟹笼",
		"reinforced_crab_pot": "强化蟹笼",
	}
	if language == "zh" and clean_zh.has(item_id):
		return str(clean_zh[item_id])
	match item_id:
		"turnip_seeds":
			return _text("萝卜种", "T Seed")
		"potato_seeds":
			return _text("土豆种", "P Seed")
		"strawberry_seeds":
			return _text("草莓种", "S Seed")
		"pasture_grass_seeds":
			return _text("牧草", "Grass")
		"inventory_turnips":
			return _text("萝卜", "Turnip")
		"inventory_turnips_silver":
			return _text("银萝卜", "S Turnip")
		"inventory_turnips_gold":
			return _text("金萝卜", "G Turnip")
		"inventory_potatoes":
			return _text("土豆", "Potato")
		"inventory_potatoes_silver":
			return _text("银土", "S Potato")
		"inventory_potatoes_gold":
			return _text("金土", "G Potato")
		"inventory_strawberries":
			return _text("草莓", "Berry")
		"inventory_strawberries_silver":
			return _text("银莓", "S Berry")
		"inventory_strawberries_gold":
			return _text("金莓", "G Berry")
		"wood":
			return _text("木材", "Wood")
		"stone":
			return _text("石头", "Stone")
		"fiber":
			return _text("纤维", "Fiber")
		"copper_ore":
			return _text("铜矿", "Copper")
		"iron_ore":
			return _text("铁矿", "Iron")
		"gemstone":
			return _text("宝石", "Gem")
		"egg":
			return _text("鸡蛋", "Egg")
		"egg_silver":
			return _text("银蛋", "S Egg")
		"egg_gold":
			return _text("金蛋", "G Egg")
		"duck_egg":
			return _text("鸭蛋", "D Egg")
		"duck_egg_silver":
			return _text("银鸭", "S Duck")
		"duck_egg_gold":
			return _text("金鸭", "G Duck")
		"milk":
			return _text("牛奶", "Milk")
		"milk_silver":
			return _text("银奶", "S Milk")
		"milk_gold":
			return _text("金奶", "G Milk")
		"goat_milk":
			return _text("羊奶", "Goat")
		"goat_milk_silver":
			return _text("银羊奶", "S Goat")
		"goat_milk_gold":
			return _text("金羊奶", "G Goat")
		"wool":
			return _text("羊毛", "Wool")
		"wool_silver":
			return _text("银羊毛", "S Wool")
		"wool_gold":
			return _text("金羊毛", "G Wool")
		"fish_bluegill", "fish_bluegill_silver", "fish_bluegill_gold":
			return _quality_fish_name(_text("蓝鳃", "Bluegill"), item_id)
		"fish_carp", "fish_carp_silver", "fish_carp_gold":
			return _quality_fish_name(_text("鲤鱼", "Carp"), item_id)
		"fish_catfish", "fish_catfish_silver", "fish_catfish_gold":
			return _quality_fish_name(_text("鲶鱼", "Catfish"), item_id)
		"fish_pond_minnow", "fish_pond_minnow_silver", "fish_pond_minnow_gold":
			return _quality_fish_name(_text("小鱼", "Minnow"), item_id)
		"fish_town_perch", "fish_town_perch_silver", "fish_town_perch_gold":
			return _quality_fish_name(_text("鲈鱼", "Perch"), item_id)
		"fish_rain_trout", "fish_rain_trout_silver", "fish_rain_trout_gold":
			return _quality_fish_name(_text("雨鳟", "Trout"), item_id)
		"fish_night_eel", "fish_night_eel_silver", "fish_night_eel_gold":
			return _quality_fish_name(_text("夜鳗", "Eel"), item_id)
		"basic_fertilizer":
			return _text("肥料", "Fert.")
		"quality_fertilizer":
			return _text("优肥", "Q Fert.")
		"fish_bait":
			return _text("鱼饵", "Bait")
		"fish_bait_advanced":
			return _text("高鱼饵", "Adv Bait")
		"fish_bait_magnet":
			return _text("磁鱼饵", "Magnet")
		"crab_pot_river_crab":
			return _text("河蟹", "Crab")
		"crab_pot_shrimp":
			return _text("小虾", "Shrimp")
		"crab_pot_clam":
			return _text("蚌壳", "Clam")
		"crab_pot_crayfish":
			return _text("螯虾", "Cray")
		"wood_fence":
			return _text("栅栏", "Fence")
		"stone_path":
			return _text("石路", "Path")
		"simple_chest":
			return _text("箱子", "Chest")
		"fiber_decor":
			return _text("装饰", "Decor")
		"crab_pot":
			return _text("蟹笼", "Crab Pot")
		"reinforced_crab_pot":
			return _text("强蟹笼", "R. Pot")
		"field_salad":
			return _text("沙拉", "Salad")
		"field_salad_silver":
			return _text("银沙", "S Salad")
		"field_salad_gold":
			return _text("金沙", "G Salad")
		"root_stew":
			return _text("炖汤", "Stew")
		"root_stew_silver":
			return _text("银汤", "S Stew")
		"root_stew_gold":
			return _text("金汤", "G Stew")
		"berry_tart":
			return _text("草挞", "Tart")
		"berry_tart_silver":
			return _text("银挞", "S Tart")
		"berry_tart_gold":
			return _text("金挞", "G Tart")
		"fish_skewer":
			return _text("鱼串", "Skewer")
		"fish_skewer_silver":
			return _text("银鱼串", "S Skewer")
		"fish_skewer_gold":
			return _text("金鱼串", "G Skewer")
		"seafood_skewer":
			return _text("水产串", "Seafood")
		"seafood_skewer_silver":
			return _text("银水产", "S Seafood")
		"seafood_skewer_gold":
			return _text("金水产", "G Seafood")
		"rain_trout_soup":
			return _text("鳟汤", "Trout")
		"rain_trout_soup_silver":
			return _text("银鳟汤", "S Trout")
		"rain_trout_soup_gold":
			return _text("金鳟汤", "G Trout")
		_:
			return item_id

func _quality_fish_name(base_name: String, item_id: String) -> String:
	if item_id.ends_with("_gold"):
		return _text("金%s" % base_name, "G %s" % base_name)
	if item_id.ends_with("_silver"):
		return _text("银%s" % base_name, "S %s" % base_name)
	return base_name

func _draw_item_icon(item_id: String, slot_rect: Rect2) -> void:
	var center := slot_rect.get_center() + Vector2(0, 2)
	match item_id:
		"turnip_seeds":
			draw_circle(center + Vector2(-6, -2), 7, Color("7b4c2a"))
			draw_circle(center + Vector2(6, -7), 6, Color("6abf59"))
		"potato_seeds":
			draw_circle(center + Vector2(-7, -5), 6, Color("b58b55"))
			draw_circle(center + Vector2(5, -1), 7, Color("8c6b3f"))
		"strawberry_seeds":
			draw_circle(center + Vector2(-5, -3), 6, Color("d9c15d"))
			draw_circle(center + Vector2(7, -7), 5, Color("d65a63"))
		"pasture_grass_seeds":
			draw_rect(Rect2(center + Vector2(-12, -10), Vector2(24, 20)), Color("6f4a2f"))
			for offset in [-8, -2, 4, 10]:
				draw_line(center + Vector2(offset, 10), center + Vector2(offset - 3, -12), Color("75c65f"), 3)
		"inventory_turnips":
			draw_circle(center + Vector2(0, -5), 12, Color("d986df"))
			draw_line(center + Vector2(0, -16), center + Vector2(8, -23), Color("65aa55"), 3)
		"inventory_potatoes":
			draw_circle(center + Vector2(-4, -4), 12, Color("b98b53"))
			draw_circle(center + Vector2(5, -7), 9, Color("d0a96a"))
		"inventory_strawberries":
			draw_polygon(PackedVector2Array([center + Vector2(0, 11), center + Vector2(-13, -5), center + Vector2(-5, -17), center + Vector2(8, -16), center + Vector2(14, -4)]), PackedColorArray([Color("d94f5f")]))
			draw_line(center + Vector2(0, -15), center + Vector2(0, -23), Color("65aa55"), 3)
		"wood":
			draw_rect(Rect2(center + Vector2(-16, -10), Vector2(32, 18)), Color("9b6232"))
			draw_line(center + Vector2(-12, -2), center + Vector2(12, -2), Color("d09a5c"), 2)
		"stone":
			draw_polygon(PackedVector2Array([center + Vector2(-15, 4), center + Vector2(-8, -12), center + Vector2(10, -16), center + Vector2(17, 2), center + Vector2(4, 12)]), PackedColorArray([Color("a8a8a0")]))
		"fiber":
			for offset in [-8, 0, 8]:
				draw_line(center + Vector2(offset, 12), center + Vector2(offset + 5, -14), Color("6fb05a"), 4)
		"copper_ore":
			draw_polygon(PackedVector2Array([center + Vector2(-15, 4), center + Vector2(-8, -12), center + Vector2(10, -16), center + Vector2(17, 2), center + Vector2(4, 12)]), PackedColorArray([Color("8d9290")]))
			draw_line(center + Vector2(-6, -11), center + Vector2(8, 3), Color("c77a3d"), 4)
			draw_circle(center + Vector2(4, -9), 4, Color("d9965b"))
		"iron_ore":
			draw_polygon(PackedVector2Array([center + Vector2(-15, 4), center + Vector2(-8, -12), center + Vector2(10, -16), center + Vector2(17, 2), center + Vector2(4, 12)]), PackedColorArray([Color("7f8686")]))
			draw_line(center + Vector2(-6, -11), center + Vector2(8, 3), Color("d7e2e4"), 4)
			draw_circle(center + Vector2(4, -9), 4, Color("f0f7f8"))
		"gemstone":
			draw_polygon(PackedVector2Array([center + Vector2(0, -18), center + Vector2(15, -4), center + Vector2(7, 13), center + Vector2(-9, 13), center + Vector2(-16, -4)]), PackedColorArray([Color("6fd3e8")]))
			draw_line(center + Vector2(0, -17), center + Vector2(0, 12), Color("d9fbff"), 2)
			draw_line(center + Vector2(-12, -3), center + Vector2(12, -3), Color("2f8797"), 2)
		"egg", "egg_silver", "egg_gold", "duck_egg", "duck_egg_silver", "duck_egg_gold", "milk", "milk_silver", "milk_gold", "goat_milk", "goat_milk_silver", "goat_milk_gold", "wool", "wool_silver", "wool_gold":
			if item_id.begins_with("wool"):
				var wool_color := Color("f0eadc")
				if item_id == "wool_silver":
					wool_color = Color("cfd8dc")
				elif item_id == "wool_gold":
					wool_color = Color("f1c85b")
				draw_circle(center + Vector2(-7, -5), 11, Color("5b4630"))
				draw_circle(center + Vector2(7, -5), 11, Color("5b4630"))
				draw_circle(center + Vector2(0, 6), 13, Color("5b4630"))
				draw_circle(center + Vector2(-7, -5), 9, wool_color)
				draw_circle(center + Vector2(7, -5), 9, wool_color)
				draw_circle(center + Vector2(0, 6), 11, wool_color)
				draw_circle(center + Vector2(-4, -9), 2.0, Color("ffffff"))
				return
			if item_id.begins_with("milk") or item_id.begins_with("goat_milk"):
				var bottle_color := Color("f2f7ff")
				if item_id == "milk_silver" or item_id == "goat_milk_silver":
					bottle_color = Color("cfd8dc")
				elif item_id == "milk_gold" or item_id == "goat_milk_gold":
					bottle_color = Color("f1c85b")
				draw_rect(Rect2(center + Vector2(-10, -18), Vector2(20, 30)), Color("5b4630"))
				draw_rect(Rect2(center + Vector2(-7, -15), Vector2(14, 24)), bottle_color)
				draw_rect(Rect2(center + Vector2(-4, -22), Vector2(8, 8)), Color("d3b780"))
				if item_id.begins_with("goat_milk"):
					draw_line(center + Vector2(-6, -3), center + Vector2(6, 2), Color("b7d8c5"), 2)
				draw_circle(center + Vector2(-3, -8), 2.0, Color("ffffff"))
				return
			var shell_color := Color("f3dfb0")
			var shine_color := Color("fff5cc")
			if item_id.begins_with("duck_egg"):
				shell_color = Color("d8edf2")
				shine_color = Color("f4fbff")
			if item_id == "egg_silver" or item_id == "duck_egg_silver":
				shell_color = Color("cfd8dc")
				shine_color = Color("f4fbff")
			elif item_id == "egg_gold" or item_id == "duck_egg_gold":
				shell_color = Color("f1c85b")
				shine_color = Color("fff1a8")
			draw_circle(center + Vector2(0, -4), 15, Color("5b4630"))
			draw_set_transform(center + Vector2(0, -4), 0.0, Vector2(0.82, 1.10))
			draw_circle(Vector2.ZERO, 14.0, shell_color)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_circle(center + Vector2(-4, -10), 3.0, shine_color)
		"fish_bluegill", "fish_bluegill_silver", "fish_bluegill_gold", "fish_carp", "fish_carp_silver", "fish_carp_gold", "fish_catfish", "fish_catfish_silver", "fish_catfish_gold", "fish_pond_minnow", "fish_pond_minnow_silver", "fish_pond_minnow_gold", "fish_town_perch", "fish_town_perch_silver", "fish_town_perch_gold", "fish_rain_trout", "fish_rain_trout_silver", "fish_rain_trout_gold", "fish_night_eel", "fish_night_eel_silver", "fish_night_eel_gold":
			var fish_color := Color("4e9ad0")
			var base_fish_id := item_id.replace("_silver", "").replace("_gold", "")
			if base_fish_id == "fish_carp":
				fish_color = Color("c9a66b")
			elif base_fish_id == "fish_catfish":
				fish_color = Color("6f5c7a")
			elif base_fish_id == "fish_pond_minnow":
				fish_color = Color("88c9b8")
			elif base_fish_id == "fish_town_perch":
				fish_color = Color("d6b45f")
			elif base_fish_id == "fish_rain_trout":
				fish_color = Color("6fa7d8")
			elif base_fish_id == "fish_night_eel":
				fish_color = Color("3d496f")
			draw_set_transform(center + Vector2(-2, -3), 0.0, Vector2(1.8, 0.82))
			draw_circle(Vector2.ZERO, 9.0, Color("2b241d"))
			draw_circle(Vector2.ZERO, 7.0, fish_color)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_polygon(PackedVector2Array([center + Vector2(10, -3), center + Vector2(20, -11), center + Vector2(20, 5)]), PackedColorArray([fish_color]))
			draw_circle(center + Vector2(-10, -5), 1.5, Color("ffffff"))
			if base_fish_id == "fish_catfish" or base_fish_id == "fish_night_eel":
				draw_line(center + Vector2(-14, -4), center + Vector2(-24, -8), Color("2b241d"), 2)
				draw_line(center + Vector2(-14, -2), center + Vector2(-24, 2), Color("2b241d"), 2)
			if item_id.ends_with("_silver") or item_id.ends_with("_gold"):
				var star_color := Color("d8dde4") if item_id.ends_with("_silver") else Color("f1d86a")
				_draw_quality_star(center + Vector2(15, -16), star_color)
		"basic_fertilizer":
			draw_rect(Rect2(center + Vector2(-13, -12), Vector2(26, 24)), Color("6f4a2f"))
			draw_rect(Rect2(center + Vector2(-9, -8), Vector2(18, 16)), Color("9ed56b"))
			draw_circle(center + Vector2(-4, -2), 2.0, Color("3f6f34"))
			draw_circle(center + Vector2(5, 3), 2.0, Color("3f6f34"))
		"quality_fertilizer":
			draw_rect(Rect2(center + Vector2(-13, -12), Vector2(26, 24)), Color("6f4a2f"))
			draw_rect(Rect2(center + Vector2(-9, -8), Vector2(18, 16)), Color("d9b35f"))
			draw_circle(center + Vector2(-4, -2), 2.0, Color("fff1a8"))
			draw_circle(center + Vector2(5, 3), 2.0, Color("fff1a8"))
		"fish_bait":
			draw_line(center + Vector2(-10, 10), center + Vector2(10, -12), Color("e7c16a"), 5.0)
			draw_circle(center + Vector2(-10, 10), 5.0, Color("d88b5a"))
			draw_circle(center + Vector2(10, -12), 4.0, Color("f0d27f"))
			draw_line(center + Vector2(4, -8), center + Vector2(15, -2), Color("f7e6aa"), 2.0)
		"fish_bait_advanced":
			draw_line(center + Vector2(-10, 10), center + Vector2(10, -12), Color("8b6ee8"), 5.0)
			draw_circle(center + Vector2(-10, 10), 5.0, Color("63c5d8"))
			draw_circle(center + Vector2(10, -12), 4.0, Color("f1d86a"))
			_draw_quality_star(center + Vector2(15, -16), Color("bda7f4"))
		"fish_bait_magnet":
			draw_arc(center + Vector2(0, 1), 15.0, PI * 0.18, PI * 0.82, 18, Color("d85050"), 5.0)
			draw_arc(center + Vector2(0, 1), 15.0, PI * 1.18, PI * 1.82, 18, Color("6fb5ff"), 5.0)
			draw_circle(center + Vector2(-11, 7), 4.0, Color("f1d86a"))
			draw_circle(center + Vector2(11, 7), 4.0, Color("cfd8dc"))
		"crab_pot_river_crab", "crab_pot_shrimp", "crab_pot_clam", "crab_pot_crayfish":
			var shell_color := Color("d98b55")
			if item_id == "crab_pot_shrimp":
				shell_color = Color("ee9c8a")
			elif item_id == "crab_pot_clam":
				shell_color = Color("cfc0a5")
			elif item_id == "crab_pot_crayfish":
				shell_color = Color("b95e3e")
			if item_id == "crab_pot_clam":
				draw_arc(center + Vector2(0, -2), 15.0, PI, TAU, 20, Color("5b4630"), 6.0)
				draw_arc(center + Vector2(0, -2), 12.0, PI, TAU, 20, shell_color, 7.0)
				draw_line(center + Vector2(-12, -2), center + Vector2(12, -2), Color("5b4630"), 2.0)
			else:
				draw_set_transform(center + Vector2(0, -2), 0.0, Vector2(1.25, 0.78))
				draw_circle(Vector2.ZERO, 12.0, Color("5b4630"))
				draw_circle(Vector2.ZERO, 9.0, shell_color)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				draw_line(center + Vector2(-12, -3), center + Vector2(-22, -10), shell_color, 3.0)
				draw_line(center + Vector2(12, -3), center + Vector2(22, -10), shell_color, 3.0)
				draw_circle(center + Vector2(-5, -8), 1.8, Color("fff7e0"))
				draw_circle(center + Vector2(5, -8), 1.8, Color("fff7e0"))
		"wood_fence":
			draw_rect(Rect2(center + Vector2(-16, -8), Vector2(32, 7)), Color("9a6338"))
			draw_rect(Rect2(center + Vector2(-13, -16), Vector2(6, 30)), Color("5e3c24"))
			draw_rect(Rect2(center + Vector2(8, -16), Vector2(6, 30)), Color("5e3c24"))
		"stone_path":
			for offset in [Vector2(-10, -8), Vector2(5, -11), Vector2(-2, 5)]:
				draw_rect(Rect2(center + offset, Vector2(15, 11)), Color("b9b39e"))
		"simple_chest":
			draw_rect(Rect2(center + Vector2(-17, -10), Vector2(34, 24)), Color("9b6232"))
			draw_rect(Rect2(center + Vector2(-17, -10), Vector2(34, 24)), Color("4a2b18"), false, 2)
			draw_rect(Rect2(center + Vector2(-4, -4), Vector2(8, 9)), Color("d7b15b"))
		"fiber_decor":
			draw_rect(Rect2(center + Vector2(-3, -2), Vector2(6, 20)), Color("6f4a2f"))
			draw_circle(center + Vector2(0, -12), 12, Color("6fb05a"))
		"crab_pot", "reinforced_crab_pot":
			var frame_color := Color("5f3b24")
			var rail_color := Color("d8b15f")
			var float_color := Color("6fb5ff")
			if item_id == "reinforced_crab_pot":
				frame_color = Color("4c5666")
				rail_color = Color("d9c06a")
				float_color = Color("bda7f4")
			draw_rect(Rect2(center + Vector2(-15, -10), Vector2(30, 22)), frame_color)
			draw_rect(Rect2(center + Vector2(-12, -7), Vector2(24, 16)), Color("b07a45"), false, 3)
			draw_line(center + Vector2(-12, -1), center + Vector2(12, -1), rail_color, 2)
			draw_line(center + Vector2(-4, -9), center + Vector2(-4, 10), rail_color, 2)
			draw_line(center + Vector2(5, -9), center + Vector2(5, 10), rail_color, 2)
			draw_circle(center + Vector2(0, -17), 5.0, float_color)
			if item_id == "reinforced_crab_pot":
				_draw_quality_star(center + Vector2(15, -16), Color("f1d86a"))
		"field_salad":
			draw_circle(center + Vector2(0, -4), 17, Color("425c35"))
			draw_circle(center + Vector2(-6, -8), 6, Color("8fd46b"))
			draw_circle(center + Vector2(7, -2), 6, Color("d986df"))
		"root_stew":
			draw_circle(center + Vector2(0, -3), 18, Color("73452d"))
			draw_circle(center + Vector2(-5, -6), 5, Color("d0a96a"))
			draw_circle(center + Vector2(7, -2), 5, Color("e08b54"))
		"berry_tart":
			draw_circle(center + Vector2(0, -3), 17, Color("c5914a"))
			draw_circle(center + Vector2(-5, -8), 5, Color("d94f5f"))
			draw_circle(center + Vector2(6, -5), 5, Color("d94f5f"))
		"fish_skewer", "fish_skewer_silver", "fish_skewer_gold":
			draw_line(center + Vector2(-15, 12), center + Vector2(15, -14), Color("d9a45f"), 4.0)
			draw_set_transform(center + Vector2(-4, -2), 0.0, Vector2(1.35, 0.72))
			draw_circle(Vector2.ZERO, 8.0, Color("d68b5a"))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_circle(center + Vector2(-9, -4), 1.5, Color("fff1d0"))
			if item_id.ends_with("_silver") or item_id.ends_with("_gold"):
				_draw_quality_star(center + Vector2(13, -16), Color("d8dde4") if item_id.ends_with("_silver") else Color("f1d86a"))
		"seafood_skewer", "seafood_skewer_silver", "seafood_skewer_gold":
			draw_line(center + Vector2(-15, 12), center + Vector2(15, -14), Color("d9a45f"), 4.0)
			draw_circle(center + Vector2(-4, -2), 8.0, Color("ee9c8a"))
			draw_arc(center + Vector2(7, -8), 7.0, PI, TAU, 14, Color("cfc0a5"), 4.0)
			draw_circle(center + Vector2(-7, -5), 1.5, Color("fff7e0"))
			if item_id.ends_with("_silver") or item_id.ends_with("_gold"):
				_draw_quality_star(center + Vector2(13, -16), Color("d8dde4") if item_id.ends_with("_silver") else Color("f1d86a"))
		"rain_trout_soup", "rain_trout_soup_silver", "rain_trout_soup_gold":
			draw_circle(center + Vector2(0, -2), 17, Color("5d8cb8"))
			draw_circle(center + Vector2(-5, -5), 4, Color("f2d6a3"))
			draw_circle(center + Vector2(6, 1), 4, Color("6fa7d8"))
			if item_id.ends_with("_silver") or item_id.ends_with("_gold"):
				_draw_quality_star(center + Vector2(13, -16), Color("d8dde4") if item_id.ends_with("_silver") else Color("f1d86a"))
		_:
			draw_circle(center, 12, Color("f1d86a"))

func _draw_quality_star(center: Vector2, color: Color) -> void:
	draw_polygon(PackedVector2Array([
		center + Vector2(0, -7),
		center + Vector2(3, -2),
		center + Vector2(8, 0),
		center + Vector2(3, 2),
		center + Vector2(0, 7),
		center + Vector2(-3, 2),
		center + Vector2(-8, 0),
		center + Vector2(-3, -2),
	]), PackedColorArray([color, color, color, color, color, color, color, color]))
	draw_circle(center, 2.0, Color("fff7c8"))

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en

func _font_size(base_size: int) -> int:
	return UI_THEME.font_size(base_size, font_scale)

func _panel_color(color: Color) -> Color:
	return UI_THEME.contrast_color(color, contrast_scale)

func _accent_color(color: Color) -> Color:
	return UI_THEME.assist_color(color, contrast_scale, colorblind_mode)

func _muted_color() -> Color:
	return UI_THEME.contrast_color(MUTED_TEXT_COLOR, contrast_scale)
