class_name ItemTooltip
extends Control

# 物品详情提示统一放在 HUD 层，背包、箱子和地图掉落物共用同一套展示规则。
const PANEL_COLOR := Color(0.06, 0.07, 0.06, 0.96)
const BORDER_COLOR := Color("d3b780")
const TEXT_COLOR := Color.WHITE
const MUTED_TEXT_COLOR := Color(0.75, 0.77, 0.70, 1.0)
const TAG_COLOR := Color("f1d86a")
const PANEL_WIDTH := 230.0

var language := "zh"
var item_id := ""
var amount := 0
var screen_position := Vector2.ZERO
var item_names := {}

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func set_language(next_language: String) -> void:
	language = next_language
	queue_redraw()

func set_item_names(next_item_names: Dictionary) -> void:
	item_names = next_item_names
	queue_redraw()

func show_item(next_item_id: String, next_amount: int, next_screen_position: Vector2) -> void:
	item_id = next_item_id
	amount = next_amount
	screen_position = next_screen_position
	visible = not item_id.is_empty()
	queue_redraw()

func hide_tooltip() -> void:
	visible = false
	item_id = ""
	queue_redraw()

func _draw() -> void:
	if not visible or item_id.is_empty():
		return

	var lines := _detail_lines()
	var panel_height := 46.0 + lines.size() * 20.0
	var rect := _tooltip_rect(panel_height)
	draw_rect(rect, PANEL_COLOR)
	draw_rect(rect, BORDER_COLOR, false, 2.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(12, 24), _item_name(), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24, 18, BORDER_COLOR)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(rect.size.x - 68, 24), "x%d" % amount, HORIZONTAL_ALIGNMENT_RIGHT, 56, 16, TEXT_COLOR)

	for index in range(lines.size()):
		var line: Dictionary = lines[index]
		var color := TAG_COLOR if bool(line.get("tag", false)) else MUTED_TEXT_COLOR
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(12, 50 + index * 20), str(line.get("text", "")), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24, 15, color)

func _tooltip_rect(panel_height: float) -> Rect2:
	var viewport_size := get_viewport_rect().size
	var position := screen_position + Vector2(16, 18)
	if position.x + PANEL_WIDTH > viewport_size.x - 8:
		position.x = screen_position.x - PANEL_WIDTH - 16
	if position.y + panel_height > viewport_size.y - 8:
		position.y = viewport_size.y - panel_height - 8
	position.x = maxf(position.x, 8)
	position.y = maxf(position.y, 8)
	return Rect2(position, Vector2(PANEL_WIDTH, panel_height))

func _detail_lines() -> Array[Dictionary]:
	var lines: Array[Dictionary] = []
	lines.append({"text": _item_usage(), "tag": false})
	if _is_placeable():
		lines.append({"text": _text("可放置", "Placeable"), "tag": true})
	if _is_sellable():
		lines.append({"text": _sellable_text(), "tag": true})
	if _is_material():
		lines.append({"text": _text("制作材料", "Crafting material"), "tag": true})
	if _is_food():
		lines.append({"text": _text("可食用", "Edible"), "tag": true})
	if _is_fertilizer():
		lines.append({"text": _text("可施肥", "Fertilizer"), "tag": true})
	if item_id == "simple_chest":
		lines.append({"text": _text("可作为储物箱", "Stores items"), "tag": true})
	if item_id == "crab_pot" or item_id == "reinforced_crab_pot":
		lines.append({"text": _text("放在水塘中，隔天收取。", "Place in water and collect tomorrow."), "tag": true})
	return lines

func _item_name() -> String:
	if item_names.has(item_id):
		return str(item_names[item_id])
	match item_id:
		"turnip_seeds":
			return _text("萝卜种子", "Turnip Seeds")
		"potato_seeds":
			return _text("土豆种子", "Potato Seeds")
		"strawberry_seeds":
			return _text("草莓种子", "Strawberry Seeds")
		"pasture_grass_seeds":
			return _text("牧草种子", "Grass Starter")
		"inventory_turnips":
			return _text("萝卜", "Turnip")
		"inventory_potatoes":
			return _text("土豆", "Potato")
		"inventory_strawberries":
			return _text("草莓", "Strawberry")
		"wood":
			return _text("木材", "Wood")
		"stone":
			return _text("石头", "Stone")
		"fiber":
			return _text("纤维", "Fiber")
		"copper_ore":
			return _text("铜矿", "Copper Ore")
		"iron_ore":
			return _text("铁矿", "Iron Ore")
		"gemstone":
			return _text("宝石", "Gemstone")
		"basic_fertilizer":
			return _text("基础肥料", "Basic Fertilizer")
		"quality_fertilizer":
			return _text("优质肥料", "Quality Fertilizer")
		"fish_bait":
			return _text("鱼饵", "Bait")
		"fish_bait_advanced":
			return _text("高级鱼饵", "Advanced Bait")
		"fish_bait_magnet":
			return _text("磁铁鱼饵", "Magnet Bait")
		"wood_fence":
			return _text("木栅栏", "Wood Fence")
		"stone_path":
			return _text("石路径", "Stone Path")
		"simple_chest":
			return _text("简易箱子", "Simple Chest")
		"fiber_decor":
			return _text("纤维装饰", "Fiber Decor")
		"crab_pot":
			return _text("蟹笼", "Crab Pot")
		"reinforced_crab_pot":
			return _text("强化蟹笼", "Reinforced Crab Pot")
		"crab_pot_river_crab":
			return _text("河蟹", "River Crab")
		"crab_pot_shrimp":
			return _text("小虾", "Shrimp")
		"crab_pot_clam":
			return _text("蚌壳", "Clam")
		"crab_pot_crayfish":
			return _text("淡水螯虾", "Crayfish")
		"mine_ladder_kit":
			return _text("临时梯子", "Ladder Kit")
		"mine_bomb":
			return _text("简易炸弹", "Simple Bomb")
		"field_salad":
			return _text("田园沙拉", "Field Salad")
		"root_stew":
			return _text("根菜炖汤", "Root Stew")
		"berry_tart":
			return _text("草莓挞", "Berry Tart")
		"fish_skewer":
			return _text("烤鱼串", "Fish Skewer")
		"seafood_skewer":
			return _text("水产串", "Seafood Skewer")
		"rain_trout_soup":
			return _text("雨鳟汤", "Rain Trout Soup")
		"fish_bluegill":
			return _text("蓝鳃鱼", "Bluegill")
		"fish_carp":
			return _text("鲤鱼", "Carp")
		"fish_catfish":
			return _text("鲶鱼", "Catfish")
		"fish_pond_minnow":
			return _text("池塘小鱼", "Pond Minnow")
		"fish_town_perch":
			return _text("小镇鲈鱼", "Town Perch")
		"fish_rain_trout":
			return _text("雨鳟", "Rain Trout")
		"fish_night_eel":
			return _text("夜鳗", "Night Eel")
		"fish_river_dace":
			return _text("溪流雅罗鱼", "River Dace")
		"fish_sea_bream":
			return _text("海鲷", "Sea Bream")
		"fish_storm_pike":
			return _text("暴雨梭鱼", "Storm Pike")
		"fish_moon_eel":
			return _text("月影鳗", "Moon Eel")
		"fish_frost_carp":
			return _text("霜纹鲤", "Frost Carp")
		"fish_golden_koi":
			return _text("金锦鲤", "Golden Koi")
		"fishing_trash":
			return _text("漂来的垃圾", "Drift Trash")
		"tackle_cork_bobber":
			return _text("软木浮标", "Cork Bobber")
		"tackle_treasure_bobber":
			return _text("宝箱浮标", "Treasure Bobber")
		"tackle_steady_bobber":
			return _text("稳定浮标", "Steady Bobber")
		_:
			return item_id

func _item_usage() -> String:
	if _is_egg_item():
		return _text("动物产出，可放入出售箱。", "Produced by animals; place it in the sell box.")
	if _is_fish_item():
		return _text("在农场或小镇水边钓到，可放入出售箱。", "Caught by fishing at farm or town water; place it in the sell box.")
	if _is_crab_pot_catch_item():
		return _text("蟹笼产物，可出售、做料理，也可能被公告板委托需要。", "A crab pot catch for selling, cooking, and board commissions.")
	match item_id:
		"turnip_seeds":
			return _text("播种到已耕地，可长成萝卜。", "Plant on tilled soil to grow turnips.")
		"potato_seeds":
			return _text("播种到已耕地，可长成土豆。", "Plant on tilled soil to grow potatoes.")
		"strawberry_seeds":
			return _text("播种到已耕地，可长成草莓。", "Plant on tilled soil to grow strawberries.")
		"pasture_grass_seeds":
			return _text("种在空草地上，动物放牧时会吃掉并提升心情。", "Plant on open grass; animals eat it while pasturing.")
		"inventory_turnips":
			return _text("成熟作物，可放入出售箱。", "A harvested crop for the sell box.")
		"inventory_potatoes":
			return _text("成熟作物，可放入出售箱。", "A harvested crop for the sell box.")
		"inventory_strawberries":
			return _text("成熟作物，可放入出售箱。", "A harvested crop for the sell box.")
		"wood":
			return _text("树木产出，用于制作。", "From trees, used for crafting.")
		"stone":
			return _text("石头产出，用于制作。", "From rocks, used for crafting.")
		"fiber":
			return _text("杂草产出，用于制作。", "From weeds, used for crafting.")
		"copper_ore":
			return _text("矿洞浅层产出，可用于工具升级。", "Mined from shallow floors, used for tool upgrades.")
		"iron_ore":
			return _text("矿洞中层产出，可用于高级制作。", "Mined from deeper floors, used for advanced crafting.")
		"gemstone":
			return _text("矿洞深层稀有材料，可出售或用于高级配方。", "A rare deep-mine material for selling or advanced recipes.")
		"basic_fertilizer":
			return _text("施在已耕地上，提高银星作物概率。", "Apply to tilled soil to improve silver crop odds.")
		"quality_fertilizer":
			return _text("施在已耕地上，提高银星和金星作物概率。", "Apply to tilled soil to improve silver and gold crop odds.")
		"fish_bait":
			return _text("抛竿时自动消耗，缩短咬钩等待，并略微提高稀有鱼机会。", "Consumed automatically when casting; shortens bite wait and slightly improves rare fish odds.")
		"fish_bait_advanced":
			return _text("装备后抛竿消耗，提高稀有鱼和高价值鱼出现权重。", "Equip and consume on cast to improve rare and high-value fish odds.")
		"fish_bait_magnet":
			return _text("装备后抛竿消耗，明显提高宝箱出现概率。", "Equip and consume on cast to greatly improve treasure odds.")
		"tackle_cork_bobber":
			return _text("会磨损的钓具。装备后扩大追鱼小游戏的捕获条。", "A wearable tackle. Equip it to enlarge the catch bar.")
		"tackle_treasure_bobber":
			return _text("会磨损的钓具。装备后提高宝箱出现率并加快宝箱锁定。", "A wearable tackle. Equip it to improve treasure odds and lock speed.")
		"tackle_steady_bobber":
			return _text("会磨损的钓具。装备后让鱼脱离捕获条时进度下降更慢。", "A wearable tackle. Equip it to slow catch progress loss when fish escape the bar.")
		"wood_fence":
			return _text("放置后阻挡移动，可连接成栅栏。", "Blocks movement and links as fencing.")
		"stone_path":
			return _text("铺在地面上的装饰路径。", "A decorative ground path.")
		"simple_chest":
			return _text("放置后可储存物品。", "Place to store items.")
		"fiber_decor":
			return _text("放置后的农场装饰。", "A placeable farm decoration.")
		"crab_pot":
			return _text("放进农场水塘后，放入普通鱼饵，睡觉到第二天可收获鱼或漂来垃圾。", "Place in the farm pond, add basic bait, then collect fish or drift trash the next day.")
		"reinforced_crab_pot":
			return _text("更贵的蟹笼升级版。垃圾率更低，当前水域特色水产机会更高，收获后有 45% 概率保留鱼饵。", "A pricier crab pot upgrade. Lowers trash, favors local catches, and has a 45% chance to keep bait after harvest.")
		"mine_ladder_kit":
			return _text("矿洞补给。在矿洞内使用后立即下到下一层。", "Mine supply. Use in the mine to descend one floor.")
		"mine_bomb":
			return _text("矿洞补给。在矿洞内使用后清理目标周围矿石。", "Mine supply. Use in the mine to clear nearby ore.")
		"field_salad":
			return _text("料理。食用后恢复 25 体力。", "Food. Eat to restore 25 stamina.")
		"root_stew":
			return _text("料理。恢复 40 体力，今日行动体力消耗降低。", "Food. Restores 40 stamina and lowers stamina costs today.")
		"berry_tart":
			return _text("料理。恢复 35 体力，今日行动体力消耗略降。", "Food. Restores 35 stamina and slightly lowers stamina costs today.")
		"fish_skewer", "fish_skewer_silver", "fish_skewer_gold":
			return _text("鱼类料理。食用后恢复 32 体力。", "Fish dish. Eat to restore 32 stamina.")
		"seafood_skewer", "seafood_skewer_silver", "seafood_skewer_gold":
			return _text("小型水产料理。食用后恢复 30 体力。", "Small aquatic dish. Eat to restore 30 stamina.")
		"rain_trout_soup", "rain_trout_soup_silver", "rain_trout_soup_gold":
			return _text("鱼类料理。恢复 48 体力，并略微降低今日体力消耗。", "Fish dish. Restores 48 stamina and slightly lowers stamina costs today.")
		_:
			return _text("暂无说明。", "No description yet.")

func _is_placeable() -> bool:
	return ["wood_fence", "stone_path", "simple_chest", "fiber_decor", "crab_pot", "reinforced_crab_pot"].has(item_id)

func _is_sellable() -> bool:
	return ["inventory_turnips", "inventory_potatoes", "inventory_strawberries"].has(item_id) or _is_egg_item() or _is_fish_item() or _is_crab_pot_catch_item()

func _sellable_text() -> String:
	if _is_crab_pot_catch_item():
		return _text("可出售：%d 金币" % _crab_pot_catch_sell_price(), "Sellable: %d Gold" % _crab_pot_catch_sell_price())
	if _is_fish_item():
		return _text("可出售：%d 金币" % _fish_sell_price(), "Sellable: %d Gold" % _fish_sell_price())
	if _is_egg_item():
		var price := _egg_sell_price()
		return _text("可出售：%d 金币" % price, "Sellable: %d Gold" % price)
	match item_id:
		"inventory_potatoes":
			return _text("可出售：50 金币", "Sellable: 50 Gold")
		"inventory_strawberries":
			return _text("可出售：80 金币", "Sellable: 80 Gold")
		_:
			return _text("可出售：35 金币", "Sellable: 35 Gold")

func _is_material() -> bool:
	return ["wood", "stone", "fiber", "copper_ore", "iron_ore", "gemstone"].has(item_id)

func _is_food() -> bool:
	return [
		"field_salad", "field_salad_silver", "field_salad_gold",
		"root_stew", "root_stew_silver", "root_stew_gold",
		"berry_tart", "berry_tart_silver", "berry_tart_gold",
		"fish_skewer", "fish_skewer_silver", "fish_skewer_gold",
		"seafood_skewer", "seafood_skewer_silver", "seafood_skewer_gold",
		"rain_trout_soup", "rain_trout_soup_silver", "rain_trout_soup_gold",
	].has(item_id)

func _is_fertilizer() -> bool:
	return ["basic_fertilizer", "quality_fertilizer"].has(item_id)

func _is_egg_item() -> bool:
	return ["egg", "egg_silver", "egg_gold", "duck_egg", "duck_egg_silver", "duck_egg_gold", "milk", "milk_silver", "milk_gold", "goat_milk", "goat_milk_silver", "goat_milk_gold", "wool", "wool_silver", "wool_gold"].has(item_id)

func _is_fish_item() -> bool:
	return [
		"fish_bluegill", "fish_bluegill_silver", "fish_bluegill_gold",
		"fish_carp", "fish_carp_silver", "fish_carp_gold",
		"fish_catfish", "fish_catfish_silver", "fish_catfish_gold",
		"fish_pond_minnow", "fish_pond_minnow_silver", "fish_pond_minnow_gold",
		"fish_town_perch", "fish_town_perch_silver", "fish_town_perch_gold",
		"fish_rain_trout", "fish_rain_trout_silver", "fish_rain_trout_gold",
		"fish_night_eel", "fish_night_eel_silver", "fish_night_eel_gold",
		"fish_river_dace", "fish_river_dace_silver", "fish_river_dace_gold",
		"fish_sea_bream", "fish_sea_bream_silver", "fish_sea_bream_gold",
		"fish_storm_pike", "fish_storm_pike_silver", "fish_storm_pike_gold",
		"fish_moon_eel", "fish_moon_eel_silver", "fish_moon_eel_gold",
		"fish_frost_carp", "fish_frost_carp_silver", "fish_frost_carp_gold",
		"fish_golden_koi", "fish_golden_koi_silver", "fish_golden_koi_gold",
	].has(item_id)

func _is_crab_pot_catch_item() -> bool:
	return ["crab_pot_river_crab", "crab_pot_shrimp", "crab_pot_clam", "crab_pot_crayfish"].has(item_id)

func _crab_pot_catch_sell_price() -> int:
	match item_id:
		"crab_pot_river_crab":
			return 42
		"crab_pot_shrimp":
			return 28
		"crab_pot_clam":
			return 24
		"crab_pot_crayfish":
			return 48
		_:
			return 0

func _fish_sell_price() -> int:
	var base_item_id := item_id.replace("_silver", "").replace("_gold", "")
	var multiplier := 1.0
	if item_id.ends_with("_silver"):
		multiplier = 1.25
	elif item_id.ends_with("_gold"):
		multiplier = 1.5
	match item_id:
		_:
			match base_item_id:
				"fish_bluegill":
					return int(round(48.0 * multiplier))
				"fish_catfish":
					return int(round(105.0 * multiplier))
				"fish_pond_minnow":
					return int(round(24.0 * multiplier))
				"fish_town_perch":
					return int(round(58.0 * multiplier))
				"fish_rain_trout":
					return int(round(78.0 * multiplier))
				"fish_night_eel":
					return int(round(128.0 * multiplier))
				"fish_river_dace":
					return int(round(66.0 * multiplier))
				"fish_sea_bream":
					return int(round(92.0 * multiplier))
				"fish_storm_pike":
					return int(round(135.0 * multiplier))
				"fish_moon_eel":
					return int(round(160.0 * multiplier))
				"fish_frost_carp":
					return int(round(145.0 * multiplier))
				"fish_golden_koi":
					return int(round(175.0 * multiplier))
				_:
					return int(round(38.0 * multiplier))

func _egg_sell_price() -> int:
	match item_id:
		"egg_silver":
			return 60
		"egg_gold":
			return 80
		"duck_egg":
			return 75
		"duck_egg_silver":
			return 95
		"duck_egg_gold":
			return 125
		"milk":
			return 125
		"milk_silver":
			return 160
		"milk_gold":
			return 210
		"goat_milk":
			return 150
		"goat_milk_silver":
			return 190
		"goat_milk_gold":
			return 250
		"wool":
			return 120
		"wool_silver":
			return 155
		"wool_gold":
			return 205
		_:
			return 45

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en
