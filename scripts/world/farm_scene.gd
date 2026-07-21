extends Node2D

# 维护边界：
# - FarmScene 是当前原型的编排层，负责把农场、城镇、矿洞、钓鱼、NPC、UI 和存档串起来。
# - 新增大系统时优先放到独立脚本，再从这里连接信号和同步状态；否则这个文件会继续膨胀。
# - 存档字段、每日结算和 HUD 刷新彼此耦合较深，改动后至少跑 data_regression_test.gd。

# 主场景负责连接玩家输入、农田格子、经济数据、存档和 HUD。
@onready var player: CharacterBody2D = $SortablesRoot/Player
@onready var farm_ground: FarmGround = $FarmGround
@onready var interior_map: Node2D = $InteriorMap
@onready var mine_map: Node2D = $MineMap
@onready var town_map: Node2D = $TownMap
@onready var forest_map: Node2D = $ForestMap
@onready var beach_map: Node2D = $BeachMap
@onready var forest_cave_map: Node2D = $ForestCaveMap
@onready var hud_layer: CanvasLayer = $Hud
@onready var status_hud: Control = $Hud/StatusHud
@onready var hotbar: Control = $Hud/Hotbar
@onready var inventory_panel: Control = $Hud/InventoryPanel
@onready var crafting_panel: Control = $Hud/CraftingPanel
@onready var chest_panel: Control = $Hud/ChestPanel
@onready var seed_shop_panel: Control = $Hud/SeedShopPanel
@onready var fishing_shop_panel: Control = $Hud/FishingShopPanel
@onready var bulletin_board_panel: Control = $Hud/BulletinBoardPanel
@onready var npc_dialog_panel: Control = $Hud/NpcDialogPanel
@onready var quest_log_panel: Control = $Hud/QuestLogPanel
@onready var reward_summary_panel: Control = $Hud/RewardSummaryPanel
@onready var festival_activity_panel: Control = $Hud/FestivalActivityPanel
@onready var festival_dev_panel: Control = $Hud/FestivalDevPanel
@onready var spring_petals_minigame: Control = $Hud/SpringPetalsMinigame
@onready var summer_ring_toss_minigame: Control = $Hud/SummerRingTossMinigame
@onready var autumn_sorting_minigame: Control = $Hud/AutumnSortingMinigame
@onready var winter_lantern_minigame: Control = $Hud/WinterLanternMinigame
@onready var food_select_panel: Control = $Hud/FoodSelectPanel
@onready var artisan_input_panel: Control = $Hud/ArtisanInputPanel
@onready var fishing_gear_panel: Control = $Hud/FishingGearPanel
@onready var fish_trophy_panel: Control = $Hud/FishTrophyPanel
@onready var fishing_debug_stats_panel: Control = $Hud/FishingDebugStatsPanel
@onready var coop_panel: Control = $Hud/CoopPanel
@onready var fishing_minigame: Control = $Hud/FishingMinigame
@onready var settings_panel: Control = $Hud/SettingsPanel
@onready var pause_menu: Control = $Hud/PauseMenu
@onready var interaction_prompt: Control = $Hud/InteractionPrompt
@onready var feedback_layer: Control = $Hud/FeedbackLayer
@onready var item_tooltip: Control = $Hud/ItemTooltip
@onready var weather_effects: Control = $Hud/WeatherEffects
@onready var resource_points_root: Node2D = $SortablesRoot/ResourcePointsRoot
@onready var chickens_root: Node2D = $SortablesRoot/ChickensRoot
var interior_animals_root: Node2D
@onready var mine_ores_root: Node2D = $SortablesRoot/MineOresRoot
@onready var mine_enemies_root: Node2D = $SortablesRoot/MineEnemiesRoot
@onready var dropped_items_root: Node2D = $SortablesRoot/DroppedItemsRoot
@onready var npcs_root: Node2D = $SortablesRoot/NpcsRoot
@onready var mira_npc: CharacterBody2D = $SortablesRoot/NpcsRoot/Mira

const TITLE_SCENE := "res://scenes/ui/title_screen.tscn"
const SAVE_SLOT_COUNT := 3
const SAVE_PATH_TEMPLATE := "user://save_slot_%d.json"
const LEGACY_SAVE_PATH := "user://savegame.json"
const SETTINGS_PATH := "user://settings.cfg"
const LEGACY_KEYBIND_PATH := "user://keybinds.json"
const FISHING_PLAYTEST_LOG_PATH := "user://fishing_playtest_log.csv"
const FESTIVAL_MINIGAME_PLAYTEST_LOG_PATH := "user://festival_minigame_playtest_log.csv"
const SETTINGS_VERSION := 2
const RESOURCE_POINT_SCRIPT := preload("res://scripts/world/resource_point.gd")
const CHICKEN_ACTOR_SCRIPT := preload("res://scripts/world/chicken_actor.gd")
const DROPPED_ITEM_SCRIPT := preload("res://scripts/world/dropped_item.gd")
const MINE_ENEMY_SCRIPT := preload("res://scripts/world/mine_enemy.gd")
const MINE_LIGHTING_OVERLAY_SCRIPT := preload("res://scripts/world/mine_lighting_overlay.gd")
const NPC_ACTOR_SCRIPT := preload("res://scripts/world/npc_actor.gd")
const OUTDOOR_AMBIENT_AUDIO_SCRIPT := preload("res://scripts/ui/outdoor_ambient_audio.gd")
const FishingMinigameSimulator := preload("res://scripts/tools/fishing_minigame_simulator.gd")
const FishingTuningService := preload("res://scripts/systems/fishing_tuning_service.gd")
const BoardCommunityTaskService := preload("res://scripts/systems/board_community_task_service.gd")
const BoardCommunityTextService := preload("res://scripts/systems/board_community_text_service.gd")
const AnimalService := preload("res://scripts/systems/animal_service.gd")
const ContentCatalogService := preload("res://scripts/systems/content_catalog.gd")
const NpcScheduleEventService := preload("res://scripts/systems/npc_schedule_event_service.gd")
const ArtisanStationService := preload("res://scripts/systems/artisan_station_service.gd")
const NpcStoryEventService := preload("res://scripts/systems/npc_story_event_service.gd")
const OutdoorDiscoveryService := preload("res://scripts/systems/outdoor_discovery_service.gd")
const FestivalPlaytestService := preload("res://scripts/systems/festival_playtest_service.gd")
const NPC_STORY_SCENE_PLAYER_SCRIPT := preload("res://scripts/world/npc_story_scene_player.gd")
var CROP_DEFINITIONS: Dictionary = {}
var NPC_DEFINITIONS: Dictionary = {}
var NPC_RELATION_EVENT_DEFINITIONS: Dictionary = {}
var TOWN_FESTIVAL_DEFINITIONS: Array = []
var COOKING_RECIPES: Array = []
var FISH_DEFINITIONS: Dictionary = {}
var QUEST_DEFINITIONS: Array = []
var BOARD_QUEST_TEMPLATES: Array = []
var CRAFTING_RECIPES: Array = []
var ARTISAN_STATION_DEFINITIONS: Dictionary = {}
var NPC_GROUP_EVENT_DEFINITIONS: Array = []
const HOTBAR_SLOT_COUNT := 7
const PASTURE_GRASS_ID := "pasture_grass"
const PASTURE_GRASS_SEED_ITEM_ID := "pasture_grass_seeds"
const GREENHOUSE_RARE_CROP_ID := "starfruit"
const CROP_ORDER := ["turnip", "potato", "strawberry", "tomato", "pumpkin", "snow_yam", GREENHOUSE_RARE_CROP_ID]
const SEED_SELECTION_ORDER := ["turnip", "potato", "strawberry", "tomato", "pumpkin", "snow_yam", GREENHOUSE_RARE_CROP_ID, PASTURE_GRASS_ID]
const TOOL_ORDER := ["hoe", "watering_can", "axe", "pickaxe", "scythe"]
const TOOL_MAX_LEVEL := 3
const TOOL_LEVEL_NAMES_ZH := ["", "铜", "铁", "钢"]
const TOOL_LEVEL_NAMES_EN := ["", "Copper", "Iron", "Steel"]
const QUALITY_NORMAL := "normal"
const QUALITY_SILVER := "silver"
const QUALITY_GOLD := "gold"
const CROP_QUALITIES := [QUALITY_NORMAL, QUALITY_SILVER, QUALITY_GOLD]
const QUALITY_SCORE := {QUALITY_NORMAL: 0, QUALITY_SILVER: 1, QUALITY_GOLD: 2}
const QUALITY_SELL_MULTIPLIER := {QUALITY_NORMAL: 1.0, QUALITY_SILVER: 1.25, QUALITY_GOLD: 1.5}
const QUALITY_STAMINA_MULTIPLIER := {QUALITY_NORMAL: 1.0, QUALITY_SILVER: 1.25, QUALITY_GOLD: 1.5}
const FERTILIZER_BASIC := "basic_fertilizer"
const FERTILIZER_QUALITY := "quality_fertilizer"
const SOIL_QUALITY_NORMAL := "normal"
const SOIL_QUALITY_FERTILIZED := "fertilized"
const SOIL_QUALITY_QUALITY := "quality"

const MAX_STAMINA := 100
const HOE_STAMINA_COST := 10
const PLANT_STAMINA_COST := 5
const WATER_STAMINA_COST := 5
const HARVEST_STAMINA_COST := 5
const CLEAR_RESOURCE_STAMINA_COST := 8
const FISHING_STAMINA_COST := 9
const DAY_START_MINUTES := 6 * 60
const DAY_END_MINUTES := 26 * 60
const SHOP_OPEN_MINUTES := 9 * 60
const SHOP_CLOSE_MINUTES := 17 * 60
const LATE_NIGHT_MINUTES := 24 * 60
const LATE_NIGHT_GOLD_PENALTY := 50
const LATE_NIGHT_STAMINA_PENALTY := 25
# 放牧不新开复杂 AI：晴天白天把动物显示到建筑附近可用草地，并把吃草视为当天喂食。
const PASTURE_START_MINUTES := 8 * 60
const PASTURE_END_MINUTES := 18 * 60
const PASTURE_MOOD_GAIN := 5
# 农业经验由收获得到，等级会参与成熟作物的银星/金星判定。
const FARMING_XP_PER_HARVEST := 6
const FARMING_XP_PER_LEVEL := 60
const GAME_MINUTES_PER_REAL_SECOND := 10.0
const MINE_TIME_SCALE := 1.8
const MINE_DANGER_START_FLOOR := 3
const MINE_HAZARD_BASE_INTERVAL_MINUTES := 36
const MINE_HAZARD_BASE_STAMINA_COST := 6
const MINE_LOW_STAMINA_WARNING := 20
const MINE_ELEVATOR_INTERVAL := 5
const MINE_ENEMY_START_FLOOR := 4
const MINE_COMBAT_STAMINA_COST := 6
const MINE_MAX_HEALTH := 40
const MINE_LOW_HEALTH_WARNING := 12
const MINE_KNOCKOUT_GOLD_PERCENT := 20
const MINE_KNOCKOUT_MATERIAL_PERCENT := 25
const MINE_ENEMY_MOVE_INTERVAL_MINUTES := 8
const MINE_ENEMY_ATTACK_WARNING_SECONDS := 0.8
const MINE_ENEMY_HIT_FLASH_SECONDS := 0.22
const MINE_BAT_CHASE_RANGE_SQUARED := 25
const MINE_PLAYER_INVULNERABLE_SECONDS := 1.2
const PLAYER_DAMAGE_FLASH_INTERVAL := 0.12
const DAYS_PER_SEASON := 28
const WEEKDAYS_ZH := ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
const WEEKDAYS_EN := ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
const SEASONS_ZH := ["春", "夏", "秋", "冬"]
const SEASONS_EN := ["Spring", "Summer", "Fall", "Winter"]
const NPC_BIRTHDAY_GIFT_BONUS := 8
const NPC_FRIENDSHIP_LEVELS := [
	{"threshold": 0, "zh": "陌生", "en": "Stranger"},
	{"threshold": 10, "zh": "熟悉", "en": "Acquaintance"},
	{"threshold": 25, "zh": "朋友", "en": "Friend"},
	{"threshold": 50, "zh": "亲近", "en": "Close"},
]
const WEATHER_SUNNY := "sunny"
const WEATHER_RAIN := "rain"
const WEATHER_DEFINITIONS := {
	WEATHER_SUNNY: {"zh": "晴天", "en": "Sunny"},
	WEATHER_RAIN: {"zh": "雨天", "en": "Rain"},
}
const DISPLAY_CROP_NAMES_ZH := {
	"turnip": "萝卜",
	"potato": "土豆",
	"strawberry": "草莓",
	"tomato": "番茄",
	"pumpkin": "南瓜",
	"snow_yam": "雪薯",
	"starfruit": "星果",
	"pasture_grass": "牧草",
}
const DISPLAY_SEED_NAMES_ZH := {
	"turnip": "萝卜种子",
	"potato": "土豆种子",
	"strawberry": "草莓种子",
	"tomato": "番茄种子",
	"pumpkin": "南瓜种子",
	"snow_yam": "雪薯种子",
	"starfruit": "星果种子",
	"pasture_grass": "牧草种子",
}
const DISPLAY_TOOL_NAMES_ZH := {
	"hoe": "锄头",
	"watering_can": "水壶",
	"axe": "斧头",
	"pickaxe": "镐子",
	"scythe": "镰刀",
}
const DISPLAY_NPC_NAMES_ZH := {
	"mira": "米拉",
	"toma": "托马",
	"lina": "莉娜",
	"orin": "奥林",
	"finn": "芬恩",
}
const DISPLAY_WEEKDAYS_ZH := ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
const DISPLAY_SEASONS_ZH := ["春", "夏", "秋", "冬"]
const DISPLAY_WEATHER_NAMES_ZH := {
	WEATHER_SUNNY: "晴天",
	WEATHER_RAIN: "雨天",
}
const DISPLAY_TOOL_LEVEL_NAMES_ZH := ["", "铜", "铁", "钢"]
const RAIN_CHANCE_BY_SEASON := [24, 28, 22, 10]
const MIRA_HOME_CELL := Vector2i(30, 7)
const MIRA_SHOP_CELL := Vector2i(27, 9)
const MIRA_FIELD_CELL := Vector2i(24, 12)
const MIRA_SELL_BOX_CELL := Vector2i(26, 18)
const PLAYER_HOUSE_DOOR_CELLS := [Vector2i(29, 7), Vector2i(30, 7), Vector2i(29, 8), Vector2i(30, 8)]
const PLAYER_HOUSE_OUTDOOR_SPAWN_CELL := Vector2i(30, 8)
const SEED_SHOP_DOOR_CELLS := [Vector2i(26, 9), Vector2i(27, 9)]
const SEED_SHOP_OUTDOOR_SPAWN_CELL := Vector2i(26, 9)
const MINE_ENTRANCE_CELL := Vector2i(37, 6)
const MINE_OUTDOOR_SPAWN_CELL := Vector2i(36, 6)
const TOWN_GATE_CELLS := [Vector2i(16, 23), Vector2i(17, 23)]
const FARM_TOWN_RETURN_CELL := Vector2i(17, 22)
const INTERIOR_HOME_ID := "home"
const INTERIOR_SHOP_ID := "shop"
const INTERIOR_COMMUNITY_HALL_ID := "community_hall"
const INTERIOR_COOP_ID := "coop"
const INTERIOR_BARN_ID := "barn"
const LOCATION_FARM := "farm"
const LOCATION_INTERIOR := "interior"
const LOCATION_MINE := "mine"
const LOCATION_TOWN := "town"
const LOCATION_FOREST := "forest"
const LOCATION_BEACH := "beach"
const LOCATION_FOREST_CAVE := "forest_cave"
const OLD_BRIDGE_REPAIR_COST := {"gold": 140, "wood": 20, "stone": 8}
const INTERIOR_TILE_SIZE := 32
const HOUSE_UPGRADE_DEFINITIONS := {
	2: {"gold": 500, "wood": 30, "stone": 15, "cabinet_slots": 18, "stamina_bonus": 10},
	3: {"gold": 1200, "wood": 70, "stone": 40, "cabinet_slots": 24, "stamina_bonus": 20},
}
const HOUSE_MAX_LEVEL := 3
const TOOL_UPGRADE_DEFINITIONS := {
	"hoe": {"zh": "锄头", "en": "Hoe", "costs": {2: {"gold": 200, "wood": 10, "stone": 5}, 3: {"gold": 500, "wood": 20, "stone": 15}}},
	"watering_can": {"zh": "水壶", "en": "Watering Can", "costs": {2: {"gold": 220, "wood": 8, "stone": 8}, 3: {"gold": 550, "wood": 18, "stone": 18}}},
	"axe": {"zh": "斧头", "en": "Axe", "costs": {2: {"gold": 240, "wood": 12, "stone": 8}, 3: {"gold": 600, "wood": 24, "stone": 18}}},
	"pickaxe": {"zh": "镐子", "en": "Pickaxe", "costs": {2: {"gold": 240, "wood": 8, "stone": 12}, 3: {"gold": 600, "wood": 18, "stone": 24}}},
	"scythe": {"zh": "镰刀", "en": "Scythe", "costs": {2: {"gold": 180, "wood": 8, "stone": 4}, 3: {"gold": 420, "wood": 16, "stone": 10}}},
}
const COMMUNITY_BUNDLE_DEFINITIONS := [
	{
		"id": "agriculture",
		"title_zh": "农业修复包",
		"title_en": "Agriculture Bundle",
		"requires": {"inventory_turnips": 3, "inventory_potatoes": 2, "inventory_strawberries": 1},
		"reward_zh": "温室占位",
		"reward_en": "Greenhouse marker",
		"unlock_key": "greenhouse_marker",
	},
	{
		"id": "minerals",
		"title_zh": "矿物修复包",
		"title_en": "Mineral Bundle",
		"requires": {"stone": 20, "copper_ore": 5, "iron_ore": 2},
		"reward_zh": "矿洞捷径提示",
		"reward_en": "Mine shortcut clue",
		"unlock_key": "mine_shortcut",
	},
	{
		"id": "fish",
		"title_zh": "鱼类修复包",
		"title_en": "Fish Bundle",
		"requires": {"fish_carp": 1, "fish_town_perch": 1, "crab_pot_river_crab": 1},
		"reward_zh": "钓具折扣 +5%",
		"reward_en": "Tackle discount +5%",
		"unlock_key": "tackle_discount",
	},
	{
		"id": "animals",
		"title_zh": "动物产物包",
		"title_en": "Animal Produce Bundle",
		"requires": {"egg": 2, "duck_egg": 1, "milk": 1},
		"reward_zh": "自动喂食强化",
		"reward_en": "Auto-feeder boost",
		"unlock_key": "auto_feed_boost",
	},
	{
		"id": "cooking",
		"title_zh": "料理修复包",
		"title_en": "Cooking Bundle",
		"requires": {"field_salad": 1, "root_stew": 1, "fish_skewer": 1},
		"reward_zh": "节日奖励扩展",
		"reward_en": "Festival reward boost",
		"unlock_key": "festival_boost",
	},
	{
		"id": "social",
		"title_zh": "社交修复包",
		"title_en": "Social Bundle",
		"requires": {"friendship:mira": 20, "friendship:finn": 15, "friendship:toma": 10},
		"reward_zh": "镇民新对话",
		"reward_en": "New town dialogue",
		"unlock_key": "town_dialogue",
	},
]
const COMMUNITY_PHASE_TWO_DEFINITIONS := [
	{
		"id": "greenhouse_exports",
		"title_zh": "温室出口计划",
		"title_en": "Greenhouse Export Plan",
		"requires": {"inventory_starfruit_gold": 2, "starfruit_pie": 1},
		"reward_zh": "星果种子每日进货 +2",
		"reward_en": "Starfruit seed daily stock +2",
		"unlock_key": "phase2_greenhouse_exports",
	},
	{
		"id": "deep_mine_samples",
		"title_zh": "深层矿物样本",
		"title_en": "Deep Mine Samples",
		"requires": {"iron_ore": 12, "gemstone": 2},
		"reward_zh": "旧矿道额外下探 5 层",
		"reward_en": "Old shaft starts 5 floors deeper",
		"unlock_key": "phase2_deep_mine",
	},
	{
		"id": "rare_fish_records",
		"title_zh": "稀有鱼记录",
		"title_en": "Rare Fish Records",
		"requires": {"fish_storm_pike": 1, "fish_moon_eel": 1},
		"reward_zh": "会馆钓具折扣额外 +5%",
		"reward_en": "Extra +5% Old Hall tackle discount",
		"unlock_key": "phase2_rare_fish",
	},
	{
		"id": "premium_animal_goods",
		"title_zh": "精品畜产登记",
		"title_en": "Premium Animal Goods",
		"requires": {"egg_gold": 1, "milk_gold": 1, "wool_gold": 1},
		"reward_zh": "会馆基础自动喂食 +1 只",
		"reward_en": "Hall basic auto-feed covers +1 animal",
		"unlock_key": "phase2_premium_animals",
	},
]
const ACTION_DEFINITIONS := [
	{"action": "move_up", "zh": "向上移动", "en": "Move Up"},
	{"action": "move_down", "zh": "向下移动", "en": "Move Down"},
	{"action": "move_left", "zh": "向左移动", "en": "Move Left"},
	{"action": "move_right", "zh": "向右移动", "en": "Move Right"},
	{"action": "select_slot_1", "zh": "选择快捷栏 1：锄头", "en": "Select Slot 1: Hoe"},
	{"action": "select_slot_2", "zh": "选择快捷栏 2：种子", "en": "Select Slot 2: Seed"},
	{"action": "select_slot_3", "zh": "选择快捷栏 3：水壶", "en": "Select Slot 3: Watering Can"},
	{"action": "select_slot_4", "zh": "选择快捷栏 4：收获", "en": "Select Slot 4: Harvest"},
	{"action": "select_slot_5", "zh": "选择快捷栏 5：斧头", "en": "Select Slot 5: Axe"},
	{"action": "select_slot_6", "zh": "选择快捷栏 6：镐子", "en": "Select Slot 6: Pickaxe"},
	{"action": "select_slot_7", "zh": "选择快捷栏 7：镰刀", "en": "Select Slot 7: Scythe"},
	{"action": "use_tool", "zh": "使用当前选中工具", "en": "Use Selected Tool"},
	{"action": "plant_seed", "zh": "备用：播种", "en": "Backup: Plant Seed"},
	{"action": "cycle_seed", "zh": "切换当前种子", "en": "Cycle Selected Seed"},
	{"action": "eat_food", "zh": "食用背包中的料理", "en": "Eat Food"},
	{"action": "water_crop", "zh": "备用：浇水", "en": "Backup: Water Crop"},
	{"action": "harvest_crop", "zh": "备用：收获成熟作物", "en": "Backup: Harvest Crop"},
	{"action": "deposit_sell_box", "zh": "面向出售箱：放入作物/动物产物", "en": "At Sell Box: Deposit Crop/Produce"},
	{"action": "buy_seed", "zh": "面向商店：购买种子", "en": "At Shop: Buy Seed"},
	{"action": "open_crafting", "zh": "面向制作台：打开制作", "en": "At Crafting Table: Open Crafting"},
	{"action": "open_chest", "zh": "面向箱子：打开储物", "en": "At Chest: Open Storage"},
	{"action": "select_place_item", "zh": "选择可放置成品", "en": "Select Placeable Item"},
	{"action": "rotate_place_item", "zh": "旋转可放置成品", "en": "Rotate Placeable Item"},
	{"action": "cancel_place_item", "zh": "取消成品放置", "en": "Cancel Placement"},
	{"action": "sleep_next_day", "zh": "睡觉进入下一天", "en": "Sleep Until Next Day"},
	{"action": "toggle_inventory", "zh": "打开 / 关闭背包", "en": "Open / Close Inventory"},
	{"action": "toggle_quest_log", "zh": "打开 / 关闭任务日志", "en": "Open / Close Quest Log"},
	{"action": "toggle_fishing_gear", "zh": "打开 / 关闭钓具装备", "en": "Open / Close Fishing Gear"},
	{"action": "toggle_pause", "zh": "打开 / 关闭暂停菜单", "en": "Open / Close Pause Menu"},
	{"action": "toggle_settings", "zh": "快速打开 / 关闭设置", "en": "Open / Close Settings"},
	{"action": "save_game", "zh": "手动保存", "en": "Save Game"},
	{"action": "load_game", "zh": "读取存档", "en": "Load Game"},
	{"action": "toggle_language", "zh": "切换 HUD 语言", "en": "Toggle HUD Language"},
]
const RESOURCE_REWARDS := {
	"tree": {"item": "wood", "amount": 2, "zh": "木材", "en": "Wood"},
	"stone": {"item": "stone", "amount": 2, "zh": "石头", "en": "Stone"},
	"weed": {"item": "fiber", "amount": 1, "zh": "纤维", "en": "Fiber"},
}
const MINE_ORE_REWARDS := {
	"stone": {"item": "stone", "amount": 2, "zh": "石头", "en": "Stone"},
	"copper": {"item": "copper_ore", "amount": 1, "zh": "铜矿", "en": "Copper Ore"},
	"iron": {"item": "iron_ore", "amount": 1, "zh": "铁矿", "en": "Iron Ore"},
	"gem": {"item": "gemstone", "amount": 1, "zh": "宝石", "en": "Gemstone"},
}
const MINE_ENEMY_REWARDS := {
	"slime": {"item": "fiber", "amount": 2, "zh": "黏液纤维", "en": "Slime Fiber"},
	"bat": {"item": "gemstone", "amount": 1, "zh": "蝙蝠宝石", "en": "Bat Gem"},
}
const RESOURCE_REQUIRED_TOOLS := {
	"tree": "axe",
	"stone": "pickaxe",
	"weed": "scythe",
}
const PLACED_ITEM_REQUIRED_TOOLS := {
	"wood_fence": "axe",
	"simple_chest": "axe",
	"crab_pot": "axe",
	"reinforced_crab_pot": "axe",
	"stone_path": "pickaxe",
	"fiber_decor": "scythe",
}
const COOKED_ITEM_IDS := ["field_salad", "root_stew", "berry_tart", "fish_skewer", "seafood_skewer", "rain_trout_soup", "starfruit_pie", "summer_salad", "pumpkin_soup", "winter_stew"]
const FOOD_EAT_PRIORITY := ["starfruit_pie", "winter_stew", "pumpkin_soup", "root_stew", "rain_trout_soup", "summer_salad", "berry_tart", "fish_skewer", "seafood_skewer", "field_salad"]
const DEFAULT_COOKING_RECIPES := ["field_salad", "fish_skewer", "seafood_skewer"]
const RECIPE_REWARD_PREFIX := "recipe:"
const FISH_BLUEGILL := "fish_bluegill"
const FISH_CARP := "fish_carp"
const FISH_CATFISH := "fish_catfish"
const FISH_POND_MINNOW := "fish_pond_minnow"
const FISH_TOWN_PERCH := "fish_town_perch"
const FISH_RAIN_TROUT := "fish_rain_trout"
const FISH_NIGHT_EEL := "fish_night_eel"
const FISH_RIVER_DACE := "fish_river_dace"
const FISH_SEA_BREAM := "fish_sea_bream"
const FISH_STORM_PIKE := "fish_storm_pike"
const FISH_MOON_EEL := "fish_moon_eel"
const FISH_FROST_CARP := "fish_frost_carp"
const FISH_GOLDEN_KOI := "fish_golden_koi"
const FISH_THUNDER_KING := "fish_thunder_king"
const FISH_SUNSET_MARLIN := "fish_sunset_marlin"
const FISH_CRYSTAL_CARP := "fish_crystal_carp"
const FISH_CAVE_GHOSTFISH := "fish_cave_ghostfish"
const FISH_SUNFISH := "fish_sunfish"
const FISH_MUD_LOACH := "fish_mud_loach"
const FISH_GRASS_CARP := "fish_grass_carp"
const FISH_SILVER_SHINER := "fish_silver_shiner"
const FISH_LAKE_BASS := "fish_lake_bass"
const FISH_BROOK_TROUT := "fish_brook_trout"
const FISH_RIVER_SALMON := "fish_river_salmon"
const FISH_RAINBOW_SHAD := "fish_rainbow_shad"
const FISH_ANCHOVY := "fish_anchovy"
const FISH_SARDINE := "fish_sardine"
const FISH_TIDE_FLOUNDER := "fish_tide_flounder"
const FISH_CORAL_SNAPPER := "fish_coral_snapper"
const FISH_CAVE_MINNOW := "fish_cave_minnow"
const FISH_STONE_CARP := "fish_stone_carp"
const FISH_LANTERN_FISH := "fish_lantern_fish"
const FISH_OBSIDIAN_EEL := "fish_obsidian_eel"
const FISH_BAIT := "fish_bait"
const FISH_BAIT_ADVANCED := "fish_bait_advanced"
const FISH_BAIT_MAGNET := "fish_bait_magnet"
const FISHING_BAIT_IDS := [FISH_BAIT, FISH_BAIT_ADVANCED, FISH_BAIT_MAGNET]
const FISHING_TRASH_ITEM := "fishing_trash"
const FORAGE_WILD_BERRY := "wild_berry"
const FORAGE_MUSHROOM := "forest_mushroom"
const FORAGE_HERB := "wild_herb"
const FORAGE_SHELL := "beach_shell"
const FORAGE_CORAL := "coral"
const FORAGE_DRIFTWOOD := "driftwood"
const FORAGE_SPRING_FLOWER := "spring_flower"
const FORAGE_CHESTNUT := "autumn_chestnut"
const FORAGE_RAIN_MUSHROOM := "rain_mushroom"
const FORAGE_SEA_GLASS := "winter_sea_glass"
const FORAGE_ITEM_IDS := [FORAGE_WILD_BERRY, FORAGE_MUSHROOM, FORAGE_HERB, FORAGE_SHELL, FORAGE_CORAL, FORAGE_DRIFTWOOD, FORAGE_SPRING_FLOWER, FORAGE_CHESTNUT, FORAGE_RAIN_MUSHROOM, FORAGE_SEA_GLASS]
const FOREST_FORAGE_ITEM_IDS := [FORAGE_WILD_BERRY, FORAGE_MUSHROOM, FORAGE_HERB, FORAGE_SPRING_FLOWER, FORAGE_CHESTNUT, FORAGE_RAIN_MUSHROOM]
const BEACH_FORAGE_ITEM_IDS := [FORAGE_SHELL, FORAGE_CORAL, FORAGE_DRIFTWOOD, FORAGE_SEA_GLASS]
const FORAGE_SELL_PRICES := {
	FORAGE_WILD_BERRY: 30,
	FORAGE_MUSHROOM: 45,
	FORAGE_HERB: 38,
	FORAGE_SHELL: 35,
	FORAGE_CORAL: 55,
	FORAGE_DRIFTWOOD: 22,
	FORAGE_SPRING_FLOWER: 58,
	FORAGE_CHESTNUT: 62,
	FORAGE_RAIN_MUSHROOM: 75,
	FORAGE_SEA_GLASS: 85,
}
const TACKLE_CORK_BOBBER := "tackle_cork_bobber"
const TACKLE_TREASURE_BOBBER := "tackle_treasure_bobber"
const TACKLE_STEADY_BOBBER := "tackle_steady_bobber"
const FISHING_TACKLE_IDS := [TACKLE_CORK_BOBBER, TACKLE_TREASURE_BOBBER, TACKLE_STEADY_BOBBER]
const CRAB_POT_RIVER_CRAB := "crab_pot_river_crab"
const CRAB_POT_SHRIMP := "crab_pot_shrimp"
const CRAB_POT_CLAM := "crab_pot_clam"
const CRAB_POT_CRAYFISH := "crab_pot_crayfish"
const CRAB_POT_CATCH_ITEM_IDS := [CRAB_POT_RIVER_CRAB, CRAB_POT_SHRIMP, CRAB_POT_CLAM, CRAB_POT_CRAYFISH]
const CRAB_POT_CATCH_PRICES := {
	CRAB_POT_RIVER_CRAB: 42,
	CRAB_POT_SHRIMP: 28,
	CRAB_POT_CLAM: 24,
	CRAB_POT_CRAYFISH: 48,
}
const FISHING_SHOP_BAIT_PRICE := 8
const FISHING_SHOP_DAILY_BAIT_STOCK := 20
const CRAB_POT_MAINTENANCE_KIT := "crab_pot_maintenance_kit"
const CRAB_POT_MAINTENANCE_RADIUS := 3
const CRAB_POT_MAINTENANCE_MAX_POTS := 6
const CRAB_POT_MAINTENANCE_KIT_PRODUCT := {"price": 60, "stock": 4}
const FISHING_BAIT_PRODUCTS := {
	FISH_BAIT: {"price": 8, "stock": 20, "unlock_level": 0, "rod_level": 1},
	FISH_BAIT_ADVANCED: {"price": 18, "stock": 10, "unlock_level": 2, "rod_level": 1},
	FISH_BAIT_MAGNET: {"price": 24, "stock": 8, "unlock_level": 3, "rod_level": 2},
}
const FISHING_TACKLE_PRODUCTS := {
	TACKLE_CORK_BOBBER: {"price": 180, "stock": 1, "unlock_level": 2, "rod_level": 1, "durability": 20},
	TACKLE_TREASURE_BOBBER: {"price": 260, "stock": 1, "unlock_level": 3, "rod_level": 2, "durability": 16},
	TACKLE_STEADY_BOBBER: {"price": 220, "stock": 1, "unlock_level": 4, "rod_level": 2, "durability": 18},
}
const FISHING_ROD_MAX_LEVEL := 3
const FISHING_ROD_UPGRADE_PREFIX := "fishing_rod_upgrade:"
const FISHING_ROD_UPGRADE_COSTS := {
	2: {"gold": 180, "wood": 8, "copper_ore": 3},
	3: {"gold": 520, "wood": 16, "iron_ore": 5, "gemstone": 1},
}
const WATER_RESEARCH_REWARD_PREFIX := "water_research:"
const WATER_RESEARCH_IDS := ["river", "beach", "underground"]
const FISH_LOCATION_FARM_POND := "farm_pond"
const FISH_LOCATION_TOWN_POND := "town_pond"
const FISH_LOCATION_RIVER := "river"
const FISH_LOCATION_BEACH := "beach"
const FISH_LOCATION_UNDERGROUND_LAKE := "underground_lake"
const FISH_ITEM_IDS := [
	FISH_BLUEGILL, FISH_CARP, FISH_CATFISH, FISH_POND_MINNOW, FISH_TOWN_PERCH, FISH_RAIN_TROUT, FISH_NIGHT_EEL, FISH_RIVER_DACE, FISH_SEA_BREAM,
	FISH_SUNFISH, FISH_MUD_LOACH, FISH_GRASS_CARP, FISH_SILVER_SHINER, FISH_LAKE_BASS, FISH_BROOK_TROUT, FISH_RIVER_SALMON, FISH_RAINBOW_SHAD,
	FISH_ANCHOVY, FISH_SARDINE, FISH_TIDE_FLOUNDER, FISH_CORAL_SNAPPER, FISH_CAVE_MINNOW, FISH_STONE_CARP, FISH_LANTERN_FISH, FISH_OBSIDIAN_EEL,
	FISH_STORM_PIKE, FISH_MOON_EEL, FISH_FROST_CARP, FISH_GOLDEN_KOI, FISH_THUNDER_KING, FISH_SUNSET_MARLIN, FISH_CRYSTAL_CARP, FISH_CAVE_GHOSTFISH,
]
const FISH_QUALITY_ITEM_IDS := [
	FISH_BLUEGILL, "fish_bluegill_silver", "fish_bluegill_gold",
	FISH_CARP, "fish_carp_silver", "fish_carp_gold",
	FISH_CATFISH, "fish_catfish_silver", "fish_catfish_gold",
	FISH_POND_MINNOW, "fish_pond_minnow_silver", "fish_pond_minnow_gold",
	FISH_TOWN_PERCH, "fish_town_perch_silver", "fish_town_perch_gold",
	FISH_RAIN_TROUT, "fish_rain_trout_silver", "fish_rain_trout_gold",
	FISH_NIGHT_EEL, "fish_night_eel_silver", "fish_night_eel_gold",
	FISH_RIVER_DACE, "fish_river_dace_silver", "fish_river_dace_gold",
	FISH_SEA_BREAM, "fish_sea_bream_silver", "fish_sea_bream_gold",
	FISH_SUNFISH, "fish_sunfish_silver", "fish_sunfish_gold",
	FISH_MUD_LOACH, "fish_mud_loach_silver", "fish_mud_loach_gold",
	FISH_GRASS_CARP, "fish_grass_carp_silver", "fish_grass_carp_gold",
	FISH_SILVER_SHINER, "fish_silver_shiner_silver", "fish_silver_shiner_gold",
	FISH_LAKE_BASS, "fish_lake_bass_silver", "fish_lake_bass_gold",
	FISH_BROOK_TROUT, "fish_brook_trout_silver", "fish_brook_trout_gold",
	FISH_RIVER_SALMON, "fish_river_salmon_silver", "fish_river_salmon_gold",
	FISH_RAINBOW_SHAD, "fish_rainbow_shad_silver", "fish_rainbow_shad_gold",
	FISH_ANCHOVY, "fish_anchovy_silver", "fish_anchovy_gold",
	FISH_SARDINE, "fish_sardine_silver", "fish_sardine_gold",
	FISH_TIDE_FLOUNDER, "fish_tide_flounder_silver", "fish_tide_flounder_gold",
	FISH_CORAL_SNAPPER, "fish_coral_snapper_silver", "fish_coral_snapper_gold",
	FISH_CAVE_MINNOW, "fish_cave_minnow_silver", "fish_cave_minnow_gold",
	FISH_STONE_CARP, "fish_stone_carp_silver", "fish_stone_carp_gold",
	FISH_LANTERN_FISH, "fish_lantern_fish_silver", "fish_lantern_fish_gold",
	FISH_OBSIDIAN_EEL, "fish_obsidian_eel_silver", "fish_obsidian_eel_gold",
	FISH_STORM_PIKE, "fish_storm_pike_silver", "fish_storm_pike_gold",
	FISH_MOON_EEL, "fish_moon_eel_silver", "fish_moon_eel_gold",
	FISH_FROST_CARP, "fish_frost_carp_silver", "fish_frost_carp_gold",
	FISH_GOLDEN_KOI, "fish_golden_koi_silver", "fish_golden_koi_gold",
	FISH_THUNDER_KING, "fish_thunder_king_silver", "fish_thunder_king_gold",
	FISH_SUNSET_MARLIN, "fish_sunset_marlin_silver", "fish_sunset_marlin_gold",
	FISH_CRYSTAL_CARP, "fish_crystal_carp_silver", "fish_crystal_carp_gold",
	FISH_CAVE_GHOSTFISH, "fish_cave_ghostfish_silver", "fish_cave_ghostfish_gold",
]
const FISH_SIZE_RANGES := {
	FISH_BLUEGILL: Vector2i(15, 31),
	FISH_CARP: Vector2i(28, 61),
	FISH_CATFISH: Vector2i(38, 91),
	FISH_POND_MINNOW: Vector2i(8, 18),
	FISH_TOWN_PERCH: Vector2i(22, 46),
	FISH_RAIN_TROUT: Vector2i(30, 68),
	FISH_NIGHT_EEL: Vector2i(45, 105),
	FISH_RIVER_DACE: Vector2i(18, 42),
	FISH_SEA_BREAM: Vector2i(25, 63),
	FISH_STORM_PIKE: Vector2i(46, 102),
	FISH_MOON_EEL: Vector2i(52, 118),
	FISH_FROST_CARP: Vector2i(34, 78),
	FISH_GOLDEN_KOI: Vector2i(20, 44),
	FISH_THUNDER_KING: Vector2i(65, 140),
	FISH_SUNSET_MARLIN: Vector2i(82, 185),
	FISH_CRYSTAL_CARP: Vector2i(36, 82),
	FISH_CAVE_GHOSTFISH: Vector2i(48, 112),
	FISH_SUNFISH: Vector2i(12, 28),
	FISH_MUD_LOACH: Vector2i(15, 36),
	FISH_GRASS_CARP: Vector2i(32, 74),
	FISH_SILVER_SHINER: Vector2i(14, 32),
	FISH_LAKE_BASS: Vector2i(28, 62),
	FISH_BROOK_TROUT: Vector2i(26, 58),
	FISH_RIVER_SALMON: Vector2i(48, 108),
	FISH_RAINBOW_SHAD: Vector2i(24, 54),
	FISH_ANCHOVY: Vector2i(8, 19),
	FISH_SARDINE: Vector2i(13, 30),
	FISH_TIDE_FLOUNDER: Vector2i(24, 56),
	FISH_CORAL_SNAPPER: Vector2i(30, 68),
	FISH_CAVE_MINNOW: Vector2i(10, 24),
	FISH_STONE_CARP: Vector2i(26, 60),
	FISH_LANTERN_FISH: Vector2i(18, 44),
	FISH_OBSIDIAN_EEL: Vector2i(50, 115),
}
const FISH_TUNING := {
	FISH_POND_MINNOW: {"price": 14, "difficulty": 0.50, "intensity": 0.56, "treasure": -5, "trash": 4, "speed": 0.62, "pause": 0.64, "burst": 0.02, "reverse": 0.08},
	FISH_BLUEGILL: {"price": 26, "difficulty": 0.78, "intensity": 0.80, "treasure": -3, "trash": 2, "speed": 0.88, "pause": 0.42, "burst": 0.10, "reverse": 0.14},
	FISH_CARP: {"price": 22, "difficulty": 0.82, "intensity": 0.78, "treasure": -3, "trash": 2, "speed": 0.82, "pause": 0.46, "burst": 0.08, "reverse": 0.12},
	FISH_TOWN_PERCH: {"price": 40, "difficulty": 0.98, "intensity": 0.96, "treasure": -2, "trash": 1},
	FISH_RIVER_DACE: {"price": 48, "difficulty": 1.08, "intensity": 1.16, "treasure": -1, "trash": 0},
	FISH_RAIN_TROUT: {"price": 58, "difficulty": 1.12, "intensity": 1.08, "treasure": 0, "trash": 0, "speed": 0.98, "pause": 0.34, "burst": 0.16, "reverse": 0.20},
	FISH_SEA_BREAM: {"price": 70, "difficulty": 1.26, "intensity": 1.10, "treasure": 1, "trash": -1},
	FISH_CATFISH: {"price": 84, "difficulty": 1.44, "intensity": 1.34, "treasure": 2, "trash": -1},
	FISH_NIGHT_EEL: {"price": 96, "difficulty": 1.58, "intensity": 1.40, "treasure": 3, "trash": -1},
	FISH_STORM_PIKE: {"price": 118, "difficulty": 1.64, "intensity": 1.40, "treasure": 3, "trash": -2, "weight": 1, "speed": 1.34, "pause": 0.14, "burst": 0.42, "reverse": 0.38},
	FISH_MOON_EEL: {"price": 135, "difficulty": 1.74, "intensity": 1.50, "treasure": 4, "trash": -2, "weight": 1},
	FISH_FROST_CARP: {"price": 122, "difficulty": 1.55, "intensity": 1.28, "treasure": 3, "trash": -1, "weight": 1},
	FISH_GOLDEN_KOI: {"price": 150, "difficulty": 1.66, "intensity": 1.20, "treasure": 4, "trash": -2, "weight": 1, "level_weight": 1},
	FISH_THUNDER_KING: {"price": 260, "difficulty": 1.90, "intensity": 1.64, "treasure": 10, "trash": -4, "weight": 1, "level_weight": 1},
	FISH_SUNSET_MARLIN: {"price": 300, "difficulty": 1.96, "intensity": 1.70, "treasure": 11, "trash": -5, "weight": 1, "level_weight": 1},
	FISH_CRYSTAL_CARP: {"price": 240, "difficulty": 1.82, "intensity": 1.42, "treasure": 9, "trash": -4, "weight": 1, "level_weight": 1},
	FISH_CAVE_GHOSTFISH: {"price": 280, "difficulty": 1.90, "intensity": 1.58, "treasure": 10, "trash": -4, "weight": 1, "level_weight": 1},
	FISH_SUNFISH: {"price": 24, "difficulty": 0.72, "intensity": 0.78, "treasure": -3, "trash": 2, "weight": 5, "speed": 0.78, "pause": 0.56, "burst": 0.08, "bias": -0.10, "reverse": 0.12},
	FISH_MUD_LOACH: {"price": 22, "difficulty": 0.78, "intensity": 0.80, "treasure": -4, "trash": 3, "weight": 5, "speed": 0.72, "pause": 0.68, "burst": 0.06, "bias": 0.24, "reverse": 0.10},
	FISH_GRASS_CARP: {"price": 32, "difficulty": 0.90, "intensity": 0.88, "treasure": -2, "trash": 2, "weight": 5, "speed": 0.84, "pause": 0.44, "burst": 0.08, "bias": 0.06, "reverse": 0.14},
	FISH_SILVER_SHINER: {"price": 52, "difficulty": 1.02, "intensity": 1.04, "treasure": -1, "trash": 1, "weight": 3, "speed": 1.04, "pause": 0.34, "burst": 0.22, "bias": -0.08, "reverse": 0.22},
	FISH_LAKE_BASS: {"price": 54, "difficulty": 1.06, "intensity": 1.06, "treasure": 0, "trash": 0, "weight": 4, "speed": 1.02, "pause": 0.36, "burst": 0.20, "bias": 0.02, "reverse": 0.20},
	FISH_BROOK_TROUT: {"price": 64, "difficulty": 1.24, "intensity": 1.22, "treasure": 0, "trash": 0, "weight": 3, "speed": 1.22, "pause": 0.18, "burst": 0.24, "bias": -0.04, "reverse": 0.34},
	FISH_RIVER_SALMON: {"price": 98, "difficulty": 1.40, "intensity": 1.24, "treasure": 2, "trash": -1, "weight": 1, "level_weight": 0, "speed": 1.18, "pause": 0.22, "burst": 0.32, "bias": -0.06, "reverse": 0.30},
	FISH_RAINBOW_SHAD: {"price": 78, "difficulty": 1.32, "intensity": 1.24, "treasure": 1, "trash": -1, "weight": 1, "level_weight": 0, "speed": 1.20, "pause": 0.20, "burst": 0.30, "bias": -0.12, "reverse": 0.32},
	FISH_ANCHOVY: {"price": 18, "difficulty": 0.54, "intensity": 0.58, "treasure": -4, "trash": 1, "weight": 6, "speed": 0.62, "pause": 0.66, "burst": 0.02, "bias": 0.00, "reverse": 0.08},
	FISH_SARDINE: {"price": 30, "difficulty": 0.88, "intensity": 0.94, "treasure": -2, "trash": 0, "weight": 5, "speed": 0.96, "pause": 0.32, "burst": 0.18, "bias": -0.04, "reverse": 0.22},
	FISH_TIDE_FLOUNDER: {"price": 58, "difficulty": 1.18, "intensity": 1.04, "treasure": 1, "trash": -1, "weight": 3, "speed": 0.94, "pause": 0.42, "burst": 0.12, "bias": 0.30, "reverse": 0.16},
	FISH_CORAL_SNAPPER: {"price": 102, "difficulty": 1.44, "intensity": 1.24, "treasure": 2, "trash": -2, "weight": 1, "level_weight": 0, "speed": 1.18, "pause": 0.20, "burst": 0.32, "bias": -0.10, "reverse": 0.30},
	FISH_CAVE_MINNOW: {"price": 24, "difficulty": 0.62, "intensity": 0.64, "treasure": -2, "trash": 0, "weight": 5, "speed": 0.66, "pause": 0.64, "burst": 0.04, "bias": 0.02, "reverse": 0.10},
	FISH_STONE_CARP: {"price": 62, "difficulty": 1.26, "intensity": 1.08, "treasure": 1, "trash": -1, "weight": 3, "speed": 0.88, "pause": 0.52, "burst": 0.12, "bias": 0.34, "reverse": 0.12},
	FISH_LANTERN_FISH: {"price": 88, "difficulty": 1.48, "intensity": 1.28, "treasure": 2, "trash": -2, "weight": 1, "level_weight": 0, "speed": 1.18, "pause": 0.22, "burst": 0.30, "bias": -0.28, "reverse": 0.36},
	FISH_OBSIDIAN_EEL: {"price": 125, "difficulty": 1.72, "intensity": 1.52, "treasure": 3, "trash": -2, "weight": 1, "level_weight": 0, "speed": 1.28, "pause": 0.14, "burst": 0.42, "bias": 0.38, "reverse": 0.30},
}

const FISHING_BASE_SUCCESS_CHANCE := 72
const FISHING_XP_PER_LEVEL := 50
const FISHING_XP_PER_CATCH := 10
const FISHING_XP_PER_PERFECT := 5
const FISHING_CAST_MIN_DISTANCE := 1
const FISHING_CAST_MAX_DISTANCE := 4
const FISHING_CAST_CHARGE_TIME := 1.15
const FISHING_RECAST_WINDOW_SECONDS := 4.0
const FISHING_RECAST_MAX_CELL_DISTANCE := 2
const CRAB_POT_ITEM_ID := "crab_pot"
const REINFORCED_CRAB_POT_ITEM_ID := "reinforced_crab_pot"
const CRAB_POT_ITEM_IDS := [CRAB_POT_ITEM_ID, REINFORCED_CRAB_POT_ITEM_ID]
const CRAB_POT_BATCH_RADIUS := 2
const CRAB_POT_READY_NAV_RADIUS := 5
const CRAB_POT_TYPE_BASIC := "basic"
const CRAB_POT_TYPE_REINFORCED := "reinforced"
const CRAB_POT_CAPACITY_BY_LOCATION := {
	FISH_LOCATION_FARM_POND: 8,
	FISH_LOCATION_TOWN_POND: 6,
	FISH_LOCATION_RIVER: 10,
	FISH_LOCATION_BEACH: 8,
}
const CRAB_POT_LOOT_TABLES := {
	FISH_LOCATION_FARM_POND: [
		{"item": FISHING_TRASH_ITEM, "weight": 36},
		{"item": CRAB_POT_SHRIMP, "weight": 25},
		{"item": CRAB_POT_CLAM, "weight": 18},
		{"item": CRAB_POT_RIVER_CRAB, "weight": 10},
		{"item": CRAB_POT_CRAYFISH, "weight": 15},
	],
	FISH_LOCATION_TOWN_POND: [
		{"item": FISHING_TRASH_ITEM, "weight": 28},
		{"item": CRAB_POT_SHRIMP, "weight": 22},
		{"item": CRAB_POT_CLAM, "weight": 18},
		{"item": CRAB_POT_RIVER_CRAB, "weight": 14},
		{"item": CRAB_POT_CRAYFISH, "weight": 22},
	],
	FISH_LOCATION_RIVER: [
		{"item": FISHING_TRASH_ITEM, "weight": 24},
		{"item": CRAB_POT_SHRIMP, "weight": 18},
		{"item": CRAB_POT_CLAM, "weight": 8},
		{"item": CRAB_POT_RIVER_CRAB, "weight": 28},
		{"item": CRAB_POT_CRAYFISH, "weight": 28},
	],
	FISH_LOCATION_BEACH: [
		{"item": FISHING_TRASH_ITEM, "weight": 20},
		{"item": CRAB_POT_SHRIMP, "weight": 30},
		{"item": CRAB_POT_CLAM, "weight": 36},
		{"item": CRAB_POT_RIVER_CRAB, "weight": 12},
		{"item": CRAB_POT_CRAYFISH, "weight": 8},
	],
}
const ANIMAL_PRODUCT_EGG := "egg"
const ANIMAL_PRODUCT_EGG_SILVER := "egg_silver"
const ANIMAL_PRODUCT_EGG_GOLD := "egg_gold"
const ANIMAL_PRODUCT_EGG_IDS := [ANIMAL_PRODUCT_EGG, ANIMAL_PRODUCT_EGG_SILVER, ANIMAL_PRODUCT_EGG_GOLD]
const ANIMAL_PRODUCT_DUCK_EGG := "duck_egg"
const ANIMAL_PRODUCT_DUCK_EGG_SILVER := "duck_egg_silver"
const ANIMAL_PRODUCT_DUCK_EGG_GOLD := "duck_egg_gold"
const ANIMAL_PRODUCT_DUCK_EGG_IDS := [ANIMAL_PRODUCT_DUCK_EGG, ANIMAL_PRODUCT_DUCK_EGG_SILVER, ANIMAL_PRODUCT_DUCK_EGG_GOLD]
const ANIMAL_PRODUCT_MILK := "milk"
const ANIMAL_PRODUCT_MILK_SILVER := "milk_silver"
const ANIMAL_PRODUCT_MILK_GOLD := "milk_gold"
const ANIMAL_PRODUCT_MILK_IDS := [ANIMAL_PRODUCT_MILK, ANIMAL_PRODUCT_MILK_SILVER, ANIMAL_PRODUCT_MILK_GOLD]
const ANIMAL_PRODUCT_GOAT_MILK := "goat_milk"
const ANIMAL_PRODUCT_GOAT_MILK_SILVER := "goat_milk_silver"
const ANIMAL_PRODUCT_GOAT_MILK_GOLD := "goat_milk_gold"
const ANIMAL_PRODUCT_GOAT_MILK_IDS := [ANIMAL_PRODUCT_GOAT_MILK, ANIMAL_PRODUCT_GOAT_MILK_SILVER, ANIMAL_PRODUCT_GOAT_MILK_GOLD]
const ANIMAL_PRODUCT_WOOL := "wool"
const ANIMAL_PRODUCT_WOOL_SILVER := "wool_silver"
const ANIMAL_PRODUCT_WOOL_GOLD := "wool_gold"
const ANIMAL_PRODUCT_WOOL_IDS := [ANIMAL_PRODUCT_WOOL, ANIMAL_PRODUCT_WOOL_SILVER, ANIMAL_PRODUCT_WOOL_GOLD]
const COOP_BUILD_COST := {"gold": 300, "wood": 25, "stone": 10}
const COOP_MAX_LEVEL := 3
const COOP_LEVEL_CAPACITY := {1: 4, 2: 6, 3: 8}
const COOP_UPGRADE_COSTS := {
	2: {"gold": 800, "wood": 50, "stone": 25},
	3: {"gold": 1600, "wood": 90, "stone": 45, "copper_ore": 5},
}
const COOP_MOOD_LOSS_REDUCTION := {1: 0, 2: 4, 3: 8}
const COOP_AUTO_FEED_LEVEL := 3
const COOP_FEED_CAPACITY := {1: 12, 2: 24, 3: 40}
const CHICKEN_BUY_COST := 120
const DUCK_BUY_COST := 260
const CHICKEN_FEED_ITEM_ID := "fiber"
const PASTURE_GRASS_FEED_STOCK_CHANCE := 70
const EGG_SELL_PRICE := 45
const EGG_SELL_PRICES := {QUALITY_NORMAL: 45, QUALITY_SILVER: 60, QUALITY_GOLD: 80}
const DUCK_EGG_SELL_PRICES := {QUALITY_NORMAL: 75, QUALITY_SILVER: 95, QUALITY_GOLD: 125}
const BARN_BUILD_COST := {"gold": 900, "wood": 80, "stone": 40}
const BARN_MAX_LEVEL := 3
const BARN_LEVEL_CAPACITY := {1: 4, 2: 6, 3: 8}
const BARN_UPGRADE_COSTS := {
	2: {"gold": 1800, "wood": 100, "stone": 60},
	3: {"gold": 3200, "wood": 160, "stone": 100, "iron_ore": 8},
}
const BARN_FEED_CAPACITY := {1: 18, 2: 32, 3: 48}
const BARN_MOOD_LOSS_REDUCTION := {1: 0, 2: 4, 3: 8}
const BARN_AUTO_FEED_LEVEL := 3
const COW_BUY_COST := 700
const GOAT_BUY_COST := 520
const SHEEP_BUY_COST := 640
const BARN_SMALL_ANIMAL_UNLOCK_LEVEL := 2
const MILK_SELL_PRICES := {QUALITY_NORMAL: 125, QUALITY_SILVER: 160, QUALITY_GOLD: 210}
const GOAT_MILK_SELL_PRICES := {QUALITY_NORMAL: 150, QUALITY_SILVER: 190, QUALITY_GOLD: 250}
const WOOL_SELL_PRICES := {QUALITY_NORMAL: 120, QUALITY_SILVER: 155, QUALITY_GOLD: 205}
const CHICKEN_DEFAULT_MOOD := 55
const CHICKEN_FEED_MOOD_GAIN := 12
const CHICKEN_PET_MOOD_GAIN := 8
const CHICKEN_UNFED_MOOD_LOSS := 16
const CHICKEN_UNPETTED_MOOD_LOSS := 6
const CHICKEN_EGG_MOOD_THRESHOLD := 35
const CHICKEN_CELLS := [Vector2i(21, 19), Vector2i(22, 19), Vector2i(21, 20), Vector2i(22, 20), Vector2i(23, 19), Vector2i(23, 20), Vector2i(20, 19), Vector2i(20, 20)]
const CHEST_ITEM_IDS := [
	"turnip_seeds",
	"potato_seeds",
	"strawberry_seeds",
	"tomato_seeds",
	"pumpkin_seeds",
	"snow_yam_seeds",
	"starfruit_seeds",
	PASTURE_GRASS_SEED_ITEM_ID,
	"inventory_turnips",
	"inventory_turnips_silver",
	"inventory_turnips_gold",
	"inventory_potatoes",
	"inventory_potatoes_silver",
	"inventory_potatoes_gold",
	"inventory_strawberries",
	"inventory_strawberries_silver",
	"inventory_strawberries_gold",
	"inventory_tomatoes",
	"inventory_tomatoes_silver",
	"inventory_tomatoes_gold",
	"inventory_pumpkins",
	"inventory_pumpkins_silver",
	"inventory_pumpkins_gold",
	"inventory_snow_yams",
	"inventory_snow_yams_silver",
	"inventory_snow_yams_gold",
	"inventory_starfruit",
	"inventory_starfruit_silver",
	"inventory_starfruit_gold",
	"wood",
	"stone",
	"fiber",
	"copper_ore",
	"iron_ore",
	"gemstone",
	FORAGE_WILD_BERRY,
	FORAGE_MUSHROOM,
	FORAGE_HERB,
	FORAGE_SHELL,
	FORAGE_CORAL,
	FORAGE_DRIFTWOOD,
	FORAGE_SPRING_FLOWER,
	FORAGE_CHESTNUT,
	FORAGE_RAIN_MUSHROOM,
	FORAGE_SEA_GLASS,
	"wood_fence",
	"stone_path",
	"simple_chest",
	"fiber_decor",
	CRAB_POT_ITEM_ID,
	REINFORCED_CRAB_POT_ITEM_ID,
	"basic_fertilizer",
	"quality_fertilizer",
	FISH_BAIT,
	FISH_BAIT_ADVANCED,
	FISH_BAIT_MAGNET,
	CRAB_POT_MAINTENANCE_KIT,
	CRAB_POT_RIVER_CRAB,
	CRAB_POT_SHRIMP,
	CRAB_POT_CLAM,
	CRAB_POT_CRAYFISH,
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
	"starfruit_pie",
	"starfruit_pie_silver",
	"starfruit_pie_gold",
	"summer_salad",
	"summer_salad_silver",
	"summer_salad_gold",
	"pumpkin_soup",
	"pumpkin_soup_silver",
	"pumpkin_soup_gold",
	"winter_stew",
	"winter_stew_silver",
	"winter_stew_gold",
	ANIMAL_PRODUCT_EGG,
	ANIMAL_PRODUCT_EGG_SILVER,
	ANIMAL_PRODUCT_EGG_GOLD,
	ANIMAL_PRODUCT_DUCK_EGG,
	ANIMAL_PRODUCT_DUCK_EGG_SILVER,
	ANIMAL_PRODUCT_DUCK_EGG_GOLD,
	ANIMAL_PRODUCT_MILK,
	ANIMAL_PRODUCT_MILK_SILVER,
	ANIMAL_PRODUCT_MILK_GOLD,
	ANIMAL_PRODUCT_GOAT_MILK,
	ANIMAL_PRODUCT_GOAT_MILK_SILVER,
	ANIMAL_PRODUCT_GOAT_MILK_GOLD,
	ANIMAL_PRODUCT_WOOL,
	ANIMAL_PRODUCT_WOOL_SILVER,
	ANIMAL_PRODUCT_WOOL_GOLD,
	FISH_BLUEGILL,
	"fish_bluegill_silver",
	"fish_bluegill_gold",
	FISH_CARP,
	"fish_carp_silver",
	"fish_carp_gold",
	FISH_CATFISH,
	"fish_catfish_silver",
	"fish_catfish_gold",
	FISH_POND_MINNOW,
	"fish_pond_minnow_silver",
	"fish_pond_minnow_gold",
	FISH_TOWN_PERCH,
	"fish_town_perch_silver",
	"fish_town_perch_gold",
	FISH_RAIN_TROUT,
	"fish_rain_trout_silver",
	"fish_rain_trout_gold",
	FISH_NIGHT_EEL,
	"fish_night_eel_silver",
	"fish_night_eel_gold",
	FISH_RIVER_DACE,
	"fish_river_dace_silver",
	"fish_river_dace_gold",
	FISH_SEA_BREAM,
	"fish_sea_bream_silver",
	"fish_sea_bream_gold",
	FISH_STORM_PIKE,
	"fish_storm_pike_silver",
	"fish_storm_pike_gold",
	FISH_MOON_EEL,
	"fish_moon_eel_silver",
	"fish_moon_eel_gold",
	FISH_FROST_CARP,
	"fish_frost_carp_silver",
	"fish_frost_carp_gold",
	FISH_GOLDEN_KOI,
	"fish_golden_koi_silver",
	"fish_golden_koi_gold",
	FISH_THUNDER_KING,
	"fish_thunder_king_silver",
	"fish_thunder_king_gold",
	FISH_SUNSET_MARLIN,
	"fish_sunset_marlin_silver",
	"fish_sunset_marlin_gold",
	FISH_CRYSTAL_CARP,
	"fish_crystal_carp_silver",
	"fish_crystal_carp_gold",
	FISH_CAVE_GHOSTFISH,
	"fish_cave_ghostfish_silver",
	"fish_cave_ghostfish_gold",
	FISHING_TRASH_ITEM,
	"artisan_preserves",
	"artisan_pickled_turnip",
	"artisan_pickled_potato",
	"artisan_strawberry_jam",
	"artisan_tomato_relish",
	"artisan_pumpkin_preserves",
	"artisan_pickled_snow_yam",
	"artisan_starfruit_jam",
	"artisan_cheese",
	"artisan_cheese_silver",
	"artisan_cheese_gold",
	"artisan_goat_cheese",
	"artisan_goat_cheese_silver",
	"artisan_goat_cheese_gold",
	"artisan_cloth",
	"artisan_cloth_silver",
	"artisan_cloth_gold",
	"artisan_smoked_fish",
	"artisan_smoked_small_fish",
	"artisan_smoked_river_fish",
	"artisan_smoked_sea_fish",
	TACKLE_CORK_BOBBER,
	TACKLE_TREASURE_BOBBER,
	TACKLE_STEADY_BOBBER,
]
const INVENTORY_SLOT_LIMIT := 12
const ITEM_STACK_LIMIT := 99
const QUEST_HISTORY_LIMIT := 8
const MINE_RUN_HISTORY_LIMIT := 6
const MINE_REPUTATION_LEVEL_THRESHOLDS := [0, 10, 25, 45]
const BOARD_REPUTATION_PER_COMPLETION := 10
const BOARD_REPUTATION_LEVEL_THRESHOLDS := [0, 30, 90]
const SPECIAL_REWARD_IDS := ["gold", "friendship", "board_reputation", "board_streak"]
const MINE_GOAL_REWARDS := {
	"copper_10": {"gold": 80, "mine_reputation": 4, "copper_ore": 2},
	"reach_b10": {"gold": 140, "mine_reputation": 8, "gemstone": 1},
	"defeat_3": {"gold": 110, "mine_reputation": 6, "iron_ore": 2},
}
const MINE_SUPPLY_PRODUCTS := []
const MINE_SUPPLY_ELEVATOR_BASE_COST := 35
const MINE_SUPPLY_STRATEGIES := ["potion", "coffee", "drop"]
const MINE_SUPPLY_WHEEL_ITEMS := ["mine_health_potion", "miner_coffee", "miner_stew", "mine_bomb", "mine_ladder_kit"]
const MINE_SUPPLY_FOOD_COOLDOWN_SECONDS := 1.4
const MINE_SUPPLY_CONFIRM_SECONDS := 3.0
const MINE_SUPPLY_BUFF_DURATION_MINUTES := 180
const MINE_LADDER_DAILY_LIMIT := 2
const MINE_ROUTE_CHOICES := ["balanced", "safe", "rich"]
const MINE_LADDER_ORE_BASE_CHANCE := 0.20
const MINE_LADDER_ENEMY_BASE_CHANCE := 0.12
const MINE_LADDER_MAX_CHANCE := 0.64
const MINE_LADDER_EMPTY_FLOOR_CHANCE := 0.95
const MINE_PICKAXE_EXTRA_DROP_CHANCE := {2: 0.18, 3: 0.35}
const MINE_DEPTH_TIER_SHALLOW := 0
const MINE_DEPTH_TIER_MID := 1
const MINE_DEPTH_TIER_DEEP := 2

var current_day := 1
var game_minutes := DAY_START_MINUTES
var time_accumulator := 0.0
var mine_hazard_accumulator := 0
var mine_enemy_move_accumulator := 0
var mine_route_choice := "balanced"
var mine_deepest_unlocked_floor := 1
var claimed_mine_event_chests := {}
var mine_enemy_points: Dictionary = {}
var mine_dropped_items: Dictionary = {}
var mine_enemy_attack_warning_cell := Vector2i(-9999, -9999)
var mine_enemy_attack_warning_time := 0.0
var mine_enemy_hit_feedback: Dictionary = {}
var mine_health := MINE_MAX_HEALTH
var mine_reputation := 0
# 记录当前矿洞楼层已探索过的格子，小地图只绘制这些格子来形成迷雾感。
var mine_explored_cells: Dictionary = {}
var mine_lighting_overlay: Node2D
var mine_risk_panel_context := ""
var selected_mine_goal_id := "copper_10"
var active_mine_goal_id := ""
var mine_run_active := false
var mine_run_start_floor := 1
var mine_run_deepest_floor := 1
var mine_run_started_day := 0
var mine_run_start_gold := 0
var mine_run_start_items := {}
var mine_run_loot := {}
var mine_run_losses := {}
var mine_run_enemies_defeated := 0
var mine_run_result := ""
var mine_run_history: Array[Dictionary] = []
var mine_resource_log := {}
var player_invulnerable_time := 0.0
var player_damage_flash_time := 0.0
var crop_counts := {"turnip": 0, "potato": 0, "strawberry": 0, "tomato": 0, "pumpkin": 0, "snow_yam": 0, GREENHOUSE_RARE_CROP_ID: 0}
var quality_crop_counts := {}
var wood := 0
var stone := 0
var fiber := 0
var copper_ore := 0
var iron_ore := 0
var gemstone := 0
var seed_counts := {"turnip": 5, "potato": 0, "strawberry": 0, "tomato": 0, "pumpkin": 0, "snow_yam": 0, GREENHOUSE_RARE_CROP_ID: 0, PASTURE_GRASS_ID: 6}
var sell_box_crops := {"turnip": 0, "potato": 0, "strawberry": 0, "tomato": 0, "pumpkin": 0, "snow_yam": 0, GREENHOUSE_RARE_CROP_ID: 0}
var sell_box_quality_crops := {}
var sell_box_eggs := 0
var sell_box_quality_eggs := {}
var sell_box_duck_eggs := 0
var sell_box_quality_duck_eggs := {}
var sell_box_milk := 0
var sell_box_quality_milk := {}
var sell_box_goat_milk := 0
var sell_box_quality_goat_milk := {}
var sell_box_wool := 0
var sell_box_quality_wool := {}
var sell_box_fish := {}
var forest_forage_items := {}
var beach_forage_items := {}
var forage_spawn_day := 0
var pending_fishing_data := {}
var fish_records := {}
var forage_records := {}
var artisan_station_states := {}
var active_artisan_station_id := ""
var outdoor_secret_events := {}
var pending_cave_orin_briefing := false
var coop_built := false
var coop_level := 1
var coop_feed_stock := 0
var coop_pasture_door_open := false
var chicken_count := 0
var chickens_fed_today := 0
var chicken_moods: Array[int] = []
var chicken_names: Array[String] = []
var chickens_petted_today := {}
var chickens_grazed_today := {}
var duck_count := 0
var ducks_fed_today := 0
var duck_moods: Array[int] = []
var duck_names: Array[String] = []
var ducks_petted_today := {}
var ducks_grazed_today := {}
var barn_built := false
var barn_level := 1
var barn_feed_stock := 0
var barn_pasture_door_open := false
var cow_count := 0
var cows_fed_today := 0
var cow_moods: Array[int] = []
var cow_names: Array[String] = []
var cows_petted_today := {}
var cows_grazed_today := {}
var goat_count := 0
var goats_fed_today := 0
var goat_moods: Array[int] = []
var goat_names: Array[String] = []
var goats_petted_today := {}
var goats_grazed_today := {}
var sheep_count := 0
var sheep_fed_today := 0
var sheep_moods: Array[int] = []
var sheep_names: Array[String] = []
var sheep_petted_today := {}
var sheep_grazed_today := {}
var last_animal_egg_rewards := {}
var last_crab_pot_rewards := {}
var gold := 0
var last_income := 0
var stamina := MAX_STAMINA
var farming_xp := 0
var fishing_xp := 0
var tool_levels := {}
var fishing_rod_level := 1
var daily_stamina_discount := 0
var food_buff_message := ""
var mine_time_slow_bonus := 0.0
var mine_drop_bonus := 0
var mine_supply_strategy := "potion"
var mine_supply_bound_item_id := ""
var mine_supply_wheel_open := false
var mine_supply_cooldown := 0.0
var mine_time_slow_minutes_remaining := 0
var mine_drop_bonus_minutes_remaining := 0
var mine_ladder_uses_today := 0
var pending_mine_supply_item_id := ""
var pending_mine_supply_target_cell := Vector2i(-9999, -9999)
var pending_mine_supply_time := 0.0
var late_sleep_penalty_text := ""
var language := "zh"
var status_message := ""
var selected_hotbar_index := 0
var selected_seed_crop_id := "turnip"
var crafted_items := {}
var cooked_counts := {}
var unlocked_cooking_recipes := {}
var last_tv_recipe_day := 0
var home_cabinet_items := {}
var home_decor_item_id := ""
var home_decor_item_ids := {}
var house_level := 1
var storage_panel_mode := ""
var recipe_panel_mode := "crafting"
var animal_panel_mode := ""
var selected_place_item_id := ""
var selected_place_direction := "down"
var current_location := "farm"
var current_interior_room := ""
var is_paused := false
var settings_opened_from_pause := false
var active_save_slot := 1
var opened_chest_cell := Vector2i(-9999, -9999)
var seed_shop_stock := {"turnip": 30, "potato": 20, "strawberry": 12, "tomato": 14, "pumpkin": 10, "snow_yam": 10, GREENHOUSE_RARE_CROP_ID: 4, PASTURE_GRASS_ID: 40}
var fishing_shop_stock := {FISH_BAIT: FISHING_SHOP_DAILY_BAIT_STOCK}
var fishing_bait_enabled := true
var equipped_fishing_bait_id := FISH_BAIT
var equipped_fishing_tackle_id := ""
var fishing_tackle_durability := {}
var fishing_cast_charging := false
var fishing_cast_charge_time := 0.0
var fishing_cast_origin := Vector2.ZERO
var fishing_cast_direction := Vector2.DOWN
var fishing_cast_cached_cell := Vector2i(-9999, -9999)
var fishing_cast_cached_location := ""
var fishing_cast_cached_until_msec := 0
var fishing_cast_use_cached_target := false
var fishing_cast_cached_distance := FISHING_CAST_MIN_DISTANCE
var fishing_debug_overlay_enabled := false
var fishing_tuning_overrides := {}
var fishing_tuning_undo_config := {}
var fishing_tuning_undo_available := false
var mine_supply_stock := {}
var current_weather := WEATHER_SUNNY
var tomorrow_weather := WEATHER_SUNNY
var mira_friendship := 0
var mira_last_gift_day := 0
var npc_friendships := {}
var npc_last_gift_days := {}
var npc_seen_events := {}
var npc_group_events_seen := {}
var npc_story_scene_player: Node2D
var npc_discovered_gifts := {}
var festival_claimed_days := {}
var festival_minigame_scores := {}
var festival_minigame_dev_replay := false
var claimed_collection_rewards := {}
var community_bundles_completed := {}
var community_unlocks := {}
var npc_actors := {}
var active_npc_id := "mira"
var completed_quests := {}
var board_quest_options: Array[Dictionary] = []
var board_selected_quest_id := ""
var board_quest := {}
var board_quest_day := 0
var board_quest_completed := false
var board_reputation := 0
var board_completion_streak := 0
var board_total_completed := 0
var quest_history: Array[Dictionary] = []
var show_board_tracker := true
var master_volume := 100
var sfx_volume := 100
var rain_volume := 100
var outdoor_ambient_audio: Node
var rain_darkness := 100
var rain_density := 100
var hud_scale := 100
var fullscreen_enabled := false
var vsync_enabled := true
var window_resolution_index := 1
var font_scale := 100
var prompt_font_scale := 100
var ui_contrast := 100
var reduce_rain_motion := false
var disable_rain_darkening := false
var prompt_mode := 0
var colorblind_mode := 0
var settings_snapshot := {}
var settings_defaults := {}
var settings_load_notice := ""

func _init() -> void:
	var catalog := ContentCatalogService.load_catalog()
	for error in catalog.get("errors", []):
		push_error("Content catalog: %s" % str(error))
	CROP_DEFINITIONS = catalog.get("crops", {})
	NPC_DEFINITIONS = catalog.get("npcs", {})
	NPC_RELATION_EVENT_DEFINITIONS = catalog.get("npc_relation_events", {})
	TOWN_FESTIVAL_DEFINITIONS = catalog.get("festivals", [])
	COOKING_RECIPES = catalog.get("cooking_recipes", [])
	FISH_DEFINITIONS = catalog.get("fish", {})
	QUEST_DEFINITIONS = catalog.get("quests", [])
	BOARD_QUEST_TEMPLATES = catalog.get("board_quest_templates", [])
	CRAFTING_RECIPES = catalog.get("crafting_recipes", [])
	ARTISAN_STATION_DEFINITIONS = catalog.get("artisan_stations", {})
	NPC_GROUP_EVENT_DEFINITIONS = catalog.get("npc_group_events", [])
	artisan_station_states = ArtisanStationService.default_states(ARTISAN_STATION_DEFINITIONS)

func _ready() -> void:
	active_save_slot = _get_active_save_slot()
	_ensure_tool_levels()
	_ensure_default_cooking_recipes()
	_ensure_weather_forecast()
	player.global_position = farm_ground.cell_to_world_center(Vector2i(16, 12))
	_setup_mine_lighting_overlay()
	_ensure_interior_animals_root()
	_apply_location_state()
	player.use_tool_requested.connect(_on_player_use_tool_requested)
	player.active_tool_requested.connect(_on_player_active_tool_requested)
	if player.has_signal("active_tool_released"):
		player.active_tool_released.connect(_on_player_active_tool_released)
	player.plant_seed_requested.connect(_on_player_plant_seed_requested)
	player.water_crop_requested.connect(_on_player_water_crop_requested)
	player.sleep_requested.connect(_on_player_sleep_requested)
	player.harvest_requested.connect(_on_player_harvest_requested)
	player.deposit_requested.connect(_on_player_deposit_requested)
	player.buy_seed_requested.connect(_on_player_buy_seed_requested)
	player.save_requested.connect(_on_player_save_requested)
	player.load_requested.connect(_on_player_load_requested)
	player.language_toggle_requested.connect(_on_player_language_toggle_requested)
	player.eat_food_requested.connect(_on_player_eat_food_requested)
	crafting_panel.craft_requested.connect(_on_craft_requested)
	crafting_panel.place_requested.connect(_begin_place_mode)
	crafting_panel.close_requested.connect(_close_crafting_panel)
	chest_panel.transfer_requested.connect(_on_chest_transfer_requested)
	chest_panel.rename_requested.connect(_on_chest_rename_requested)
	chest_panel.locate_requested.connect(_on_chest_locate_requested)
	chest_panel.close_requested.connect(_close_chest_panel)
	inventory_panel.place_requested.connect(_begin_place_mode)
	inventory_panel.eat_requested.connect(_eat_food_from_inventory_panel)
	inventory_panel.hover_item_changed.connect(_show_item_tooltip)
	inventory_panel.hover_item_cleared.connect(_hide_item_tooltip)
	chest_panel.hover_item_changed.connect(_show_item_tooltip)
	chest_panel.hover_item_cleared.connect(_hide_item_tooltip)
	seed_shop_panel.purchase_requested.connect(_on_seed_shop_purchase_requested)
	seed_shop_panel.close_requested.connect(_close_seed_shop_panel)
	fishing_shop_panel.purchase_requested.connect(_on_fishing_shop_purchase_requested)
	fishing_shop_panel.close_requested.connect(_close_fishing_shop_panel)
	bulletin_board_panel.quest_selected.connect(_on_bulletin_board_quest_selected)
	bulletin_board_panel.submit_requested.connect(_on_bulletin_board_submit_requested)
	bulletin_board_panel.close_requested.connect(_close_bulletin_board_panel)
	npc_dialog_panel.close_requested.connect(_close_npc_dialog_panel)
	npc_dialog_panel.gift_requested.connect(_on_npc_gift_requested)
	if npc_dialog_panel.has_signal("gift_selected"):
		npc_dialog_panel.gift_selected.connect(_on_npc_gift_selected)
	npc_dialog_panel.shop_requested.connect(_on_npc_shop_requested)
	npc_dialog_panel.quest_requested.connect(_on_npc_quest_requested)
	quest_log_panel.close_requested.connect(_close_quest_log_panel)
	reward_summary_panel.close_requested.connect(_close_reward_summary_panel)
	if festival_activity_panel.has_signal("option_selected"):
		festival_activity_panel.option_selected.connect(_on_festival_activity_option_selected)
	if festival_activity_panel.has_signal("close_requested"):
		festival_activity_panel.close_requested.connect(_close_festival_activity_panel)
	if festival_dev_panel.has_signal("game_requested"):
		festival_dev_panel.game_requested.connect(_on_festival_dev_game_requested)
	if festival_dev_panel.has_signal("close_requested"):
		festival_dev_panel.close_requested.connect(_close_festival_dev_panel)
	if festival_dev_panel.has_signal("export_requested"):
		festival_dev_panel.export_requested.connect(_on_festival_dev_export_requested)
	if festival_dev_panel.has_signal("clear_requested"):
		festival_dev_panel.clear_requested.connect(_on_festival_dev_clear_requested)
	if spring_petals_minigame.has_signal("finished"):
		spring_petals_minigame.finished.connect(_on_spring_petals_minigame_finished)
	if spring_petals_minigame.has_signal("cancelled"):
		spring_petals_minigame.cancelled.connect(_on_spring_petals_minigame_cancelled)
	if summer_ring_toss_minigame.has_signal("finished"):
		summer_ring_toss_minigame.finished.connect(_on_summer_ring_toss_finished)
	if summer_ring_toss_minigame.has_signal("cancelled"):
		summer_ring_toss_minigame.cancelled.connect(_on_summer_ring_toss_cancelled)
	if autumn_sorting_minigame.has_signal("finished"):
		autumn_sorting_minigame.finished.connect(_on_autumn_sorting_finished)
	if autumn_sorting_minigame.has_signal("cancelled"):
		autumn_sorting_minigame.cancelled.connect(_on_autumn_sorting_cancelled)
	if winter_lantern_minigame.has_signal("finished"):
		winter_lantern_minigame.finished.connect(_on_winter_lantern_finished)
	if winter_lantern_minigame.has_signal("cancelled"):
		winter_lantern_minigame.cancelled.connect(_on_winter_lantern_cancelled)
	food_select_panel.food_selected.connect(_on_food_selected)
	food_select_panel.close_requested.connect(_close_food_select_panel)
	artisan_input_panel.input_selected.connect(_on_artisan_input_selected)
	artisan_input_panel.close_requested.connect(_close_artisan_input_panel)
	fishing_gear_panel.bait_selected.connect(_on_fishing_bait_selected)
	fishing_gear_panel.tackle_selected.connect(_on_fishing_tackle_selected)
	fishing_gear_panel.close_requested.connect(_close_fishing_gear_panel)
	fish_trophy_panel.close_requested.connect(_close_fish_trophy_panel)
	fishing_debug_stats_panel.close_requested.connect(_close_fishing_debug_stats_panel)
	if fishing_debug_stats_panel.has_signal("tuning_preview_requested"):
		fishing_debug_stats_panel.tuning_preview_requested.connect(_on_fishing_tuning_preview_requested)
	if fishing_debug_stats_panel.has_signal("tuning_apply_requested"):
		fishing_debug_stats_panel.tuning_apply_requested.connect(_on_fishing_tuning_apply_requested)
	if fishing_debug_stats_panel.has_signal("tuning_undo_requested"):
		fishing_debug_stats_panel.tuning_undo_requested.connect(_on_fishing_tuning_undo_requested)
	if fishing_debug_stats_panel.has_signal("tuning_history_restore_requested"):
		fishing_debug_stats_panel.tuning_history_restore_requested.connect(_on_fishing_tuning_history_restore_requested)
	coop_panel.feed_requested.connect(_on_coop_panel_feed_requested)
	coop_panel.stock_feed_requested.connect(_on_coop_panel_stock_feed_requested)
	coop_panel.buy_requested.connect(_on_coop_panel_buy_requested)
	coop_panel.buy_duck_requested.connect(_on_coop_panel_buy_duck_requested)
	coop_panel.buy_cow_requested.connect(_on_coop_panel_buy_requested)
	coop_panel.buy_goat_requested.connect(_on_coop_panel_buy_goat_requested)
	coop_panel.upgrade_requested.connect(_on_coop_panel_upgrade_requested)
	coop_panel.rename_requested.connect(_on_coop_panel_rename_requested)
	coop_panel.door_toggled.connect(_on_coop_panel_door_toggled)
	coop_panel.close_requested.connect(_close_coop_panel)
	fishing_minigame.bite_started.connect(_on_fishing_bite_started)
	fishing_minigame.completed.connect(_on_fishing_minigame_completed)
	if fishing_minigame.has_signal("feedback_requested"):
		fishing_minigame.feedback_requested.connect(_on_fishing_minigame_feedback_requested)
	settings_panel.close_requested.connect(_request_close_settings_panel)
	settings_panel.preference_toggled.connect(_on_settings_preference_toggled)
	settings_panel.volume_changed.connect(_on_settings_volume_changed)
	settings_panel.visual_changed.connect(_on_settings_visual_changed)
	settings_panel.accessibility_changed.connect(_on_settings_accessibility_changed)
	settings_panel.apply_requested.connect(_apply_settings_panel_changes)
	settings_panel.reset_requested.connect(_reset_settings_panel_to_defaults)
	settings_panel.discard_requested.connect(_discard_settings_panel_changes)
	pause_menu.resume_requested.connect(_resume_game)
	pause_menu.save_requested.connect(_on_pause_save_requested)
	pause_menu.load_requested.connect(_on_pause_load_requested)
	pause_menu.settings_requested.connect(_open_settings_from_pause)
	pause_menu.title_requested.connect(_return_to_title_screen)
	_load_settings()
	_reload_fishing_tuning_overrides(false)
	_setup_outdoor_ambient_audio()
	_apply_audio_preferences()
	_apply_visual_preferences()
	_apply_accessibility_preferences()
	_update_hotbar()
	_update_inventory_panel()
	_update_crafting_panel()
	_update_settings_panel()
	_ensure_daily_board_quest()
	_ensure_daily_forage_items()
	_refresh_resource_point_nodes()
	_refresh_chicken_nodes()
	_refresh_mine_ore_nodes()
	_refresh_mine_enemy_nodes()
	_refresh_dropped_item_nodes()
	_setup_npcs()
	_setup_npc_story_scene_player()
	_update_npc_schedules()
	_update_weather_visuals()
	_update_hud()
	if _should_auto_load_from_title():
		_load_game()
	else:
		_apply_daily_weather_effect(false)
	_show_settings_load_notice()

func _process(delta: float) -> void:
	_update_player_damage_feedback(delta)
	_update_mine_enemy_hit_feedback(delta)
	_update_mine_enemy_attack_warning(delta)
	_update_mine_exploration()
	_update_placement_preview()
	_update_fishing_cast_charge(delta)
	_update_interaction_prompt()
	_update_crab_pot_navigation_focus()
	_update_dropped_item_tooltip()
	if is_paused or settings_panel.visible or crafting_panel.visible or chest_panel.visible or seed_shop_panel.visible or fishing_shop_panel.visible or bulletin_board_panel.visible or npc_dialog_panel.visible or quest_log_panel.visible or reward_summary_panel.visible or festival_activity_panel.visible or festival_dev_panel.visible or spring_petals_minigame.visible or summer_ring_toss_minigame.visible or autumn_sorting_minigame.visible or winter_lantern_minigame.visible or food_select_panel.visible or artisan_input_panel.visible or fishing_gear_panel.visible or fish_trophy_panel.visible or fishing_debug_stats_panel.visible or coop_panel.visible or fishing_minigame.visible:
		return

	time_accumulator += delta * GAME_MINUTES_PER_REAL_SECOND * _current_time_scale()
	if time_accumulator < 1.0:
		return

	var minutes_to_add := int(time_accumulator)
	time_accumulator -= minutes_to_add
	game_minutes += minutes_to_add
	_process_mine_time_risk(minutes_to_add)

	if game_minutes >= DAY_END_MINUTES:
		status_message = _text("太晚昏睡，明早体力下降", "Passed out late, less stamina tomorrow")
		_sleep_and_advance_day(true)
	else:
		_apply_daily_grazing()
		_refresh_chicken_nodes()
		_update_npc_schedules()
		_update_hud()

func _input(event: InputEvent) -> void:
	if settings_panel.visible and settings_panel.is_waiting_for_key() and event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			_apply_keybind(settings_panel.get_waiting_action(), key_event)
			settings_panel.finish_rebind()
			status_message = _text("按键已修改，点击应用保存", "Key changed, apply to save")
			_play_player_feedback("save", _text("按键已修改", "Key changed"))
			_update_hud()
			get_viewport().set_input_as_handled()
		return

	if npc_story_scene_player != null and bool(npc_story_scene_player.get("active")):
		if event.is_action_pressed("use_tool") or event.is_action_pressed("ui_accept") or event.is_action_pressed("toggle_pause"):
			npc_story_scene_player.call("advance_line")
			get_viewport().set_input_as_handled()
		return

	if _is_debug_fishing_overlay_toggle_event(event):
		_toggle_fishing_debug_overlay()
		get_viewport().set_input_as_handled()
		return

	if _is_debug_fishing_stats_toggle_event(event):
		_toggle_fishing_debug_stats_panel()
		get_viewport().set_input_as_handled()
		return

	if _is_debug_fishing_tuning_reload_event(event):
		_reload_fishing_tuning_overrides(true)
		get_viewport().set_input_as_handled()
		return

	if _is_debug_festival_dev_panel_toggle_event(event):
		_toggle_festival_dev_panel()
		get_viewport().set_input_as_handled()
		return

	if festival_dev_panel.visible:
		if event.is_action_pressed("toggle_pause"):
			if not festival_dev_panel.cancel_pending_action():
				_close_festival_dev_panel()
		elif event is InputEventKey:
			festival_dev_panel.handle_key_event(event)
		get_viewport().set_input_as_handled()
		return

	if reward_summary_panel.visible and _is_reward_summary_quick_accept_event(event):
		_close_reward_summary_panel()
		get_viewport().set_input_as_handled()
		return

	if spring_petals_minigame.visible and event.is_action_pressed("toggle_pause"):
		spring_petals_minigame.cancel_game()
		get_viewport().set_input_as_handled()
		return

	if summer_ring_toss_minigame.visible:
		if event.is_action_pressed("toggle_pause"):
			summer_ring_toss_minigame.cancel_game()
		elif event is InputEventKey:
			summer_ring_toss_minigame.handle_key_event(event)
		get_viewport().set_input_as_handled()
		return

	if autumn_sorting_minigame.visible:
		if event.is_action_pressed("toggle_pause"):
			autumn_sorting_minigame.cancel_game()
		elif event is InputEventKey:
			autumn_sorting_minigame.handle_key_event(event)
		get_viewport().set_input_as_handled()
		return

	if winter_lantern_minigame.visible:
		if event.is_action_pressed("toggle_pause"):
			winter_lantern_minigame.cancel_game()
		elif event is InputEventKey:
			winter_lantern_minigame.handle_key_event(event)
		get_viewport().set_input_as_handled()
		return

	if artisan_input_panel.visible:
		if event.is_action_pressed("toggle_pause"):
			_close_artisan_input_panel()
		elif event is InputEventKey:
			artisan_input_panel.handle_key_event(event)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_pause"):
		_cancel_fishing_cast_charge()
		_toggle_pause_menu()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_settings"):
		_cancel_fishing_cast_charge()
		_toggle_settings_panel(false)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_quest_log"):
		_cancel_fishing_cast_charge()
		_toggle_quest_log_panel()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_fishing_gear"):
		_cancel_fishing_cast_charge()
		_toggle_fishing_gear_panel()
		get_viewport().set_input_as_handled()
		return

	if chest_panel.visible and event.is_action_pressed("toggle_pause"):
		_close_chest_panel()
		get_viewport().set_input_as_handled()
		return

	if seed_shop_panel.visible and event.is_action_pressed("toggle_pause"):
		_close_seed_shop_panel()
		get_viewport().set_input_as_handled()
		return

	if fishing_shop_panel.visible and event.is_action_pressed("toggle_pause"):
		_close_fishing_shop_panel()
		get_viewport().set_input_as_handled()
		return

	if bulletin_board_panel.visible and event.is_action_pressed("toggle_pause"):
		_close_bulletin_board_panel()
		get_viewport().set_input_as_handled()
		return

	if npc_dialog_panel.visible and event.is_action_pressed("toggle_pause"):
		_close_npc_dialog_panel()
		get_viewport().set_input_as_handled()
		return

	if quest_log_panel.visible and event.is_action_pressed("toggle_pause"):
		_close_quest_log_panel()
		get_viewport().set_input_as_handled()
		return

	if reward_summary_panel.visible and event.is_action_pressed("toggle_pause"):
		_close_reward_summary_panel()
		get_viewport().set_input_as_handled()
		return

	if food_select_panel.visible and event.is_action_pressed("toggle_pause"):
		_close_food_select_panel()
		get_viewport().set_input_as_handled()
		return

	if fishing_gear_panel.visible and event.is_action_pressed("toggle_pause"):
		_close_fishing_gear_panel()
		get_viewport().set_input_as_handled()
		return

	if fish_trophy_panel.visible and event.is_action_pressed("toggle_pause"):
		_close_fish_trophy_panel()
		get_viewport().set_input_as_handled()
		return

	if fishing_debug_stats_panel.visible and event.is_action_pressed("toggle_pause"):
		_close_fishing_debug_stats_panel()
		get_viewport().set_input_as_handled()
		return

	if coop_panel.visible and event.is_action_pressed("toggle_pause"):
		_close_coop_panel()
		get_viewport().set_input_as_handled()
		return

	if chest_panel.visible and event is InputEventKey:
		get_viewport().set_input_as_handled()
		return

	if seed_shop_panel.visible and event is InputEventKey:
		get_viewport().set_input_as_handled()
		return

	if fishing_shop_panel.visible and event is InputEventKey:
		get_viewport().set_input_as_handled()
		return

	if bulletin_board_panel.visible and event is InputEventKey:
		get_viewport().set_input_as_handled()
		return

	if npc_dialog_panel.visible and event is InputEventKey:
		get_viewport().set_input_as_handled()
		return

	if quest_log_panel.visible and event is InputEventKey:
		get_viewport().set_input_as_handled()
		return

	if (reward_summary_panel.visible or festival_activity_panel.visible or festival_dev_panel.visible or spring_petals_minigame.visible or summer_ring_toss_minigame.visible or autumn_sorting_minigame.visible or winter_lantern_minigame.visible or food_select_panel.visible or fishing_gear_panel.visible or fish_trophy_panel.visible or fishing_debug_stats_panel.visible or coop_panel.visible or fishing_minigame.visible) and event is InputEventKey:
		get_viewport().set_input_as_handled()
		return

	if crafting_panel.visible and event is InputEventKey:
		get_viewport().set_input_as_handled()
		return

	if (settings_panel.visible or pause_menu.visible) and event is InputEventKey:
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if is_paused or settings_panel.visible or crafting_panel.visible or chest_panel.visible or seed_shop_panel.visible or fishing_shop_panel.visible or bulletin_board_panel.visible or npc_dialog_panel.visible or quest_log_panel.visible or reward_summary_panel.visible or festival_activity_panel.visible or festival_dev_panel.visible or spring_petals_minigame.visible or summer_ring_toss_minigame.visible or autumn_sorting_minigame.visible or winter_lantern_minigame.visible or food_select_panel.visible or artisan_input_panel.visible or fishing_gear_panel.visible or fish_trophy_panel.visible or fishing_debug_stats_panel.visible or coop_panel.visible or fishing_minigame.visible:
		return

	for index in range(HOTBAR_SLOT_COUNT):
		if event.is_action_pressed("select_slot_%d" % [index + 1]):
			_select_hotbar_slot(index)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("toggle_inventory"):
		inventory_panel.toggle_panel()
		_update_inventory_panel()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("open_crafting"):
		_try_open_crafting_panel()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("open_chest"):
		_try_open_chest_panel()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("cycle_seed"):
		_cycle_selected_seed()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("eat_food"):
		_on_player_eat_food_requested()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("select_place_item"):
		_select_next_placeable_item()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("rotate_place_item"):
		_rotate_place_direction()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("cancel_place_item"):
		_cancel_place_mode()
		get_viewport().set_input_as_handled()

# 根据当前快捷栏槽位执行工具动作。
func _is_debug_fishing_overlay_toggle_event(event: InputEvent) -> bool:
	if not OS.is_debug_build() or not event is InputEventKey:
		return false
	var key_event := event as InputEventKey
	var keycode := key_event.keycode if key_event.keycode != KEY_NONE else key_event.physical_keycode
	return key_event.pressed and not key_event.echo and keycode == KEY_F3

func _is_debug_fishing_stats_toggle_event(event: InputEvent) -> bool:
	if not OS.is_debug_build() or not event is InputEventKey:
		return false
	var key_event := event as InputEventKey
	var keycode := key_event.keycode if key_event.keycode != KEY_NONE else key_event.physical_keycode
	return key_event.pressed and not key_event.echo and keycode == KEY_F4

func _is_debug_fishing_tuning_reload_event(event: InputEvent) -> bool:
	if not OS.is_debug_build() or not event is InputEventKey:
		return false
	var key_event := event as InputEventKey
	var keycode := key_event.keycode if key_event.keycode != KEY_NONE else key_event.physical_keycode
	return key_event.pressed and not key_event.echo and keycode == KEY_F5

func _is_debug_festival_dev_panel_toggle_event(event: InputEvent) -> bool:
	if not OS.is_debug_build() or not event is InputEventKey:
		return false
	var key_event := event as InputEventKey
	var keycode := key_event.keycode if key_event.keycode != KEY_NONE else key_event.physical_keycode
	return key_event.pressed and not key_event.echo and keycode == KEY_F6

func _toggle_fishing_debug_overlay() -> void:
	# 仅开发构建可切换，避免正式试玩时被调参信息打扰。
	if not OS.is_debug_build():
		return
	fishing_debug_overlay_enabled = not fishing_debug_overlay_enabled
	if fishing_minigame != null and fishing_minigame.has_method("set_debug_overlay_enabled"):
		fishing_minigame.set_debug_overlay_enabled(fishing_debug_overlay_enabled)
	_save_settings()
	var message := _text("钓鱼调参叠层：开", "Fishing debug overlay: On") if fishing_debug_overlay_enabled else _text("钓鱼调参叠层：关", "Fishing debug overlay: Off")
	status_message = message
	_play_player_feedback("save", message)
	_update_hud()

func _toggle_fishing_debug_stats_panel() -> void:
	if not OS.is_debug_build():
		return
	if fishing_debug_stats_panel.visible:
		_close_fishing_debug_stats_panel()
	else:
		_open_fishing_debug_stats_panel()

func _open_fishing_debug_stats_panel() -> void:
	if not OS.is_debug_build():
		return
	_update_fishing_debug_stats_panel()
	fishing_debug_stats_panel.open_panel()

func _close_fishing_debug_stats_panel() -> void:
	fishing_debug_stats_panel.close_panel()

func _toggle_festival_dev_panel() -> void:
	if not OS.is_debug_build():
		return
	if festival_dev_panel.visible:
		_close_festival_dev_panel()
	else:
		_open_festival_dev_panel()

func _open_festival_dev_panel() -> void:
	if not OS.is_debug_build():
		return
	if is_paused or pause_menu.visible or settings_panel.visible or crafting_panel.visible or chest_panel.visible or seed_shop_panel.visible or fishing_shop_panel.visible or bulletin_board_panel.visible or npc_dialog_panel.visible or quest_log_panel.visible or reward_summary_panel.visible or festival_activity_panel.visible or spring_petals_minigame.visible or summer_ring_toss_minigame.visible or autumn_sorting_minigame.visible or winter_lantern_minigame.visible or food_select_panel.visible or artisan_input_panel.visible or fishing_gear_panel.visible or fish_trophy_panel.visible or fishing_debug_stats_panel.visible or coop_panel.visible or fishing_minigame.visible:
		return
	is_paused = true
	player.set_input_enabled(false)
	festival_dev_panel.set_language(language)
	festival_dev_panel.set_entries(_festival_dev_panel_entries())
	festival_dev_panel.open_panel()
	_update_hud()

func _close_festival_dev_panel() -> void:
	festival_dev_panel.close_panel()
	is_paused = false
	player.set_input_enabled(true)
	_update_hud()

func _on_festival_dev_game_requested(game_id: String) -> void:
	if not OS.is_debug_build():
		return
	festival_dev_panel.close_panel()
	match game_id:
		"spring_petals":
			_open_spring_petals_minigame(true)
		"summer_ring_toss":
			_open_summer_ring_toss_minigame(true)
		"autumn_sorting":
			_open_autumn_sorting_minigame(true)
		"winter_lantern_order":
			_open_winter_lantern_minigame(true)
		_:
			_close_festival_dev_panel()

func _on_festival_dev_export_requested() -> void:
	var result := FestivalPlaytestService.export_backup()
	if bool(result.get("ok", false)):
		var backup_path := str(result.get("path", ""))
		festival_dev_panel.set_action_message("已导出：%s" % backup_path.get_file(), "Exported: %s" % backup_path.get_file())
		status_message = _text("节日实测批次已导出", "Festival playtest batch exported")
		_play_player_feedback("save", status_message)
	else:
		festival_dev_panel.set_action_message("当前批次没有样本", "Current batch has no samples")
		status_message = _text("没有可导出的节日实测样本", "No festival playtest samples to export")
		_play_player_feedback("error", status_message)
	_update_hud()

func _on_festival_dev_clear_requested() -> void:
	var result := FestivalPlaytestService.clear_current_batch()
	if bool(result.get("ok", false)):
		festival_dev_panel.set_entries(_festival_dev_panel_entries())
		festival_dev_panel.set_action_message("当前批次已清空", "Current batch cleared")
		status_message = _text("节日实测批次已清空", "Festival playtest batch cleared")
		_play_player_feedback("save", status_message)
	else:
		festival_dev_panel.set_action_message("当前批次没有样本", "Current batch has no samples")
		status_message = _text("没有可清空的节日实测样本", "No festival playtest samples to clear")
		_play_player_feedback("error", status_message)
	_update_hud()

func _festival_dev_panel_entries() -> Array[Dictionary]:
	var playtest_summaries := FestivalPlaytestService.summarize(FestivalPlaytestService.read_rows(), FestivalPlaytestService.read_model_rows())
	var definitions := [
		{"id": "spring_petals", "name_zh": "春芽接花", "name_en": "Spring Petal Catch", "date_zh": "春 20", "date_en": "Spring 20", "score_prefix": "spring_petals:"},
		{"id": "summer_ring_toss", "name_zh": "夏夜投环", "name_en": "Summer Ring Toss", "date_zh": "夏 14", "date_en": "Summer 14", "score_prefix": "summer_ring_toss:"},
		{"id": "autumn_sorting", "name_zh": "秋收分拣", "name_en": "Harvest Sorting", "date_zh": "秋 22", "date_en": "Fall 22", "score_prefix": "autumn_sorting:"},
		{"id": "winter_lantern_order", "name_zh": "冬灯点灯", "name_en": "Winter Lantern Order", "date_zh": "冬 10", "date_en": "Winter 10", "score_prefix": "winter_lantern_order:"},
	]
	var entries: Array[Dictionary] = []
	for definition in definitions:
		var entry: Dictionary = definition.duplicate(true)
		var latest_score := _latest_festival_minigame_score(str(entry.get("score_prefix", "")))
		if bool(latest_score.get("found", false)):
			entry["status_zh"] = "正式 %d 分" % int(latest_score.get("score", 0))
			entry["status_en"] = "Official %d" % int(latest_score.get("score", 0))
		else:
			entry["status_zh"] = "暂无正式成绩"
			entry["status_en"] = "No official score"
		var game_id := str(entry.get("id", ""))
		var summary: Dictionary = playtest_summaries.get(game_id, {})
		var samples := int(summary.get("samples", 0))
		entry["samples"] = samples
		if samples > 0:
			entry["metrics_zh"] = "均分 %.1f  |  %.1f 秒" % [float(summary.get("score_mean", 0.0)), float(summary.get("duration_mean", 0.0))]
			entry["metrics_en"] = "Avg %.1f  |  %.1fs" % [float(summary.get("score_mean", 0.0)), float(summary.get("duration_mean", 0.0))]
			var profile_id := str(summary.get("closest_profile", ""))
			entry["profile_zh"] = "接近：%s  |  样本 %d" % [_festival_model_profile_name(profile_id, true), samples]
			entry["profile_en"] = "Closest: %s  |  N %d" % [_festival_model_profile_name(profile_id, false), samples]
		else:
			entry["metrics_zh"] = "暂无实测"
			entry["metrics_en"] = "No playtests"
			entry["profile_zh"] = "样本 0"
			entry["profile_en"] = "N 0"
		entries.append(entry)
	return entries

func _festival_model_profile_name(profile_id: String, use_zh: bool) -> String:
	match profile_id:
		"new": return "新手" if use_zh else "New"
		"normal": return "普通" if use_zh else "Normal"
		"skilled": return "熟练" if use_zh else "Skilled"
	return "待校准" if use_zh else "Uncalibrated"

func _latest_festival_minigame_score(prefix: String) -> Dictionary:
	var latest_day := -1
	var latest_score := 0
	for raw_key in festival_minigame_scores.keys():
		var key := str(raw_key)
		if not key.begins_with(prefix):
			continue
		var day := int(key.trim_prefix(prefix))
		if day >= latest_day:
			latest_day = day
			latest_score = int(festival_minigame_scores[raw_key])
	return {"found": latest_day >= 0, "day": latest_day, "score": latest_score}


func _on_player_active_tool_requested(world_position: Vector2, facing_direction: Vector2) -> void:
	if _try_start_fishing_cast_charge(world_position, facing_direction):
		return

	if _try_use_location_interaction(world_position, facing_direction):
		return

	if _try_open_mira_dialog(world_position, facing_direction):
		return

	if _try_open_bulletin_board(world_position, facing_direction):
		return

	if _try_pickup_dropped_item(world_position, facing_direction):
		return

	if _try_use_crab_pot(world_position, facing_direction):
		return

	if _try_fish_at_water(world_position, facing_direction):
		return

	if not selected_place_item_id.is_empty():
		_try_place_selected_item(world_position, facing_direction)
		return

	if _is_in_mine():
		_on_player_clear_resource_requested(world_position, facing_direction, _selected_tool_id())
		return

	match selected_hotbar_index:
		0:
			_on_player_use_tool_requested(world_position, facing_direction)
		1:
			_on_player_plant_seed_requested(world_position, facing_direction)
		2:
			_on_player_water_crop_requested(world_position, facing_direction)
		3:
			_on_player_harvest_requested(world_position, facing_direction)
		4:
			_on_player_clear_resource_requested(world_position, facing_direction, "axe")
		5:
			_on_player_clear_resource_requested(world_position, facing_direction, "pickaxe")
		6:
			_on_player_clear_resource_requested(world_position, facing_direction, "scythe")

func _on_player_active_tool_released(world_position: Vector2, facing_direction: Vector2) -> void:
	if not fishing_cast_charging:
		return
	_finish_fishing_cast_charge()

# 锄玩家面前一格；只有真正改变地块时才扣体力。
func _on_player_use_tool_requested(world_position: Vector2, facing_direction: Vector2) -> void:
	if _try_use_location_interaction(world_position, facing_direction):
		return

	if _try_open_mira_dialog(world_position, facing_direction):
		return

	if _try_open_bulletin_board(world_position, facing_direction):
		return

	if not _is_on_farm():
		return

	var hoe_cost := _tool_stamina_cost("hoe", HOE_STAMINA_COST)
	if not _has_stamina(hoe_cost):
		return

	var target_cell := _get_target_cell(world_position, facing_direction)
	if farm_ground.has_resource_point(target_cell):
		_show_wrong_resource_tool_feedback(target_cell, farm_ground.get_resource_type(target_cell))
		return

	if _try_fertilize_target_cell(target_cell):
		return

	var changed_cells: Array[Vector2i] = []
	for cell in _tool_target_cells(world_position, facing_direction, "hoe"):
		if farm_ground.has_resource_point(cell):
			continue
		if farm_ground.till_cell(cell):
			changed_cells.append(cell)
	if not changed_cells.is_empty():
		player.play_tool_action("hoe")
		_play_cell_feedback("action", changed_cells[0], _text("锄地 x%d" % changed_cells.size(), "Tilled x%d" % changed_cells.size()))
		_spend_stamina(hoe_cost)

# 在已耕地播种；种子和体力都足够时才执行。
func _on_player_plant_seed_requested(world_position: Vector2, facing_direction: Vector2) -> void:
	if not _is_on_farm():
		return

	if not _has_stamina(PLANT_STAMINA_COST):
		return

	var target_cell := _get_target_cell(world_position, facing_direction)
	var crop_id := _selected_seed_crop_id()
	if crop_id == PASTURE_GRASS_ID:
		_plant_pasture_grass_seed(target_cell)
		return
	if not _can_crop_grow_at_cell(crop_id, target_cell):
		status_message = _text("%s只能种在温室里" % _crop_seed_name(crop_id), "%s only grows in the greenhouse" % _crop_seed_name(crop_id)) if _is_greenhouse_only_crop(crop_id) else _text("%s不能在%s生长" % [_crop_seed_name(crop_id), _season_name(_get_season_index())], "%s cannot grow in %s" % [_crop_seed_name(crop_id), _season_name(_get_season_index())])
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return
	if _seed_count(crop_id) <= 0:
		status_message = _text("%s不足" % _crop_seed_name(crop_id), "Not enough %s" % _crop_seed_name(crop_id))
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return

	if farm_ground.plant_seed(target_cell, crop_id, _crop_growth_days(crop_id)):
		seed_counts[crop_id] = _seed_count(crop_id) - 1
		player.play_tool_action("seed")
		var feedback_text := _text("已播种：%s" % _crop_seed_name(crop_id), "Planted: %s" % _crop_seed_name(crop_id))
		if not _crop_can_mature_before_season_end({
			"crop_id": crop_id,
			"days_remaining": _crop_growth_days(crop_id),
			"is_mature": false,
			"cell": target_cell,
		}):
			feedback_text = _text("已播种，但本季可能来不及成熟", "Planted, may not mature this season")
		_play_cell_feedback("action", target_cell, feedback_text)
		_spend_stamina(PLANT_STAMINA_COST)

func _plant_pasture_grass_seed(target_cell: Vector2i) -> void:
	if _seed_count(PASTURE_GRASS_ID) <= 0:
		status_message = _text("牧草种子不足", "Not enough Grass Starter")
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return
	if not farm_ground.has_method("plant_pasture_grass") or not farm_ground.plant_pasture_grass(target_cell):
		status_message = _text("牧草需要种在空草地上", "Grass starter needs open grass")
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return
	seed_counts[PASTURE_GRASS_ID] = _seed_count(PASTURE_GRASS_ID) - 1
	player.play_tool_action("seed")
	_play_cell_feedback("action", target_cell, _text("种下牧草", "Planted grass starter"))
	_spend_stamina(PLANT_STAMINA_COST)

# 给作物浇水；已浇水的格子不会重复扣体力。
func _on_player_water_crop_requested(world_position: Vector2, facing_direction: Vector2) -> void:
	if not _is_on_farm():
		return

	var water_cost := _tool_stamina_cost("watering_can", WATER_STAMINA_COST)
	if not _has_stamina(water_cost):
		return

	var watered_cells: Array[Vector2i] = []
	for cell in _tool_target_cells(world_position, facing_direction, "watering_can"):
		if farm_ground.water_cell(cell):
			watered_cells.append(cell)
	if not watered_cells.is_empty():
		player.play_tool_action("water")
		_play_cell_feedback("action", watered_cells[0], _text("浇水 x%d" % watered_cells.size(), "Watered x%d" % watered_cells.size()))
		_spend_stamina(water_cost)

func _try_fertilize_target_cell(target_cell: Vector2i) -> bool:
	if not farm_ground.can_fertilize_cell(target_cell):
		return false

	var fertilizer_id := _best_available_fertilizer_id()
	if fertilizer_id.is_empty():
		status_message = _text("没有肥料", "No fertilizer")
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return true

	if not _remove_inventory_item(fertilizer_id, 1):
		return true

	var soil_quality := _soil_quality_for_fertilizer(fertilizer_id)
	farm_ground.fertilize_cell(target_cell, soil_quality)
	player.play_tool_action("seed")
	status_message = _text("施肥：%s" % _storage_item_name(fertilizer_id), "Fertilized: %s" % _storage_item_name(fertilizer_id))
	_play_cell_feedback("action", target_cell, status_message)
	_update_hud()
	return true

func _tool_stamina_cost(tool_id: String, base_cost: int) -> int:
	var level := _tool_level(tool_id)
	return maxi(base_cost - (level - 1) * 2, 1)

func _tool_target_cells(world_position: Vector2, facing_direction: Vector2, tool_id: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [_get_target_cell(world_position, facing_direction)]
	if _tool_level(tool_id) < 3:
		return cells
	if ["hoe", "watering_can"].has(tool_id):
		cells.clear()
		var direction := Vector2i(roundi(facing_direction.x), roundi(facing_direction.y))
		var base_cell := farm_ground.world_to_cell(world_position)
		for distance in range(1, 4):
			cells.append(base_cell + direction * distance)
	return cells

func _resource_tool_target_cells(target_cell: Vector2i, tool_id: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [target_cell]
	if _tool_level(tool_id) < 3:
		return cells
	for offset in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
		cells.append(target_cell + offset)
	return cells

func _selected_tool_id() -> String:
	match selected_hotbar_index:
		0:
			return "hoe"
		2:
			return "watering_can"
		4:
			return "axe"
		5:
			return "pickaxe"
		6:
			return "scythe"
		_:
			return ""

func _selected_tool_summary_text() -> String:
	var tool_id := _selected_tool_id()
	if tool_id.is_empty():
		return ""
	var level := _tool_level(tool_id)
	var range_text := ""
	if level >= 3 and ["hoe", "watering_can"].has(tool_id):
		range_text = _text("前方3格", "3 tiles")
	elif level >= 3:
		range_text = _text("十字范围", "cross")
	else:
		range_text = _text("单格", "single")
	var base_cost := _base_stamina_cost_for_tool(tool_id)
	return "%s Lv.%d  %s  %s%d" % [_tool_name(tool_id), level, range_text, _text("体力", "STA "), _tool_stamina_cost(tool_id, base_cost)]

func _base_stamina_cost_for_tool(tool_id: String) -> int:
	match tool_id:
		"hoe":
			return HOE_STAMINA_COST
		"watering_can":
			return WATER_STAMINA_COST
		"axe", "pickaxe", "scythe":
			return CLEAR_RESOURCE_STAMINA_COST
		_:
			return 0

# 睡觉推进日期、结算出售箱、恢复体力，并自动保存。
func _on_player_sleep_requested() -> void:
	if not _is_in_home_interior():
		status_message = _text("床在屋内", "The bed is inside")
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	_sleep_and_advance_day()

func _sleep_and_advance_day(passed_out := false) -> void:
	_settle_sell_box()
	var expired_board_quest_title := _expire_unfinished_board_quest()
	var sleep_penalty := _apply_late_sleep_penalty(passed_out)
	current_day += 1
	game_minutes = DAY_START_MINUTES
	time_accumulator = 0.0
	mine_hazard_accumulator = 0
	_reset_player_damage_feedback()
	daily_stamina_discount = 0
	food_buff_message = ""
	mine_time_slow_bonus = 0.0
	mine_drop_bonus = 0
	mine_time_slow_minutes_remaining = 0
	mine_drop_bonus_minutes_remaining = 0
	mine_ladder_uses_today = 0
	stamina = maxi(_max_stamina_for_house() - sleep_penalty, 1)
	mine_health = MINE_MAX_HEALTH
	current_location = LOCATION_INTERIOR
	current_interior_room = INTERIOR_HOME_ID
	_apply_location_state()
	player.global_position = interior_map.cell_to_world_center(interior_map.spawn_cell_for_room(current_interior_room))
	player.facing_direction = Vector2.DOWN
	_advance_weather_forecast()
	_apply_weather_to_pasture_doors()
	_reset_seed_shop_stock()
	_reset_mine_supply_stock()
	_refresh_daily_board_quest()
	_refresh_daily_forage_items()
	_show_new_board_quest_feedback()
	_ensure_selected_seed_for_current_season()
	var withered_cells := farm_ground.advance_day(_season_crop_ids(_get_season_index()))
	var crab_pot_count := _advance_crab_pots_day()
	var pasture_grass_result := farm_ground.advance_pasture_grass_day(_get_season_index(), current_day)
	var grass_spread_cells: Array[Vector2i] = pasture_grass_result.get("spread_cells", [])
	var grass_withered_cells: Array[Vector2i] = pasture_grass_result.get("withered_cells", [])
	var rain_watered_count := _apply_daily_weather_effect(false)
	var greenhouse_watered_count := _apply_greenhouse_auto_water(false)
	var animal_eggs := _advance_animals_day()
	ArtisanStationService.advance_day(artisan_station_states, ARTISAN_STATION_DEFINITIONS)
	_sync_artisan_station_visuals()
	_update_npc_schedules()
	_save_game(false)
	if not withered_cells.is_empty():
		status_message = _text("%d 株作物枯萎了" % withered_cells.size(), "%d crop(s) withered" % withered_cells.size())
		# 只给前几个地块飘字，避免大量过季作物同时枯萎时刷屏。
		for index in range(mini(withered_cells.size(), 3)):
			_play_cell_feedback("error", withered_cells[index], _text("枯萎", "Withered"))
		_play_player_feedback("error", status_message)
	elif not expired_board_quest_title.is_empty():
		status_message = _text("委托已过期：%s" % expired_board_quest_title, "Commission expired: %s" % expired_board_quest_title)
		_play_player_feedback("error", status_message)
	elif passed_out:
		status_message = late_sleep_penalty_text
		_play_player_feedback("error", status_message)
	elif rain_watered_count > 0:
		status_message = _text("雨水浇灌了 %d 株作物" % rain_watered_count, "Rain watered %d crop(s)" % rain_watered_count)
		_play_player_feedback("water", status_message)
	elif greenhouse_watered_count > 0:
		status_message = _text("温室水管浇灌了 %d 株作物" % greenhouse_watered_count, "Greenhouse pipes watered %d crop(s)" % greenhouse_watered_count)
		_play_player_feedback("water", status_message)
	elif animal_eggs > 0:
		status_message = _text("动物产出：%s" % _egg_reward_summary_text(last_animal_egg_rewards), "Animals produced: %s" % _egg_reward_summary_text(last_animal_egg_rewards))
		_play_player_feedback("coin", status_message)
	elif crab_pot_count > 0:
		status_message = _crab_pot_morning_summary_text(crab_pot_count)
		_play_player_feedback("water", status_message)
	elif not grass_withered_cells.is_empty():
		status_message = _text("冬季来临，牧草枯萎了 %d 丛" % grass_withered_cells.size(), "Winter withered %d grass tuft(s)" % grass_withered_cells.size())
		for index in range(mini(grass_withered_cells.size(), 3)):
			_play_cell_feedback("error", grass_withered_cells[index], _text("牧草枯萎", "Grass withered"))
		_play_player_feedback("error", status_message)
	elif not grass_spread_cells.is_empty():
		status_message = _text("牧草自然扩散了 %d 丛" % grass_spread_cells.size(), "Grass spread by %d tuft(s)" % grass_spread_cells.size())
		for index in range(mini(grass_spread_cells.size(), 3)):
			_play_cell_feedback("save", grass_spread_cells[index], _text("新牧草", "New grass"))
		_play_player_feedback("save", status_message)
	elif last_income > 0:
		_play_player_feedback("coin", _text("+%d 金币" % last_income, "+%d Gold" % last_income))
	else:
		var route_suggestion := _outdoor_route_suggestion_text()
		status_message = route_suggestion
		_play_player_feedback("sleep", route_suggestion if not route_suggestion.is_empty() else _text("新的一天", "New day"))
	_update_hud()

# 收获成熟作物，保留已耕地以便继续播种。
func _on_player_harvest_requested(world_position: Vector2, facing_direction: Vector2) -> void:
	if not _is_on_farm():
		return

	if not _has_stamina(HARVEST_STAMINA_COST):
		return

	var target_cell := _get_target_cell(world_position, facing_direction)
	var harvest_data := farm_ground.harvest_cell(target_cell)
	var crop_id := str(harvest_data.get("crop_id", ""))
	if not crop_id.is_empty():
		var quality := _roll_harvest_quality(crop_id, target_cell, harvest_data)
		var crop_item_id := _crop_item_id_for_quality(crop_id, quality)
		var crop_name := _crop_quality_item_name(crop_id, quality)
		if _can_add_inventory_item(crop_item_id, 1):
			_add_inventory_item(crop_item_id, 1)
			_play_cell_feedback("coin", target_cell, _text("+1 %s" % crop_name, "+1 %s" % crop_name))
		else:
			_drop_item_at_cell(target_cell, crop_item_id, 1)
			_play_cell_feedback("error", target_cell, _text("背包满，%s掉在地上" % crop_name, "Bag full, %s dropped" % crop_name))
		player.play_tool_action("harvest")
		_add_farming_xp(FARMING_XP_PER_HARVEST)
		_spend_stamina(HARVEST_STAMINA_COST)

# 水边按住使用键会先蓄力，松开后按力度把浮漂抛到更远的水格。
func _try_start_fishing_cast_charge(world_position: Vector2, facing_direction: Vector2) -> bool:
	if not _is_fishing_enabled_location():
		return false
	if _is_on_farm() and CRAB_POT_ITEM_IDS.has(farm_ground.get_placed_item_id(_get_target_cell(world_position, facing_direction))):
		return false
	if fishing_minigame.visible or fishing_cast_charging:
		return _is_fishable_water_cell(_get_target_cell(world_position, facing_direction))
	var cached_recast := _can_use_cached_fishing_cast(world_position)
	var first_water_cell := fishing_cast_cached_cell if cached_recast else _fishing_cast_cell_for_distance(world_position, facing_direction, FISHING_CAST_MIN_DISTANCE)
	if not _is_fishable_water_cell(first_water_cell):
		return false
	if not _has_stamina(_fishing_stamina_cost()):
		status_message = _text("体力不足，无法钓鱼", "Not enough stamina to fish")
		_play_fishing_feedback("error", first_water_cell, status_message)
		_update_hud()
		return true
	fishing_cast_charging = true
	fishing_cast_charge_time = 0.0
	fishing_cast_origin = world_position
	fishing_cast_direction = facing_direction
	fishing_cast_use_cached_target = cached_recast
	fishing_cast_cached_distance = _fishing_distance_from_origin_to_cell(world_position, first_water_cell)
	player.set_fishing_cast_charging(true)
	_update_fishing_cast_preview(first_water_cell, fishing_cast_cached_distance if cached_recast else FISHING_CAST_MIN_DISTANCE, 0.0)
	status_message = _text("连续抛竿：沿用上次钓点", "Quick recast: using last fishing spot") if cached_recast else _text("蓄力抛竿：按住越久抛得越远", "Charging cast: hold longer to cast farther")
	_play_fishing_feedback("fishing_cast", first_water_cell, _text("连钓...", "Recast...") if cached_recast else _text("蓄力...", "Charging..."))
	_update_hud()
	return true

func _update_fishing_cast_charge(delta: float) -> void:
	if not fishing_cast_charging:
		return
	fishing_cast_charge_time = minf(fishing_cast_charge_time + delta, FISHING_CAST_CHARGE_TIME)
	var power_ratio := _fishing_cast_power_ratio()
	var cast_cell := _fishing_cast_target_cell(fishing_cast_origin, fishing_cast_direction, power_ratio)
	var distance := _fishing_distance_from_origin_to_cell(fishing_cast_origin, cast_cell)
	_update_fishing_cast_preview(cast_cell, distance, power_ratio)
	status_message = _text(
		"抛竿力度 %d%%  距离 %d" % [roundi(_fishing_cast_power_ratio() * 100.0), _fishing_cast_distance_for_power(_fishing_cast_power_ratio())],
		"Cast power %d%%  Distance %d" % [roundi(_fishing_cast_power_ratio() * 100.0), _fishing_cast_distance_for_power(_fishing_cast_power_ratio())]
	)
	if _is_fishable_water_cell(cast_cell):
		_update_hud()

func _finish_fishing_cast_charge() -> void:
	if not fishing_cast_charging:
		return
	var power_ratio := _fishing_cast_power_ratio()
	var cast_cell := _fishing_cast_target_cell(fishing_cast_origin, fishing_cast_direction, power_ratio)
	var distance := _fishing_distance_from_origin_to_cell(fishing_cast_origin, cast_cell)
	_play_fishing_cast_arc(cast_cell)
	fishing_cast_charging = false
	fishing_cast_charge_time = 0.0
	fishing_cast_use_cached_target = false
	player.set_fishing_cast_charging(false)
	_try_fish_at_water(fishing_cast_origin, fishing_cast_direction, cast_cell, distance, power_ratio)

func _cancel_fishing_cast_charge() -> void:
	if not fishing_cast_charging:
		return
	fishing_cast_charging = false
	fishing_cast_charge_time = 0.0
	fishing_cast_use_cached_target = false
	if feedback_layer != null and feedback_layer.has_method("hide_fishing_cast_preview"):
		feedback_layer.hide_fishing_cast_preview()
	if player != null and player.has_method("set_fishing_cast_charging"):
		player.set_fishing_cast_charging(false)

func _update_fishing_cast_preview(target_cell: Vector2i, distance: int, power_ratio: float) -> void:
	if feedback_layer == null or not feedback_layer.has_method("show_fishing_cast_preview"):
		return
	var start_screen := _world_to_screen_position(_get_player_foot_position() + Vector2(0.0, -28.0))
	var target_screen := _world_to_screen_position(_fishing_cast_cell_world_center(target_cell))
	feedback_layer.show_fishing_cast_preview(start_screen, target_screen, power_ratio, distance, _is_fishable_water_cell(target_cell))

func _play_fishing_cast_arc(target_cell: Vector2i) -> void:
	if feedback_layer == null:
		return
	if feedback_layer.has_method("hide_fishing_cast_preview"):
		feedback_layer.hide_fishing_cast_preview()
	if not feedback_layer.has_method("play_fishing_cast_arc"):
		return
	var start_screen := _world_to_screen_position(_get_player_foot_position() + Vector2(0.0, -28.0))
	var target_screen := _world_to_screen_position(_fishing_cast_cell_world_center(target_cell))
	feedback_layer.play_fishing_cast_arc(start_screen, target_screen)

func _fishing_cast_cell_world_center(cell: Vector2i) -> Vector2:
	if _is_in_mine():
		return mine_map.cell_to_world_center(cell)
	if _is_in_forest():
		return forest_map.cell_to_world_center(cell)
	if _is_at_beach():
		return beach_map.cell_to_world_center(cell)
	if _is_in_town():
		return town_map.cell_to_world_center(cell)
	return farm_ground.cell_to_world_center(cell)

func _start_fishing_bobber_wait_feedback(target_cell: Vector2i, wait_time: float, cast_distance: int, fish_id: String, is_trash: bool) -> void:
	if feedback_layer == null or not feedback_layer.has_method("start_fishing_bobber_wait"):
		return
	var target_screen := _world_to_screen_position(_fishing_cast_cell_world_center(target_cell))
	var location_id := _fishing_location_id_for_cell(target_cell)
	var ecology_glow := location_id == FISH_LOCATION_UNDERGROUND_LAKE and _is_water_research_complete("underground")
	feedback_layer.start_fishing_bobber_wait(target_screen, wait_time, cast_distance, _is_rare_fish_for_feedback(fish_id, is_trash), ecology_glow)

func _play_fishing_bite_feedback_pulse(fish_id: String, is_trash: bool) -> void:
	if feedback_layer == null or not feedback_layer.has_method("play_fishing_bite_pulse"):
		return
	feedback_layer.play_fishing_bite_pulse(_is_rare_fish_for_feedback(fish_id, is_trash))

func _clear_fishing_bobber_wait_feedback() -> void:
	if feedback_layer != null and feedback_layer.has_method("clear_fishing_bobber_wait"):
		feedback_layer.clear_fishing_bobber_wait()

func _play_fishing_line_break_feedback(target_cell: Vector2i) -> void:
	if feedback_layer == null or not feedback_layer.has_method("play_fishing_line_break"):
		return
	var target_screen := _world_to_screen_position(_fishing_cast_cell_world_center(target_cell))
	feedback_layer.play_fishing_line_break(target_screen)

func _is_rare_fish_for_feedback(fish_id: String, is_trash: bool) -> bool:
	if is_trash:
		return false
	var base_fish_id := _base_fish_id_for_item(fish_id)
	var fish_data: Dictionary = FISH_DEFINITIONS.get(base_fish_id, {})
	return bool(fish_data.get("rare", false)) or _fish_base_price(base_fish_id) >= 120

func _fishing_cast_power_ratio() -> float:
	return clampf(fishing_cast_charge_time / FISHING_CAST_CHARGE_TIME, 0.0, 1.0)

func _fishing_cast_distance_for_power(power_ratio: float) -> int:
	return clampi(FISHING_CAST_MIN_DISTANCE + floori(power_ratio * float(FISHING_CAST_MAX_DISTANCE - FISHING_CAST_MIN_DISTANCE + 1)), FISHING_CAST_MIN_DISTANCE, FISHING_CAST_MAX_DISTANCE)

func _fishing_cast_cell_for_distance(world_position: Vector2, facing_direction: Vector2, distance: int) -> Vector2i:
	if _is_in_forest():
		return forest_map.world_to_cell(world_position + facing_direction * forest_map.TILE_SIZE * distance)
	if _is_at_beach():
		return beach_map.world_to_cell(world_position + facing_direction * beach_map.TILE_SIZE * distance)
	if _is_in_town():
		return town_map.world_to_cell(world_position + facing_direction * town_map.TILE_SIZE * distance)
	return farm_ground.world_to_cell(world_position + facing_direction * farm_ground.TILE_SIZE * distance)

func _fishing_cast_target_cell(world_position: Vector2, facing_direction: Vector2, power_ratio: float) -> Vector2i:
	if fishing_cast_use_cached_target:
		var cached_cell := _cached_fishing_cast_target_for_power(world_position, facing_direction, power_ratio)
		if _is_fishable_water_cell(cached_cell):
			return cached_cell
	var max_distance := _fishing_cast_distance_for_power(power_ratio)
	for distance in range(max_distance, FISHING_CAST_MIN_DISTANCE - 1, -1):
		var cell := _fishing_cast_cell_for_distance(world_position, facing_direction, distance)
		if _is_fishable_water_cell(cell):
			return cell
	return _fishing_cast_cell_for_distance(world_position, facing_direction, FISHING_CAST_MIN_DISTANCE)

func _cached_fishing_cast_target_for_power(world_position: Vector2, facing_direction: Vector2, power_ratio: float) -> Vector2i:
	var max_distance := _fishing_cast_distance_for_power(power_ratio)
	for distance in range(max_distance, fishing_cast_cached_distance - 1, -1):
		var cell := _fishing_cast_cell_for_distance(world_position, facing_direction, distance)
		if _is_fishable_water_cell(cell):
			return cell
	return fishing_cast_cached_cell

func _can_use_cached_fishing_cast(world_position: Vector2) -> bool:
	if fishing_cast_cached_cell == Vector2i(-9999, -9999):
		return false
	if Time.get_ticks_msec() > fishing_cast_cached_until_msec:
		return false
	if not _is_fishable_water_cell(fishing_cast_cached_cell):
		return false
	if _fishing_location_id_for_cell(fishing_cast_cached_cell) != fishing_cast_cached_location:
		return false
	var player_cell := _cell_for_current_location_world_position(world_position)
	var delta := fishing_cast_cached_cell - player_cell
	return maxi(absi(delta.x), absi(delta.y)) <= FISHING_RECAST_MAX_CELL_DISTANCE + FISHING_CAST_MAX_DISTANCE

func _remember_fishing_cast_target(target_cell: Vector2i, world_position: Vector2) -> void:
	fishing_cast_cached_cell = target_cell
	fishing_cast_cached_location = _fishing_location_id_for_cell(target_cell)
	fishing_cast_cached_distance = _fishing_distance_from_origin_to_cell(world_position, target_cell)
	fishing_cast_cached_until_msec = Time.get_ticks_msec() + int(FISHING_RECAST_WINDOW_SECONDS * 1000.0)

func _extend_fishing_recast_window() -> void:
	if fishing_cast_cached_cell == Vector2i(-9999, -9999):
		return
	fishing_cast_cached_until_msec = Time.get_ticks_msec() + int(FISHING_RECAST_WINDOW_SECONDS * 1000.0)

func _clear_fishing_recast_cache() -> void:
	fishing_cast_cached_cell = Vector2i(-9999, -9999)
	fishing_cast_cached_location = ""
	fishing_cast_cached_until_msec = 0
	fishing_cast_use_cached_target = false
	fishing_cast_cached_distance = FISHING_CAST_MIN_DISTANCE

func _fishing_distance_from_origin_to_cell(world_position: Vector2, target_cell: Vector2i) -> int:
	var origin_cell := _cell_for_current_location_world_position(world_position)
	var delta := target_cell - origin_cell
	return clampi(maxi(absi(delta.x), absi(delta.y)), FISHING_CAST_MIN_DISTANCE, FISHING_CAST_MAX_DISTANCE)

func _cell_for_current_location_world_position(world_position: Vector2) -> Vector2i:
	if _is_in_mine():
		return mine_map.world_to_cell(world_position)
	if _is_in_forest():
		return forest_map.world_to_cell(world_position)
	if _is_at_beach():
		return beach_map.world_to_cell(world_position)
	if _is_in_town():
		return town_map.world_to_cell(world_position)
	return farm_ground.world_to_cell(world_position)

func _fishing_cast_quality_for_distance(distance: int) -> int:
	return clampi(distance - FISHING_CAST_MIN_DISTANCE, 0, FISHING_CAST_MAX_DISTANCE - FISHING_CAST_MIN_DISTANCE)

# 水边钓鱼会先进入小游戏，小游戏结束后再结算鱼获或逃脱。
func _try_fish_at_water(world_position: Vector2, facing_direction: Vector2, override_cell := Vector2i(-9999, -9999), cast_distance := 1, cast_power := 0.0) -> bool:
	if not _is_fishing_enabled_location():
		return false
	var target_cell := override_cell if override_cell != Vector2i(-9999, -9999) else _get_target_cell(world_position, facing_direction)
	if not _is_fishable_water_cell(target_cell):
		return false
	if fishing_minigame.visible:
		return true
	var fishing_cost := _fishing_stamina_cost()
	if not _has_stamina(fishing_cost):
		return true

	var location_id := _fishing_location_id_for_cell(target_cell)
	var candidates := _available_fish_ids(location_id)
	if candidates.is_empty():
		status_message = _text("现在没有鱼咬钩", "No fish are biting right now")
		_play_fishing_feedback("error", target_cell, status_message)
		_spend_stamina(maxi(fishing_cost / 2, 1))
		return true

	var bait_id := _consume_fishing_bait()
	var bait_used := not bait_id.is_empty()
	var cast_quality := _fishing_cast_quality_for_distance(cast_distance)
	var is_trash := _roll_fishing_trash(target_cell, bait_id, candidates, cast_quality)
	var fish_id := FISHING_TRASH_ITEM if is_trash else _select_caught_fish(candidates, target_cell, bait_id, cast_quality)
	if fish_id.is_empty():
		return true
	var treasure_available := false if is_trash else _roll_fishing_treasure(target_cell, fish_id, bait_id)
	_remember_fishing_cast_target(target_cell, world_position)
	pending_fishing_data = {
		"fish_id": fish_id,
		"cell": target_cell,
		"location": location_id,
		"bait_used": bait_used,
		"bait_id": bait_id,
		"cast_distance": cast_distance,
		"cast_power": cast_power,
		"is_trash": is_trash,
		"treasure_available": treasure_available,
	}
	status_message = _text("浮漂入水，等待咬钩...", "Cast out, waiting for a bite...")
	_play_fishing_feedback(_fishing_feedback_kind("fishing_cast", location_id), target_cell, _fishing_cast_feedback_text(location_id))
	if bait_used:
		status_message = _text("挂上%s抛竿，等待咬钩..." % _storage_item_name(bait_id), "Cast with %s, waiting for a bite..." % _storage_item_name(bait_id))
	if cast_distance > 1:
		status_message = "%s  |  %s" % [status_message, _text("远抛距离 %d" % cast_distance, "Cast distance %d" % cast_distance)]
	_spend_stamina(fishing_cost)
	player.input_enabled = false
	var wait_time := _fishing_wait_time(target_cell, bait_id)
	var is_rare_fish := _is_rare_fish_for_feedback(fish_id, is_trash)
	var debug_data := _fishing_debug_overlay_data(fish_id, candidates, is_trash)
	pending_fishing_data["debug_data"] = debug_data
	pending_fishing_data["fish_name"] = _fishing_catch_name(fish_id, is_trash)
	pending_fishing_data["difficulty"] = _fishing_difficulty(fish_id, candidates)
	pending_fishing_data["behavior"] = _fish_behavior(fish_id)
	pending_fishing_data["rod_level"] = _fishing_rod_level()
	pending_fishing_data["fishing_level"] = _fishing_level()
	pending_fishing_data["tackle_id"] = equipped_fishing_tackle_id
	pending_fishing_data["tackle_durability"] = _fishing_tackle_remaining_durability(equipped_fishing_tackle_id) if not equipped_fishing_tackle_id.is_empty() else 0
	_start_fishing_bobber_wait_feedback(target_cell, wait_time, cast_distance, fish_id, is_trash)
	fishing_minigame.open_minigame({
		"language": language,
		"use_key": _get_action_key_label("use_tool"),
		"fish_name": _fishing_catch_name(fish_id, is_trash),
		"debug_overlay": bool(debug_data.get("debug_overlay", false)),
		"fish_id": str(debug_data.get("fish_id", fish_id)),
		"base_price": int(debug_data.get("base_price", 0)),
		"success_rate_estimate": float(debug_data.get("success_rate_estimate", -1.0)),
		"estimated_value": int(debug_data.get("estimated_value", 0)),
		"is_rare": is_rare_fish,
		"difficulty": _fishing_difficulty(fish_id, candidates),
		"behavior": _fish_behavior(fish_id),
		"behavior_intensity": _fish_behavior_intensity(fish_id),
		"behavior_profile": _fish_behavior_profile(fish_id),
		"treasure_available": treasure_available,
		"treasure_position": _fishing_treasure_position(target_cell),
		"wait_time": wait_time,
		"rod_level": _fishing_rod_level(),
		"skill_bar_bonus": _fishing_skill_bar_bonus(),
		"tackle_bar_bonus": _fishing_tackle_bar_bonus(),
		"escape_loss_multiplier": _fishing_escape_loss_multiplier(),
		"treasure_speed_bonus": _fishing_treasure_speed_bonus(),
		"location_id": location_id,
		"location_name": _fishing_location_name(location_id),
	})
	_update_hud()
	return true

func _on_fishing_bite_started() -> void:
	var bite_fish_id := str(pending_fishing_data.get("fish_id", ""))
	if bool(pending_fishing_data.get("is_trash", false)):
		var trash_cell: Vector2i = pending_fishing_data.get("cell", _player_cell_for_current_location())
		status_message = _text("沉沉一拽，像是杂物挂钩", "A dull tug, maybe junk")
		_play_fishing_bite_feedback_pulse(bite_fish_id, true)
		_play_fishing_feedback("fishing_trash_bite", trash_cell, status_message)
		return
	var cell: Vector2i = pending_fishing_data.get("cell", _player_cell_for_current_location())
	var location_id := str(pending_fishing_data.get("location", FISH_LOCATION_FARM_POND))
	status_message = _text("咬钩了！按住收线", "Bite! Hold to reel")
	_play_fishing_bite_feedback_pulse(bite_fish_id, false)
	_play_fishing_feedback(_fishing_feedback_kind("fishing_bite", location_id), cell, _fishing_bite_feedback_text(location_id))

func _on_fishing_minigame_feedback_requested(kind: String, text: String) -> void:
	# 小游戏只上报手感事件，实际音效和飘字仍由统一反馈层处理。
	if pending_fishing_data.is_empty():
		return
	var cell: Vector2i = pending_fishing_data.get("cell", _player_cell_for_current_location())
	_play_fishing_feedback(kind, cell, text)

func _on_fishing_minigame_completed(success: bool, perfect := false, treasure_caught := false, elapsed_time := 0.0) -> void:
	player.input_enabled = true
	_clear_fishing_bobber_wait_feedback()
	if pending_fishing_data.is_empty():
		return
	var fishing_attempt_data := pending_fishing_data.duplicate(true)
	var fish_id := str(pending_fishing_data.get("fish_id", ""))
	var target_cell: Vector2i = pending_fishing_data.get("cell", _player_cell_for_current_location())
	var is_trash := bool(pending_fishing_data.get("is_trash", false))
	pending_fishing_data.clear()
	if fish_id.is_empty():
		return
	var tackle_wear_text := _consume_equipped_fishing_tackle_durability(target_cell)
	if not success:
		_append_fishing_playtest_log(fishing_attempt_data, success, perfect, treasure_caught, elapsed_time)
		status_message = _text("鱼挣脱了", "The fish got away")
		if not tackle_wear_text.is_empty():
			status_message = "%s  |  %s" % [status_message, tackle_wear_text]
		_play_fishing_line_break_feedback(target_cell)
		_play_fishing_feedback("error", target_cell, status_message)
		_update_hud()
		return
	if is_trash:
		_append_fishing_playtest_log(fishing_attempt_data, success, perfect, treasure_caught, elapsed_time)
		var trash_name := _storage_item_name(FISHING_TRASH_ITEM)
		if _can_add_inventory_item(FISHING_TRASH_ITEM, 1):
			_add_inventory_item(FISHING_TRASH_ITEM, 1)
			status_message = _text("钓到：%s" % trash_name, "Caught: %s" % trash_name)
			_play_fishing_feedback("fishing_catch", target_cell, "+1 %s" % trash_name)
		else:
			_drop_fishing_item_near_player(FISHING_TRASH_ITEM, 1)
			status_message = _text("背包满了，%s 掉在地上" % trash_name, "Bag full, %s dropped" % trash_name)
			_play_fishing_feedback("error", target_cell, status_message)
		if not tackle_wear_text.is_empty():
			status_message = "%s  |  %s" % [status_message, tackle_wear_text]
		_add_fishing_xp(1)
		_update_hud()
		return
	var fish_size := _roll_fish_size(fish_id, target_cell, perfect)
	var quality := _roll_fish_quality(fish_id, target_cell, fish_size, perfect)
	var fish_item_id := _fish_item_id_for_quality(fish_id, quality)
	var fish_item_name := _fish_quality_item_name(fish_id, quality)
	var catch_text := _text("%s %dcm" % [fish_item_name, fish_size], "%s %dcm" % [fish_item_name, fish_size])
	var fish_dropped_to_ground := false
	var is_legendary := _is_legendary_fish(fish_id)
	var first_legendary_catch := is_legendary and _caught_legendary_fish_count() == 0
	if _can_add_inventory_item(fish_item_id, 1):
		_add_inventory_item(fish_item_id, 1)
		_record_fish_catch(fish_id, fish_size, quality, perfect)
		status_message = _text("钓到：%s" % catch_text, "Caught: %s" % catch_text)
		if perfect:
			status_message = _text("完美捕获：%s" % catch_text, "Perfect catch: %s" % catch_text)
			_play_fishing_feedback("rare", target_cell, _text("完美捕获！%s" % fish_item_name, "Perfect! %s" % fish_item_name))
		else:
			_play_fishing_feedback("fishing_catch", target_cell, "+1 %s" % fish_item_name)
	else:
		fish_dropped_to_ground = true
		_drop_fishing_item_near_player(fish_item_id, 1)
		_record_fish_catch(fish_id, fish_size, quality, perfect)
		status_message = _text("背包满了，%s 掉在地上" % fish_item_name, "Bag full, %s dropped" % fish_item_name)
		_play_fishing_feedback("error", target_cell, status_message)
	if is_legendary:
		if not fish_dropped_to_ground:
			status_message = _text("传说鱼入手：%s" % catch_text, "Legend caught: %s" % catch_text)
		_play_fishing_feedback("fishing_legendary_catch", target_cell, _text("传说鱼：%s" % fish_item_name, "Legend: %s" % fish_item_name))
	var catch_status_message := status_message
	var fishing_xp_before := fishing_xp
	var fishing_xp_gain := _fishing_xp_for_catch(fish_id, perfect)
	_add_fishing_xp(fishing_xp_gain)
	# 钓鱼升级会更新状态栏，这里把本次鱼获和联动提示补回去，避免升级时漏掉委托/送礼线索。
	if status_message != catch_status_message and not catch_status_message.is_empty():
		status_message = "%s  |  %s" % [status_message, catch_status_message]
	var context_hint := _fish_context_hint_text(fish_id)
	if not context_hint.is_empty():
		status_message = "%s  |  %s" % [status_message, context_hint]
	if not tackle_wear_text.is_empty():
		status_message = "%s  |  %s" % [status_message, tackle_wear_text]
	if first_legendary_catch:
		status_message = "%s  |  %s" % [status_message, _text("芬恩会想听这个故事", "Finn will want to hear this story")]
	var treasure_text := ""
	if treasure_caught:
		_apply_fishing_treasure_reward(target_cell, fish_id)
		treasure_text = _text("宝箱奖励已获得", "Treasure reward collected")
	_append_fishing_playtest_log(fishing_attempt_data, success, perfect, treasure_caught, elapsed_time, fish_size, quality, _fish_sell_price(fish_item_id))
	_open_fishing_loot_summary(fish_id, fish_item_name, fish_size, quality, fishing_xp_gain, _fish_sell_price(fish_item_id), perfect, treasure_text, fish_dropped_to_ground, fishing_xp_before, fishing_xp, is_legendary, first_legendary_catch)
	_update_hud()

func _append_fishing_playtest_log(attempt_data: Dictionary, success: bool, perfect: bool, treasure_caught: bool, elapsed_time: float, fish_size := 0, quality := "", sell_price := 0) -> void:
	if not fishing_debug_overlay_enabled or not OS.is_debug_build():
		return
	# 调参叠层开启时追加真实试玩样本，方便和模拟基准报告对照。
	var file_exists := FileAccess.file_exists(FISHING_PLAYTEST_LOG_PATH)
	var file := FileAccess.open(FISHING_PLAYTEST_LOG_PATH, FileAccess.READ_WRITE if file_exists else FileAccess.WRITE)
	if file == null:
		return
	if file_exists:
		file.seek_end()
	else:
		file.store_line(",".join([
			"timestamp",
			"day",
			"time",
			"location",
			"fish_id",
			"fish_name",
			"difficulty",
			"behavior",
			"success",
			"elapsed_seconds",
			"perfect",
			"treasure",
			"rod_level",
			"fishing_level",
			"tackle_id",
			"tackle_durability",
			"bait_id",
			"cast_distance",
			"cast_power",
			"estimated_success_rate",
			"expected_value",
			"size_cm",
			"quality",
			"sell_price",
		]))
	var debug_data: Dictionary = attempt_data.get("debug_data", {})
	var row := [
		Time.get_datetime_string_from_system(false, true),
		str(current_day),
		_format_minutes_as_time(game_minutes),
		str(attempt_data.get("location", "")),
		str(attempt_data.get("fish_id", "")),
		str(attempt_data.get("fish_name", "")),
		"%.3f" % float(attempt_data.get("difficulty", 0.0)),
		str(attempt_data.get("behavior", "")),
		str(success),
		"%.2f" % elapsed_time,
		str(perfect),
		str(treasure_caught),
		str(attempt_data.get("rod_level", _fishing_rod_level())),
		str(attempt_data.get("fishing_level", _fishing_level())),
		str(attempt_data.get("tackle_id", "")),
		str(attempt_data.get("tackle_durability", 0)),
		str(attempt_data.get("bait_id", "")),
		str(attempt_data.get("cast_distance", 0)),
		"%.2f" % float(attempt_data.get("cast_power", 0.0)),
		"%.3f" % float(debug_data.get("success_rate_estimate", -1.0)),
		str(debug_data.get("estimated_value", 0)),
		str(fish_size),
		quality,
		str(sell_price),
	]
	file.store_line(",".join(_csv_escape_values(row)))

func _csv_escape_values(values: Array) -> Array[String]:
	var escaped: Array[String] = []
	for value in values:
		var text_value := str(value)
		if text_value.contains("\"") or text_value.contains(",") or text_value.contains("\n"):
			text_value = "\"%s\"" % text_value.replace("\"", "\"\"")
		escaped.append(text_value)
	return escaped

func _update_fishing_debug_stats_panel() -> void:
	var rows := _read_fishing_playtest_rows()
	fishing_debug_stats_panel.set_language(language)
	fishing_debug_stats_panel.set_stats_data(_fishing_playtest_summaries(rows), FISHING_PLAYTEST_LOG_PATH, rows.size())
	if fishing_debug_stats_panel.has_method("set_tuning_undo_available"):
		fishing_debug_stats_panel.set_tuning_undo_available(fishing_tuning_undo_available)
	if fishing_debug_stats_panel.has_method("set_tuning_history_records"):
		fishing_debug_stats_panel.set_tuning_history_records(FishingTuningService.read_history_records())
	if fishing_debug_stats_panel.has_method("set_tuning_config_entries"):
		fishing_debug_stats_panel.set_tuning_config_entries(_fishing_tuning_config_entries())

func _read_fishing_playtest_rows() -> Array[Dictionary]:
	if not FileAccess.file_exists(FISHING_PLAYTEST_LOG_PATH):
		return []
	var file := FileAccess.open(FISHING_PLAYTEST_LOG_PATH, FileAccess.READ)
	if file == null or file.eof_reached():
		return []
	var headers := _parse_csv_line(file.get_line())
	var rows: Array[Dictionary] = []
	while not file.eof_reached():
		var line := file.get_line()
		if line.strip_edges().is_empty():
			continue
		var values := _parse_csv_line(line)
		var row := {}
		for index in range(headers.size()):
			row[str(headers[index])] = values[index] if index < values.size() else ""
		rows.append(row)
	return rows

func _fishing_playtest_summaries(rows: Array[Dictionary]) -> Array[Dictionary]:
	var buckets := {}
	for row in rows:
		var fish_id := str(row.get("fish_id", "unknown"))
		if not buckets.has(fish_id):
			buckets[fish_id] = {
				"fish_name": str(row.get("fish_name", fish_id)),
				"behavior": str(row.get("behavior", "")),
				"attempts": 0,
				"successes": 0,
				"perfects": 0,
				"elapsed_total": 0.0,
				"sim_success_total": 0.0,
				"sell_total": 0.0,
			}
		var bucket: Dictionary = buckets[fish_id]
		var success := _csv_bool(row.get("success", false))
		bucket["attempts"] = int(bucket.get("attempts", 0)) + 1
		bucket["successes"] = int(bucket.get("successes", 0)) + (1 if success else 0)
		bucket["perfects"] = int(bucket.get("perfects", 0)) + (1 if _csv_bool(row.get("perfect", false)) else 0)
		bucket["elapsed_total"] = float(bucket.get("elapsed_total", 0.0)) + _csv_float(row.get("elapsed_seconds", 0.0))
		bucket["sim_success_total"] = float(bucket.get("sim_success_total", 0.0)) + _csv_float(row.get("estimated_success_rate", 0.0))
		bucket["sell_total"] = float(bucket.get("sell_total", 0.0)) + _csv_float(row.get("sell_price", 0.0))
	var summaries: Array[Dictionary] = []
	for fish_id in buckets.keys():
		var bucket: Dictionary = buckets[fish_id]
		var attempts := maxi(int(bucket.get("attempts", 0)), 1)
		var real_success := float(bucket.get("successes", 0)) / float(attempts)
		var sim_success := float(bucket.get("sim_success_total", 0.0)) / float(attempts)
		var perfect_rate := float(bucket.get("perfects", 0)) / float(attempts)
		var real_gold := float(bucket.get("sell_total", 0.0)) / float(attempts)
		summaries.append({
			"fish_id": str(fish_id),
			"fish_name": bucket.get("fish_name", fish_id),
			"behavior": bucket.get("behavior", ""),
			"attempts": attempts,
			"success_rate": real_success,
			"sim_success_rate": sim_success,
			"success_delta": real_success - sim_success,
			"perfect_rate": perfect_rate,
			"avg_time": float(bucket.get("elapsed_total", 0.0)) / float(attempts),
			"gold_per_attempt": real_gold,
			"suggestion": _fishing_tuning_suggestion(attempts, str(bucket.get("behavior", "")), real_success, sim_success, perfect_rate, real_gold),
			"can_apply_tuning": _fishing_tuning_can_apply(attempts, real_success, sim_success, perfect_rate, real_gold),
		})
	summaries.sort_custom(func(left: Dictionary, right: Dictionary) -> bool:
		if float(left.get("success_delta", 0.0)) == float(right.get("success_delta", 0.0)):
			return int(left.get("attempts", 0)) > int(right.get("attempts", 0))
		return float(left.get("success_delta", 0.0)) < float(right.get("success_delta", 0.0))
	)
	return summaries

func _fishing_tuning_can_apply(attempts: int, real_success: float, sim_success: float, perfect_rate: float, real_gold: float) -> bool:
	if attempts < 5:
		return false
	var success_delta := real_success - sim_success
	return success_delta <= -0.20 or (success_delta >= 0.20 and perfect_rate >= 0.35) or (real_gold >= 60.0 and real_success >= 0.75) or real_success < 0.45 or perfect_rate >= 0.60

func _fishing_tuning_suggestion(attempts: int, behavior: String, real_success: float, sim_success: float, perfect_rate: float, real_gold: float) -> String:
	if attempts < 5:
		return _text("继续采样", "More samples")
	var success_delta := real_success - sim_success
	if success_delta <= -0.20:
		match behavior:
			"dart", "current":
				return _text("降冲刺/反向或加捕获条", "Reduce burst/reverse or raise bar")
			"sink":
				return _text("减下沉拉力或加捕获条", "Reduce sink pull or raise bar")
			"float":
				return _text("减上浮偏移或加捕获条", "Reduce float bias or raise bar")
			_:
				return _text("降难度或加捕获条", "Lower difficulty or raise bar")
	if success_delta >= 0.20 and perfect_rate >= 0.35:
		return _text("提高难度/缩捕获条", "Raise difficulty or shrink bar")
	if real_gold >= 60.0 and real_success >= 0.75:
		return _text("收益偏稳，考虑降价", "Reliable profit; lower price")
	if real_success < 0.45:
		return _text("先软化行为再调价格", "Soften behavior before price")
	if perfect_rate >= 0.60:
		return _text("完美偏多，加移动变化", "Perfect too common; add variance")
	return _text("暂时健康，继续观察", "Healthy; keep sampling")

func _parse_csv_line(line: String) -> Array[String]:
	var values: Array[String] = []
	var current := ""
	var in_quotes := false
	var index := 0
	while index < line.length():
		var character := line[index]
		if character == "\"":
			if in_quotes and index + 1 < line.length() and line[index + 1] == "\"":
				current += "\""
				index += 1
			else:
				in_quotes = not in_quotes
		elif character == "," and not in_quotes:
			values.append(current)
			current = ""
		else:
			current += character
		index += 1
	values.append(current)
	return values

func _csv_bool(value: Variant) -> bool:
	var text_value := str(value).strip_edges().to_lower()
	return text_value == "true" or text_value == "1" or text_value == "yes"

func _csv_float(value: Variant) -> float:
	if str(value).strip_edges().is_empty():
		return 0.0
	return float(value)

func _drop_fishing_item_near_player(item_id: String, amount: int) -> void:
	# 钓鱼可以发生在农场、小镇和矿洞；背包满时按当前场景写入对应掉落表。
	var drop_cell := _player_cell_for_current_location()
	if _is_in_mine():
		_drop_mine_item_at_cell(drop_cell, item_id, amount)
	else:
		_drop_item_at_cell(drop_cell, item_id, amount)

func _cancel_fishing_minigame() -> void:
	# 暂停、返回标题或其它面板抢焦点时取消当次钓鱼，避免玩家输入被长期锁住。
	_cancel_fishing_cast_charge()
	if fishing_minigame != null and fishing_minigame.has_method("close_minigame"):
		fishing_minigame.close_minigame()
	_clear_fishing_bobber_wait_feedback()
	pending_fishing_data.clear()
	if player != null:
		player.input_enabled = true

func _is_fishable_water_cell(cell: Vector2i) -> bool:
	return not _fishing_location_id_for_cell(cell).is_empty()

func _fishing_location_id_for_cell(cell: Vector2i) -> String:
	if _is_on_farm():
		if Rect2i(30, 13, 7, 5).has_point(cell):
			return FISH_LOCATION_FARM_POND
		return ""
	if _is_in_forest():
		if forest_map.has_method("is_river_cell") and forest_map.is_river_cell(cell):
			return FISH_LOCATION_RIVER
		if forest_map.has_method("is_pond_cell") and forest_map.is_pond_cell(cell):
			return FISH_LOCATION_TOWN_POND
		return ""
	if _is_at_beach():
		if beach_map.has_method("is_beach_cell") and beach_map.is_beach_cell(cell):
			return FISH_LOCATION_BEACH
		return ""
	if _is_in_town():
		if town_map.has_method("is_pond_cell") and town_map.is_pond_cell(cell):
			return FISH_LOCATION_TOWN_POND
		if town_map.has_method("is_river_cell") and town_map.is_river_cell(cell):
			return FISH_LOCATION_RIVER
		if town_map.has_method("is_beach_cell") and town_map.is_beach_cell(cell):
			return FISH_LOCATION_BEACH
	if _is_in_mine():
		if mine_map != null and mine_map.has_method("is_lake_cell") and mine_map.is_lake_cell(cell):
			return FISH_LOCATION_UNDERGROUND_LAKE
	return ""

func _is_fishing_enabled_location() -> bool:
	return _is_on_farm() or _is_in_town() or _is_in_mine() or _is_in_forest() or _is_at_beach()

func _town_fishing_sign_location_id(cell: Vector2i) -> String:
	# 小镇有多个钓点标识牌，交互提示要指向对应水域的鱼表。
	if town_map != null and town_map.has_method("is_river_cell") and cell == town_map.RIVER_SIGN_CELL:
		return FISH_LOCATION_RIVER
	if town_map != null and town_map.has_method("is_beach_cell") and cell == town_map.BEACH_SIGN_CELL:
		return FISH_LOCATION_BEACH
	return FISH_LOCATION_TOWN_POND

func _available_fish_ids(location_id: String) -> Array[String]:
	var result: Array[String] = []
	var season_index := _get_season_index()
	for fish_id in FISH_ITEM_IDS:
		var fish_data: Dictionary = FISH_DEFINITIONS.get(fish_id, {})
		if not (fish_data.get("locations", []) as Array).has(location_id):
			continue
		if not (fish_data.get("seasons", []) as Array).has(season_index):
			continue
		var weather_rule := str(fish_data.get("weather", "any"))
		if weather_rule == "rain" and not _is_rainy_day():
			continue
		if weather_rule == "sunny" and _is_rainy_day():
			continue
		if _fishing_level() < int(fish_data.get("min_level", 0)):
			continue
		if _is_legendary_fish(fish_id) and bool((fish_records.get(fish_id, {}) as Dictionary).get("caught", false)):
			continue
		var start_minutes := int(fish_data.get("start", DAY_START_MINUTES))
		var end_minutes := int(fish_data.get("end", DAY_END_MINUTES))
		if game_minutes < start_minutes or game_minutes >= end_minutes:
			continue
		result.append(fish_id)
	return result

func _fishing_roll(cell: Vector2i) -> int:
	var seed_value := current_day * 91291 + game_minutes * 37 + cell.x * 541 + cell.y * 977 + active_save_slot * 31
	return absi(int((seed_value * 1103515245 + 12345) % 100))

func _fishing_success_chance(candidates: Array[String]) -> int:
	var chance := FISHING_BASE_SUCCESS_CHANCE + _fishing_level()
	if _is_rainy_day():
		chance += 6
	if candidates.has(FISH_CATFISH):
		chance -= 8
	return clampi(chance, 45, 88)

func _fishing_stamina_cost() -> int:
	# 钓鱼等级每 3 级降低 1 点抛竿基础体力，最低保留 3 点消耗。
	return maxi(FISHING_STAMINA_COST - floori(float(_fishing_level()) / 3.0), 3)

func _consume_fishing_bait() -> String:
	# 鱼饵槽为空或当前鱼饵耗尽时，钓鱼仍会正常进行，只是不获得鱼饵加成。
	_normalize_equipped_fishing_bait()
	if equipped_fishing_bait_id.is_empty():
		return ""
	if _get_inventory_item_count(equipped_fishing_bait_id) <= 0:
		return ""
	if _remove_inventory_item(equipped_fishing_bait_id, 1):
		return equipped_fishing_bait_id
	return ""

func _normalize_equipped_fishing_bait() -> void:
	if not fishing_bait_enabled:
		equipped_fishing_bait_id = ""
	if equipped_fishing_bait_id.is_empty():
		return
	if not FISHING_BAIT_IDS.has(equipped_fishing_bait_id):
		equipped_fishing_bait_id = FISH_BAIT
	if not _is_fishing_bait_unlocked(equipped_fishing_bait_id) or not _is_fishing_bait_supported(equipped_fishing_bait_id):
		equipped_fishing_bait_id = ""

func _fishing_bait_unlock_level(bait_id: String) -> int:
	return int((FISHING_BAIT_PRODUCTS.get(bait_id, {}) as Dictionary).get("unlock_level", 0))

func _fishing_bait_required_rod_level(bait_id: String) -> int:
	return int((FISHING_BAIT_PRODUCTS.get(bait_id, {}) as Dictionary).get("rod_level", 1))

func _is_fishing_bait_unlocked(bait_id: String) -> bool:
	return bait_id.is_empty() or _fishing_level() >= _fishing_bait_unlock_level(bait_id)

func _is_fishing_bait_supported(bait_id: String) -> bool:
	return bait_id.is_empty() or _fishing_rod_level() >= _fishing_bait_required_rod_level(bait_id)

func _can_select_fishing_bait(bait_id: String) -> bool:
	return bait_id.is_empty() or (FISHING_BAIT_IDS.has(bait_id) and _get_inventory_item_count(bait_id) > 0 and _is_fishing_bait_unlocked(bait_id) and _is_fishing_bait_supported(bait_id))

func _fishing_bait_requirement_text(bait_id: String, target_language := "") -> String:
	if bait_id.is_empty():
		return ""
	var use_language := language if target_language.is_empty() else target_language
	var requirements: Array[String] = []
	var unlock_level := _fishing_bait_unlock_level(bait_id)
	var rod_level := _fishing_bait_required_rod_level(bait_id)
	if _fishing_level() < unlock_level:
		requirements.append("钓鱼 Lv.%d" % unlock_level if use_language == "zh" else "Fishing Lv.%d" % unlock_level)
	if _fishing_rod_level() < rod_level:
		requirements.append("鱼竿 Lv.%d" % rod_level if use_language == "zh" else "Rod Lv.%d" % rod_level)
	if requirements.is_empty():
		return ""
	return ("需要 " if use_language == "zh" else "Needs ") + " / ".join(requirements)

func _bait_id_from_variant(bait: Variant) -> String:
	if typeof(bait) == TYPE_BOOL:
		return FISH_BAIT if bool(bait) else ""
	return str(bait)

func _fishing_bait_wait_multiplier(bait_id: String) -> float:
	match bait_id:
		FISH_BAIT:
			return 0.58
		FISH_BAIT_ADVANCED:
			return 0.72
		FISH_BAIT_MAGNET:
			return 0.85
		_:
			return 1.0

func _fishing_bait_rare_weight_bonus(bait_id: String, fish_id: String) -> int:
	var fish_data: Dictionary = FISH_DEFINITIONS.get(_base_fish_id_for_item(fish_id), {})
	var fish_price := _fish_base_price(fish_id)
	if bait_id == FISH_BAIT_ADVANCED and bool(fish_data.get("legendary", false)):
		return 1
	if bait_id == FISH_BAIT_ADVANCED and (bool(fish_data.get("rare", false)) or fish_price >= 100):
		return 3
	if bait_id == FISH_BAIT and fish_price >= 100:
		return 1
	return 0

func _fishing_bait_treasure_bonus(bait_id: String) -> int:
	return 10 if bait_id == FISH_BAIT_MAGNET else 3 if bait_id == FISH_BAIT else 4 if bait_id == FISH_BAIT_ADVANCED else 0

func _owns_fishing_tackle(tackle_id: String) -> bool:
	return FISHING_TACKLE_IDS.has(tackle_id) and _get_inventory_item_count(tackle_id) > 0

func _has_fishing_tackle(tackle_id: String) -> bool:
	return equipped_fishing_tackle_id == tackle_id and _owns_fishing_tackle(tackle_id)

func _fishing_tackle_unlock_level(tackle_id: String) -> int:
	return int((FISHING_TACKLE_PRODUCTS.get(tackle_id, {}) as Dictionary).get("unlock_level", 0))

func _fishing_tackle_required_rod_level(tackle_id: String) -> int:
	return int((FISHING_TACKLE_PRODUCTS.get(tackle_id, {}) as Dictionary).get("rod_level", 1))

func _is_fishing_tackle_skill_unlocked(tackle_id: String) -> bool:
	return _fishing_level() >= _fishing_tackle_unlock_level(tackle_id)

func _is_fishing_tackle_supported(tackle_id: String) -> bool:
	return _fishing_rod_level() >= _fishing_tackle_required_rod_level(tackle_id)

func _can_equip_fishing_tackle(tackle_id: String) -> bool:
	return tackle_id.is_empty() or (_owns_fishing_tackle(tackle_id) and _is_fishing_tackle_skill_unlocked(tackle_id) and _is_fishing_tackle_supported(tackle_id))

func _fishing_tackle_requirement_text(tackle_id: String, target_language := "") -> String:
	var use_language := language if target_language.is_empty() else target_language
	var requirements: Array[String] = []
	var unlock_level := _fishing_tackle_unlock_level(tackle_id)
	var rod_level := _fishing_tackle_required_rod_level(tackle_id)
	if _fishing_level() < unlock_level:
		requirements.append("钓鱼 Lv.%d" % unlock_level if use_language == "zh" else "Fishing Lv.%d" % unlock_level)
	if _fishing_rod_level() < rod_level:
		requirements.append("鱼竿 Lv.%d" % rod_level if use_language == "zh" else "Rod Lv.%d" % rod_level)
	if requirements.is_empty():
		return ""
	return ("需要 " if use_language == "zh" else "Needs ") + " / ".join(requirements)

func _normalize_equipped_fishing_tackle() -> void:
	_normalize_fishing_tackle_durability()
	if equipped_fishing_tackle_id.is_empty():
		return
	if not _can_equip_fishing_tackle(equipped_fishing_tackle_id):
		equipped_fishing_tackle_id = ""
		return
	_ensure_fishing_tackle_durability(equipped_fishing_tackle_id)

func _fishing_tackle_max_durability(tackle_id: String) -> int:
	return int((FISHING_TACKLE_PRODUCTS.get(tackle_id, {}) as Dictionary).get("durability", 16))

func _fishing_tackle_remaining_durability(tackle_id: String) -> int:
	if tackle_id.is_empty() or not _owns_fishing_tackle(tackle_id):
		return 0
	_ensure_fishing_tackle_durability(tackle_id)
	return int(fishing_tackle_durability.get(tackle_id, _fishing_tackle_max_durability(tackle_id)))

func _ensure_fishing_tackle_durability(tackle_id: String) -> void:
	# 浮标按种类保存当前耐久；旧存档或新买到的浮标会自动补成满耐久。
	if not FISHING_TACKLE_IDS.has(tackle_id) or not _owns_fishing_tackle(tackle_id):
		fishing_tackle_durability.erase(tackle_id)
		return
	var max_durability := _fishing_tackle_max_durability(tackle_id)
	if int(fishing_tackle_durability.get(tackle_id, 0)) <= 0:
		fishing_tackle_durability[tackle_id] = max_durability
	else:
		fishing_tackle_durability[tackle_id] = clampi(int(fishing_tackle_durability.get(tackle_id, max_durability)), 1, max_durability)

func _normalize_fishing_tackle_durability(raw_durability: Variant = null) -> Dictionary:
	var source: Dictionary = fishing_tackle_durability
	if typeof(raw_durability) == TYPE_DICTIONARY:
		source = raw_durability
	var normalized := {}
	for tackle_id in FISHING_TACKLE_IDS:
		if _get_inventory_item_count(tackle_id) <= 0:
			continue
		var max_durability := _fishing_tackle_max_durability(tackle_id)
		normalized[tackle_id] = clampi(int(source.get(tackle_id, max_durability)), 1, max_durability)
	fishing_tackle_durability = normalized
	return normalized

func _consume_equipped_fishing_tackle_durability(target_cell: Vector2i) -> String:
	if equipped_fishing_tackle_id.is_empty() or not _owns_fishing_tackle(equipped_fishing_tackle_id):
		return ""
	var tackle_id := equipped_fishing_tackle_id
	_ensure_fishing_tackle_durability(tackle_id)
	var remaining := _fishing_tackle_remaining_durability(tackle_id) - 1
	if remaining > 0:
		fishing_tackle_durability[tackle_id] = remaining
		if remaining <= 3:
			return _text("%s耐久剩余 %d" % [_storage_item_name(tackle_id), remaining], "%s durability %d left" % [_storage_item_name(tackle_id), remaining])
		return ""
	var tackle_name := _storage_item_name(tackle_id)
	_remove_inventory_item(tackle_id, 1)
	if _owns_fishing_tackle(tackle_id):
		fishing_tackle_durability[tackle_id] = _fishing_tackle_max_durability(tackle_id)
		return _text("%s损坏，已换上备用浮标" % tackle_name, "%s broke; spare bobber equipped" % tackle_name)
	fishing_tackle_durability.erase(tackle_id)
	equipped_fishing_tackle_id = ""
	_play_fishing_feedback("error", target_cell, _text("%s损坏" % tackle_name, "%s broke" % tackle_name))
	return _text("%s损坏，已卸下浮标" % tackle_name, "%s broke; bobber removed" % tackle_name)

func _fishing_tackle_bar_bonus() -> float:
	return 0.055 if _has_fishing_tackle(TACKLE_CORK_BOBBER) else 0.0

func _fishing_escape_loss_multiplier() -> float:
	return 0.72 if _has_fishing_tackle(TACKLE_STEADY_BOBBER) else 1.0

func _fishing_treasure_speed_bonus() -> float:
	return 0.12 if _has_fishing_tackle(TACKLE_TREASURE_BOBBER) else 0.0

func _fishing_tackle_summary_text() -> String:
	_normalize_equipped_fishing_tackle()
	if equipped_fishing_tackle_id.is_empty():
		return _text("浮标：无", "Tackle: none")
	return _text(
		"浮标：%s %d/%d" % [_storage_item_name(equipped_fishing_tackle_id), _fishing_tackle_remaining_durability(equipped_fishing_tackle_id), _fishing_tackle_max_durability(equipped_fishing_tackle_id)],
		"Tackle: %s %d/%d" % [_storage_item_name(equipped_fishing_tackle_id), _fishing_tackle_remaining_durability(equipped_fishing_tackle_id), _fishing_tackle_max_durability(equipped_fishing_tackle_id)]
	)

func _fishing_bait_summary_text() -> String:
	_normalize_equipped_fishing_bait()
	if equipped_fishing_bait_id.is_empty():
		return _text("鱼饵：无", "Bait: none")
	return _text("%s x%d" % [_storage_item_name(equipped_fishing_bait_id), _get_inventory_item_count(equipped_fishing_bait_id)], "%s x%d" % [_storage_item_name(equipped_fishing_bait_id), _get_inventory_item_count(equipped_fishing_bait_id)])

func _fishing_bait_precast_text() -> String:
	_normalize_equipped_fishing_bait()
	if equipped_fishing_bait_id.is_empty():
		return _text("鱼饵：无，普通等待", "Bait: none, normal wait")
	var count := _get_inventory_item_count(equipped_fishing_bait_id)
	var effect := _fishing_bait_effect_text(equipped_fishing_bait_id, language)
	return _text(
		"鱼饵：%s x%d，%s" % [_storage_item_name(equipped_fishing_bait_id), count, effect],
		"Bait: %s x%d, %s" % [_storage_item_name(equipped_fishing_bait_id), count, effect]
	)

func _fishing_tackle_precast_text() -> String:
	_normalize_equipped_fishing_tackle()
	if equipped_fishing_tackle_id.is_empty():
		return _text("浮标：无，基础手感", "Bobber: none, base feel")
	var effect := _fishing_tackle_effect_text(equipped_fishing_tackle_id, language)
	return _text(
		"浮标：%s %d/%d，%s" % [_storage_item_name(equipped_fishing_tackle_id), _fishing_tackle_remaining_durability(equipped_fishing_tackle_id), _fishing_tackle_max_durability(equipped_fishing_tackle_id), effect],
		"Bobber: %s %d/%d, %s" % [_storage_item_name(equipped_fishing_tackle_id), _fishing_tackle_remaining_durability(equipped_fishing_tackle_id), _fishing_tackle_max_durability(equipped_fishing_tackle_id), effect]
	)

func _fishing_tackle_progression_text() -> String:
	var next_tackle_id := ""
	var next_level := 999
	for tackle_id in FISHING_TACKLE_IDS:
		var unlock_level := _fishing_tackle_unlock_level(tackle_id)
		if _fishing_level() < unlock_level and unlock_level < next_level:
			next_level = unlock_level
			next_tackle_id = tackle_id
	if not next_tackle_id.is_empty():
		return _text("下一浮标：Lv.%d %s" % [next_level, _storage_item_name(next_tackle_id)], "Next bobber: Lv.%d %s" % [next_level, _storage_item_name(next_tackle_id)])
	for tackle_id in FISHING_TACKLE_IDS:
		if _fishing_level() >= _fishing_tackle_unlock_level(tackle_id) and not _is_fishing_tackle_supported(tackle_id):
			return _text("升级鱼竿可装备：%s", "Upgrade rod for: %s") % _storage_item_name(tackle_id)
	return _text("浮标等级已全部解锁", "All bobber tiers unlocked")

func _fishing_catch_name(fish_id: String, is_trash := false) -> String:
	return _storage_item_name(FISHING_TRASH_ITEM) if is_trash else _fish_name(fish_id)

func _fishing_debug_overlay_data(fish_id: String, candidates: Array[String], is_trash := false) -> Dictionary:
	# 开发构建中把实际鱼种、装备和模拟成功率传给小游戏叠层，发布构建默认不显示。
	var base_price := 0 if is_trash else _fish_base_price(fish_id)
	var success_rate := 1.0
	if not is_trash and not fish_id.is_empty():
		var sim_data := FishingMinigameSimulator.minigame_data(
			self,
			fish_id,
			candidates,
			{"rod": _fishing_rod_level()},
			_fishing_tackle_bar_bonus(),
			_fishing_escape_loss_multiplier()
		)
		success_rate = FishingMinigameSimulator.success_rate(sim_data, _fishing_level(), 32)
	return {
		"debug_overlay": fishing_debug_overlay_enabled and OS.is_debug_build(),
		"fish_id": fish_id,
		"base_price": base_price,
		"success_rate_estimate": success_rate,
		"estimated_value": int(round(float(base_price) * 1.11)),
	}

func _reload_fishing_tuning_overrides(show_feedback := true) -> void:
	var loaded := _load_fishing_tuning_overrides()
	if not show_feedback:
		return
	var message := _text("钓鱼调参配置已重载：%d 条" % fishing_tuning_overrides.size(), "Fishing tuning reloaded: %d entries" % fishing_tuning_overrides.size()) if loaded else _text("钓鱼调参配置读取失败，继续使用默认值", "Fishing tuning reload failed; defaults kept")
	status_message = message
	_play_player_feedback("save" if loaded else "error", message)
	_update_hud()

func _on_fishing_tuning_preview_requested(summary: Dictionary) -> void:
	var fish_id := _base_fish_id_for_item(str(summary.get("fish_id", "")))
	var patch := _fishing_tuning_patch_from_summary(fish_id, summary)
	var lines := _fishing_tuning_preview_lines(fish_id, patch)
	if lines.is_empty():
		status_message = _text("这条鱼暂不需要写入调参", "No tuning change needed for this fish")
		_play_player_feedback("error", status_message)
		return
	if fishing_debug_stats_panel.has_method("show_tuning_preview"):
		fishing_debug_stats_panel.show_tuning_preview(summary, lines)

func _on_fishing_tuning_apply_requested(summary: Dictionary) -> void:
	var result := _write_fishing_tuning_suggestion(summary)
	var message := str(result.get("message", ""))
	status_message = message
	_play_player_feedback("save" if bool(result.get("ok", false)) else "error", message)
	if bool(result.get("ok", false)):
		_reload_fishing_tuning_overrides(false)
		_update_fishing_debug_stats_panel()
	_update_hud()

func _on_fishing_tuning_undo_requested() -> void:
	if not fishing_tuning_undo_available:
		status_message = _text("没有可撤销的钓鱼调参", "No fishing tuning change to undo")
		_play_player_feedback("error", status_message)
		return
	if not _write_fishing_tuning_override_file(fishing_tuning_undo_config):
		status_message = _text("撤销失败：无法保存 JSON", "Undo failed: cannot save JSON")
		_play_player_feedback("error", status_message)
		return
	fishing_tuning_undo_config.clear()
	fishing_tuning_undo_available = false
	_reload_fishing_tuning_overrides(false)
	_update_fishing_debug_stats_panel()
	status_message = _text("已撤销上次钓鱼调参写入", "Undid last fishing tuning write")
	_play_player_feedback("save", status_message)
	_update_hud()

func _on_fishing_tuning_history_restore_requested(record: Dictionary, mode: String) -> void:
	var config_key := "config_before" if mode == "before" else "config_after"
	var raw_config: Variant = record.get(config_key, {})
	if typeof(raw_config) != TYPE_DICTIONARY:
		status_message = _text("历史回滚失败：记录缺少配置", "History restore failed: missing config")
		_play_player_feedback("error", status_message)
		return
	var load_result := _read_fishing_tuning_override_config()
	if not bool(load_result.get("ok", false)):
		status_message = _text("历史回滚失败：当前配置格式错误", "History restore failed: invalid current config")
		_play_player_feedback("error", status_message)
		return
	fishing_tuning_undo_config = (load_result.get("config", {}) as Dictionary).duplicate(true)
	fishing_tuning_undo_available = true
	var restored_config := _sanitize_fishing_tuning_config(raw_config as Dictionary)
	if not _write_fishing_tuning_override_file(restored_config):
		status_message = _text("历史回滚失败：无法保存 JSON", "History restore failed: cannot save JSON")
		_play_player_feedback("error", status_message)
		return
	_reload_fishing_tuning_overrides(false)
	_update_fishing_debug_stats_panel()
	var target_text := _text("写入前", "before") if mode == "before" else _text("写入后", "after")
	status_message = _text("已回滚钓鱼调参到历史%s：%s" % [target_text, str(record.get("fish_name", ""))], "Restored fishing tuning to history %s: %s" % [target_text, str(record.get("fish_name", ""))])
	_play_player_feedback("save", status_message)
	_update_hud()

func _write_fishing_tuning_suggestion(summary: Dictionary) -> Dictionary:
	var fish_id := _base_fish_id_for_item(str(summary.get("fish_id", "")))
	if fish_id.is_empty() or not FISH_DEFINITIONS.has(fish_id):
		return {"ok": false, "message": _text("调参写入失败：未知鱼种", "Tuning write failed: unknown fish")}
	var patch := _fishing_tuning_patch_from_summary(fish_id, summary)
	if patch.is_empty():
		return {"ok": false, "message": _text("这条鱼暂不需要写入调参", "No tuning change needed for this fish")}
	var load_result := _read_fishing_tuning_override_config()
	if not bool(load_result.get("ok", false)):
		return {"ok": false, "message": _text("调参写入失败：配置格式错误", "Tuning write failed: invalid config")}
	var config: Dictionary = load_result.get("config", {})
	fishing_tuning_undo_config = config.duplicate(true)
	fishing_tuning_undo_available = true
	var current_entry: Dictionary = config.get(fish_id, {})
	var before_tuning := _fish_tuning(fish_id)
	var next_entry := current_entry.duplicate(true)
	for key in patch.keys():
		next_entry[key] = _sanitize_fishing_tuning_value(str(key), patch[key])
	config[fish_id] = next_entry
	if not _write_fishing_tuning_override_file(config):
		fishing_tuning_undo_config.clear()
		fishing_tuning_undo_available = false
		return {"ok": false, "message": _text("调参写入失败：无法保存 JSON", "Tuning write failed: cannot save JSON")}
	var after_tuning := before_tuning.duplicate(true)
	for key in patch.keys():
		after_tuning[str(key)] = _sanitize_fishing_tuning_value(str(key), patch[key])
	_append_fishing_tuning_history(summary, fish_id, before_tuning, after_tuning, fishing_tuning_undo_config, config)
	return {"ok": true, "message": _text("已写入钓鱼调参：%s" % _fish_name(fish_id), "Fishing tuning written: %s" % _fish_name(fish_id))}

func _fishing_tuning_preview_lines(fish_id: String, patch: Dictionary) -> Array[String]:
	if fish_id.is_empty() or patch.is_empty():
		return []
	return FishingTuningService.preview_lines(_fish_tuning(fish_id), patch)

func _append_fishing_tuning_history(summary: Dictionary, fish_id: String, before_tuning: Dictionary, after_tuning: Dictionary, config_before: Dictionary, config_after: Dictionary) -> void:
	FishingTuningService.append_history(summary, fish_id, _fish_name(fish_id), before_tuning, after_tuning, config_before, config_after)

func _read_fishing_tuning_history_records() -> Array[Dictionary]:
	return FishingTuningService.read_history_records()

func _fishing_tuning_patch_from_summary(fish_id: String, summary: Dictionary) -> Dictionary:
	var tuning := _fish_tuning(fish_id)
	var behavior := str(summary.get("behavior", _fish_behavior(fish_id)))
	var real_success := float(summary.get("success_rate", 0.0))
	var sim_success := float(summary.get("sim_success_rate", 0.0))
	var perfect_rate := float(summary.get("perfect_rate", 0.0))
	var real_gold := float(summary.get("gold_per_attempt", 0.0))
	var success_delta := real_success - sim_success
	var patch := {}
	if success_delta <= -0.20 or real_success < 0.45:
		# 实测明显偏难时，只做小步降难，避免一次写回把鱼调得失去个性。
		patch["difficulty"] = float(tuning.get("difficulty", _fishing_difficulty(fish_id, [fish_id]))) * 0.94
		patch["speed"] = float(tuning.get("speed", 1.0)) * 0.96
		patch["pause"] = float(tuning.get("pause", 0.28)) + 0.04
		if ["dart", "current"].has(behavior):
			patch["burst"] = float(tuning.get("burst", 0.18)) * 0.88
			patch["reverse"] = float(tuning.get("reverse", 0.22)) * 0.90
		elif behavior == "sink":
			patch["bias"] = maxf(float(tuning.get("bias", 0.0)) + 0.04, -0.18)
		elif behavior == "float":
			patch["bias"] = minf(float(tuning.get("bias", 0.0)) - 0.04, 0.18)
	elif success_delta >= 0.20 and perfect_rate >= 0.35:
		patch["difficulty"] = float(tuning.get("difficulty", _fishing_difficulty(fish_id, [fish_id]))) * 1.06
		patch["pause"] = float(tuning.get("pause", 0.28)) - 0.04
		patch["speed"] = float(tuning.get("speed", 1.0)) * 1.04
	elif perfect_rate >= 0.60:
		patch["pause"] = float(tuning.get("pause", 0.28)) - 0.05
		patch["reverse"] = float(tuning.get("reverse", 0.22)) + 0.04
	if real_gold >= 60.0 and real_success >= 0.75:
		patch["price"] = float(_fish_base_price(fish_id)) * 0.92
	return FishingTuningService.validated_patch(patch)

func _sanitize_fishing_tuning_value(field: String, value: Variant) -> Variant:
	return FishingTuningService.sanitize_value(field, value)

func _read_fishing_tuning_override_config() -> Dictionary:
	return FishingTuningService.read_override_config()

func _sanitize_fishing_tuning_config(raw_config: Dictionary) -> Dictionary:
	return FishingTuningService.sanitize_config(raw_config)

func _write_fishing_tuning_override_file(config: Dictionary) -> bool:
	return FishingTuningService.write_override_file(config)

func _fishing_tuning_config_entries() -> Array[Dictionary]:
	var fish_names := {}
	for fish_id in fishing_tuning_overrides.keys():
		fish_names[str(fish_id)] = _fish_name(str(fish_id))
	return FishingTuningService.config_entries(fishing_tuning_overrides, fish_names)

func _load_fishing_tuning_overrides() -> bool:
	fishing_tuning_overrides.clear()
	var result := FishingTuningService.load_overrides()
	if not bool(result.get("ok", false)):
		return false
	fishing_tuning_overrides = (result.get("overrides", {}) as Dictionary).duplicate(true)
	return true

func _fish_tuning(fish_id: String) -> Dictionary:
	var base_fish_id := _base_fish_id_for_item(fish_id)
	var tuning: Dictionary = (FISH_TUNING.get(base_fish_id, {}) as Dictionary).duplicate(true)
	var override_data: Dictionary = fishing_tuning_overrides.get(base_fish_id, {})
	for key in override_data.keys():
		tuning[key] = override_data[key]
	return tuning

func _fish_behavior(fish_id: String) -> String:
	var base_fish_id := _base_fish_id_for_item(fish_id)
	if base_fish_id == FISHING_TRASH_ITEM:
		return "trash"
	var fish_data: Dictionary = FISH_DEFINITIONS.get(base_fish_id, {})
	if fish_data.has("behavior"):
		return str(fish_data.get("behavior", "smooth"))
	# 鱼的运动模式用稳定映射，方便后续新增鱼时只在这里扩展手感差异。
	match fish_id:
		FISH_CATFISH, FISH_RAIN_TROUT, FISH_STORM_PIKE:
			return "dart"
		FISH_CARP, FISH_NIGHT_EEL, FISH_MOON_EEL, FISH_CAVE_GHOSTFISH:
			return "sink"
		FISH_TOWN_PERCH, FISH_SEA_BREAM, FISH_GOLDEN_KOI, FISH_CRYSTAL_CARP:
			return "float"
		FISH_RIVER_DACE, FISH_FROST_CARP, FISH_THUNDER_KING, FISH_SUNSET_MARLIN:
			return "current"
		FISHING_TRASH_ITEM:
			return "trash"
		_:
			return "smooth"

func _fish_behavior_intensity(fish_id: String) -> float:
	# 难鱼不只是数值更高，也会在同一行为模式里表现得更躁动。
	var tuning: Dictionary = _fish_tuning(fish_id)
	var price_link := clampf((float(_fish_base_price(fish_id)) - 55.0) / 180.0, -0.20, 0.70)
	return clampf(float(tuning.get("intensity", 1.0)) + price_link * 0.08, 0.55, 1.55)

func _fish_behavior_profile(fish_id: String) -> Dictionary:
	# 小游戏读取这些轻量参数，让不同鱼不只靠难度区分，还能有贴底、上窜、冲刺和停顿个性。
	var tuning: Dictionary = _fish_tuning(fish_id)
	var price_link := clampf((float(_fish_base_price(fish_id)) - 55.0) / 180.0, -0.20, 0.70)
	return {
		"speed": clampf(float(tuning.get("speed", 1.0)) + price_link * 0.10, 0.65, 1.60),
		"pause": clampf(float(tuning.get("pause", 0.28)) - price_link * 0.08, 0.0, 0.75),
		"burst": clampf(float(tuning.get("burst", 0.18)) + price_link * 0.08, 0.0, 0.66),
		"bias": clampf(float(tuning.get("bias", 0.0)), -0.45, 0.45),
		"reverse": clampf(float(tuning.get("reverse", 0.22)) + price_link * 0.06, 0.0, 0.64),
	}

func _fish_base_price(fish_id: String) -> int:
	var base_fish_id := _base_fish_id_for_item(fish_id)
	var tuning: Dictionary = _fish_tuning(base_fish_id)
	if tuning.has("price"):
		return int(tuning.get("price", 0))
	return int((FISH_DEFINITIONS.get(base_fish_id, {}) as Dictionary).get("price", 0))

func _fishing_location_tuning(location_id: String) -> Dictionary:
	match location_id:
		FISH_LOCATION_FARM_POND:
			return {"treasure": -4, "trash": 9}
		FISH_LOCATION_TOWN_POND:
			return {"treasure": -1, "trash": 1}
		FISH_LOCATION_RIVER:
			return {"treasure": 0, "trash": 0}
		FISH_LOCATION_BEACH:
			return {"treasure": 1, "trash": -1}
		FISH_LOCATION_UNDERGROUND_LAKE:
			return {"treasure": 1, "trash": -1}
		_:
			return {"treasure": 0, "trash": 0}

func _fishing_event_roll(cell: Vector2i, salt: int, bait_used := false) -> int:
	var seed_value := current_day * 2711 + game_minutes * 31 + cell.x * 97 + cell.y * 131 + active_save_slot * 17 + salt + (43 if bait_used else 0)
	return absi(int((seed_value * 1103515245 + 12345) % 100))

func _roll_fishing_trash(cell: Vector2i, bait: Variant = "", candidates: Array[String] = [], cast_quality := 0) -> bool:
	# 垃圾是低价值随机事件；鱼饵和鱼竿等级会略微降低它出现的机会。
	var bait_id := _bait_id_from_variant(bait)
	var bait_used := not bait_id.is_empty()
	var chance := 8
	var location_id := _fishing_location_id_for_cell(cell)
	chance += int(_fishing_location_tuning(location_id).get("trash", 0))
	if candidates.has(FISH_POND_MINNOW) or candidates.has(FISH_BLUEGILL):
		chance += 1
	if candidates.has(FISH_CATFISH) or candidates.has(FISH_NIGHT_EEL):
		chance -= 2
	if bait_used:
		chance -= 3
	chance -= maxi(_fishing_rod_level() - 1, 0)
	chance -= clampi(cast_quality, 0, 3) * 2
	return _fishing_event_roll(cell, 503, bait_used) < clampi(chance, 3, 20)

func _roll_fishing_treasure(cell: Vector2i, fish_id: String, bait: Variant = "") -> bool:
	# 宝箱只在真实鱼获上出现，给玩家一个短暂分心但有收益的选择。
	var bait_id := _bait_id_from_variant(bait)
	var bait_used := not bait_id.is_empty()
	var chance := 8 + (_fishing_rod_level() - 1)
	var location_id := _fishing_location_id_for_cell(cell)
	var tuning: Dictionary = _fish_tuning(fish_id)
	chance += int(_fishing_location_tuning(location_id).get("treasure", 0))
	chance += int(tuning.get("treasure", 0))
	if _has_fishing_tackle(TACKLE_TREASURE_BOBBER):
		chance += 8
	chance += _fishing_bait_treasure_bonus(bait_id)
	return _fishing_event_roll(cell, 907, bait_used) < clampi(chance, 4, 24)

func _fishing_treasure_position(cell: Vector2i) -> float:
	var roll := _fishing_event_roll(cell, 1201, false)
	return 0.18 + float(roll % 65) / 100.0

func _apply_fishing_treasure_reward(cell: Vector2i, fish_id: String) -> void:
	var roll := _fishing_event_roll(cell, 1601 + FISH_ITEM_IDS.find(_base_fish_id_for_item(fish_id)) * 29, false)
	var value_tier := clampi(int(round(float(_fish_base_price(fish_id)) / 45.0)), 1, 3)
	var reward_item := "wood"
	var reward_amount := 1 + value_tier
	var reward_gold := 0
	if roll >= 88:
		reward_gold = 15 + value_tier * 10
	elif roll >= 72:
		reward_item = "copper_ore"
		reward_amount = 1
	elif roll >= 54:
		reward_item = FISH_BAIT
		reward_amount = value_tier
	elif roll >= 36:
		reward_item = "stone"
		reward_amount = 1 + value_tier
	elif roll >= 18:
		reward_item = "fiber"
		reward_amount = 1 + value_tier
	if reward_gold > 0:
		gold += reward_gold
		status_message = "%s  |  %s" % [status_message, _text("宝箱：%d 金币" % reward_gold, "Treasure: %dG" % reward_gold)]
		_play_fishing_feedback("rare", cell, _text("宝箱：金币 +%d" % reward_gold, "Treasure: +%dG" % reward_gold))
		return
	if _can_add_inventory_item(reward_item, reward_amount):
		_add_inventory_item(reward_item, reward_amount)
	else:
		_drop_item_at_cell(_player_cell_for_current_location(), reward_item, reward_amount)
	var reward_text := "%s x%d" % [_storage_item_name(reward_item), reward_amount]
	status_message = "%s  |  %s" % [status_message, _text("宝箱：%s" % reward_text, "Treasure: %s" % reward_text)]
	_play_fishing_feedback("rare", cell, _text("宝箱：%s" % reward_text, "Treasure: %s" % reward_text))

func _open_fishing_loot_summary(fish_id: String, fish_item_name: String, fish_size: int, quality: String, xp_gain: int, sell_price: int, perfect: bool, treasure_text: String, dropped_to_ground: bool, xp_before: int, xp_after: int, legendary := false, first_legendary := false) -> void:
	# 鱼获结算只负责展示本次收益；背包、经验和宝箱奖励已经在钓鱼流程中完成。
	var previous_level := _fishing_level_for_xp(xp_before)
	var next_level := _fishing_level_for_xp(xp_after)
	var level_up_lines := _fishing_level_up_summary_lines(previous_level, next_level)
	var lines: Array[String] = [
		_text("品质：%s" % _quality_name(quality), "Quality: %s" % _quality_name(quality)),
		_text("经验：+%d XP" % xp_gain, "Experience: +%d XP" % xp_gain),
		_text("售价预估：%d 金币" % sell_price, "Estimated value: %dG" % sell_price),
	]
	if perfect:
		lines.append(_text("完美捕获：品质提升为金星", "Perfect catch: upgraded to gold quality"))
	if legendary:
		lines.append(_text("传说鱼记录已写入图鉴", "Legendary record added to collection"))
	if first_legendary:
		lines.append(_text("第一条传说鱼！芬恩会有特别反应", "First legend! Finn has something special to say"))
	if not treasure_text.is_empty():
		lines.append(treasure_text)
	if dropped_to_ground:
		lines.append(_text("背包已满：鱼掉在地上", "Bag full: fish dropped on the ground"))
	reward_summary_panel.set_language(language)
	reward_summary_panel.open_panel({
		"mode": "fishing",
		"title": _text("钓鱼收获", "Fishing Catch"),
		"subtitle": _text("%s  %dcm" % [fish_item_name, fish_size], "%s  %dcm" % [fish_item_name, fish_size]),
		"rewards": lines,
		"fishing": {
			"fish_id": fish_id,
			"quality": quality,
			"size": fish_size,
			"xp_gain": xp_gain,
			"xp_before": xp_before,
			"xp_after": xp_after,
			"xp_per_level": FISHING_XP_PER_LEVEL,
			"level_before": previous_level,
			"level_after": next_level,
			"level_up": next_level > previous_level,
			"level_up_lines": level_up_lines,
			"sell_price": sell_price,
			"perfect": perfect,
			"legendary": legendary,
			"first_legendary": first_legendary,
			"treasure": not treasure_text.is_empty(),
			"dropped": dropped_to_ground,
			"fly_to_bag": not dropped_to_ground,
		},
	})

func _fishing_rod_difficulty_reduction() -> float:
	return float(_fishing_rod_level() - 1) * 0.12 + float(_fishing_level()) * 0.012

func _fishing_skill_bar_bonus() -> float:
	return float(_fishing_level()) * 0.006

func _fishing_difficulty(fish_id: String, candidates: Array[String]) -> float:
	# 鱼种和天气共同决定挣扎强度，后续可接鱼竿等级和钓鱼技能。
	var difficulty := 1.0
	match fish_id:
		FISH_BLUEGILL:
			difficulty = 0.82
		FISH_CARP:
			difficulty = 0.96
		FISH_CATFISH:
			difficulty = 1.32
		FISH_POND_MINNOW:
			difficulty = 0.72
		FISH_TOWN_PERCH:
			difficulty = 1.04
		FISH_RAIN_TROUT:
			difficulty = 1.16
		FISH_NIGHT_EEL:
			difficulty = 1.42
		FISH_RIVER_DACE:
			difficulty = 1.02
		FISH_SEA_BREAM:
			difficulty = 1.22
	var tuning: Dictionary = _fish_tuning(fish_id)
	if tuning.has("difficulty"):
		difficulty = float(tuning.get("difficulty", difficulty))
	var price_link := clampf((float(_fish_base_price(fish_id)) - 55.0) / 180.0, -0.20, 0.70)
	difficulty += price_link * 0.12
	if candidates.size() > 2:
		difficulty += 0.06
	if _is_rainy_day():
		difficulty += 0.05
	difficulty -= _fishing_rod_difficulty_reduction()
	return clampf(difficulty, 0.70, 1.98)

func _fishing_wait_time(cell: Vector2i, bait: Variant = "") -> float:
	# 等待咬钩用稳定伪随机，避免同一帧重复测试出现不确定结果。
	var bait_id := _bait_id_from_variant(bait)
	var seed_value := current_day * 1723 + game_minutes * 19 + cell.x * 43 + cell.y * 61 + active_save_slot * 7
	var wait_time := 0.45 + float(absi(seed_value) % 80) / 100.0
	return maxf(wait_time * _fishing_bait_wait_multiplier(bait_id), 0.28)

func _roll_fish_size(fish_id: String, cell: Vector2i, perfect: bool) -> int:
	var size_range: Vector2i = FISH_SIZE_RANGES.get(fish_id, Vector2i(20, 50))
	var span := maxi(size_range.y - size_range.x, 1)
	var seed_value := current_day * 811 + game_minutes * 23 + cell.x * 71 + cell.y * 101 + active_save_slot * 17 + FISH_ITEM_IDS.find(fish_id) * 37
	var rolled := size_range.x + absi(seed_value) % (span + 1)
	if perfect:
		rolled = maxi(rolled, size_range.x + int(round(float(span) * 0.82)))
	return clampi(rolled, size_range.x, size_range.y)

func _roll_fish_quality(fish_id: String, cell: Vector2i, fish_size: int, perfect: bool) -> String:
	if perfect:
		return QUALITY_GOLD
	var size_range: Vector2i = FISH_SIZE_RANGES.get(fish_id, Vector2i(20, 50))
	var size_ratio := float(fish_size - size_range.x) / maxf(float(size_range.y - size_range.x), 1.0)
	var seed_value := current_day * 421 + game_minutes * 11 + cell.x * 53 + cell.y * 97 + FISH_ITEM_IDS.find(fish_id) * 131
	var roll := absi(seed_value) % 100
	var silver_threshold := 76 - int(round(size_ratio * 24.0))
	var gold_threshold := 94 - int(round(size_ratio * 18.0))
	if roll >= clampi(gold_threshold, 72, 96):
		return QUALITY_GOLD
	if roll >= clampi(silver_threshold, 48, 84):
		return QUALITY_SILVER
	return QUALITY_NORMAL

func _select_caught_fish(candidates: Array[String], cell: Vector2i, bait: Variant = "", cast_quality := 0) -> String:
	if candidates.is_empty():
		return ""
	var bait_id := _bait_id_from_variant(bait)
	var bait_used := not bait_id.is_empty()
	var location_id := _fishing_location_id_for_cell(cell)
	var weighted_candidates: Array[String] = []
	for fish_id in candidates:
		weighted_candidates.append(fish_id)
		for weight_index in range(maxi(_fish_selection_weight(fish_id, bait_id, cast_quality, location_id) - 1, 0)):
			weighted_candidates.append(fish_id)
		# 鱼饵会略微偏向更高价值鱼，但不保证必定钓到稀有鱼。
		var fish_price := _fish_base_price(fish_id)
		var fish_data: Dictionary = FISH_DEFINITIONS.get(_base_fish_id_for_item(fish_id), {})
		if bait_used and fish_price >= 80 and not bool(fish_data.get("rare", false)):
			weighted_candidates.append(fish_id)
			if bait_id == FISH_BAIT_ADVANCED:
				weighted_candidates.append(fish_id)
		if cast_quality > 0 and fish_price >= 90 and not bool(fish_data.get("rare", false)):
			for cast_bonus_index in range(maxi(cast_quality - 1, 0)):
				weighted_candidates.append(fish_id)
	var index_seed := current_day * 193 + game_minutes * 7 + cell.x * 13 + cell.y * 29 + (41 if bait_used else 0)
	return weighted_candidates[absi(index_seed) % weighted_candidates.size()]

func _fish_selection_weight(fish_id: String, bait: Variant = "", cast_quality := 0, location_id := "") -> int:
	# 稀有鱼默认权重低，钓鱼等级和鱼饵只提高机会，不直接破坏随机感。
	var bait_id := _bait_id_from_variant(bait)
	var fish_data: Dictionary = FISH_DEFINITIONS.get(_base_fish_id_for_item(fish_id), {})
	var tuning: Dictionary = _fish_tuning(fish_id)
	var weight := int(tuning.get("weight", 4))
	if bool(fish_data.get("rare", false)):
		weight = mini(weight, 1)
	if bool(fish_data.get("legendary", false)):
		weight = 1
	if not bool(fish_data.get("rare", false)):
		weight += mini(floori(float(_fishing_level()) / 3.0), 2)
	weight += mini(_fishing_bait_rare_weight_bonus(bait_id, fish_id), 1)
	if cast_quality > 0 and not bool(fish_data.get("rare", false)) and _fish_base_price(fish_id) >= 90:
		weight += mini(cast_quality, 3)
	if not bool(fish_data.get("rare", false)) and _fishing_level() >= int(fish_data.get("min_level", 0)):
		weight += int(tuning.get("level_weight", 0))
	weight += _water_research_fish_weight_bonus(fish_id, location_id)
	if bool(fish_data.get("legendary", false)):
		return clampi(weight, 1, 2)
	if bool(fish_data.get("rare", false)):
		return clampi(weight, 1, 2)
	return clampi(weight, 1, 8)

func _water_research_fish_weight_bonus(fish_id: String, location_id: String) -> int:
	# Water research now improves planning information instead of stable catch odds.
	return 0

func _fish_name(fish_id: String) -> String:
	var base_fish_id := _base_fish_id_for_item(fish_id)
	var fish_data: Dictionary = FISH_DEFINITIONS.get(base_fish_id, {})
	if fish_data.is_empty():
		return fish_id
	return _text(str(fish_data.get("zh", base_fish_id)), str(fish_data.get("en", base_fish_id)))

func _fish_sell_price(fish_id: String) -> int:
	var base_fish_id := _base_fish_id_for_item(fish_id)
	var quality := _fish_quality_for_item(fish_id)
	var base_price := _fish_base_price(base_fish_id)
	return int(round(float(base_price) * float(QUALITY_SELL_MULTIPLIER.get(quality, 1.0))))

func _fish_item_id_for_quality(fish_id: String, quality: String) -> String:
	var base_fish_id := _base_fish_id_for_item(fish_id)
	if quality == QUALITY_NORMAL:
		return base_fish_id
	return "%s_%s" % [base_fish_id, quality]

func _fish_quality_for_item(item_id: String) -> String:
	if item_id.ends_with("_gold"):
		return QUALITY_GOLD
	if item_id.ends_with("_silver"):
		return QUALITY_SILVER
	return QUALITY_NORMAL

func _base_fish_id_for_item(item_id: String) -> String:
	if FISH_ITEM_IDS.has(item_id):
		return item_id
	for fish_id in FISH_ITEM_IDS:
		if item_id == _fish_item_id_for_quality(fish_id, QUALITY_SILVER) or item_id == _fish_item_id_for_quality(fish_id, QUALITY_GOLD):
			return fish_id
	return item_id

func _is_base_fish_item_id(item_id: String) -> bool:
	# 鱼类委托和鱼料理按鱼种统计，普通/银星/金星都可以提交或入菜。
	return FISH_ITEM_IDS.has(item_id)

func _total_fish_quality_count(base_fish_id: String) -> int:
	if not _is_base_fish_item_id(base_fish_id):
		return 0
	var total := 0
	for quality in CROP_QUALITIES:
		total += _get_inventory_item_count(_fish_item_id_for_quality(base_fish_id, quality))
	return total

func _remove_fish_ingredients(base_fish_id: String, amount: int) -> void:
	if not _is_base_fish_item_id(base_fish_id):
		return
	var remaining := amount
	for quality in CROP_QUALITIES:
		if remaining <= 0:
			return
		var fish_item_id := _fish_item_id_for_quality(base_fish_id, quality)
		var used := mini(_get_inventory_item_count(fish_item_id), remaining)
		if used > 0:
			_remove_inventory_item(fish_item_id, used)
			remaining -= used

func _fish_quality_item_name(fish_id: String, quality: String) -> String:
	var base_name := _fish_name(fish_id)
	match quality:
		QUALITY_SILVER:
			return _text("银星%s" % base_name, "Silver %s" % base_name)
		QUALITY_GOLD:
			return _text("金星%s" % base_name, "Gold %s" % base_name)
		_:
			return base_name

func _is_crab_pot_catch_item(item_id: String) -> bool:
	# 蟹笼水产是被动捕鱼产物，不加入 FISH_ITEM_IDS，避免污染鱼类图鉴和钓鱼小游戏鱼表。
	return CRAB_POT_CATCH_ITEM_IDS.has(item_id)

func _crab_pot_catch_name(item_id: String) -> String:
	match item_id:
		CRAB_POT_RIVER_CRAB:
			return _text("河蟹", "River Crab")
		CRAB_POT_SHRIMP:
			return _text("小虾", "Shrimp")
		CRAB_POT_CLAM:
			return _text("蚌壳", "Clam")
		CRAB_POT_CRAYFISH:
			return _text("淡水螯虾", "Crayfish")
		_:
			return item_id

func _crab_pot_catch_sell_price(item_id: String) -> int:
	return int(CRAB_POT_CATCH_PRICES.get(item_id, 0))

func _crab_pot_catch_location_ids(item_id: String) -> Array[String]:
	match item_id:
		CRAB_POT_RIVER_CRAB:
			return [FISH_LOCATION_TOWN_POND, FISH_LOCATION_RIVER]
		CRAB_POT_SHRIMP:
			return [FISH_LOCATION_FARM_POND, FISH_LOCATION_BEACH]
		CRAB_POT_CLAM:
			return [FISH_LOCATION_FARM_POND, FISH_LOCATION_BEACH]
		CRAB_POT_CRAYFISH:
			return [FISH_LOCATION_TOWN_POND, FISH_LOCATION_RIVER]
		_:
			return [FISH_LOCATION_FARM_POND]

func _crab_pot_catch_location_text(item_id: String) -> String:
	var names: Array[String] = []
	for location_id in _crab_pot_catch_location_ids(item_id):
		names.append(_fishing_location_name(location_id))
	return " / ".join(names)

func _is_legendary_fish(fish_id: String) -> bool:
	var base_fish_id := _base_fish_id_for_item(fish_id)
	return bool((FISH_DEFINITIONS.get(base_fish_id, {}) as Dictionary).get("legendary", false))

func _caught_legendary_fish_count() -> int:
	var count := 0
	for fish_id in FISH_ITEM_IDS:
		if not _is_legendary_fish(fish_id):
			continue
		if bool((fish_records.get(fish_id, {}) as Dictionary).get("caught", false)):
			count += 1
	return count

func _legendary_fish_count() -> int:
	var count := 0
	for fish_id in FISH_ITEM_IDS:
		if _is_legendary_fish(fish_id):
			count += 1
	return count

func _fish_context_hint_text(fish_id: String) -> String:
	# 钓鱼后的提示只展示玩家已经接取的委托或已经发现的送礼偏好，避免直接剧透隐藏偏好。
	var parts: Array[String] = []
	var board_hint := _board_fish_requirement_hint_text(fish_id)
	if not board_hint.is_empty():
		parts.append(board_hint)
	var gift_hint := _known_gift_hint_text(fish_id)
	if not gift_hint.is_empty():
		parts.append(gift_hint)
	return "；".join(parts) if language == "zh" else "; ".join(parts)

func _board_fish_requirement_hint_text(fish_id: String) -> String:
	var base_fish_id := _base_fish_id_for_item(fish_id)
	if board_quest.is_empty() or board_quest_completed:
		return ""
	var requirements: Dictionary = board_quest.get("requires", {})
	if not requirements.has(base_fish_id):
		return ""
	var required_amount := int(requirements.get(base_fish_id, 0))
	var owned_amount := _inventory_count_for_requirement(base_fish_id)
	if owned_amount >= required_amount:
		return _text("公告板委托已经够了", "Board commission ready")
	return _text("公告板还需要 %s %d/%d" % [_fish_name(base_fish_id), owned_amount, required_amount], "Board needs %s %d/%d" % [_fish_name(base_fish_id), owned_amount, required_amount])

func _known_gift_hint_text(item_id: String) -> String:
	var lookup_id := _gift_preference_lookup_id(item_id)
	var loved_names: Array[String] = []
	var liked_names: Array[String] = []
	for npc_id in NPC_DEFINITIONS.keys():
		var npc_gifts: Dictionary = npc_discovered_gifts.get(str(npc_id), {})
		var preference := str(npc_gifts.get(lookup_id, ""))
		if preference == "loved":
			loved_names.append(_npc_name(str(npc_id)))
		elif preference == "liked":
			liked_names.append(_npc_name(str(npc_id)))
	if not loved_names.is_empty():
		return _text("%s可能会最爱这份礼物" % _join_hint_names(loved_names), "%s may love this gift" % _join_hint_names(loved_names))
	if not liked_names.is_empty():
		return _text("%s可能会喜欢这份礼物" % _join_hint_names(liked_names), "%s may like this gift" % _join_hint_names(liked_names))
	return ""

func _join_hint_names(names: Array[String]) -> String:
	if names.size() <= 2:
		return "、".join(names) if language == "zh" else " and ".join(names)
	var shown_names := names.slice(0, 2)
	return _text("%s等" % "、".join(shown_names), "%s and others" % ", ".join(shown_names))

func _record_fish_catch(fish_id: String, fish_size: int, quality: String, perfect: bool) -> void:
	# 图鉴只按基础鱼种记录，品质和最大尺寸作为长期目标展示。
	var base_fish_id := _base_fish_id_for_item(fish_id)
	if not FISH_ITEM_IDS.has(base_fish_id):
		return
	var record: Dictionary = fish_records.get(base_fish_id, {})
	var was_caught := bool(record.get("caught", false))
	record["caught"] = true
	record["count"] = maxi(int(record.get("count", 0)) + 1, 1)
	record["max_size"] = maxi(int(record.get("max_size", 0)), fish_size)
	record["best_quality"] = _better_quality(str(record.get("best_quality", QUALITY_NORMAL)), quality)
	record["perfect_count"] = maxi(int(record.get("perfect_count", 0)) + (1 if perfect else 0), 0)
	if not was_caught and int(record.get("first_caught_day", 0)) <= 0:
		record["first_caught_day"] = current_day
	fish_records[base_fish_id] = record
	_sync_aquatic_display_visual()

func _record_crab_pot_catch(item_id: String, amount: int) -> void:
	if not _is_crab_pot_catch_item(item_id) or amount <= 0:
		return
	var record: Dictionary = fish_records.get(item_id, {})
	var was_caught := bool(record.get("caught", false))
	record["caught"] = true
	record["count"] = maxi(int(record.get("count", 0)) + amount, amount)
	record["max_size"] = 0
	record["best_quality"] = QUALITY_NORMAL
	record["perfect_count"] = 0
	if not was_caught and int(record.get("first_caught_day", 0)) <= 0:
		record["first_caught_day"] = current_day
	fish_records[item_id] = record
	_sync_aquatic_display_visual()

func _better_quality(current_quality: String, next_quality: String) -> String:
	return next_quality if int(QUALITY_SCORE.get(next_quality, 0)) > int(QUALITY_SCORE.get(current_quality, 0)) else current_quality

func _fish_collection_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for fish_id in FISH_ITEM_IDS:
		var record: Dictionary = fish_records.get(fish_id, {})
		var discovered := bool(record.get("caught", false))
		entries.append({
			"id": fish_id,
			"name": _fish_name(fish_id) if discovered else _text("???", "???"),
			"discovered": discovered,
			"count": int(record.get("count", 0)),
			"max_size": int(record.get("max_size", 0)),
			"best_quality": _fish_quality_label(str(record.get("best_quality", QUALITY_NORMAL))) if discovered else _text("未知", "Unknown"),
			"perfect_count": int(record.get("perfect_count", 0)),
			"season": _fish_season_text(fish_id),
			"weather": _fish_weather_text(fish_id),
			"time": _fish_time_text(fish_id),
			"location": _fish_location_text(fish_id),
			"research_clue": _fish_research_clue_text(fish_id),
			"location_ids": _fish_location_ids(fish_id),
			"legendary": _is_legendary_fish(fish_id),
			"category": _fish_category_label(fish_id),
			"category_id": _fish_category_id(fish_id),
		})
	entries.append_array(_crab_pot_collection_entries())
	return entries

func _crab_pot_collection_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for item_id in CRAB_POT_CATCH_ITEM_IDS:
		var record: Dictionary = fish_records.get(item_id, {})
		var discovered := bool(record.get("caught", false))
		entries.append({
			"id": item_id,
			"name": _crab_pot_catch_name(item_id) if discovered else _text("???", "???"),
			"discovered": discovered,
			"count": int(record.get("count", 0)),
			"max_size": 0,
			"best_quality": _text("水产", "Aquatic") if discovered else _text("未知", "Unknown"),
			"perfect_count": 0,
			"season": _text("四季", "All seasons"),
			"weather": _text("任意天气", "Any"),
			"time": _text("隔夜蟹笼", "Overnight pot"),
			"location": _crab_pot_catch_location_text(item_id),
			"location_ids": _crab_pot_catch_location_ids(item_id),
			"legendary": false,
			"category": _text("水产", "Aquatic"),
			"category_id": "crab_pot",
			"source": "crab_pot",
		})
	return entries

func _crab_pot_collection_discovered_count() -> int:
	var count := 0
	for item_id in CRAB_POT_CATCH_ITEM_IDS:
		if bool((fish_records.get(item_id, {}) as Dictionary).get("caught", false)):
			count += 1
	return count

func _is_crab_pot_collection_complete() -> bool:
	return _crab_pot_collection_discovered_count() >= CRAB_POT_CATCH_ITEM_IDS.size()

func _can_claim_crab_pot_collection_reward() -> bool:
	return _is_crab_pot_collection_complete() and not bool(claimed_collection_rewards.get("crab_pot_collection", false))

func _crab_pot_collection_reward_text() -> String:
	return _text("水产图鉴 %d/%d" % [_crab_pot_collection_discovered_count(), CRAB_POT_CATCH_ITEM_IDS.size()], "Aquatic collection %d/%d" % [_crab_pot_collection_discovered_count(), CRAB_POT_CATCH_ITEM_IDS.size()])

func _claim_crab_pot_collection_reward() -> bool:
	if not _can_claim_crab_pot_collection_reward():
		return false
	claimed_collection_rewards["crab_pot_collection"] = true
	gold += 150
	_add_inventory_item(FISH_BAIT_ADVANCED, 5)
	_set_npc_friendship("finn", _npc_friendship("finn") + 5)
	_open_reward_summary_panel(
		_text("水产图鉴完成", "Aquatic Collection Complete"),
		_text("芬恩的收集奖励", "Finn's collection reward"),
		{"gold": 150, "friendship": 5, FISH_BAIT_ADVANCED: 5}
	)
	status_message = _text("芬恩奖励：高级鱼饵 x5、150 金币、好感 +5", "Finn reward: Advanced Bait x5, 150G, friendship +5")
	_play_player_feedback("coin", status_message)
	_update_inventory_panel()
	_update_quest_log_panel()
	_update_hud()
	_sync_community_hall_visuals()
	_save_game(false)
	return true

func _can_claim_legendary_display_reward() -> bool:
	return _caught_legendary_fish_count() >= _legendary_fish_count() and not bool(claimed_collection_rewards.get("legendary_display", false))

func _can_claim_aquatic_display_master_reward() -> bool:
	return _aquatic_display_lit_count() >= _legendary_fish_count() + CRAB_POT_CATCH_ITEM_IDS.size() and not bool(claimed_collection_rewards.get("aquatic_display_master", false))

func _aquatic_display_level() -> int:
	var lit_count := _aquatic_display_lit_count()
	if lit_count >= _legendary_fish_count() + CRAB_POT_CATCH_ITEM_IDS.size():
		return 4 if _is_water_research_complete("underground") else 3
	if lit_count >= _legendary_fish_count() or lit_count >= CRAB_POT_CATCH_ITEM_IDS.size():
		return 2
	return 1

func _aquatic_display_title_text() -> String:
	match _aquatic_display_level():
		3:
			return _text("水产收藏家", "Aquatic Collector")
		2:
			return _text("展示架升级", "Display Upgraded")
		_:
			return _text("小型水产架", "Small Display Shelf")

func _aquatic_display_next_reward_text() -> String:
	if _can_claim_legendary_display_reward():
		return _text("可领取：传说鱼收藏奖励", "Available: legendary fish collection reward")
	if _can_claim_aquatic_display_master_reward():
		return _text("可领取：水产收藏家奖励", "Available: aquatic collector reward")
	if _aquatic_display_level() >= 3:
		return _text("已完成全部展示收藏", "All display collections complete")
	if _caught_legendary_fish_count() < _legendary_fish_count():
		return _text("下一阶段：收齐 4 条传说鱼", "Next: collect all 4 legendary fish")
	return _text("下一阶段：点亮全部 8 个展示项", "Next: light all 8 display slots")

func _claim_aquatic_display_reward() -> bool:
	if _can_claim_legendary_display_reward():
		claimed_collection_rewards["legendary_display"] = true
		gold += 300
		_add_inventory_item(TACKLE_TREASURE_BOBBER, 1)
		_open_reward_summary_panel(
			_text("传说鱼展柜升级", "Legendary Display Upgrade"),
			_text("称号：传说鱼收藏家", "Title: Legendary Collector"),
			{"gold": 300, TACKLE_TREASURE_BOBBER: 1}
		)
		status_message = _text("传说鱼展柜升级：宝箱浮标 x1，300 金币", "Legend display upgraded: Treasure Bobber x1, 300G")
		_play_player_feedback("coin", status_message)
		_update_inventory_panel()
		_update_hud()
		return true
	if _can_claim_aquatic_display_master_reward():
		claimed_collection_rewards["aquatic_display_master"] = true
		gold += 500
		_add_inventory_item(FISH_BAIT_MAGNET, 3)
		_set_npc_friendship("finn", _npc_friendship("finn") + 8)
		_open_reward_summary_panel(
			_text("水产收藏家", "Aquatic Collector"),
			_text("展示架灯效已满级", "Display lighting fully upgraded"),
			{"gold": 500, "friendship": 8, FISH_BAIT_MAGNET: 3}
		)
		status_message = _text("水产收藏家：磁铁鱼饵 x3，500 金币，芬恩好感 +8", "Aquatic Collector: Magnet Bait x3, 500G, Finn friendship +8")
		_play_player_feedback("coin", status_message)
		_update_inventory_panel()
		_update_hud()
		return true
	return false

func _claim_water_research_reward(research_id: String) -> void:
	if not WATER_RESEARCH_IDS.has(research_id):
		return
	claimed_collection_rewards["water_research:%s" % research_id] = true
	_sync_aquatic_display_visual()

func _is_water_research_complete(research_id: String) -> bool:
	return bool(claimed_collection_rewards.get("water_research:%s" % research_id, false))

func _water_research_level() -> int:
	var level := 0
	for research_id in WATER_RESEARCH_IDS:
		if _is_water_research_complete(str(research_id)):
			level += 1
	return level

func _water_research_name(research_id: String, target_language: String) -> String:
	match research_id:
		"river":
			return "河流生态" if target_language == "zh" else "River Ecology"
		"beach":
			return "海边生态" if target_language == "zh" else "Beach Ecology"
		"underground":
			return "地下湖生态" if target_language == "zh" else "Underground Lake Ecology"
		_:
			return "未知水域" if target_language == "zh" else "Unknown Water"

func _water_research_summary_text() -> String:
	var level := _water_research_level()
	var completed_names: Array[String] = []
	for research_id in WATER_RESEARCH_IDS:
		if _is_water_research_complete(str(research_id)):
			completed_names.append(_water_research_name(str(research_id), language))
	var suffix := _text("未完成分支", "no branches yet") if completed_names.is_empty() else " / ".join(completed_names)
	return _text("水域研究 Lv.%d：%s" % [level, suffix], "Water Research Lv.%d: %s" % [level, suffix])

func _water_research_dialogue_hint() -> String:
	if _water_research_level() <= 0:
		return _text("完成水域调查后，我会继续整理各片水域的生态分支。", "After the water survey, I can keep building ecology branches for each water.")
	var hints: Array[String] = []
	if _is_water_research_complete("river"):
		hints.append(_text("河流研究会优先提示雨天河鱼", "river notes sharpen rainy-river clues"))
	if _is_water_research_complete("beach"):
		hints.append(_text("海边研究让钓具摊给常用钓具折扣", "beach notes earn tackle-stall discounts"))
	if _is_water_research_complete("underground"):
		hints.append(_text("地下湖研究点亮水族架研究灯效", "underground notes add a research glow to the display"))
	return _text("研究进度：%s" % " / ".join(hints), "Research notes: %s" % " / ".join(hints))

func _water_research_shop_discount_percent() -> int:
	return mini(_water_research_discount_percent() + _community_tackle_discount_percent(), 20)

func _water_research_discount_percent() -> int:
	return mini(_water_research_level() * 5, 15)

func _community_tackle_discount_percent() -> int:
	var discount := 0
	if _has_community_unlock("tackle_discount"):
		discount += 5
	if _has_community_unlock("phase2_rare_fish"):
		discount += 5
	return discount

func _apply_water_research_shop_discount(price: int) -> int:
	var discount_percent := _water_research_shop_discount_percent()
	if discount_percent <= 0:
		return price
	return maxi(int(round(float(price) * (100.0 - float(discount_percent)) / 100.0)), 1)

func _water_research_log_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for research_id in WATER_RESEARCH_IDS:
		var quest := _water_research_quest_for(str(research_id))
		if quest.is_empty():
			continue
		var completed := _is_water_research_complete(str(research_id))
		var available := _is_quest_available(quest)
		entries.append({
			"id": str(research_id),
			"title": _water_research_name(str(research_id), language),
			"status": _water_research_status_text(str(research_id), completed, available),
			"completed": completed,
			"available": available,
			"samples": _water_research_samples_text(quest, completed),
			"missing": _water_research_missing_text(quest, completed, available),
			"reward": _quest_reward_text(quest),
			"benefit": _water_research_benefit_text(str(research_id)),
		})
	return entries

func _water_research_quest_for(research_id: String) -> Dictionary:
	var quest_id := ""
	match research_id:
		"river":
			quest_id = "finn_river_ecology"
		"beach":
			quest_id = "finn_beach_ecology"
		"underground":
			quest_id = "finn_underground_ecology"
	for quest in QUEST_DEFINITIONS:
		var quest_data: Dictionary = quest
		if str(quest_data.get("id", "")) == quest_id:
			return quest_data
	return {}

func _water_research_status_text(research_id: String, completed: bool, available: bool) -> String:
	if completed:
		return _text("已完成", "Complete")
	if available:
		return _text("调查中", "In progress")
	if not _is_quest_completed("finn_water_survey"):
		return _text("未解锁：先完成水域调查", "Locked: finish Water Survey")
	if research_id == "underground" and (not _is_quest_completed("finn_river_ecology") or not _is_quest_completed("finn_beach_ecology")):
		return _text("未解锁：先完成河流和海边生态", "Locked: finish river and beach ecology")
	return _text("未解锁", "Locked")

func _water_research_samples_text(quest: Dictionary, completed: bool) -> String:
	var requirements: Dictionary = quest.get("requires", {})
	var parts: Array[String] = []
	for item_id in requirements.keys():
		var required_amount := int(requirements[item_id])
		var owned_amount := required_amount if completed else mini(_quest_requirement_count(str(item_id)), required_amount)
		parts.append("%s %d/%d" % [_storage_item_name(str(item_id)), owned_amount, required_amount])
	return _text("样本：%s" % " / ".join(parts), "Samples: %s" % " / ".join(parts))

func _water_research_missing_text(quest: Dictionary, completed: bool, available: bool) -> String:
	if completed:
		return _text("样本已归档", "Samples archived")
	if not available:
		return _text("等待芬恩发布该分支", "Waiting for Finn to open this branch")
	var missing_parts: Array[String] = []
	var requirements: Dictionary = quest.get("requires", {})
	for item_id in requirements.keys():
		var required_amount := int(requirements[item_id])
		var missing_amount := maxi(required_amount - _quest_requirement_count(str(item_id)), 0)
		if missing_amount > 0:
			missing_parts.append("%s x%d" % [_storage_item_name(str(item_id)), missing_amount])
	if missing_parts.is_empty():
		return _text("目标：可提交", "Goal: ready to turn in")
	return _text("还缺：%s" % " / ".join(missing_parts), "Missing: %s" % " / ".join(missing_parts))

func _water_research_benefit_text(research_id: String) -> String:
	match research_id:
		"river":
			return _text("收益：河流稀有鱼线索更清晰，研究折扣 +5%", "Benefit: clearer river rare-fish clues, +5% research discount")
		"beach":
			return _text("收益：钓具摊折扣继续提高，海边生态记录完善", "Benefit: better tackle-stall discount and completed shore notes")
		"underground":
			return _text("收益：展示架研究灯效，折扣最高 15%", "Benefit: display research glow, discount up to 15%")
		_:
			return ""

func _legendary_fish_trophy_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for fish_id in FISH_ITEM_IDS:
		if not _is_legendary_fish(fish_id):
			continue
		var record: Dictionary = fish_records.get(fish_id, {})
		var caught := bool(record.get("caught", false))
		entries.append({
			"id": fish_id,
			"name": _fish_name(fish_id),
			"caught": caught,
			"max_size": int(record.get("max_size", 0)),
			"best_quality": _fish_quality_label(str(record.get("best_quality", QUALITY_NORMAL))) if caught else _text("未知", "Unknown"),
			"perfect_count": int(record.get("perfect_count", 0)),
			"first_caught_day": int(record.get("first_caught_day", 0)),
			"first_caught_date": _fish_first_caught_date_text(record),
			"location": _fish_location_text(fish_id),
			"hint": _legendary_fish_hint_text(fish_id),
			"section": "legendary",
		})
	return entries

func _fish_first_caught_date_text(record: Dictionary) -> String:
	var first_day := int(record.get("first_caught_day", 0))
	if first_day <= 0:
		return _text("旧记录", "Old record")
	return _day_date_text(first_day)

func _aquatic_display_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for item_id in CRAB_POT_CATCH_ITEM_IDS:
		var record: Dictionary = fish_records.get(item_id, {})
		var caught := bool(record.get("caught", false))
		entries.append({
			"id": item_id,
			"name": _crab_pot_catch_name(item_id),
			"caught": caught,
			"count": int(record.get("count", 0)),
			"location": _crab_pot_catch_location_text(item_id),
			"hint": _text("隔夜蟹笼", "Overnight pot"),
			"section": "aquatic",
		})
	return entries

func _aquatic_display_caught_count() -> int:
	var count := 0
	for item_id in CRAB_POT_CATCH_ITEM_IDS:
		if bool((fish_records.get(item_id, {}) as Dictionary).get("caught", false)):
			count += 1
	return count

func _aquatic_display_lit_count() -> int:
	return _caught_legendary_fish_count() + _aquatic_display_caught_count()

func _aquatic_display_entries_all() -> Array[Dictionary]:
	var display_entries := _legendary_fish_trophy_entries()
	display_entries.append_array(_aquatic_display_entries())
	return display_entries

func _try_use_crab_pot(world_position: Vector2, facing_direction: Vector2) -> bool:
	if not _is_on_farm() and not _is_in_town():
		return false
	var target_cell := _get_target_cell(world_position, facing_direction)
	if not _has_crab_pot_at_current_location(target_cell):
		return false
	var state: Dictionary = _get_crab_pot_state_at_current_location(target_cell)
	var ready_item := str(state.get("ready_item", ""))
	var ready_amount := int(state.get("ready_amount", 0))
	if not ready_item.is_empty() and ready_amount > 0:
		_collect_nearby_crab_pots(target_cell)
		return true
	if bool(state.get("baited", false)):
		status_message = _text("蟹笼已经放好%s，明天再来检查" % _crab_pot_bait_name(str(state.get("bait_id", FISH_BAIT))), "Crab pot has %s. Check tomorrow" % _crab_pot_bait_name(str(state.get("bait_id", FISH_BAIT))))
		_play_cell_feedback("save", target_cell, status_message)
		_update_hud()
		return true
	if _should_use_crab_pot_maintenance_kit(target_cell):
		_use_crab_pot_maintenance_kit(target_cell)
		return true
	_bait_crab_pot_with_type(target_cell)
	return true

func _should_use_crab_pot_maintenance_kit(origin_cell: Vector2i) -> bool:
	return _get_inventory_item_count(CRAB_POT_MAINTENANCE_KIT) > 0 and _nearby_empty_crab_pot_cells(origin_cell).size() > 1

func _crab_pot_type_for_item(item_id: String) -> String:
	return CRAB_POT_TYPE_REINFORCED if item_id == REINFORCED_CRAB_POT_ITEM_ID else CRAB_POT_TYPE_BASIC

func _crab_pot_item_id_for_type(pot_type: String) -> String:
	return REINFORCED_CRAB_POT_ITEM_ID if pot_type == CRAB_POT_TYPE_REINFORCED else CRAB_POT_ITEM_ID

func _crab_pot_type_for_cell(cell: Vector2i) -> String:
	var state: Dictionary = _get_crab_pot_state_at_current_location(cell)
	return str(state.get("pot_type", CRAB_POT_TYPE_BASIC))

func _crab_pot_display_name_for_type(pot_type: String) -> String:
	return _craft_item_name(_crab_pot_item_id_for_type(pot_type))

func _crab_pot_retain_bait_chance(pot_type: String) -> int:
	return 45 if pot_type == CRAB_POT_TYPE_REINFORCED else 0

func _crab_pot_should_retain_bait(cell: Vector2i, pot_type: String, bait_id: String) -> bool:
	var chance := _crab_pot_retain_bait_chance(pot_type)
	if chance <= 0:
		return false
	var seed_value := current_day * 7393 + cell.x * 313 + cell.y * 557 + active_save_slot * 97 + _stable_text_hash(bait_id) * 11
	return absi(int(seed_value * 1103515245 + 12345)) % 100 < chance

func _use_crab_pot_maintenance_kit(origin_cell: Vector2i) -> int:
	var empty_cells := _nearby_empty_crab_pot_cells(origin_cell)
	if empty_cells.is_empty():
		status_message = _text("附近没有需要补饵的空蟹笼", "No empty crab pots nearby")
		_play_cell_feedback("error", origin_cell, status_message)
		_update_hud()
		return 0
	if _get_inventory_item_count(CRAB_POT_MAINTENANCE_KIT) <= 0:
		status_message = _text("需要蟹笼维护包", "Needs a crab pot maintenance kit")
		_play_cell_feedback("error", origin_cell, status_message)
		_update_hud()
		return 0
	_remove_inventory_item(CRAB_POT_MAINTENANCE_KIT, 1)
	var baited_count := 0
	for cell in empty_cells:
		if baited_count >= CRAB_POT_MAINTENANCE_MAX_POTS:
			break
		_set_crab_pot_state_at_current_location(cell, {"pot_type": _crab_pot_type_for_cell(cell), "baited": true, "bait_id": FISH_BAIT, "ready_item": "", "ready_amount": 0})
		_play_cell_feedback("action", cell, _text("补饵", "Baited"))
		baited_count += 1
	status_message = _text("维护包补饵：%d 个蟹笼" % baited_count, "Maintenance kit baited %d crab pot(s)" % baited_count)
	_update_hud()
	return baited_count

func _bait_crab_pot(target_cell: Vector2i) -> bool:
	var bait_id := _preferred_crab_pot_bait_id()
	if bait_id.is_empty():
		status_message = _text("需要鱼饵才能启动蟹笼", "Needs bait")
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return false
	_remove_inventory_item(bait_id, 1)
	_set_crab_pot_state_at_current_location(target_cell, {"baited": true, "bait_id": bait_id, "ready_item": "", "ready_amount": 0})
	status_message = _text("已放入%s，明天来收蟹笼" % _crab_pot_bait_name(bait_id), "Added %s. Check the crab pot tomorrow" % _crab_pot_bait_name(bait_id))
	_play_cell_feedback("action", target_cell, status_message)
	_update_hud()
	return true

func _bait_crab_pot_with_type(target_cell: Vector2i) -> bool:
	var bait_id := _preferred_crab_pot_bait_id()
	if bait_id.is_empty():
		status_message = _text("需要鱼饵才能启动蟹笼", "Needs bait")
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return false
	_remove_inventory_item(bait_id, 1)
	var pot_type := _crab_pot_type_for_cell(target_cell)
	_set_crab_pot_state_at_current_location(target_cell, {"pot_type": pot_type, "baited": true, "bait_id": bait_id, "ready_item": "", "ready_amount": 0})
	status_message = _text("已放入%s，明天来收%s" % [_crab_pot_bait_name(bait_id), _crab_pot_display_name_for_type(pot_type)], "Added %s. Check the %s tomorrow" % [_crab_pot_bait_name(bait_id), _crab_pot_display_name_for_type(pot_type)])
	_play_cell_feedback("action", target_cell, status_message)
	_update_hud()
	return true

func _collect_crab_pot(target_cell: Vector2i, item_id: String, amount: int, previous_bait_id := FISH_BAIT) -> void:
	var item_name := _storage_item_name(item_id)
	if _can_add_inventory_item(item_id, amount):
		_add_inventory_item(item_id, amount)
		_play_cell_feedback("coin", target_cell, _text("蟹笼收获：%s x%d" % [item_name, amount], "Crab pot: %s x%d" % [item_name, amount]))
	elif _is_on_farm():
		_drop_item_at_cell(target_cell, item_id, amount)
		_play_cell_feedback("error", target_cell, _text("背包满，%s 掉在水边" % item_name, "Bag full, %s dropped nearby" % item_name))
	else:
		status_message = _inventory_full_text()
		_play_cell_feedback("error", target_cell, _text("背包满，蟹笼收获暂时留在笼里", "Bag full; catch stays in the crab pot"))
		_update_hud()
		return
	_record_crab_pot_catch(item_id, amount)
	# 收取后优先沿用上一份鱼饵；库存不足时退回当前可用鱼饵，减少每天重复操作。
	var reset_result := _reset_collected_crab_pot(target_cell, previous_bait_id)
	if bool(reset_result.get("retained_bait", false)):
		status_message = _text("收获 %s，强化蟹笼保留了%s" % [item_name, _crab_pot_bait_name(previous_bait_id)], "Collected %s; reinforced crab pot retained %s" % [item_name, _crab_pot_bait_name(previous_bait_id)])
	elif bool(reset_result.get("auto_baited", false)):
		var next_bait_id := str(reset_result.get("bait_id", previous_bait_id))
		status_message = _text("收获 %s，并自动补入%s" % [item_name, _crab_pot_bait_name(next_bait_id)], "Collected %s and auto-baited with %s" % [item_name, _crab_pot_bait_name(next_bait_id)])
	else:
		status_message = _text("收获 %s，蟹笼需要重新放鱼饵" % item_name, "Collected %s. Add bait to use it again" % item_name)
	_update_hud()

func _collect_nearby_crab_pots(origin_cell: Vector2i) -> void:
	var ready_cells := _nearby_ready_crab_pot_cells(origin_cell)
	if ready_cells.is_empty():
		return
	var collected_by_location := {}
	var dropped_count := 0
	var auto_baited_count := 0
	var blocked_count := 0
	for cell in ready_cells:
		var state: Dictionary = _get_crab_pot_state_at_current_location(cell)
		var ready_item := str(state.get("ready_item", ""))
		var ready_amount := int(state.get("ready_amount", 0))
		if ready_item.is_empty() or ready_amount <= 0:
			continue
		var result := _collect_crab_pot_for_batch(cell, ready_item, ready_amount, str(state.get("bait_id", FISH_BAIT)))
		if not bool(result.get("collected", false)):
			blocked_count += 1
			continue
		var location_id := _crab_pot_location_id_for_current_location(cell)
		var location_rewards: Dictionary = collected_by_location.get(location_id, {})
		location_rewards[ready_item] = int(location_rewards.get(ready_item, 0)) + ready_amount
		collected_by_location[location_id] = location_rewards
		if bool(result.get("dropped", false)):
			dropped_count += ready_amount
		if bool(result.get("auto_baited", false)):
			auto_baited_count += 1
	if collected_by_location.is_empty():
		status_message = _inventory_full_text()
		_play_cell_feedback("error", origin_cell, _text("背包已满，附近蟹笼收获暂时留在笼里", "Bag full; nearby crab pot catches stay in the pots"))
		_update_hud()
		return
	_open_crab_pot_harvest_summary_panel(collected_by_location, dropped_count, auto_baited_count, blocked_count)
	_update_hud()

func _collect_crab_pot_for_batch(target_cell: Vector2i, item_id: String, amount: int, previous_bait_id := FISH_BAIT) -> Dictionary:
	var result := {
		"collected": false,
		"item_id": item_id,
		"amount": amount,
		"dropped": false,
		"auto_baited": false,
		"retained_bait": false,
		"bait_id": "",
	}
	var item_name := _storage_item_name(item_id)
	if _can_add_inventory_item(item_id, amount):
		_add_inventory_item(item_id, amount)
		_play_cell_feedback("coin", target_cell, _text("蟹笼收获：%s x%d" % [item_name, amount], "Crab pot: %s x%d" % [item_name, amount]))
	elif _is_on_farm():
		_drop_item_at_cell(target_cell, item_id, amount)
		result["dropped"] = true
	else:
		return result
	_record_crab_pot_catch(item_id, amount)
	var reset_result := _reset_collected_crab_pot(target_cell, previous_bait_id)
	result["auto_baited"] = bool(reset_result.get("auto_baited", false))
	result["retained_bait"] = bool(reset_result.get("retained_bait", false))
	result["bait_id"] = str(reset_result.get("bait_id", ""))
	result["collected"] = true
	status_message = _text("收获蟹笼：%s x%d" % [item_name, amount], "Collected crab pot: %s x%d" % [item_name, amount])
	return result

func _reset_collected_crab_pot(target_cell: Vector2i, previous_bait_id := FISH_BAIT) -> Dictionary:
	var pot_type := _crab_pot_type_for_cell(target_cell)
	if _crab_pot_should_retain_bait(target_cell, pot_type, previous_bait_id):
		_set_crab_pot_state_at_current_location(target_cell, {"pot_type": pot_type, "baited": true, "bait_id": previous_bait_id, "ready_item": "", "ready_amount": 0})
		return {"auto_baited": true, "retained_bait": true, "bait_id": previous_bait_id}
	_set_crab_pot_state_at_current_location(target_cell, {"pot_type": pot_type, "baited": false, "bait_id": previous_bait_id, "ready_item": "", "ready_amount": 0})
	var next_bait_id := _available_crab_pot_bait_id(previous_bait_id)
	if not next_bait_id.is_empty():
		_remove_inventory_item(next_bait_id, 1)
		_set_crab_pot_state_at_current_location(target_cell, {"pot_type": pot_type, "baited": true, "bait_id": next_bait_id, "ready_item": "", "ready_amount": 0})
		return {"auto_baited": true, "retained_bait": false, "bait_id": next_bait_id}
	return {"auto_baited": false, "retained_bait": false, "bait_id": ""}

func _advance_crab_pots_day() -> int:
	var produced_count := 0
	last_crab_pot_rewards.clear()
	for cell: Vector2i in farm_ground.get_crab_pot_cells():
		var state: Dictionary = farm_ground.get_crab_pot_state(cell)
		if not bool(state.get("baited", false)) or not str(state.get("ready_item", "")).is_empty():
			continue
		var bait_id := str(state.get("bait_id", FISH_BAIT))
		var pot_type := str(state.get("pot_type", CRAB_POT_TYPE_BASIC))
		var loot_item := _roll_crab_pot_loot(cell, FISH_LOCATION_FARM_POND, bait_id, pot_type)
		farm_ground.set_crab_pot_state(cell, {"pot_type": pot_type, "baited": false, "bait_id": bait_id, "ready_item": loot_item, "ready_amount": 1})
		last_crab_pot_rewards[loot_item] = int(last_crab_pot_rewards.get(loot_item, 0)) + 1
		produced_count += 1
	if town_map != null and town_map.has_method("get_crab_pot_cells"):
		for cell: Vector2i in town_map.get_crab_pot_cells():
			var state: Dictionary = town_map.get_crab_pot_state(cell)
			if not bool(state.get("baited", false)) or not str(state.get("ready_item", "")).is_empty():
				continue
			var bait_id := str(state.get("bait_id", FISH_BAIT))
			var pot_type := str(state.get("pot_type", CRAB_POT_TYPE_BASIC))
			var location_id := _town_crab_pot_location_id(cell)
			var loot_item := _roll_crab_pot_loot(cell, location_id, bait_id, pot_type)
			town_map.set_crab_pot_state(cell, {"pot_type": pot_type, "baited": false, "bait_id": bait_id, "ready_item": loot_item, "ready_amount": 1})
			last_crab_pot_rewards[loot_item] = int(last_crab_pot_rewards.get(loot_item, 0)) + 1
			produced_count += 1
	return produced_count

func _crab_pot_morning_summary_text(produced_count: int) -> String:
	var summary := _crab_pot_reward_summary_text(last_crab_pot_rewards)
	if summary.is_empty():
		return _text("蟹笼有 %d 个收获待检查" % produced_count, "%d crab pot catch(es) ready" % produced_count)
	return _text("蟹笼有 %d 个收获：%s" % [produced_count, summary], "%d crab pot catch(es): %s" % [produced_count, summary])

func _crab_pot_reward_summary_text(rewards: Dictionary) -> String:
	var aquatic_count := 0
	var trash_count := 0
	for item_id in rewards.keys():
		var amount := int(rewards[item_id])
		if _is_crab_pot_catch_item(str(item_id)):
			aquatic_count += amount
		elif str(item_id) == FISHING_TRASH_ITEM:
			trash_count += amount
	var parts: Array[String] = []
	if aquatic_count > 0:
		parts.append(_text("小型水产 x%d" % aquatic_count, "Aquatic catch x%d" % aquatic_count))
	if trash_count > 0:
		parts.append(_text("漂来垃圾 x%d" % trash_count, "Drift trash x%d" % trash_count))
	return " / ".join(parts)

func _roll_crab_pot_loot(cell: Vector2i, location_id := FISH_LOCATION_FARM_POND, bait_id := FISH_BAIT, pot_type := CRAB_POT_TYPE_BASIC) -> String:
	var loot_table := _crab_pot_loot_table_for(location_id, bait_id, pot_type)
	var total_weight := 0
	for entry: Dictionary in loot_table:
		total_weight += maxi(int(entry.get("weight", 0)), 0)
	if total_weight <= 0:
		return FISHING_TRASH_ITEM
	var seed_value := current_day * 9176 + cell.x * 193 + cell.y * 389 + active_save_slot * 41 + _stable_text_hash(location_id) * 7 + _stable_text_hash(bait_id) * 3 + _stable_text_hash(pot_type) * 13
	var roll := absi(int(seed_value * 1103515245 + 12345)) % total_weight
	for entry: Dictionary in loot_table:
		roll -= maxi(int(entry.get("weight", 0)), 0)
		if roll < 0:
			return str(entry.get("item", FISHING_TRASH_ITEM))
	return FISHING_TRASH_ITEM

func _crab_pot_prompt_lines(target_cell: Vector2i) -> Array[String]:
	var lines: Array[String] = []
	var state: Dictionary = _get_crab_pot_state_at_current_location(target_cell)
	var pot_type := str(state.get("pot_type", CRAB_POT_TYPE_BASIC))
	var location_id := _crab_pot_location_id_for_current_location(target_cell)
	var ready_item := str(state.get("ready_item", ""))
	var ready_amount := int(state.get("ready_amount", 0))
	if not ready_item.is_empty() and ready_amount > 0:
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("收取蟹笼：%s x%d" % [_storage_item_name(ready_item), ready_amount], "Collect crab pot: %s x%d" % [_storage_item_name(ready_item), ready_amount])])
		lines.append(_crab_pot_ready_category_text(ready_item))
		var nearby_ready_count := _nearby_ready_crab_pot_cells(target_cell).size()
		if nearby_ready_count > 1:
			lines.append(_text("附近可一并收取：%d 个蟹笼" % nearby_ready_count, "Nearby batch collect: %d pots" % nearby_ready_count))
	elif bool(state.get("baited", false)):
		lines.append(_text("蟹笼：已放入%s，明天会有收获" % _crab_pot_bait_name(str(state.get("bait_id", FISH_BAIT))), "Crab pot: %s, check tomorrow" % _crab_pot_bait_name(str(state.get("bait_id", FISH_BAIT)))))
		lines.append(_crab_pot_expected_category_text(location_id, str(state.get("bait_id", FISH_BAIT))))
	else:
		var bait_id := _preferred_crab_pot_bait_id()
		var bait_name := _crab_pot_bait_name(bait_id) if not bait_id.is_empty() else _text("鱼饵", "bait")
		var nearby_empty_count := _nearby_empty_crab_pot_cells(target_cell).size()
		if _get_inventory_item_count(CRAB_POT_MAINTENANCE_KIT) > 0 and nearby_empty_count > 1:
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("使用维护包补饵附近 %d 个蟹笼" % mini(nearby_empty_count, CRAB_POT_MAINTENANCE_MAX_POTS), "Use maintenance kit for %d nearby pots" % mini(nearby_empty_count, CRAB_POT_MAINTENANCE_MAX_POTS))])
		else:
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("放入%s" % bait_name, "Add %s" % bait_name)])
		lines.append(_text("普通鱼饵 %d / 高级鱼饵 %d / 维护包 %d" % [_get_inventory_item_count(FISH_BAIT), _get_inventory_item_count(FISH_BAIT_ADVANCED), _get_inventory_item_count(CRAB_POT_MAINTENANCE_KIT)], "Basic bait %d / Advanced bait %d / Kit %d" % [_get_inventory_item_count(FISH_BAIT), _get_inventory_item_count(FISH_BAIT_ADVANCED), _get_inventory_item_count(CRAB_POT_MAINTENANCE_KIT)]))
		lines.append(_crab_pot_expected_category_text(location_id, bait_id))
	if pot_type == CRAB_POT_TYPE_REINFORCED:
		lines.append(_text("强化：垃圾率更低，45% 概率收获后保留鱼饵", "Reinforced: less trash, 45% chance to keep bait"))
	lines.append(_crab_pot_capacity_text(location_id))
	return lines

func _crab_pot_ready_category_text(item_id: String) -> String:
	if _is_crab_pot_catch_item(item_id):
		return _text("分类：小型水产，可出售或做料理", "Category: aquatic catch, sellable or cookable")
	if item_id == FISHING_TRASH_ITEM:
		return _text("分类：漂来垃圾", "Category: drift trash")
	return _text("分类：蟹笼收获", "Category: crab pot catch")

func _nearby_ready_crab_pot_cells(origin_cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell in _crab_pot_cells_for_current_location():
		if origin_cell.distance_to(cell) > float(CRAB_POT_BATCH_RADIUS):
			continue
		var state: Dictionary = _get_crab_pot_state_at_current_location(cell)
		if not str(state.get("ready_item", "")).is_empty() and int(state.get("ready_amount", 0)) > 0:
			cells.append(cell)
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := origin_cell.distance_squared_to(a)
		var db := origin_cell.distance_squared_to(b)
		if da == db:
			return a.y < b.y if a.x == b.x else a.x < b.x
		return da < db
	)
	return cells

func _nearby_empty_crab_pot_cells(origin_cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell in _crab_pot_cells_for_current_location():
		if origin_cell.distance_to(cell) > float(CRAB_POT_MAINTENANCE_RADIUS):
			continue
		var state: Dictionary = _get_crab_pot_state_at_current_location(cell)
		if bool(state.get("baited", false)):
			continue
		if not str(state.get("ready_item", "")).is_empty() or int(state.get("ready_amount", 0)) > 0:
			continue
		cells.append(cell)
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := origin_cell.distance_squared_to(a)
		var db := origin_cell.distance_squared_to(b)
		if da == db:
			return a.y < b.y if a.x == b.x else a.x < b.x
		return da < db
	)
	return cells

func _crab_pot_cells_for_current_location() -> Array[Vector2i]:
	if _is_on_farm():
		return farm_ground.get_crab_pot_cells()
	if _is_in_town() and town_map != null and town_map.has_method("get_crab_pot_cells"):
		return town_map.get_crab_pot_cells()
	return []

func _can_place_crab_pot_in_capacity(cell: Vector2i) -> bool:
	var location_id := _crab_pot_location_id_for_current_location(cell)
	return _crab_pot_count_for_location(location_id) < _crab_pot_capacity_for_location(location_id)

func _crab_pot_capacity_for_location(location_id: String) -> int:
	return int(CRAB_POT_CAPACITY_BY_LOCATION.get(location_id, 0))

func _crab_pot_count_for_location(location_id: String) -> int:
	var count := 0
	if location_id == FISH_LOCATION_FARM_POND:
		count += farm_ground.get_crab_pot_cells().size()
	if town_map != null and town_map.has_method("get_crab_pot_cells"):
		for cell: Vector2i in town_map.get_crab_pot_cells():
			if _town_crab_pot_location_id(cell) == location_id:
				count += 1
	return count

func _crab_pot_capacity_text(location_id: String) -> String:
	var capacity := _crab_pot_capacity_for_location(location_id)
	if capacity <= 0:
		return ""
	return _text(
		"当前水域蟹笼：%d/%d" % [_crab_pot_count_for_location(location_id), capacity],
		"Crab pots in this water: %d/%d" % [_crab_pot_count_for_location(location_id), capacity]
	)

func _crab_pot_capacity_short_text(location_id: String) -> String:
	var capacity := _crab_pot_capacity_for_location(location_id)
	if capacity <= 0:
		return ""
	return "%s %d/%d" % [_fishing_location_name(location_id), _crab_pot_count_for_location(location_id), capacity]

func _crab_pot_capacity_overview_lines() -> Array[String]:
	var locations: Array[String] = [FISH_LOCATION_FARM_POND, FISH_LOCATION_TOWN_POND, FISH_LOCATION_RIVER, FISH_LOCATION_BEACH]
	var parts: Array[String] = []
	for location_id in locations:
		var text := _crab_pot_capacity_short_text(location_id)
		if not text.is_empty():
			parts.append(text)
	var lines: Array[String] = []
	if parts.is_empty():
		return lines
	var first_line := parts.slice(0, mini(2, parts.size()))
	lines.append(_text("蟹笼规划：%s" % " / ".join(first_line), "Crab pot plan: %s" % " / ".join(first_line)))
	if parts.size() > 2:
		lines.append(" / ".join(parts.slice(2, parts.size())))
	return lines

func _crab_pot_capacity_block_text(location_id: String) -> String:
	var capacity := _crab_pot_capacity_for_location(location_id)
	return _text(
		"%s 蟹笼已满：%d/%d" % [_fishing_location_name(location_id), _crab_pot_count_for_location(location_id), capacity],
		"%s crab pot capacity full: %d/%d" % [_fishing_location_name(location_id), _crab_pot_count_for_location(location_id), capacity]
	)

func _open_crab_pot_harvest_summary_panel(collected_by_location: Dictionary, dropped_count: int, auto_baited_count: int, blocked_count: int) -> void:
	var lines: Array[String] = []
	var total_count := 0
	for location_id in _sorted_crab_pot_summary_locations(collected_by_location):
		var rewards: Dictionary = collected_by_location.get(location_id, {})
		var location_count := 0
		for item_id in rewards.keys():
			location_count += int(rewards[item_id])
		total_count += location_count
		lines.append("%s：%s" % [_fishing_location_name(location_id), _crab_pot_item_summary_text(rewards)])
	if auto_baited_count > 0:
		lines.append(_text("自动补饵：%d 个蟹笼" % auto_baited_count, "Auto-baited: %d pot(s)" % auto_baited_count))
	if dropped_count > 0:
		lines.append(_text("背包满掉落：%d 件" % dropped_count, "Dropped due to full bag: %d" % dropped_count))
	if blocked_count > 0:
		lines.append(_text("未收取：%d 个蟹笼背包已满" % blocked_count, "%d pot(s) left because bag is full" % blocked_count))
	reward_summary_panel.set_language(language)
	reward_summary_panel.open_panel({
		"title": _text("蟹笼收获", "Crab Pot Harvest"),
		"subtitle": _text("附近 %d 件收获" % total_count, "%d nearby catch(es)" % total_count),
		"rewards": lines,
	})
	status_message = _text("蟹笼收获：%d 件" % total_count, "Crab pot harvest: %d catch(es)" % total_count)

func _sorted_crab_pot_summary_locations(collected_by_location: Dictionary) -> Array[String]:
	var order := [FISH_LOCATION_FARM_POND, FISH_LOCATION_TOWN_POND, FISH_LOCATION_RIVER, FISH_LOCATION_BEACH]
	var result: Array[String] = []
	for location_id in order:
		if collected_by_location.has(location_id):
			result.append(location_id)
	for raw_location_id in collected_by_location.keys():
		var location_id := str(raw_location_id)
		if not result.has(location_id):
			result.append(location_id)
	return result

func _crab_pot_item_summary_text(rewards: Dictionary) -> String:
	var parts: Array[String] = []
	for item_id in _sorted_crab_pot_reward_items(rewards):
		var amount := int(rewards.get(item_id, 0))
		if amount > 0:
			parts.append("%s x%d" % [_storage_item_name(item_id), amount])
	return " / ".join(parts)

func _sorted_crab_pot_reward_items(rewards: Dictionary) -> Array[String]:
	var order := [CRAB_POT_RIVER_CRAB, CRAB_POT_SHRIMP, CRAB_POT_CLAM, CRAB_POT_CRAYFISH, FISHING_TRASH_ITEM]
	var result: Array[String] = []
	for item_id in order:
		if rewards.has(item_id):
			result.append(item_id)
	for raw_item_id in rewards.keys():
		var item_id := str(raw_item_id)
		if not result.has(item_id):
			result.append(item_id)
	return result

func _has_crab_pot_at_current_location(cell: Vector2i) -> bool:
	if _is_on_farm():
		return CRAB_POT_ITEM_IDS.has(farm_ground.get_placed_item_id(cell))
	if _is_in_town() and town_map != null and town_map.has_method("has_crab_pot"):
		return town_map.has_crab_pot(cell)
	return false

func _get_crab_pot_state_at_current_location(cell: Vector2i) -> Dictionary:
	if _is_on_farm():
		return farm_ground.get_crab_pot_state(cell)
	if _is_in_town() and town_map != null and town_map.has_method("get_crab_pot_state"):
		return town_map.get_crab_pot_state(cell)
	return {}

func _set_crab_pot_state_at_current_location(cell: Vector2i, state: Dictionary) -> void:
	if _is_on_farm():
		farm_ground.set_crab_pot_state(cell, state)
	elif _is_in_town() and town_map != null and town_map.has_method("set_crab_pot_state"):
		town_map.set_crab_pot_state(cell, state)

func _crab_pot_location_id_for_current_location(cell: Vector2i) -> String:
	if _is_in_town():
		return _town_crab_pot_location_id(cell)
	return FISH_LOCATION_FARM_POND

func _town_crab_pot_location_id(cell: Vector2i) -> String:
	if town_map == null:
		return FISH_LOCATION_TOWN_POND
	if town_map.has_method("is_river_cell") and town_map.is_river_cell(cell):
		return FISH_LOCATION_RIVER
	if town_map.has_method("is_beach_cell") and town_map.is_beach_cell(cell):
		return FISH_LOCATION_BEACH
	return FISH_LOCATION_TOWN_POND

func _preferred_crab_pot_bait_id() -> String:
	_normalize_equipped_fishing_bait()
	if not equipped_fishing_bait_id.is_empty() and _can_use_bait_for_crab_pot(equipped_fishing_bait_id):
		return equipped_fishing_bait_id
	return _available_crab_pot_bait_id(FISH_BAIT)

func _available_crab_pot_bait_id(preferred_bait_id: String) -> String:
	var candidates: Array[String] = []
	if not preferred_bait_id.is_empty():
		candidates.append(preferred_bait_id)
	if equipped_fishing_bait_id != preferred_bait_id:
		candidates.append(equipped_fishing_bait_id)
	for fallback_id in [FISH_BAIT, FISH_BAIT_ADVANCED]:
		if not candidates.has(fallback_id):
			candidates.append(fallback_id)
	for bait_id in candidates:
		if _can_use_bait_for_crab_pot(bait_id):
			return bait_id
	return ""

func _can_use_bait_for_crab_pot(bait_id: String) -> bool:
	return [FISH_BAIT, FISH_BAIT_ADVANCED].has(bait_id) and _get_inventory_item_count(bait_id) > 0 and _is_fishing_bait_unlocked(bait_id) and _is_fishing_bait_supported(bait_id)

func _crab_pot_bait_name(bait_id: String) -> String:
	match bait_id:
		FISH_BAIT_ADVANCED:
			return _storage_item_name(FISH_BAIT_ADVANCED)
		FISH_BAIT:
			return _storage_item_name(FISH_BAIT)
		_:
			return _text("鱼饵", "bait")

func _crab_pot_loot_table_for(location_id: String, bait_id: String, pot_type := CRAB_POT_TYPE_BASIC) -> Array[Dictionary]:
	var base_table: Array = CRAB_POT_LOOT_TABLES.get(location_id, CRAB_POT_LOOT_TABLES.get(FISH_LOCATION_FARM_POND, []))
	var table: Array[Dictionary] = []
	for entry in base_table:
		var entry_data: Dictionary = entry
		var item_id := str(entry_data.get("item", FISHING_TRASH_ITEM))
		var weight := maxi(int(entry_data.get("weight", 0)), 0)
		if pot_type == CRAB_POT_TYPE_REINFORCED:
			if item_id == FISHING_TRASH_ITEM:
				weight = maxi(roundi(float(weight) * 0.65), 1)
			elif _is_crab_pot_location_feature_item(location_id, item_id):
				weight = roundi(float(weight) * 1.18) + 2
		if bait_id == FISH_BAIT_ADVANCED:
			if item_id == FISHING_TRASH_ITEM:
				weight = maxi(roundi(float(weight) * 0.45), 1)
			elif _is_crab_pot_location_feature_item(location_id, item_id):
				weight = roundi(float(weight) * 1.35) + 3
			else:
				weight += 1
		table.append({"item": item_id, "weight": weight})
	return table

func _is_crab_pot_location_feature_item(location_id: String, item_id: String) -> bool:
	match location_id:
		FISH_LOCATION_RIVER:
			return [CRAB_POT_RIVER_CRAB, CRAB_POT_CRAYFISH].has(item_id)
		FISH_LOCATION_BEACH:
			return [CRAB_POT_SHRIMP, CRAB_POT_CLAM].has(item_id)
		FISH_LOCATION_TOWN_POND:
			return [CRAB_POT_CRAYFISH, CRAB_POT_SHRIMP].has(item_id)
		_:
			return [CRAB_POT_SHRIMP, CRAB_POT_CRAYFISH].has(item_id)

func _crab_pot_expected_category_text(location_id: String, bait_id: String) -> String:
	var prefix := _text("高级鱼饵提高特色水产、降低垃圾；", "Advanced bait boosts local catch and lowers trash; ") if bait_id == FISH_BAIT_ADVANCED else ""
	match location_id:
		FISH_LOCATION_RIVER:
			return prefix + _text("水域：河流，偏河蟹和淡水螯虾", "Water: river, favors crab and crayfish")
		FISH_LOCATION_BEACH:
			return prefix + _text("水域：海边，偏小虾和蚌壳", "Water: beach, favors shrimp and clam")
		FISH_LOCATION_TOWN_POND:
			return prefix + _text("水域：小镇池塘，产物较均衡", "Water: town pond, balanced catch")
		_:
			return prefix + _text("水域：农场水塘，垃圾率较高但稳定", "Water: farm pond, higher trash but steady")

func _stable_text_hash(text: String) -> int:
	var value := 0
	for index in range(text.length()):
		value = int((value * 31 + text.unicode_at(index)) % 1000003)
	return value

func _day_date_text(day: int) -> String:
	var safe_day := maxi(day, 1)
	var season_index := int(((safe_day - 1) / DAYS_PER_SEASON)) % SEASONS_ZH.size()
	var day_in_season := ((safe_day - 1) % DAYS_PER_SEASON) + 1
	return _text("%s %d日" % [SEASONS_ZH[season_index], day_in_season], "%s %d" % [SEASONS_EN[season_index], day_in_season])

func _legendary_fish_hint_text(fish_id: String) -> String:
	var parts: Array[String] = []
	parts.append(_fish_season_text(fish_id))
	parts.append(_fish_weather_text(fish_id))
	parts.append(_fish_time_text(fish_id))
	var min_level := int((FISH_DEFINITIONS.get(fish_id, {}) as Dictionary).get("min_level", 0))
	if min_level > 0:
		parts.append(_text("钓鱼 Lv.%d" % min_level, "Fishing Lv.%d" % min_level))
	return " / ".join(parts)

func _fish_quality_label(quality: String) -> String:
	match quality:
		QUALITY_SILVER:
			return _text("银星", "Silver")
		QUALITY_GOLD:
			return _text("金星", "Gold")
		_:
			return _text("普通", "Normal")

func _fish_category_id(fish_id: String) -> String:
	var fish_data: Dictionary = FISH_DEFINITIONS.get(_base_fish_id_for_item(fish_id), {})
	if bool(fish_data.get("legendary", false)):
		return "legendary"
	if bool(fish_data.get("rare", false)):
		return str(fish_data.get("category", "rare"))
	return str(fish_data.get("category", "common"))

func _fish_category_label(fish_id: String) -> String:
	match _fish_category_id(fish_id):
		"legendary":
			return _text("传说鱼", "Legendary")
		"rare":
			return _text("稀有鱼", "Rare")
		"weather":
			return _text("天气鱼", "Weather")
		"night":
			return _text("夜晚鱼", "Night")
		"seasonal":
			return _text("季节鱼", "Seasonal")
		_:
			return _text("常见鱼", "Common")

func _fish_season_text(fish_id: String) -> String:
	var fish_data: Dictionary = FISH_DEFINITIONS.get(fish_id, {})
	var season_names: Array[String] = []
	for season_index in (fish_data.get("seasons", []) as Array):
		season_names.append(_season_name(int(season_index)))
	return " / ".join(season_names)

func _fish_weather_text(fish_id: String) -> String:
	var weather_rule := str((FISH_DEFINITIONS.get(fish_id, {}) as Dictionary).get("weather", "any"))
	if weather_rule == "rain":
		return _text("雨天", "Rain")
	return _text("任意天气", "Any")

func _fish_time_text(fish_id: String) -> String:
	var fish_data: Dictionary = FISH_DEFINITIONS.get(fish_id, {})
	return "%s-%s" % [_format_minutes_as_time(int(fish_data.get("start", DAY_START_MINUTES))), _format_minutes_as_time(int(fish_data.get("end", DAY_END_MINUTES)))]

func _fish_location_text(fish_id: String) -> String:
	var locations := (FISH_DEFINITIONS.get(fish_id, {}) as Dictionary).get("locations", []) as Array
	var names: Array[String] = []
	for location_id in locations:
		match str(location_id):
			FISH_LOCATION_FARM_POND:
				names.append(_text("农场水塘", "Farm Pond"))
			FISH_LOCATION_TOWN_POND:
				names.append(_text("小镇池塘", "Town Pond"))
			FISH_LOCATION_RIVER:
				names.append(_text("小镇河流", "Town River"))
			FISH_LOCATION_BEACH:
				names.append(_text("海边浅滩", "Beach"))
			FISH_LOCATION_UNDERGROUND_LAKE:
				names.append(_text("矿洞地下湖", "Underground Lake"))
			_:
				names.append(str(location_id))
	return " / ".join(names)

func _fish_location_ids(fish_id: String) -> Array[String]:
	# 图鉴筛选只需要稳定水域 ID，显示名称仍由 _fish_location_text 统一处理。
	var result: Array[String] = []
	var locations := (FISH_DEFINITIONS.get(fish_id, {}) as Dictionary).get("locations", []) as Array
	for location_id in locations:
		result.append(str(location_id))
	return result

func _fish_research_clue_text(fish_id: String) -> String:
	var locations := _fish_location_ids(fish_id)
	if locations.has(FISH_LOCATION_RIVER) and _is_water_research_complete("river") and _is_research_signature_fish(FISH_LOCATION_RIVER, fish_id):
		return _text(
			"研究线索：雨天优先查小镇河流，留意中午后急流变化。",
			"Research clue: check the town river in rain, especially after midday current shifts."
		)
	if locations.has(FISH_LOCATION_BEACH) and _is_water_research_complete("beach") and _is_research_signature_fish(FISH_LOCATION_BEACH, fish_id):
		return _text(
			"研究线索：看海边潮线；夜潮更容易暴露高价值鱼影。",
			"Research clue: read the beach tide line; night tide reveals higher-value silhouettes."
		)
	if locations.has(FISH_LOCATION_UNDERGROUND_LAKE) and _is_water_research_complete("underground") and _is_research_signature_fish(FISH_LOCATION_UNDERGROUND_LAKE, fish_id):
		return _text(
			"研究线索：地下湖蓝绿浮漂微光越稳，越值得耐心守候。",
			"Research clue: a steadier blue-green cave bobber glow means the lake is worth patience."
		)
	return ""

func _fishing_spot_text(location_id: String) -> String:
	var fish_ids := _available_fish_ids(location_id)
	if fish_ids.is_empty():
		return _text("%s：现在鱼不活跃" % _fishing_location_name(location_id), "%s: no active fish" % _fishing_location_name(location_id))
	var focused_fish := _water_research_focused_fish_ids(location_id, fish_ids)
	if not focused_fish.is_empty():
		var focused_names: Array[String] = []
		for fish_id in focused_fish:
			focused_names.append(_fish_name(fish_id))
		return _text(
			"%s：研究重点 %s" % [_fishing_location_name(location_id), "、".join(focused_names)],
			"%s: research focus %s" % [_fishing_location_name(location_id), ", ".join(focused_names)]
		)
	var names: Array[String] = []
	for fish_id in fish_ids:
		names.append(_fish_name(fish_id))
	return _text("%s：可能钓到 %s" % [_fishing_location_name(location_id), "、".join(names)], "%s: possible %s" % [_fishing_location_name(location_id), ", ".join(names)])

func _fishing_intel_lines(location_id: String) -> Array[String]:
	var lines: Array[String] = []
	var focus := _fishing_intel_focus_line(location_id)
	if not focus.is_empty():
		lines.append(focus)
	var condition := _fishing_intel_condition_line(location_id)
	if not condition.is_empty():
		lines.append(condition)
	var known := _fishing_intel_known_fish_line(location_id)
	if not known.is_empty():
		lines.append(known)
	return lines

func _fishing_intel_focus_line(location_id: String) -> String:
	var fish_ids := _available_fish_ids(location_id)
	if fish_ids.is_empty():
		return ""
	var focused_fish := _water_research_focused_fish_ids(location_id, fish_ids)
	if focused_fish.is_empty():
		return _text("今日重点：先确认鱼表", "Focus: confirm the fish table")
	var names: Array[String] = []
	for fish_id in focused_fish:
		names.append(_fish_name(fish_id))
	return _text("今日重点：%s" % "、".join(names), "Focus: %s" % ", ".join(names))

func _fishing_intel_condition_line(location_id: String) -> String:
	var research_hint := _water_research_ecology_hint(location_id)
	if not research_hint.is_empty():
		return _text("条件线索：%s" % research_hint, "Condition clue: %s" % research_hint)
	match location_id:
		FISH_LOCATION_RIVER:
			return _text("条件线索：雨天和中午后更值得查河流。", "Condition clue: rain and midday current shifts matter here.")
		FISH_LOCATION_BEACH:
			return _text("条件线索：白天看潮线，夜晚查高价值鱼影。", "Condition clue: read tide lines by day; check high-value silhouettes at night.")
		FISH_LOCATION_UNDERGROUND_LAKE:
			return _text("条件线索：地下湖不看天气，主要看楼层和钓鱼等级。", "Condition clue: cave lakes ignore weather; floor and fishing level matter most.")
		_:
			return _text("条件线索：季节、天气和时间会改变鱼表。", "Condition clue: season, weather, and time change the table.")

func _fishing_intel_known_fish_line(location_id: String) -> String:
	var fish_ids := _available_fish_ids(location_id)
	if fish_ids.is_empty():
		return ""
	var known_names: Array[String] = []
	var unknown_count := 0
	for fish_id in fish_ids:
		if bool((fish_records.get(fish_id, {}) as Dictionary).get("caught", false)):
			known_names.append(_fish_name(fish_id))
		else:
			unknown_count += 1
	if known_names.is_empty():
		return _text("已知鱼表：尚未记录，当前有 %d 个未发现目标" % unknown_count, "Known table: no records yet, %d undiscovered target(s)" % unknown_count)
	var shown := known_names.slice(0, 3)
	var suffix := _text(" 等 +%d 未发现" % unknown_count, " +%d undiscovered" % unknown_count) if unknown_count > 0 else ""
	return _text("已知鱼表：%s%s" % ["、".join(shown), suffix], "Known table: %s%s" % [", ".join(shown), suffix])

func _water_research_focused_fish_ids(location_id: String, fish_ids: Array[String]) -> Array[String]:
	if not _is_water_research_complete(_water_research_id_for_location(location_id)):
		return []
	var scored: Array[Dictionary] = []
	for fish_id in fish_ids:
		var fish_data: Dictionary = FISH_DEFINITIONS.get(fish_id, {})
		var score := int(fish_data.get("price", 0))
		if bool(fish_data.get("legendary", false)):
			score += 500
		elif bool(fish_data.get("rare", false)):
			score += 180
		if not bool((fish_records.get(fish_id, {}) as Dictionary).get("caught", false)):
			score += 70
		if _is_research_signature_fish(location_id, fish_id):
			score += 120
		scored.append({"fish_id": fish_id, "score": score})
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("score", 0)) > int(b.get("score", 0))
	)
	var result: Array[String] = []
	for entry in scored.slice(0, mini(scored.size(), 3)):
		result.append(str(entry.get("fish_id", "")))
	return result

func _water_research_id_for_location(location_id: String) -> String:
	match location_id:
		FISH_LOCATION_RIVER:
			return "river"
		FISH_LOCATION_BEACH:
			return "beach"
		FISH_LOCATION_UNDERGROUND_LAKE:
			return "underground"
	return ""

func _is_research_signature_fish(location_id: String, fish_id: String) -> bool:
	match location_id:
		FISH_LOCATION_RIVER:
			return [FISH_CATFISH, FISH_RAINBOW_SHAD, FISH_STORM_PIKE, FISH_THUNDER_KING].has(fish_id)
		FISH_LOCATION_BEACH:
			return [FISH_TIDE_FLOUNDER, FISH_MOON_EEL, FISH_SUNSET_MARLIN].has(fish_id)
		FISH_LOCATION_UNDERGROUND_LAKE:
			return [FISH_LANTERN_FISH, FISH_OBSIDIAN_EEL, FISH_CAVE_GHOSTFISH].has(fish_id)
	return false

func _water_research_ecology_hint(location_id: String) -> String:
	match location_id:
		FISH_LOCATION_RIVER:
			if not _is_water_research_complete("river"):
				return ""
			if _is_rainy_day():
				return _text(
					"河流研究：雨天河段更适合追鲶鱼、暴雨梭鱼；春雨高等级可留意雷王鱼。",
					"River research: rain makes catfish and storm pike easier to track; high-level spring rain may reveal Thunder King."
				)
			return _text(
				"河流研究：晴天先补溪鳟、河鲑线索，雨天再追大型鱼。",
				"River research: clear days are good for brook trout and salmon clues; save big hunts for rain."
			)
		FISH_LOCATION_BEACH:
			if not _is_water_research_complete("beach"):
				return ""
			if game_minutes >= 19 * 60:
				return _text(
					"海边研究：夜潮更适合夜鳗、月影鳗和暮潮枪鱼。",
					"Beach research: night tide favors night eel, moon eel, and sunset marlin."
				)
			return _text(
				"海边研究：看潮线找海鲷、潮汐比目鱼；夏季正午可留意珊瑚鲷。",
				"Beach research: read the tide line for sea bream and tide flounder; summer noon may show coral snapper."
			)
		FISH_LOCATION_UNDERGROUND_LAKE:
			if not _is_water_research_complete("underground"):
				return ""
			return _text(
				"地下湖研究：浮漂会泛起蓝绿微光，留意灯笼鱼、黑曜鳗和洞湖幽灵鱼。",
				"Underground research: the bobber glows blue-green near lantern fish, obsidian eel, and cave ghostfish."
			)
	return ""

func _fishing_location_name(location_id: String) -> String:
	match location_id:
		FISH_LOCATION_FARM_POND:
			return _text("农场水塘", "Farm Pond")
		FISH_LOCATION_TOWN_POND:
			return _text("小镇池塘", "Town Pond")
		FISH_LOCATION_RIVER:
			return _text("小镇河流", "Town River")
		FISH_LOCATION_BEACH:
			return _text("海边浅滩", "Beach")
		FISH_LOCATION_UNDERGROUND_LAKE:
			return _text("矿洞地下湖", "Underground Lake")
		_:
			return _text("钓点", "Fishing Spot")

func _fishing_feedback_kind(base_kind: String, location_id: String) -> String:
	# 不同水域共用钓鱼逻辑，但用不同反馈类型驱动音色和飘字颜色。
	if base_kind != "fishing_cast" and base_kind != "fishing_bite":
		return base_kind
	match location_id:
		FISH_LOCATION_RIVER:
			return "%s_river" % base_kind
		FISH_LOCATION_BEACH:
			return "%s_beach" % base_kind
		FISH_LOCATION_UNDERGROUND_LAKE:
			return "%s_cave" % base_kind if _is_water_research_complete("underground") else "%s_river" % base_kind
		FISH_LOCATION_TOWN_POND:
			return "%s_pond" % base_kind
		_:
			return base_kind

func _fishing_cast_feedback_text(location_id: String) -> String:
	match location_id:
		FISH_LOCATION_RIVER:
			return _text("顺流抛竿", "Cast into current")
		FISH_LOCATION_BEACH:
			return _text("抛向浪线", "Cast into surf")
		FISH_LOCATION_UNDERGROUND_LAKE:
			return _text("抛入地下湖", "Cast into underground lake")
		FISH_LOCATION_TOWN_POND:
			return _text("池塘抛竿", "Pond cast")
		_:
			return _text("抛竿", "Cast")

func _fishing_bite_feedback_text(location_id: String) -> String:
	match location_id:
		FISH_LOCATION_RIVER:
			return _text("急流咬钩！", "Current bite!")
		FISH_LOCATION_BEACH:
			return _text("浪里咬钩！", "Surf bite!")
		FISH_LOCATION_UNDERGROUND_LAKE:
			return _text("地下湖咬钩！", "Cave lake bite!")
		FISH_LOCATION_TOWN_POND:
			return _text("池塘咬钩！", "Pond bite!")
		_:
			return _text("咬钩！", "Bite!")

func _play_fishing_feedback(kind: String, cell: Vector2i, text: String) -> void:
	if _is_in_mine():
		_play_mine_cell_feedback(kind, cell, text)
	elif _is_in_town():
		feedback_layer.play_feedback(kind, _world_to_screen_position(town_map.cell_to_world_center(cell)), text)
	else:
		_play_cell_feedback(kind, cell, text)

func _player_cell_for_current_location() -> Vector2i:
	if _is_in_mine():
		return mine_map.world_to_cell(_get_player_foot_position())
	if _is_in_forest_cave():
		return forest_cave_map.world_to_cell(_get_player_foot_position())
	if _is_in_forest():
		return forest_map.world_to_cell(_get_player_foot_position())
	if _is_at_beach():
		return beach_map.world_to_cell(_get_player_foot_position())
	if _is_in_town():
		return town_map.world_to_cell(_get_player_foot_position())
	return farm_ground.world_to_cell(_get_player_foot_position())

func _on_player_deposit_requested(world_position: Vector2, facing_direction: Vector2) -> void:
	if not _is_on_farm():
		return

	var target_cell := _get_target_cell(world_position, facing_direction)
	if not farm_ground.is_sell_box_cell(target_cell):
		return
	var sell_item := _get_next_sellable_crop_item()
	var crop_id := str(sell_item.get("crop_id", ""))
	var quality := str(sell_item.get("quality", QUALITY_NORMAL))
	if crop_id.is_empty():
		if _try_deposit_artisan_product(target_cell):
			return
		if _try_deposit_animal_product(target_cell):
			return
		if _try_deposit_fish(target_cell):
			return
		status_message = _text("没有可出售的作物、鱼或蛋", "No crops or eggs to sell")
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return

	_remove_crop_item(crop_id, quality, 1)
	_add_sell_box_crop(crop_id, quality, 1)
	_play_cell_feedback("coin", target_cell, _text("放入出售箱：%s" % _crop_quality_item_name(crop_id, quality), "Deposited: %s" % _crop_quality_item_name(crop_id, quality)))
	_update_hud()

# 鸡舍/牛棚的建筑、购买、喂食和面板都从同一交互点触发。
func _use_coop() -> void:
	if not _is_on_farm():
		return

	var coop_cell := FarmGround.COOP_CELL
	if not coop_built:
		_try_build_coop(coop_cell)
		return
	_enter_interior(INTERIOR_COOP_ID)

func _use_barn() -> void:
	if not _is_on_farm():
		return
	var barn_cell := FarmGround.BARN_CELL
	if not barn_built:
		_try_build_barn(barn_cell)
		return
	_enter_interior(INTERIOR_BARN_ID)

func _use_greenhouse_marker() -> void:
	var greenhouse_text := _text(
		"%s温室：%s 地块可全年种植，作物不会因换季枯萎。" % [_text("高级", "Advanced") if _greenhouse_advanced_unlocked() else _text("小型", "Small"), _greenhouse_plot_size_text()],
		"%s greenhouse: %s plot grows year-round and crops will not wither at season change." % ["Advanced" if _greenhouse_advanced_unlocked() else "Small", _greenhouse_plot_size_text()]
	)
	if _greenhouse_advanced_unlocked():
		greenhouse_text = "%s %s" % [greenhouse_text, _text("种子商店已进货星果种子。", "The seed shop now stocks starfruit seeds.")]
	if _has_community_unlock("phase2_greenhouse_exports"):
		greenhouse_text = "%s %s" % [greenhouse_text, _text("旧会馆出口记录让星果种子每日进货额外 +2。", "Old Hall export notes add +2 starfruit seed stock each day.")]
	status_message = "%s %s" % [greenhouse_text, _greenhouse_auto_water_status_text()]
	_play_cell_feedback("save", FarmGround.GREENHOUSE_MARKER_CELL, status_message)
	_update_hud()

func _try_build_barn(barn_cell: Vector2i) -> bool:
	if not _can_afford_barn_build():
		status_message = _text(
			"建牛棚需要 %d 金币、木材 x%d、石头 x%d" % [int(BARN_BUILD_COST["gold"]), int(BARN_BUILD_COST["wood"]), int(BARN_BUILD_COST["stone"])],
			"Barn needs %dG, Wood x%d, Stone x%d" % [int(BARN_BUILD_COST["gold"]), int(BARN_BUILD_COST["wood"]), int(BARN_BUILD_COST["stone"])]
		)
		_play_cell_feedback("error", barn_cell, status_message)
		_update_hud()
		return false
	gold -= int(BARN_BUILD_COST["gold"])
	wood -= int(BARN_BUILD_COST["wood"])
	stone -= int(BARN_BUILD_COST["stone"])
	barn_built = true
	status_message = _text("牛棚建好了，可以购买奶牛了", "Barn built. You can buy cows now")
	_play_cell_feedback("save", barn_cell, status_message)
	_refresh_chicken_nodes()
	_update_hud()
	return true

func _can_afford_barn_build() -> bool:
	return AnimalService.can_afford(BARN_BUILD_COST, _animal_resource_counts())

func _try_build_coop(coop_cell: Vector2i) -> bool:
	if not _can_afford_coop_build():
		status_message = _text(
			"建鸡舍需要 %d 金币、木材 x%d、石头 x%d" % [int(COOP_BUILD_COST["gold"]), int(COOP_BUILD_COST["wood"]), int(COOP_BUILD_COST["stone"])],
			"Coop needs %dG, Wood x%d, Stone x%d" % [int(COOP_BUILD_COST["gold"]), int(COOP_BUILD_COST["wood"]), int(COOP_BUILD_COST["stone"])]
		)
		_play_cell_feedback("error", coop_cell, status_message)
		_update_hud()
		return false
	gold -= int(COOP_BUILD_COST["gold"])
	wood -= int(COOP_BUILD_COST["wood"])
	stone -= int(COOP_BUILD_COST["stone"])
	coop_built = true
	status_message = _text("鸡舍建好了，可以购买小鸡了", "Coop built. You can buy chicks now")
	_play_cell_feedback("save", coop_cell, status_message)
	_refresh_chicken_nodes()
	_update_hud()
	return true

func _can_afford_coop_build() -> bool:
	return AnimalService.can_afford(COOP_BUILD_COST, _animal_resource_counts())

func _buy_chicken(coop_cell: Vector2i) -> bool:
	if _coop_animal_count() >= _coop_capacity():
		status_message = _text("鸡舍已经住满了", "The coop is full")
		_play_cell_feedback("error", coop_cell, status_message)
		_update_hud()
		return false
	if gold < CHICKEN_BUY_COST:
		status_message = _text("购买小鸡需要 %d 金币" % CHICKEN_BUY_COST, "A chick costs %dG" % CHICKEN_BUY_COST)
		_play_cell_feedback("error", coop_cell, status_message)
		_update_hud()
		return false
	gold -= CHICKEN_BUY_COST
	chicken_count += 1
	_ensure_chicken_state()
	status_message = _text("购买小鸡：%d/%d" % [_coop_animal_count(), _coop_capacity()], "Bought chick: %d/%d" % [_coop_animal_count(), _coop_capacity()])
	_play_cell_feedback("coin", coop_cell, status_message)
	_refresh_chicken_nodes()
	_refresh_interior_animal_nodes()
	_update_hud()
	return true

func _buy_duck(coop_cell: Vector2i) -> bool:
	if _coop_animal_count() >= _coop_capacity():
		status_message = _text("鸡舍已经住满了", "The coop is full")
		_play_cell_feedback("error", coop_cell, status_message)
		_update_hud()
		return false
	if gold < DUCK_BUY_COST:
		status_message = _text("购买鸭子需要 %d 金币" % DUCK_BUY_COST, "A duck costs %dG" % DUCK_BUY_COST)
		_play_cell_feedback("error", coop_cell, status_message)
		_update_hud()
		return false
	gold -= DUCK_BUY_COST
	duck_count += 1
	_ensure_chicken_state()
	status_message = _text("购买鸭子：%d/%d" % [_coop_animal_count(), _coop_capacity()], "Bought duck: %d/%d" % [_coop_animal_count(), _coop_capacity()])
	_play_cell_feedback("coin", coop_cell, status_message)
	_refresh_chicken_nodes()
	_refresh_interior_animal_nodes()
	_update_hud()
	return true

func _buy_cow(barn_cell: Vector2i) -> bool:
	if _barn_animal_count() >= _barn_capacity():
		status_message = _text("牛棚已经住满了", "The barn is full")
		_play_cell_feedback("error", barn_cell, status_message)
		_update_hud()
		return false
	if gold < COW_BUY_COST:
		status_message = _text("购买奶牛需要 %d 金币" % COW_BUY_COST, "A cow costs %dG" % COW_BUY_COST)
		_play_cell_feedback("error", barn_cell, status_message)
		_update_hud()
		return false
	gold -= COW_BUY_COST
	cow_count += 1
	_ensure_barn_state()
	status_message = _text("购买奶牛：%d/%d" % [_barn_animal_count(), _barn_capacity()], "Bought cow: %d/%d" % [_barn_animal_count(), _barn_capacity()])
	_play_cell_feedback("coin", barn_cell, status_message)
	_refresh_chicken_nodes()
	_refresh_interior_animal_nodes()
	_update_hud()
	return true

func _buy_goat_or_sheep(barn_cell: Vector2i) -> bool:
	if barn_level < BARN_SMALL_ANIMAL_UNLOCK_LEVEL:
		status_message = _text("升级牛棚到 Lv.2 后解锁山羊和绵羊", "Upgrade barn to Lv.2 to unlock goats and sheep")
		_play_cell_feedback("error", barn_cell, status_message)
		_update_hud()
		return false
	if _barn_animal_count() >= _barn_capacity():
		status_message = _text("牛棚已经住满了", "The barn is full")
		_play_cell_feedback("error", barn_cell, status_message)
		_update_hud()
		return false
	var buy_type := _next_small_barn_animal_type()
	var cost := GOAT_BUY_COST if buy_type == "goat" else SHEEP_BUY_COST
	if gold < cost:
		status_message = _text("购买%s需要 %d 金币" % [_barn_animal_type_name(buy_type), cost], "A %s costs %dG" % [_barn_animal_type_name(buy_type), cost])
		_play_cell_feedback("error", barn_cell, status_message)
		_update_hud()
		return false
	gold -= cost
	if buy_type == "goat":
		goat_count += 1
	else:
		sheep_count += 1
	_ensure_barn_state()
	status_message = _text("购买%s：%d/%d" % [_barn_animal_type_name(buy_type), _barn_animal_count(), _barn_capacity()], "Bought %s: %d/%d" % [_barn_animal_type_name(buy_type), _barn_animal_count(), _barn_capacity()])
	_play_cell_feedback("coin", barn_cell, status_message)
	_refresh_chicken_nodes()
	_refresh_interior_animal_nodes()
	_update_hud()
	return true

func _try_upgrade_coop(coop_cell: Vector2i) -> bool:
	if not coop_built:
		return false
	var next_level := coop_level + 1
	if next_level > COOP_MAX_LEVEL:
		status_message = _text("鸡舍已经满级了", "The coop is already max level")
		_play_cell_feedback("save", coop_cell, status_message)
		_update_hud()
		return false
	var cost := _coop_upgrade_cost(next_level)
	if not _can_afford_coop_upgrade(cost):
		status_message = _text("升级鸡舍需要：%s" % _format_resource_cost(cost), "Coop upgrade needs: %s" % _format_resource_cost(cost))
		_play_cell_feedback("error", coop_cell, status_message)
		_update_hud()
		return false
	_spend_coop_upgrade_cost(cost)
	coop_level = next_level
	_ensure_chicken_state()
	status_message = _text("鸡舍升级到 Lv.%d，容量 %d" % [coop_level, _coop_capacity()], "Coop upgraded to Lv.%d, capacity %d" % [coop_level, _coop_capacity()])
	if coop_level >= COOP_AUTO_FEED_LEVEL:
		status_message += _text("，自动喂食槽已解锁", ", auto-feeder unlocked")
	_play_cell_feedback("save", coop_cell, status_message)
	_refresh_chicken_nodes()
	_update_hud()
	return true

func _try_upgrade_barn(barn_cell: Vector2i) -> bool:
	if not barn_built:
		return false
	var next_level := barn_level + 1
	if next_level > BARN_MAX_LEVEL:
		status_message = _text("牛棚已经满级", "The barn is already max level")
		_play_cell_feedback("save", barn_cell, status_message)
		_update_hud()
		return false
	var cost := _barn_upgrade_cost(next_level)
	if not _can_afford_barn_upgrade(cost):
		status_message = _text("升级牛棚需要：%s" % _format_resource_cost(cost), "Barn upgrade needs: %s" % _format_resource_cost(cost))
		_play_cell_feedback("error", barn_cell, status_message)
		_update_hud()
		return false
	_spend_barn_upgrade_cost(cost)
	barn_level = next_level
	_ensure_barn_state()
	status_message = _text("牛棚升级到 Lv.%d，容量 %d" % [barn_level, _barn_capacity()], "Barn upgraded to Lv.%d, capacity %d" % [barn_level, _barn_capacity()])
	if barn_level >= BARN_AUTO_FEED_LEVEL:
		status_message += _text("，自动喂食槽已解锁", ", auto-feeder unlocked")
	_play_cell_feedback("save", barn_cell, status_message)
	_refresh_chicken_nodes()
	_update_hud()
	return true
func _coop_capacity() -> int:
	return AnimalService.level_value(coop_level, COOP_MAX_LEVEL, COOP_LEVEL_CAPACITY, 4)

func _coop_animal_count() -> int:
	return AnimalService.total_count([chicken_count, duck_count])

func _coop_feed_capacity() -> int:
	return AnimalService.level_value(coop_level, COOP_MAX_LEVEL, COOP_FEED_CAPACITY, 12)

func _barn_capacity() -> int:
	return AnimalService.level_value(barn_level, BARN_MAX_LEVEL, BARN_LEVEL_CAPACITY, 4)

func _barn_animal_count() -> int:
	return AnimalService.total_count([cow_count, goat_count, sheep_count])

func _barn_feed_capacity() -> int:
	return AnimalService.level_value(barn_level, BARN_MAX_LEVEL, BARN_FEED_CAPACITY, 18)

func _barn_upgrade_cost(next_level: int) -> Dictionary:
	return AnimalService.upgrade_cost(BARN_UPGRADE_COSTS, next_level)

func _can_afford_barn_upgrade(cost: Dictionary) -> bool:
	return AnimalService.can_afford(cost, _animal_resource_counts())

func _spend_barn_upgrade_cost(cost: Dictionary) -> void:
	gold -= int(cost.get("gold", 0))
	wood -= int(cost.get("wood", 0))
	stone -= int(cost.get("stone", 0))
	iron_ore -= int(cost.get("iron_ore", 0))

func _barn_mood_loss_reduction() -> int:
	return AnimalService.level_value(barn_level, BARN_MAX_LEVEL, BARN_MOOD_LOSS_REDUCTION, 0)

func _coop_upgrade_cost(next_level: int) -> Dictionary:
	return AnimalService.upgrade_cost(COOP_UPGRADE_COSTS, next_level)

func _can_afford_coop_upgrade(cost: Dictionary) -> bool:
	return AnimalService.can_afford(cost, _animal_resource_counts())

func _spend_coop_upgrade_cost(cost: Dictionary) -> void:
	gold -= int(cost.get("gold", 0))
	wood -= int(cost.get("wood", 0))
	stone -= int(cost.get("stone", 0))
	copper_ore -= int(cost.get("copper_ore", 0))

func _coop_mood_loss_reduction() -> int:
	return AnimalService.level_value(coop_level, COOP_MAX_LEVEL, COOP_MOOD_LOSS_REDUCTION, 0)

func _animal_resource_counts() -> Dictionary:
	return {
		"gold": gold,
		"wood": wood,
		"stone": stone,
		"copper_ore": copper_ore,
		"iron_ore": iron_ore,
	}

func _format_resource_cost(cost: Dictionary) -> String:
	var parts: Array[String] = []
	if int(cost.get("gold", 0)) > 0:
		parts.append(_text("%d 金币" % int(cost["gold"]), "%dG" % int(cost["gold"])))
	if int(cost.get("wood", 0)) > 0:
		parts.append(_text("木材 x%d" % int(cost["wood"]), "Wood x%d" % int(cost["wood"])))
	if int(cost.get("stone", 0)) > 0:
		parts.append(_text("石头 x%d" % int(cost["stone"]), "Stone x%d" % int(cost["stone"])))
	if int(cost.get("copper_ore", 0)) > 0:
		parts.append(_text("铜矿 x%d" % int(cost["copper_ore"]), "Copper Ore x%d" % int(cost["copper_ore"])))
	if int(cost.get("iron_ore", 0)) > 0:
		parts.append(_text("铁矿 x%d" % int(cost["iron_ore"]), "Iron Ore x%d" % int(cost["iron_ore"])))
	return "，".join(parts) if language == "zh" else ", ".join(parts)

func _stock_coop_feed(coop_cell: Vector2i) -> bool:
	_ensure_chicken_state()
	var available := _get_inventory_item_count(CHICKEN_FEED_ITEM_ID)
	var stock_amount := AnimalService.stock_amount(_coop_feed_capacity(), coop_feed_stock, available)
	if stock_amount <= 0:
		status_message = _text("草料槽已满，或背包没有纤维", "Feed bin is full, or no Fiber in bag")
		_play_cell_feedback("error", coop_cell, status_message)
		_update_hud()
		return false
	_remove_inventory_item(CHICKEN_FEED_ITEM_ID, stock_amount)
	coop_feed_stock += stock_amount
	status_message = _text("补充草料：%d/%d" % [coop_feed_stock, _coop_feed_capacity()], "Stocked feed: %d/%d" % [coop_feed_stock, _coop_feed_capacity()])
	_play_cell_feedback("action", coop_cell, status_message)
	_update_hud()
	return true

func _stock_barn_feed(barn_cell: Vector2i) -> bool:
	_ensure_barn_state()
	var available := _get_inventory_item_count(CHICKEN_FEED_ITEM_ID)
	var stock_amount := AnimalService.stock_amount(_barn_feed_capacity(), barn_feed_stock, available)
	if stock_amount <= 0:
		status_message = _text("牛棚草料槽已满，或背包没有纤维", "Barn feed bin is full, or no Fiber in bag")
		_play_cell_feedback("error", barn_cell, status_message)
		_update_hud()
		return false
	_remove_inventory_item(CHICKEN_FEED_ITEM_ID, stock_amount)
	barn_feed_stock += stock_amount
	status_message = _text("补充牛棚草料：%d/%d" % [barn_feed_stock, _barn_feed_capacity()], "Stocked barn feed: %d/%d" % [barn_feed_stock, _barn_feed_capacity()])
	_play_cell_feedback("action", barn_cell, status_message)
	_update_hud()
	return true

func _feed_chickens(coop_cell: Vector2i) -> bool:
	var feed_count := AnimalService.feed_amount(_coop_animal_count(), _coop_fed_today_count(), coop_feed_stock)
	if feed_count <= 0:
		status_message = _text("草料槽没有草料：先用纤维补充", "Feed bin is empty: stock it with Fiber first")
		_play_cell_feedback("error", coop_cell, status_message)
		_update_hud()
		return false
	coop_feed_stock -= feed_count
	_apply_feed_to_animals(feed_count)
	status_message = _text("喂食：%d/%d，草料 %d/%d" % [_coop_fed_today_count(), _coop_animal_count(), coop_feed_stock, _coop_feed_capacity()], "Fed animals: %d/%d, feed %d/%d" % [_coop_fed_today_count(), _coop_animal_count(), coop_feed_stock, _coop_feed_capacity()])
	_play_cell_feedback("action", coop_cell, status_message)
	_refresh_chicken_nodes()
	_update_hud()
	return true

func _feed_cows(barn_cell: Vector2i) -> bool:
	_ensure_barn_state()
	var feed_count := AnimalService.feed_amount(_barn_animal_count(), _barn_fed_today_count(), barn_feed_stock)
	if feed_count <= 0:
		status_message = _text("牛棚草料槽没有草料：先用纤维补充", "Barn feed bin is empty: stock it with Fiber first")
		_play_cell_feedback("error", barn_cell, status_message)
		_update_hud()
		return false
	barn_feed_stock -= feed_count
	_apply_feed_to_cows(feed_count)
	status_message = _text("喂牛棚动物：%d/%d，草料 %d/%d" % [_barn_fed_today_count(), _barn_animal_count(), barn_feed_stock, _barn_feed_capacity()], "Fed barn animals: %d/%d, feed %d/%d" % [_barn_fed_today_count(), _barn_animal_count(), barn_feed_stock, _barn_feed_capacity()])
	_play_cell_feedback("action", barn_cell, status_message)
	_refresh_chicken_nodes()
	_update_hud()
	return true

func _apply_feed_to_animals(feed_count: int) -> void:
	var remaining := feed_count
	for chicken_index in range(chicken_count):
		if remaining <= 0:
			return
		if _is_chicken_fed(chicken_index):
			continue
		_set_chicken_mood(chicken_index, _chicken_mood(chicken_index) + CHICKEN_FEED_MOOD_GAIN)
		chickens_fed_today = maxi(chickens_fed_today, chicken_index + 1)
		remaining -= 1
	for duck_index in range(duck_count):
		if remaining <= 0:
			return
		if _is_duck_fed(duck_index):
			continue
		_set_duck_mood(duck_index, _duck_mood(duck_index) + CHICKEN_FEED_MOOD_GAIN)
		ducks_fed_today = maxi(ducks_fed_today, duck_index + 1)
		remaining -= 1

func _apply_feed_to_cows(feed_count: int) -> void:
	var remaining := feed_count
	for cow_index in range(cow_count):
		if remaining <= 0:
			return
		if _is_cow_fed(cow_index):
			continue
		_set_cow_mood(cow_index, _cow_mood(cow_index) + CHICKEN_FEED_MOOD_GAIN)
		cows_fed_today = maxi(cows_fed_today, cow_index + 1)
		remaining -= 1
	for goat_index in range(goat_count):
		if remaining <= 0:
			return
		if _is_goat_fed(goat_index):
			continue
		_set_goat_mood(goat_index, _goat_mood(goat_index) + CHICKEN_FEED_MOOD_GAIN)
		goats_fed_today = maxi(goats_fed_today, goat_index + 1)
		remaining -= 1
	for sheep_index in range(sheep_count):
		if remaining <= 0:
			return
		if _is_sheep_fed(sheep_index):
			continue
		_set_sheep_mood(sheep_index, _sheep_mood(sheep_index) + CHICKEN_FEED_MOOD_GAIN)
		sheep_fed_today = maxi(sheep_fed_today, sheep_index + 1)
		remaining -= 1

func _advance_animals_day() -> int:
	_ensure_chicken_state()
	_ensure_barn_state()
	last_animal_egg_rewards.clear()
	if (not coop_built or _coop_animal_count() <= 0) and (not barn_built or _barn_animal_count() <= 0):
		chickens_fed_today = 0
		ducks_fed_today = 0
		cows_fed_today = 0
		goats_fed_today = 0
		sheep_fed_today = 0
		chickens_petted_today.clear()
		ducks_petted_today.clear()
		cows_petted_today.clear()
		goats_petted_today.clear()
		sheep_petted_today.clear()
		chickens_grazed_today.clear()
		ducks_grazed_today.clear()
		cows_grazed_today.clear()
		goats_grazed_today.clear()
		sheep_grazed_today.clear()
		_refresh_chicken_nodes()
		return 0
	var egg_amount := 0
	var egg_rewards := {}
	var mood_loss_reduction := _coop_mood_loss_reduction()
	if coop_built:
		for index in range(chicken_count):
			var was_fed := _is_chicken_fed(index)
			var was_petted := _was_chicken_petted(index)
			var outcome := _animal_daily_outcome("coop", index, coop_level, _chicken_mood(index), was_fed, was_petted, mood_loss_reduction)
			if bool(outcome.get("produces", false)):
				egg_amount += 1
				var egg_quality := str(outcome.get("quality", QUALITY_NORMAL))
				var egg_item_id := _egg_item_id_for_quality(egg_quality)
				egg_rewards[egg_item_id] = int(egg_rewards.get(egg_item_id, 0)) + 1
			_set_chicken_mood(index, int(outcome.get("next_mood", _chicken_mood(index))))
		for index in range(duck_count):
			var was_fed := _is_duck_fed(index)
			var was_petted := _was_duck_petted(index)
			var outcome := _animal_daily_outcome("coop", chicken_count + index, coop_level, _duck_mood(index), was_fed, was_petted, mood_loss_reduction)
			if bool(outcome.get("produces", false)):
				egg_amount += 1
				var duck_quality := str(outcome.get("quality", QUALITY_NORMAL))
				var duck_item_id := _duck_egg_item_id_for_quality(duck_quality)
				egg_rewards[duck_item_id] = int(egg_rewards.get(duck_item_id, 0)) + 1
			_set_duck_mood(index, int(outcome.get("next_mood", _duck_mood(index))))
	var barn_mood_loss_reduction := _barn_mood_loss_reduction()
	if barn_built:
		for index in range(cow_count):
			var was_fed := _is_cow_fed(index)
			var was_petted := _was_cow_petted(index)
			var outcome := _animal_daily_outcome("barn", index, barn_level, _cow_mood(index), was_fed, was_petted, barn_mood_loss_reduction)
			if bool(outcome.get("produces", false)):
				egg_amount += 1
				var milk_quality := str(outcome.get("quality", QUALITY_NORMAL))
				var milk_item_id := _milk_item_id_for_quality(milk_quality)
				egg_rewards[milk_item_id] = int(egg_rewards.get(milk_item_id, 0)) + 1
			_set_cow_mood(index, int(outcome.get("next_mood", _cow_mood(index))))
		for index in range(goat_count):
			var was_fed := _is_goat_fed(index)
			var was_petted := _was_goat_petted(index)
			var outcome := _animal_daily_outcome("barn", cow_count + index, barn_level, _goat_mood(index), was_fed, was_petted, barn_mood_loss_reduction)
			if bool(outcome.get("produces", false)):
				egg_amount += 1
				var goat_quality := str(outcome.get("quality", QUALITY_NORMAL))
				var goat_item_id := _goat_milk_item_id_for_quality(goat_quality)
				egg_rewards[goat_item_id] = int(egg_rewards.get(goat_item_id, 0)) + 1
			_set_goat_mood(index, int(outcome.get("next_mood", _goat_mood(index))))
		for index in range(sheep_count):
			var was_fed := _is_sheep_fed(index)
			var was_petted := _was_sheep_petted(index)
			var outcome := _animal_daily_outcome("barn", cow_count + goat_count + index, barn_level, _sheep_mood(index), was_fed, was_petted, barn_mood_loss_reduction)
			if bool(outcome.get("produces", false)):
				egg_amount += 1
				var wool_quality := str(outcome.get("quality", QUALITY_NORMAL))
				var wool_item_id := _wool_item_id_for_quality(wool_quality)
				egg_rewards[wool_item_id] = int(egg_rewards.get(wool_item_id, 0)) + 1
			_set_sheep_mood(index, int(outcome.get("next_mood", _sheep_mood(index))))
	chickens_fed_today = 0
	ducks_fed_today = 0
	cows_fed_today = 0
	goats_fed_today = 0
	sheep_fed_today = 0
	chickens_petted_today.clear()
	ducks_petted_today.clear()
	cows_petted_today.clear()
	goats_petted_today.clear()
	sheep_petted_today.clear()
	chickens_grazed_today.clear()
	ducks_grazed_today.clear()
	cows_grazed_today.clear()
	goats_grazed_today.clear()
	sheep_grazed_today.clear()
	_apply_coop_auto_feed()
	_apply_barn_auto_feed()
	if egg_amount <= 0:
		_refresh_chicken_nodes()
		return 0
	# 睡觉后产物优先进背包，空间不足时掉在对应建筑旁，避免凭空消失。
	for item_id in egg_rewards.keys():
		var amount := int(egg_rewards[item_id])
		var drop_cell := FarmGround.BARN_CELL + Vector2i(0, 1) if _is_barn_product_item(str(item_id)) else FarmGround.COOP_CELL + Vector2i(0, 1)
		if _can_add_inventory_item(str(item_id), amount):
			_add_inventory_item(str(item_id), amount)
		else:
			_drop_item_at_cell(drop_cell, str(item_id), amount)
	last_animal_egg_rewards = egg_rewards.duplicate(true)
	_refresh_chicken_nodes()
	return egg_amount

func _animal_daily_outcome(profile: String, animal_index: int, building_level: int, mood: int, was_fed: bool, was_petted: bool, mood_loss_reduction: int) -> Dictionary:
	return AnimalService.daily_outcome(
		profile,
		current_day,
		animal_index,
		building_level,
		mood,
		was_fed,
		was_petted,
		mood_loss_reduction,
		CHICKEN_EGG_MOOD_THRESHOLD,
		CHICKEN_UNFED_MOOD_LOSS,
		CHICKEN_UNPETTED_MOOD_LOSS,
		QUALITY_NORMAL,
		QUALITY_SILVER,
		QUALITY_GOLD
	)

func _roll_egg_quality(chicken_index: int, was_fed: bool, was_petted: bool, source_mood := -1) -> String:
	var mood := _chicken_mood(chicken_index) if source_mood < 0 else source_mood
	return AnimalService.roll_product_quality("coop", current_day, chicken_index, coop_level, mood, was_fed, was_petted, QUALITY_NORMAL, QUALITY_SILVER, QUALITY_GOLD)

func _roll_barn_product_quality(cow_index: int, was_fed: bool, was_petted: bool, source_mood := -1) -> String:
	var mood := _cow_mood(cow_index) if source_mood < 0 else source_mood
	return AnimalService.roll_product_quality("barn", current_day, cow_index, barn_level, mood, was_fed, was_petted, QUALITY_NORMAL, QUALITY_SILVER, QUALITY_GOLD)

func _apply_coop_auto_feed() -> void:
	if not coop_built or _coop_animal_count() <= 0:
		return
	var feed_count := AnimalService.auto_feed_amount(
		_coop_animal_count(),
		_coop_fed_today_count(),
		coop_feed_stock,
		coop_level,
		COOP_AUTO_FEED_LEVEL,
		_has_community_unlock("auto_feed_boost"),
		_has_community_unlock("phase2_premium_animals")
	)
	if feed_count <= 0:
		return
	coop_feed_stock -= feed_count
	_apply_feed_to_animals(feed_count)

func _apply_barn_auto_feed() -> void:
	if not barn_built or _barn_animal_count() <= 0:
		return
	var feed_count := AnimalService.auto_feed_amount(
		_barn_animal_count(),
		_barn_fed_today_count(),
		barn_feed_stock,
		barn_level,
		BARN_AUTO_FEED_LEVEL,
		_has_community_unlock("auto_feed_boost"),
		_has_community_unlock("phase2_premium_animals")
	)
	if feed_count <= 0:
		return
	barn_feed_stock -= feed_count
	_apply_feed_to_cows(feed_count)

func _try_deposit_animal_product(target_cell: Vector2i) -> bool:
	var egg_item_id := _next_sellable_animal_product_item_id()
	if egg_item_id.is_empty():
		return false
	_remove_inventory_item(egg_item_id, 1)
	if ANIMAL_PRODUCT_MILK_IDS.has(egg_item_id):
		_add_sell_box_milk(_egg_quality_for_item(egg_item_id), 1)
	elif ANIMAL_PRODUCT_GOAT_MILK_IDS.has(egg_item_id):
		_add_sell_box_goat_milk(_egg_quality_for_item(egg_item_id), 1)
	elif ANIMAL_PRODUCT_WOOL_IDS.has(egg_item_id):
		_add_sell_box_wool(_egg_quality_for_item(egg_item_id), 1)
	elif ANIMAL_PRODUCT_DUCK_EGG_IDS.has(egg_item_id):
		_add_sell_box_duck_egg(_egg_quality_for_item(egg_item_id), 1)
	else:
		_add_sell_box_egg(_egg_quality_for_item(egg_item_id), 1)
	_play_cell_feedback("coin", target_cell, _text("放入出售箱：%s" % _storage_item_name(egg_item_id), "Deposited: %s" % _storage_item_name(egg_item_id)))
	_update_hud()
	return true

func _try_deposit_artisan_product(target_cell: Vector2i) -> bool:
	for item_id in ArtisanStationService.product_ids(ARTISAN_STATION_DEFINITIONS):
		if item_id.is_empty() or _get_inventory_item_count(item_id) <= 0:
			continue
		_remove_inventory_item(item_id, 1)
		sell_box_fish[item_id] = int(sell_box_fish.get(item_id, 0)) + 1
		_play_cell_feedback("coin", target_cell, _text("放入出售箱：%s" % _artisan_output_name(item_id), "Deposited: %s" % _artisan_output_name(item_id)))
		_update_hud()
		return true
	return false

func _try_deposit_fish(target_cell: Vector2i) -> bool:
	var item_id := _next_sellable_fishing_item_id()
	if item_id.is_empty():
		return false
	_remove_inventory_item(item_id, 1)
	sell_box_fish[item_id] = int(sell_box_fish.get(item_id, 0)) + 1
	_play_cell_feedback("coin", target_cell, _text("放入出售箱：%s" % _storage_item_name(item_id), "Deposited: %s" % _storage_item_name(item_id)))
	_update_hud()
	return true

func _ensure_chicken_state() -> void:
	coop_level = clampi(coop_level, 1, COOP_MAX_LEVEL)
	coop_feed_stock = clampi(coop_feed_stock, 0, _coop_feed_capacity())
	var counts := AnimalService.clamp_ordered_counts([chicken_count, duck_count], _coop_capacity())
	chicken_count = counts[0]
	duck_count = counts[1]
	chicken_moods = AnimalService.normalize_moods(chicken_moods, chicken_count, CHICKEN_DEFAULT_MOOD)
	chicken_names = AnimalService.normalize_names(chicken_names, chicken_count, "chicken", Callable(self, "_default_animal_name"))
	chickens_fed_today = clampi(chickens_fed_today, 0, chicken_count)
	chickens_petted_today = AnimalService.normalize_daily_flags(chickens_petted_today, chicken_count)
	chickens_grazed_today = AnimalService.normalize_daily_flags(chickens_grazed_today, chicken_count)
	duck_moods = AnimalService.normalize_moods(duck_moods, duck_count, CHICKEN_DEFAULT_MOOD)
	duck_names = AnimalService.normalize_names(duck_names, duck_count, "duck", Callable(self, "_default_animal_name"))
	ducks_fed_today = clampi(ducks_fed_today, 0, duck_count)
	ducks_petted_today = AnimalService.normalize_daily_flags(ducks_petted_today, duck_count)
	ducks_grazed_today = AnimalService.normalize_daily_flags(ducks_grazed_today, duck_count)

func _ensure_barn_state() -> void:
	barn_level = clampi(barn_level, 1, BARN_MAX_LEVEL)
	barn_feed_stock = clampi(barn_feed_stock, 0, _barn_feed_capacity())
	var counts := AnimalService.clamp_ordered_counts([cow_count, goat_count, sheep_count], _barn_capacity())
	cow_count = counts[0]
	goat_count = counts[1]
	sheep_count = counts[2]
	cow_moods = AnimalService.normalize_moods(cow_moods, cow_count, CHICKEN_DEFAULT_MOOD)
	cow_names = AnimalService.normalize_names(cow_names, cow_count, "cow", Callable(self, "_default_animal_name"))
	cows_fed_today = clampi(cows_fed_today, 0, cow_count)
	cows_petted_today = AnimalService.normalize_daily_flags(cows_petted_today, cow_count)
	cows_grazed_today = AnimalService.normalize_daily_flags(cows_grazed_today, cow_count)
	goat_moods = AnimalService.normalize_moods(goat_moods, goat_count, CHICKEN_DEFAULT_MOOD)
	goat_names = AnimalService.normalize_names(goat_names, goat_count, "goat", Callable(self, "_default_animal_name"))
	goats_petted_today = AnimalService.normalize_daily_flags(goats_petted_today, goat_count)
	sheep_moods = AnimalService.normalize_moods(sheep_moods, sheep_count, CHICKEN_DEFAULT_MOOD)
	sheep_names = AnimalService.normalize_names(sheep_names, sheep_count, "sheep", Callable(self, "_default_animal_name"))
	sheep_petted_today = AnimalService.normalize_daily_flags(sheep_petted_today, sheep_count)
	goats_fed_today = clampi(goats_fed_today, 0, goat_count)
	sheep_fed_today = clampi(sheep_fed_today, 0, sheep_count)
	goats_grazed_today = AnimalService.normalize_daily_flags(goats_grazed_today, goat_count)
	sheep_grazed_today = AnimalService.normalize_daily_flags(sheep_grazed_today, sheep_count)

func _default_chicken_name(chicken_index: int) -> String:
	return _text("小鸡 %d" % [chicken_index + 1], "Chicken %d" % [chicken_index + 1])

func _chicken_name(chicken_index: int) -> String:
	_ensure_chicken_state()
	if chicken_index < 0 or chicken_index >= chicken_names.size():
		return _default_chicken_name(chicken_index)
	return str(chicken_names[chicken_index])

func _rename_chicken(chicken_index: int, next_name: String) -> bool:
	_ensure_chicken_state()
	if chicken_index < 0 or chicken_index >= chicken_count:
		return false
	var cleaned := next_name.strip_edges()
	if cleaned.is_empty():
		cleaned = _default_chicken_name(chicken_index)
	chicken_names[chicken_index] = cleaned.substr(0, 16)
	status_message = _text("小鸡已改名：%s" % chicken_names[chicken_index], "Chicken renamed: %s" % chicken_names[chicken_index])
	_play_cell_feedback("save", _chicken_cell(chicken_index), status_message)
	_update_hud()
	return true

func _default_duck_name(duck_index: int) -> String:
	return _text("鸭子 %d" % [duck_index + 1], "Duck %d" % [duck_index + 1])

func _default_cow_name(cow_index: int) -> String:
	return _text("奶牛 %d" % [cow_index + 1], "Cow %d" % [cow_index + 1])

func _default_barn_animal_name(animal_type: String, animal_index: int) -> String:
	match animal_type:
		"goat":
			return _text("山羊 %d" % [animal_index + 1], "Goat %d" % [animal_index + 1])
		"sheep":
			return _text("绵羊 %d" % [animal_index + 1], "Sheep %d" % [animal_index + 1])
		_:
			return _default_cow_name(animal_index)

func _barn_animal_type_name(animal_type: String) -> String:
	match animal_type:
		"goat":
			return _text("山羊", "goat")
		"sheep":
			return _text("绵羊", "sheep")
		_:
			return _text("奶牛", "cow")

func _next_small_barn_animal_type() -> String:
	return AnimalService.next_small_barn_animal_type(goat_count, sheep_count)

func _duck_name(duck_index: int) -> String:
	_ensure_chicken_state()
	if duck_index < 0 or duck_index >= duck_names.size():
		return _default_duck_name(duck_index)
	return str(duck_names[duck_index])

func _rename_duck(duck_index: int, next_name: String) -> bool:
	_ensure_chicken_state()
	if duck_index < 0 or duck_index >= duck_count:
		return false
	var cleaned := next_name.strip_edges()
	if cleaned.is_empty():
		cleaned = _default_duck_name(duck_index)
	duck_names[duck_index] = cleaned.substr(0, 16)
	status_message = _text("鸭子已改名：%s" % duck_names[duck_index], "Duck renamed: %s" % duck_names[duck_index])
	_play_cell_feedback("save", _duck_cell(duck_index), status_message)
	_update_hud()
	return true

func _cow_name(cow_index: int) -> String:
	_ensure_barn_state()
	if cow_index < 0 or cow_index >= cow_names.size():
		return _default_cow_name(cow_index)
	return str(cow_names[cow_index])

func _rename_cow(cow_index: int, next_name: String) -> bool:
	_ensure_barn_state()
	if cow_index < 0 or cow_index >= cow_count:
		return false
	var cleaned := next_name.strip_edges()
	if cleaned.is_empty():
		cleaned = _default_cow_name(cow_index)
	cow_names[cow_index] = cleaned.substr(0, 16)
	status_message = _text("奶牛改名为：%s" % cow_names[cow_index], "Cow renamed: %s" % cow_names[cow_index])
	_play_cell_feedback("save", _cow_cell(cow_index), status_message)
	_update_hud()
	return true

func _barn_small_animal_name(animal_type: String, animal_index: int) -> String:
	_ensure_barn_state()
	var names := goat_names if animal_type == "goat" else sheep_names
	if animal_index < 0 or animal_index >= names.size():
		return _default_barn_animal_name(animal_type, animal_index)
	return str(names[animal_index])

func _rename_barn_small_animal(animal_type: String, animal_index: int, next_name: String) -> bool:
	_ensure_barn_state()
	var count := goat_count if animal_type == "goat" else sheep_count
	if animal_index < 0 or animal_index >= count:
		return false
	var cleaned := next_name.strip_edges()
	if cleaned.is_empty():
		cleaned = _default_barn_animal_name(animal_type, animal_index)
	if animal_type == "goat":
		goat_names[animal_index] = cleaned.substr(0, 16)
	else:
		sheep_names[animal_index] = cleaned.substr(0, 16)
	status_message = _text("%s改名为：%s" % [_barn_animal_type_name(animal_type), cleaned.substr(0, 16)], "%s renamed: %s" % [_barn_animal_type_name(animal_type).capitalize(), cleaned.substr(0, 16)])
	_play_cell_feedback("save", _barn_small_animal_cell(animal_type, animal_index), status_message)
	_update_hud()
	return true

func _chicken_mood(chicken_index: int) -> int:
	_ensure_chicken_state()
	return AnimalService.mood_at(chicken_moods, chicken_index, CHICKEN_DEFAULT_MOOD)

func _set_chicken_mood(chicken_index: int, next_mood: int) -> void:
	_ensure_chicken_state()
	AnimalService.set_mood(chicken_moods, chicken_index, next_mood)

func _duck_mood(duck_index: int) -> int:
	_ensure_chicken_state()
	return AnimalService.mood_at(duck_moods, duck_index, CHICKEN_DEFAULT_MOOD)

func _set_duck_mood(duck_index: int, next_mood: int) -> void:
	_ensure_chicken_state()
	AnimalService.set_mood(duck_moods, duck_index, next_mood)

func _cow_mood(cow_index: int) -> int:
	_ensure_barn_state()
	return AnimalService.mood_at(cow_moods, cow_index, CHICKEN_DEFAULT_MOOD)

func _set_cow_mood(cow_index: int, next_mood: int) -> void:
	_ensure_barn_state()
	AnimalService.set_mood(cow_moods, cow_index, next_mood)

func _goat_mood(goat_index: int) -> int:
	_ensure_barn_state()
	return AnimalService.mood_at(goat_moods, goat_index, CHICKEN_DEFAULT_MOOD)

func _set_goat_mood(goat_index: int, next_mood: int) -> void:
	_ensure_barn_state()
	AnimalService.set_mood(goat_moods, goat_index, next_mood)

func _sheep_mood(sheep_index: int) -> int:
	_ensure_barn_state()
	return AnimalService.mood_at(sheep_moods, sheep_index, CHICKEN_DEFAULT_MOOD)

func _set_sheep_mood(sheep_index: int, next_mood: int) -> void:
	_ensure_barn_state()
	AnimalService.set_mood(sheep_moods, sheep_index, next_mood)

func _was_chicken_petted(chicken_index: int) -> bool:
	return bool(chickens_petted_today.get(str(chicken_index), false))

func _pet_chicken(chicken_index: int) -> bool:
	_ensure_chicken_state()
	if chicken_index < 0 or chicken_index >= chicken_count:
		return false
	var chicken_cell := _chicken_cell(chicken_index)
	if _was_chicken_petted(chicken_index):
		status_message = _text("这只小鸡今天已经抚摸过了", "This chicken was already petted today")
		_play_cell_feedback("save", chicken_cell, status_message)
		_update_hud()
		return true
	chickens_petted_today[str(chicken_index)] = true
	_set_chicken_mood(chicken_index, _chicken_mood(chicken_index) + CHICKEN_PET_MOOD_GAIN)
	status_message = _text("已抚摸小鸡：心情 %d/100" % _chicken_mood(chicken_index), "Petted chicken: mood %d/100" % _chicken_mood(chicken_index))
	_play_cell_feedback("coin", chicken_cell, status_message)
	_refresh_chicken_nodes()
	_refresh_interior_animal_nodes()
	_update_hud()
	return true

func _chicken_cell(chicken_index: int) -> Vector2i:
	return CHICKEN_CELLS[clampi(chicken_index, 0, CHICKEN_CELLS.size() - 1)]

func _is_chicken_fed(chicken_index: int) -> bool:
	return chicken_index >= 0 and (chicken_index < chickens_fed_today or _was_animal_grazed("chicken", chicken_index))

func _was_duck_petted(duck_index: int) -> bool:
	return bool(ducks_petted_today.get(str(duck_index), false))

func _pet_duck(duck_index: int) -> bool:
	_ensure_chicken_state()
	if duck_index < 0 or duck_index >= duck_count:
		return false
	var duck_cell := _duck_cell(duck_index)
	if _was_duck_petted(duck_index):
		status_message = _text("今天已经摸过这只鸭子了", "This duck was already petted today")
		_play_cell_feedback("save", duck_cell, status_message)
		_update_hud()
		return true
	ducks_petted_today[str(duck_index)] = true
	_set_duck_mood(duck_index, _duck_mood(duck_index) + CHICKEN_PET_MOOD_GAIN)
	status_message = _text("抚摸鸭子：心情 %d/100" % _duck_mood(duck_index), "Petted duck: mood %d/100" % _duck_mood(duck_index))
	_play_cell_feedback("coin", duck_cell, status_message)
	_refresh_chicken_nodes()
	_refresh_interior_animal_nodes()
	_update_hud()
	return true

func _duck_cell(duck_index: int) -> Vector2i:
	var global_index := chicken_count + duck_index
	return CHICKEN_CELLS[clampi(global_index, 0, CHICKEN_CELLS.size() - 1)]

func _is_duck_fed(duck_index: int) -> bool:
	return duck_index >= 0 and (duck_index < ducks_fed_today or _was_animal_grazed("duck", duck_index))

func _was_cow_petted(cow_index: int) -> bool:
	return bool(cows_petted_today.get(str(cow_index), false))

func _pet_cow(cow_index: int) -> bool:
	_ensure_barn_state()
	if cow_index < 0 or cow_index >= cow_count:
		return false
	var cow_cell := _cow_cell(cow_index)
	if _was_cow_petted(cow_index):
		status_message = _text("今天已经摸过这头奶牛了", "This cow was already petted today")
		_play_cell_feedback("save", cow_cell, status_message)
		_update_hud()
		return true
	cows_petted_today[str(cow_index)] = true
	_set_cow_mood(cow_index, _cow_mood(cow_index) + CHICKEN_PET_MOOD_GAIN)
	status_message = _text("抚摸奶牛：心情 %d/100" % _cow_mood(cow_index), "Petted cow: mood %d/100" % _cow_mood(cow_index))
	_play_cell_feedback("coin", cow_cell, status_message)
	_refresh_chicken_nodes()
	_refresh_interior_animal_nodes()
	_update_hud()
	return true

func _cow_cell(cow_index: int) -> Vector2i:
	var cow_cells := [Vector2i(18, 19), Vector2i(19, 19), Vector2i(18, 20), Vector2i(19, 20), Vector2i(17, 19), Vector2i(17, 20), Vector2i(20, 19), Vector2i(20, 20)]
	return cow_cells[clampi(cow_index, 0, cow_cells.size() - 1)]

func _is_cow_fed(cow_index: int) -> bool:
	return cow_index >= 0 and (cow_index < cows_fed_today or _was_animal_grazed("cow", cow_index))

func _barn_small_animal_cell(animal_type: String, animal_index: int) -> Vector2i:
	var global_index := cow_count + animal_index
	if animal_type == "sheep":
		global_index = cow_count + goat_count + animal_index
	var barn_cells := [Vector2i(18, 19), Vector2i(19, 19), Vector2i(18, 20), Vector2i(19, 20), Vector2i(17, 19), Vector2i(17, 20), Vector2i(20, 19), Vector2i(20, 20)]
	return barn_cells[clampi(global_index, 0, barn_cells.size() - 1)]

func _is_goat_fed(goat_index: int) -> bool:
	return goat_index >= 0 and (goat_index < goats_fed_today or _was_animal_grazed("goat", goat_index))

func _is_sheep_fed(sheep_index: int) -> bool:
	return sheep_index >= 0 and (sheep_index < sheep_fed_today or _was_animal_grazed("sheep", sheep_index))

func _coop_fed_today_count() -> int:
	var count := 0
	for index in range(chicken_count):
		if _is_chicken_fed(index):
			count += 1
	for index in range(duck_count):
		if _is_duck_fed(index):
			count += 1
	return count

func _barn_fed_today_count() -> int:
	var count := 0
	for index in range(cow_count):
		if _is_cow_fed(index):
			count += 1
	for index in range(goat_count):
		if _is_goat_fed(index):
			count += 1
	for index in range(sheep_count):
		if _is_sheep_fed(index):
			count += 1
	return count

func _is_pasture_time() -> bool:
	return _is_on_farm() and not _is_rainy_day() and not _is_winter_season() and game_minutes >= PASTURE_START_MINUTES and game_minutes < PASTURE_END_MINUTES

func _is_pasture_door_open_for(animal_type: String) -> bool:
	if animal_type == "chicken" or animal_type == "duck":
		return coop_built and coop_pasture_door_open
	return barn_built and barn_pasture_door_open

func _can_animal_pasture(animal_type: String) -> bool:
	return _is_pasture_time() and _is_pasture_door_open_for(animal_type)

func _apply_weather_to_pasture_doors() -> void:
	# 雨天自动关门，避免玩家忘记后动物仍然外出；晴天保留玩家前一天/当天选择。
	if not _is_rainy_day() and not _is_winter_season():
		return
	coop_pasture_door_open = false
	barn_pasture_door_open = false
	_refresh_chicken_nodes()

func _toggle_pasture_door(building_type: String) -> bool:
	if _is_rainy_day() or _is_winter_season():
		if building_type == "barn":
			barn_pasture_door_open = false
		else:
			coop_pasture_door_open = false
		status_message = _text("天气或季节不适合放牧，动物会留在屋内", "Pasture is unsafe today; animals stay inside")
		_play_cell_feedback("error", FarmGround.BARN_CELL if building_type == "barn" else FarmGround.COOP_CELL, status_message)
		_refresh_chicken_nodes()
		_update_hud()
		return false
	if building_type == "barn":
		barn_pasture_door_open = not barn_pasture_door_open
		status_message = _text("牛棚门已打开，动物可以放牧" if barn_pasture_door_open else "牛棚门已关闭，动物会留在牛棚旁", "Barn door opened for pasture" if barn_pasture_door_open else "Barn door closed")
		_play_cell_feedback("save", FarmGround.BARN_CELL, status_message)
	else:
		coop_pasture_door_open = not coop_pasture_door_open
		status_message = _text("鸡舍门已打开，动物可以放牧" if coop_pasture_door_open else "鸡舍门已关闭，动物会留在鸡舍旁", "Coop door opened for pasture" if coop_pasture_door_open else "Coop door closed")
		_play_cell_feedback("save", FarmGround.COOP_CELL, status_message)
	_refresh_chicken_nodes()
	_update_hud()
	return true

func _animal_home_cell(animal_type: String, animal_index: int) -> Vector2i:
	match animal_type:
		"duck":
			return _duck_cell(animal_index)
		"cow":
			return _cow_cell(animal_index)
		"goat", "sheep":
			return _barn_small_animal_cell(animal_type, animal_index)
		_:
			return _chicken_cell(animal_index)

func _pasture_candidate_cells(animal_type: String) -> Array[Vector2i]:
	# 候选点靠近对应建筑，玩家放置木栅栏、箱子、装饰或牧草后会影响实际落点。
	var result: Array[Vector2i] = []
	if animal_type == "chicken" or animal_type == "duck":
		for y in range(19, 23):
			for x in range(19, 26):
				result.append(Vector2i(x, y))
		return result
	for y in range(19, 23):
		for x in range(15, 22):
			result.append(Vector2i(x, y))
	return result

func _pasture_grass_cells_for_animal(animal_type: String) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in _pasture_candidate_cells(animal_type):
		if farm_ground.has_method("has_pasture_grass") and farm_ground.has_pasture_grass(cell) and _is_pasture_cell_open(cell):
			result.append(cell)
	return result

func _is_pasture_cell_open(cell: Vector2i) -> bool:
	if not farm_ground.has_method("is_open_ground_cell"):
		return false
	if not farm_ground.is_open_ground_cell(cell):
		return false
	return not _is_animal_home_cell(cell)

func _pasture_cell_for_animal(animal_type: String, animal_index: int) -> Vector2i:
	var candidates := _pasture_grass_cells_for_animal(animal_type)
	if candidates.is_empty():
		candidates = _pasture_candidate_cells(animal_type)
	if candidates.is_empty():
		return _animal_home_cell(animal_type, animal_index)
	var type_offset := int({"chicken": 0, "duck": 1, "cow": 0, "goat": 1, "sheep": 2}.get(animal_type, 0))
	var start_index := posmod(animal_index * 3 + int(type_offset) + current_day, candidates.size())
	for offset in range(candidates.size()):
		var cell: Vector2i = candidates[(start_index + offset) % candidates.size()]
		if _is_pasture_cell_open(cell):
			return cell
	return _animal_home_cell(animal_type, animal_index)

func _pasture_grass_cell_for_animal(animal_type: String, animal_index: int) -> Vector2i:
	var candidates := _pasture_grass_cells_for_animal(animal_type)
	if candidates.is_empty():
		return Vector2i(-9999, -9999)
	var type_offset := int({"chicken": 0, "duck": 1, "cow": 0, "goat": 1, "sheep": 2}.get(animal_type, 0))
	var start_index := posmod(animal_index * 3 + int(type_offset) + current_day, candidates.size())
	for offset in range(candidates.size()):
		var cell: Vector2i = candidates[(start_index + offset) % candidates.size()]
		if _is_pasture_cell_open(cell):
			return cell
	return Vector2i(-9999, -9999)

func _animal_display_cell(animal_type: String, animal_index: int) -> Vector2i:
	if _can_animal_pasture(animal_type):
		return _pasture_cell_for_animal(animal_type, animal_index)
	return _animal_home_cell(animal_type, animal_index)

func _animal_activity_state(animal_type: String, animal_index: int) -> String:
	if _is_rainy_day() or _is_winter_season():
		return "inside"
	if _can_animal_pasture(animal_type) and _animal_display_cell(animal_type, animal_index) != _animal_home_cell(animal_type, animal_index):
		return "pasture"
	if _is_pasture_door_open_for(animal_type) and game_minutes >= PASTURE_END_MINUTES:
		return "returning"
	return "home"

func _is_animal_home_cell(cell: Vector2i) -> bool:
	if coop_built:
		_ensure_chicken_state()
		for index in range(chicken_count):
			if _chicken_cell(index) == cell:
				return true
		for index in range(duck_count):
			if _duck_cell(index) == cell:
				return true
	if barn_built:
		_ensure_barn_state()
		for index in range(cow_count):
			if _cow_cell(index) == cell:
				return true
		for index in range(goat_count):
			if _barn_small_animal_cell("goat", index) == cell:
				return true
		for index in range(sheep_count):
			if _barn_small_animal_cell("sheep", index) == cell:
				return true
	return false

func _animal_grazed_dictionary(animal_type: String) -> Dictionary:
	match animal_type:
		"duck":
			return ducks_grazed_today
		"cow":
			return cows_grazed_today
		"goat":
			return goats_grazed_today
		"sheep":
			return sheep_grazed_today
		_:
			return chickens_grazed_today

func _was_animal_grazed(animal_type: String, animal_index: int) -> bool:
	return bool(_animal_grazed_dictionary(animal_type).get(str(animal_index), false))

func _mark_animal_grazed(animal_type: String, animal_index: int) -> void:
	_animal_grazed_dictionary(animal_type)[str(animal_index)] = true

func _apply_grazing_to_animal(animal_type: String, animal_index: int) -> bool:
	if _was_animal_grazed(animal_type, animal_index):
		return false
	var pasture_cell := _pasture_grass_cell_for_animal(animal_type, animal_index)
	if pasture_cell == Vector2i(-9999, -9999):
		return false
	if not farm_ground.consume_pasture_grass(pasture_cell):
		return false
	_play_cell_feedback("coin", pasture_cell, _text("吃草", "Grazed"))
	match animal_type:
		"duck":
			_set_duck_mood(animal_index, _duck_mood(animal_index) + PASTURE_MOOD_GAIN)
		"cow":
			_set_cow_mood(animal_index, _cow_mood(animal_index) + PASTURE_MOOD_GAIN)
		"goat":
			_set_goat_mood(animal_index, _goat_mood(animal_index) + PASTURE_MOOD_GAIN)
		"sheep":
			_set_sheep_mood(animal_index, _sheep_mood(animal_index) + PASTURE_MOOD_GAIN)
		_:
			_set_chicken_mood(animal_index, _chicken_mood(animal_index) + PASTURE_MOOD_GAIN)
	_mark_animal_grazed(animal_type, animal_index)
	return true

func _apply_daily_grazing() -> void:
	if not _is_pasture_time():
		return
	var changed := false
	if coop_built:
		_ensure_chicken_state()
		if coop_pasture_door_open:
			for index in range(chicken_count):
				changed = _apply_grazing_to_animal("chicken", index) or changed
			for index in range(duck_count):
				changed = _apply_grazing_to_animal("duck", index) or changed
	if barn_built:
		_ensure_barn_state()
		if barn_pasture_door_open:
			for index in range(cow_count):
				changed = _apply_grazing_to_animal("cow", index) or changed
			for index in range(goat_count):
				changed = _apply_grazing_to_animal("goat", index) or changed
			for index in range(sheep_count):
				changed = _apply_grazing_to_animal("sheep", index) or changed
	if changed:
		status_message = _text("动物在牧场吃草，心情提高", "Animals grazed outside and feel better")
		_refresh_chicken_nodes()

func _animal_pasture_status_text(animal_type: String, animal_index: int) -> String:
	if _is_rainy_day():
		return _text("雨天留在屋内", "Stays inside on rainy days")
	if _is_winter_season():
		return _text("冬季留在屋内", "Stays inside in winter")
	if not _is_pasture_door_open_for(animal_type):
		return _text("门已关闭：不会放牧", "Door closed: no pasture")
	if not _is_pasture_time():
		return _text("夜间回到建筑旁", "Returns near the building outside pasture hours")
	if _animal_display_cell(animal_type, animal_index) == _animal_home_cell(animal_type, animal_index):
		return _text("牧场被围栏或障碍挡住", "Pasture blocked by fences or obstacles")
	if _was_animal_grazed(animal_type, animal_index):
		return _text("放牧中：已吃草", "Grazing: grass eaten")
	if _pasture_grass_cell_for_animal(animal_type, animal_index) == Vector2i(-9999, -9999):
		return _text("放牧中：缺少可吃的牧草", "Grazing: no edible grass")
	return _text("放牧中：会吃牧草提升心情", "Grazing: will eat grass for mood")

func _animal_pasture_badge_text(animal_type: String, animal_index: int) -> String:
	if _is_rainy_day():
		return _text("屋内", "Inside")
	if _is_winter_season():
		return _text("冬季", "Winter")
	if not _is_pasture_door_open_for(animal_type):
		return _text("关门", "Closed")
	if not _is_pasture_time():
		return _text("休息", "Rest")
	if _animal_display_cell(animal_type, animal_index) == _animal_home_cell(animal_type, animal_index):
		return _text("受阻", "Blocked")
	if _was_animal_grazed(animal_type, animal_index):
		return _text("吃草", "Grazed")
	if _pasture_grass_cell_for_animal(animal_type, animal_index) == Vector2i(-9999, -9999):
		return _text("缺草", "No Grass")
	return _text("放牧", "Pasture")

func _pasture_summary_text() -> String:
	if _is_rainy_day():
		return _text("放牧：雨天动物会留在建筑内", "Pasture: animals stay inside on rainy days")
	if _is_winter_season():
		return _text("放牧：冬季动物会留在屋内", "Pasture: animals stay inside in winter")
	if _is_pasture_time():
		return _text("放牧：门打开时动物会寻找牧草吃，围栏和障碍会限制落点", "Pasture: open doors let animals seek grass; fences and obstacles limit spots")
	return _text("放牧：08:00-18:00 晴天且开门生效", "Pasture: active 08:00-18:00 on sunny days with doors open")

func _pasture_door_status_text(building_type: String) -> String:
	if _is_rainy_day():
		return _text("放牧门：雨天自动关闭", "Pasture door: closed by rain")
	if _is_winter_season():
		return _text("放牧门：冬季关闭", "Pasture door: closed in winter")
	var is_open := barn_pasture_door_open if building_type == "barn" else coop_pasture_door_open
	if is_open:
		return _text("放牧门：已打开，晴天白天会外出吃草", "Pasture door: open, animals graze in sunny daytime")
	return _text("放牧门：已关闭，动物会留在建筑旁", "Pasture door: closed, animals stay near the building")

func _was_goat_petted(goat_index: int) -> bool:
	return bool(goats_petted_today.get(str(goat_index), false))

func _was_sheep_petted(sheep_index: int) -> bool:
	return bool(sheep_petted_today.get(str(sheep_index), false))

func _pet_barn_small_animal(animal_type: String, animal_index: int) -> bool:
	_ensure_barn_state()
	var count := goat_count if animal_type == "goat" else sheep_count
	if animal_index < 0 or animal_index >= count:
		return false
	var animal_cell := _barn_small_animal_cell(animal_type, animal_index)
	var petted := goats_petted_today if animal_type == "goat" else sheep_petted_today
	if bool(petted.get(str(animal_index), false)):
		status_message = _text("今天已经抚摸过这只%s了" % _barn_animal_type_name(animal_type), "This %s was already petted today" % _barn_animal_type_name(animal_type))
		_play_cell_feedback("save", animal_cell, status_message)
		_update_hud()
		return true
	petted[str(animal_index)] = true
	if animal_type == "goat":
		_set_goat_mood(animal_index, _goat_mood(animal_index) + CHICKEN_PET_MOOD_GAIN)
		status_message = _text("抚摸山羊：心情 %d/100" % _goat_mood(animal_index), "Petted goat: mood %d/100" % _goat_mood(animal_index))
	else:
		_set_sheep_mood(animal_index, _sheep_mood(animal_index) + CHICKEN_PET_MOOD_GAIN)
		status_message = _text("抚摸绵羊：心情 %d/100" % _sheep_mood(animal_index), "Petted sheep: mood %d/100" % _sheep_mood(animal_index))
	_play_cell_feedback("coin", animal_cell, status_message)
	_refresh_chicken_nodes()
	_refresh_interior_animal_nodes()
	_update_hud()
	return true

func _chicken_index_at_prompt(world_position: Vector2, facing_direction: Vector2) -> int:
	if not _is_on_farm() or not coop_built:
		return -1
	_ensure_chicken_state()
	var target_cell := _get_target_cell(world_position, facing_direction)
	var foot_cell := farm_ground.world_to_cell(world_position)
	for index in range(chicken_count):
		var chicken_cell := _animal_display_cell("chicken", index)
		if chicken_cell == target_cell or chicken_cell == foot_cell:
			return index
	return -1

func _duck_index_at_prompt(world_position: Vector2, facing_direction: Vector2) -> int:
	if not _is_on_farm() or not coop_built:
		return -1
	_ensure_chicken_state()
	var target_cell := _get_target_cell(world_position, facing_direction)
	var foot_cell := farm_ground.world_to_cell(world_position)
	for index in range(duck_count):
		var duck_cell := _animal_display_cell("duck", index)
		if duck_cell == target_cell or duck_cell == foot_cell:
			return index
	return -1

func _cow_index_at_prompt(world_position: Vector2, facing_direction: Vector2) -> int:
	if not _is_on_farm() or not barn_built:
		return -1
	_ensure_barn_state()
	var target_cell := _get_target_cell(world_position, facing_direction)
	var foot_cell := farm_ground.world_to_cell(world_position)
	for index in range(cow_count):
		var cow_cell := _animal_display_cell("cow", index)
		if cow_cell == target_cell or cow_cell == foot_cell:
			return index
	return -1

func _barn_small_animal_at_prompt(world_position: Vector2, facing_direction: Vector2) -> Dictionary:
	if not _is_on_farm() or not barn_built:
		return {}
	_ensure_barn_state()
	var target_cell := _get_target_cell(world_position, facing_direction)
	var foot_cell := farm_ground.world_to_cell(world_position)
	for index in range(goat_count):
		var goat_cell := _animal_display_cell("goat", index)
		if goat_cell == target_cell or goat_cell == foot_cell:
			return {"animal_type": "goat", "index": index}
	for index in range(sheep_count):
		var sheep_cell := _animal_display_cell("sheep", index)
		if sheep_cell == target_cell or sheep_cell == foot_cell:
			return {"animal_type": "sheep", "index": index}
	return {}

func _ensure_interior_animals_root() -> void:
	if interior_animals_root != null and is_instance_valid(interior_animals_root):
		return
	interior_animals_root = Node2D.new()
	interior_animals_root.name = "InteriorAnimalsRoot"
	interior_animals_root.y_sort_enabled = true
	if interior_map != null:
		interior_map.add_child(interior_animals_root)

func _clear_interior_animal_nodes() -> void:
	if interior_animals_root == null:
		return
	for child in interior_animals_root.get_children():
		child.free()

func _is_in_animal_interior() -> bool:
	return current_location == LOCATION_INTERIOR and (current_interior_room == INTERIOR_COOP_ID or current_interior_room == INTERIOR_BARN_ID)

func _refresh_interior_animal_nodes() -> void:
	_ensure_interior_animals_root()
	if interior_animals_root == null:
		return
	var active_keys: Array[String] = []
	if not _is_in_animal_interior():
		_clear_interior_animal_nodes()
		return
	if current_interior_room == INTERIOR_COOP_ID and coop_built:
		_ensure_chicken_state()
		for index in range(chicken_count):
			active_keys.append(_sync_interior_animal_actor("chicken", index, _chicken_mood(index), _is_chicken_fed(index), _was_chicken_petted(index)))
		for index in range(duck_count):
			active_keys.append(_sync_interior_animal_actor("duck", index, _duck_mood(index), _is_duck_fed(index), _was_duck_petted(index)))
	elif current_interior_room == INTERIOR_BARN_ID and barn_built:
		_ensure_barn_state()
		for index in range(cow_count):
			active_keys.append(_sync_interior_animal_actor("cow", index, _cow_mood(index), _is_cow_fed(index), _was_cow_petted(index)))
		for index in range(goat_count):
			active_keys.append(_sync_interior_animal_actor("goat", index, _goat_mood(index), _is_goat_fed(index), _was_goat_petted(index)))
		for index in range(sheep_count):
			active_keys.append(_sync_interior_animal_actor("sheep", index, _sheep_mood(index), _is_sheep_fed(index), _was_sheep_petted(index)))
	for child in interior_animals_root.get_children():
		if not active_keys.has(child.name):
			child.free()

func _sync_interior_animal_actor(animal_type: String, animal_index: int, mood: int, is_fed: bool, is_petted: bool) -> String:
	_ensure_interior_animals_root()
	var actor_key := _interior_animal_actor_key(animal_type, animal_index)
	var actor := interior_animals_root.get_node_or_null(actor_key) as ChickenActor
	var is_new_actor := actor == null
	if actor == null:
		actor = CHICKEN_ACTOR_SCRIPT.new()
		actor.name = actor_key
		interior_animals_root.add_child(actor)
	var display_cell := _interior_animal_display_cell(animal_type, animal_index)
	actor.setup(animal_index, display_cell, mood, is_fed, is_petted, animal_type, "inside")
	actor.name = actor_key
	actor.set_target_position(_interior_animal_world_position(display_cell, animal_type, animal_index), is_new_actor)
	return actor_key

func _interior_animal_actor_key(animal_type: String, animal_index: int) -> String:
	return "interior_%s_%d" % [animal_type, animal_index]

func _interior_animal_display_cell(animal_type: String, animal_index: int) -> Vector2i:
	var coop_chicken_cells := [Vector2i(3, 5), Vector2i(4, 5), Vector2i(8, 5), Vector2i(9, 6), Vector2i(2, 6), Vector2i(5, 6), Vector2i(8, 6), Vector2i(10, 5)]
	var coop_duck_cells := [Vector2i(3, 6), Vector2i(4, 6), Vector2i(9, 5), Vector2i(10, 6)]
	var barn_cow_cells := [Vector2i(3, 5), Vector2i(5, 5), Vector2i(8, 5), Vector2i(9, 6), Vector2i(2, 6), Vector2i(10, 5)]
	var barn_goat_cells := [Vector2i(4, 6), Vector2i(8, 6), Vector2i(3, 6), Vector2i(10, 6)]
	var barn_sheep_cells := [Vector2i(9, 5), Vector2i(5, 6), Vector2i(2, 5), Vector2i(7, 6)]
	match animal_type:
		"duck":
			return coop_duck_cells[clampi(animal_index, 0, coop_duck_cells.size() - 1)]
		"cow":
			return barn_cow_cells[clampi(animal_index, 0, barn_cow_cells.size() - 1)]
		"goat":
			return barn_goat_cells[clampi(animal_index, 0, barn_goat_cells.size() - 1)]
		"sheep":
			return barn_sheep_cells[clampi(animal_index, 0, barn_sheep_cells.size() - 1)]
		_:
			return coop_chicken_cells[clampi(animal_index, 0, coop_chicken_cells.size() - 1)]

func _interior_animal_world_position(cell: Vector2i, animal_type: String, animal_index: int) -> Vector2:
	var jitter_seed := animal_index * 19 + int({"chicken": 0, "duck": 7, "cow": 11, "goat": 17, "sheep": 23}.get(animal_type, 0))
	var offset := Vector2(float((jitter_seed % 3) - 1) * 4.0, float(((jitter_seed / 3) % 3) - 1) * 3.0)
	return interior_map.cell_to_world_center(cell) + Vector2(0, INTERIOR_TILE_SIZE * 0.5 - 2.0) + offset

func _interior_animal_at_prompt(world_position: Vector2, facing_direction: Vector2) -> Dictionary:
	if not _is_in_animal_interior():
		return {}
	var target_cell := _get_interior_target_cell(world_position, facing_direction)
	var foot_cell: Vector2i = interior_map.world_to_cell(world_position)
	var animal := _interior_animal_at_cell(target_cell)
	if not animal.is_empty():
		return animal
	return _interior_animal_at_cell(foot_cell)

func _interior_animal_at_cell(cell: Vector2i) -> Dictionary:
	if current_interior_room == INTERIOR_COOP_ID and coop_built:
		_ensure_chicken_state()
		for index in range(chicken_count):
			if _interior_animal_display_cell("chicken", index) == cell:
				return {"animal_type": "chicken", "index": index}
		for index in range(duck_count):
			if _interior_animal_display_cell("duck", index) == cell:
				return {"animal_type": "duck", "index": index}
	elif current_interior_room == INTERIOR_BARN_ID and barn_built:
		_ensure_barn_state()
		for index in range(cow_count):
			if _interior_animal_display_cell("cow", index) == cell:
				return {"animal_type": "cow", "index": index}
		for index in range(goat_count):
			if _interior_animal_display_cell("goat", index) == cell:
				return {"animal_type": "goat", "index": index}
		for index in range(sheep_count):
			if _interior_animal_display_cell("sheep", index) == cell:
				return {"animal_type": "sheep", "index": index}
	return {}

func _pet_interior_animal(animal: Dictionary) -> bool:
	var animal_type := str(animal.get("animal_type", ""))
	var animal_index := int(animal.get("index", -1))
	var handled := false
	match animal_type:
		"chicken":
			handled = _pet_chicken(animal_index)
		"duck":
			handled = _pet_duck(animal_index)
		"cow":
			handled = _pet_cow(animal_index)
		"goat", "sheep":
			handled = _pet_barn_small_animal(animal_type, animal_index)
	if handled:
		_refresh_interior_animal_nodes()
		_play_player_feedback("coin", status_message)
	return handled

func _interior_animal_prompt_lines(animal: Dictionary) -> Array[String]:
	var animal_type := str(animal.get("animal_type", ""))
	var animal_index := int(animal.get("index", -1))
	match animal_type:
		"chicken":
			return _chicken_prompt_lines(animal_index)
		"duck":
			return _duck_prompt_lines(animal_index)
		"cow":
			return _cow_prompt_lines(animal_index)
		"goat", "sheep":
			return _barn_small_animal_prompt_lines(animal_type, animal_index)
		_:
			return []

func _is_chicken_cell(cell: Vector2i) -> bool:
	if not coop_built:
		return false
	_ensure_chicken_state()
	for index in range(chicken_count):
		if _animal_display_cell("chicken", index) == cell:
			return true
	for index in range(duck_count):
		if _animal_display_cell("duck", index) == cell:
			return true
	if barn_built:
		_ensure_barn_state()
		for index in range(cow_count):
			if _animal_display_cell("cow", index) == cell:
				return true
		for index in range(goat_count):
			if _animal_display_cell("goat", index) == cell:
				return true
		for index in range(sheep_count):
			if _animal_display_cell("sheep", index) == cell:
				return true
	return false

func _chicken_mood_name(chicken_index: int) -> String:
	var mood := _chicken_mood(chicken_index)
	return _animal_mood_name(mood)

func _duck_mood_name(duck_index: int) -> String:
	return _animal_mood_name(_duck_mood(duck_index))

func _cow_mood_name(cow_index: int) -> String:
	return _animal_mood_name(_cow_mood(cow_index))

func _animal_mood_name(mood: int) -> String:
	if mood >= 75:
		return _text("开心", "Happy")
	if mood >= CHICKEN_EGG_MOOD_THRESHOLD:
		return _text("平静", "Content")
	return _text("低落", "Sad")

func _average_chicken_mood() -> int:
	_ensure_chicken_state()
	return AnimalService.average_mood([chicken_moods, duck_moods])

func _petted_chicken_count() -> int:
	return AnimalService.active_flag_count([chickens_petted_today, ducks_petted_today], [chicken_count, duck_count])

func _average_cow_mood() -> int:
	_ensure_barn_state()
	return AnimalService.average_mood([cow_moods])

func _petted_cow_count() -> int:
	return AnimalService.active_flag_count([cows_petted_today], [cow_count])

func _average_barn_mood() -> int:
	_ensure_barn_state()
	return AnimalService.average_mood([cow_moods, goat_moods, sheep_moods])

func _petted_barn_count() -> int:
	return AnimalService.active_flag_count(
		[cows_petted_today, goats_petted_today, sheep_petted_today],
		[cow_count, goat_count, sheep_count]
	)

func _chicken_prompt_lines(chicken_index: int) -> Array[String]:
	var lines: Array[String] = []
	if chicken_index < 0:
		return lines
	lines.append(_text("%s：%s，心情 %d/100" % [_chicken_name(chicken_index), _chicken_mood_name(chicken_index), _chicken_mood(chicken_index)], "%s: %s, mood %d/100" % [_chicken_name(chicken_index), _chicken_mood_name(chicken_index), _chicken_mood(chicken_index)]))
	lines.append(_text("状态：%s / %s" % [_text("已喂食", "Fed") if _is_chicken_fed(chicken_index) else _text("未喂食", "Hungry"), _text("已抚摸", "Petted") if _was_chicken_petted(chicken_index) else _text("未抚摸", "Not petted")], "Status: %s / %s" % [_text("已喂食", "Fed") if _is_chicken_fed(chicken_index) else _text("未喂食", "Hungry"), _text("已抚摸", "Petted") if _was_chicken_petted(chicken_index) else _text("未抚摸", "Not petted")]))
	lines.append(_animal_pasture_status_text("chicken", chicken_index))
	if not _was_chicken_petted(chicken_index):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("抚摸小鸡", "Pet chicken")])
	return lines

func _duck_prompt_lines(duck_index: int) -> Array[String]:
	var lines: Array[String] = []
	if duck_index < 0:
		return lines
	lines.append(_text("%s：%s，心情 %d/100" % [_duck_name(duck_index), _duck_mood_name(duck_index), _duck_mood(duck_index)], "%s: %s, mood %d/100" % [_duck_name(duck_index), _duck_mood_name(duck_index), _duck_mood(duck_index)]))
	lines.append(_text("状态：%s / %s" % [_text("已喂食", "Fed") if _is_duck_fed(duck_index) else _text("未喂食", "Hungry"), _text("已抚摸", "Petted") if _was_duck_petted(duck_index) else _text("未抚摸", "Not petted")], "Status: %s / %s" % [_text("已喂食", "Fed") if _is_duck_fed(duck_index) else _text("未喂食", "Hungry"), _text("已抚摸", "Petted") if _was_duck_petted(duck_index) else _text("未抚摸", "Not petted")]))
	lines.append(_animal_pasture_status_text("duck", duck_index))
	if not _was_duck_petted(duck_index):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("抚摸鸭子", "Pet duck")])
	return lines

func _cow_prompt_lines(cow_index: int) -> Array[String]:
	var lines: Array[String] = []
	if cow_index < 0:
		return lines
	lines.append(_text("%s：%s，心情 %d/100" % [_cow_name(cow_index), _cow_mood_name(cow_index), _cow_mood(cow_index)], "%s: %s, mood %d/100" % [_cow_name(cow_index), _cow_mood_name(cow_index), _cow_mood(cow_index)]))
	lines.append(_text("状态：%s / %s" % [_text("已喂食", "Fed") if _is_cow_fed(cow_index) else _text("未喂食", "Hungry"), _text("已抚摸", "Petted") if _was_cow_petted(cow_index) else _text("未抚摸", "Not petted")], "Status: %s / %s" % [_text("已喂食", "Fed") if _is_cow_fed(cow_index) else _text("未喂食", "Hungry"), _text("已抚摸", "Petted") if _was_cow_petted(cow_index) else _text("未抚摸", "Not petted")]))
	lines.append(_animal_pasture_status_text("cow", cow_index))
	if not _was_cow_petted(cow_index):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("抚摸奶牛", "Pet cow")])
	return lines

# 牛棚小型动物提示行，显示山羊/绵羊的照料状态。
func _barn_small_animal_prompt_lines(animal_type: String, animal_index: int) -> Array[String]:
	var lines: Array[String] = []
	if animal_index < 0:
		return lines
	var mood := _goat_mood(animal_index) if animal_type == "goat" else _sheep_mood(animal_index)
	var is_fed := _is_goat_fed(animal_index) if animal_type == "goat" else _is_sheep_fed(animal_index)
	var is_petted := _was_goat_petted(animal_index) if animal_type == "goat" else _was_sheep_petted(animal_index)
	lines.append(_text("%s：%s，心情 %d/100" % [_barn_small_animal_name(animal_type, animal_index), _animal_mood_name(mood), mood], "%s: %s, mood %d/100" % [_barn_small_animal_name(animal_type, animal_index), _animal_mood_name(mood), mood]))
	lines.append(_text("状态：%s / %s" % [_text("已喂食", "Fed") if is_fed else _text("未喂食", "Hungry"), _text("已抚摸", "Petted") if is_petted else _text("未抚摸", "Not petted")], "Status: %s / %s" % [_text("已喂食", "Fed") if is_fed else _text("未喂食", "Hungry"), _text("已抚摸", "Petted") if is_petted else _text("未抚摸", "Not petted")]))
	lines.append(_animal_pasture_status_text(animal_type, animal_index))
	if not is_petted:
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("抚摸%s" % _barn_animal_type_name(animal_type), "Pet %s" % _barn_animal_type_name(animal_type))])
	return lines

func _on_player_buy_seed_requested(world_position: Vector2, facing_direction: Vector2) -> void:
	if not _is_on_farm():
		if current_interior_room == INTERIOR_SHOP_ID:
			_open_seed_shop_panel()
		return

	var target_cell := _get_target_cell(world_position, facing_direction)
	if farm_ground.is_mine_supply_cell(target_cell) or farm_ground.is_mine_worker_cell(target_cell):
		status_message = _text("矿洞补给服务已移除；现在专注破坏石头寻找梯子", "Mine supply service removed; focus on mining for ladders")
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return
	if not farm_ground.is_seed_shop_cell(target_cell):
		return

	if not _is_seed_shop_open():
		status_message = _seed_shop_closed_text()
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return

	_open_seed_shop_panel()

func _open_seed_shop_panel() -> void:
	if not _is_seed_shop_open():
		status_message = _seed_shop_closed_text()
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	is_paused = true
	inventory_panel.visible = false
	crafting_panel.close_panel()
	chest_panel.close_panel()
	bulletin_board_panel.close_panel()
	fishing_shop_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	festival_activity_panel.close_panel()
	food_select_panel.close_panel()
	fishing_gear_panel.close_panel()
	coop_panel.close_panel()
	pause_menu.close_menu()
	settings_panel.close_panel()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_seed_shop_panel()
	seed_shop_panel.open_panel()
	_update_hud()

func _close_seed_shop_panel() -> void:
	seed_shop_panel.close_panel()
	is_paused = false
	player.set_input_enabled(true)
	_update_placement_preview()
	_update_hud()

func _open_fishing_shop_panel() -> void:
	if _claim_crab_pot_collection_reward():
		return
	is_paused = true
	inventory_panel.visible = false
	crafting_panel.close_panel()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	food_select_panel.close_panel()
	fishing_gear_panel.close_panel()
	coop_panel.close_panel()
	pause_menu.close_menu()
	settings_panel.close_panel()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_fishing_shop_panel()
	fishing_shop_panel.open_panel()
	_update_hud()

func _close_fishing_shop_panel() -> void:
	fishing_shop_panel.close_panel()
	is_paused = false
	player.set_input_enabled(true)
	_update_placement_preview()
	_update_hud()

func _try_open_bulletin_board(world_position: Vector2, facing_direction: Vector2) -> bool:
	if not _is_on_farm():
		return false

	var target_cell := _get_target_cell(world_position, facing_direction)
	if not farm_ground.is_bulletin_board_cell(target_cell):
		return false

	_open_bulletin_board_panel()
	return true

func _try_use_location_interaction(world_position: Vector2, facing_direction: Vector2) -> bool:
	if _is_on_farm():
		var target_cell := _get_target_cell(world_position, facing_direction)
		var chicken_index := _chicken_index_at_prompt(world_position, facing_direction)
		if chicken_index >= 0:
			_pet_chicken(chicken_index)
			return true
		var duck_index := _duck_index_at_prompt(world_position, facing_direction)
		if duck_index >= 0:
			_pet_duck(duck_index)
			return true
		var cow_index := _cow_index_at_prompt(world_position, facing_direction)
		if cow_index >= 0:
			_pet_cow(cow_index)
			return true
		var barn_small_animal := _barn_small_animal_at_prompt(world_position, facing_direction)
		if not barn_small_animal.is_empty():
			_pet_barn_small_animal(str(barn_small_animal.get("animal_type", "goat")), int(barn_small_animal.get("index", -1)))
			return true
		if _is_town_gate_cell(target_cell):
			_enter_town()
			return true
		if _is_player_house_door_cell(target_cell):
			_enter_interior(INTERIOR_HOME_ID)
			return true
		if farm_ground.is_mine_entrance_cell(target_cell):
			_enter_mine()
			return true
		if farm_ground.has_method("is_greenhouse_marker_cell") and farm_ground.is_greenhouse_marker_cell(target_cell):
			_use_greenhouse_marker()
			return true
		if farm_ground.is_coop_cell(target_cell):
			_use_coop()
			return true
		if farm_ground.is_barn_cell(target_cell):
			_use_barn()
			return true
		if _is_seed_shop_door_cell(target_cell):
			if not _is_seed_shop_open():
				status_message = _seed_shop_closed_text()
				_play_cell_feedback("error", FarmGround.SEED_SHOP_CELL, status_message)
				_update_hud()
				return true
			_enter_interior(INTERIOR_SHOP_ID)
			return true
		return false

	if _is_in_mine():
		var mine_target_cell: Vector2i = mine_map.world_to_cell(world_position + facing_direction * mine_map.TILE_SIZE)
		if mine_map.is_exit_cell(mine_target_cell):
			_exit_mine()
			return true
		if mine_map.is_elevator_cell(mine_target_cell):
			_use_mine_elevator()
			return true
		if mine_map.has_method("is_event_chest_cell") and mine_map.is_event_chest_cell(mine_target_cell):
			_claim_mine_event_chest()
			return true
		if mine_map.has_method("is_event_sign_cell") and mine_map.is_event_sign_cell(mine_target_cell):
			status_message = _mine_floor_event_summary()
			_play_mine_cell_feedback("action", mine_target_cell, status_message)
			_update_hud()
			return true
		if mine_map.is_ladder_cell(mine_target_cell):
			_descend_mine_floor()
			return true
		return false

	if _is_in_forest_cave():
		var cave_target_cell: Vector2i = forest_cave_map.world_to_cell(world_position + facing_direction * forest_cave_map.TILE_SIZE)
		return _try_use_forest_cave_cell(cave_target_cell)

	if _is_in_town():
		var town_target_cell: Vector2i = town_map.world_to_cell(world_position + facing_direction * town_map.TILE_SIZE)
		if town_map.is_farm_exit_cell(town_target_cell):
			_exit_town()
			return true
		if town_target_cell == Vector2i(30, 10):
			_enter_forest()
			return true
		if town_target_cell == Vector2i(10, 16):
			_enter_beach()
			return true
		if town_map.has_method("is_community_hall_door_cell") and town_map.is_community_hall_door_cell(town_target_cell):
			_enter_interior(INTERIOR_COMMUNITY_HALL_ID)
			return true
		if town_map.has_method("is_festival_main_stall_cell") and town_map.is_festival_main_stall_cell(town_target_cell):
			_use_festival_main_stall()
			return true
		if town_map.has_method("is_festival_activity_table_cell") and town_map.is_festival_activity_table_cell(town_target_cell):
			_use_festival_activity_table()
			return true
		if town_map.is_notice_board_cell(town_target_cell):
			_use_town_notice_board()
			return true
		if town_map.has_method("is_tackle_stall_cell") and town_map.is_tackle_stall_cell(town_target_cell):
			_open_fishing_shop_panel()
			return true
		if town_map.has_method("is_fishing_sign_cell") and town_map.is_fishing_sign_cell(town_target_cell):
			var signed_location_id := _town_fishing_sign_location_id(town_target_cell)
			var ecology_hint := _water_research_ecology_hint(signed_location_id)
			status_message = "%s  |  %s" % [_fishing_spot_text(signed_location_id), _fishing_tip_text()]
			if not ecology_hint.is_empty():
				status_message = "%s  |  %s" % [status_message, ecology_hint]
			_play_player_feedback("save", status_message)
			_update_hud()
			return true
		return false

	if _is_in_forest():
		var forest_target_cell: Vector2i = forest_map.world_to_cell(world_position + facing_direction * forest_map.TILE_SIZE)
		if forest_map.is_exit_cell(forest_target_cell):
			_exit_forest()
			return true
		if forest_map.has_method("is_trail_exit_cell") and forest_map.is_trail_exit_cell(forest_target_cell):
			_enter_beach(true)
			return true
		if forest_map.has_method("is_fishing_sign_cell") and forest_map.is_fishing_sign_cell(forest_target_cell):
			status_message = "%s  |  %s" % [_fishing_spot_text(FISH_LOCATION_RIVER), _fishing_tip_text()]
			_play_player_feedback("save", status_message)
			_update_hud()
			return true
		if _try_use_outdoor_discovery(LOCATION_FOREST, forest_target_cell):
			return true
		var cave_side := str(forest_map.cave_entrance_side(forest_target_cell))
		if not cave_side.is_empty():
			_enter_forest_cave(cave_side)
			return true
		if forest_map.has_method("is_forage_cell") and forest_map.is_forage_cell(forest_target_cell):
			if forest_map.has_forage_item(forest_target_cell):
				return _pickup_outdoor_forage(LOCATION_FOREST, forest_target_cell)
			if _use_outdoor_landmark_scene(LOCATION_FOREST, forest_target_cell):
				return true
			return _pickup_outdoor_forage(LOCATION_FOREST, forest_target_cell)
			status_message = _text("森林采集点：野莓、蘑菇和季节草药会在后续刷新", "Forest forage: berries, mushrooms, and herbs will refresh in a later pass")
			_play_player_feedback("action", status_message)
			_update_hud()
			return true
		if _use_outdoor_landmark_scene(LOCATION_FOREST, forest_target_cell):
			return true
		return false

	if _is_at_beach():
		var beach_target_cell: Vector2i = beach_map.world_to_cell(world_position + facing_direction * beach_map.TILE_SIZE)
		if beach_map.is_exit_cell(beach_target_cell):
			_exit_beach(false)
			return true
		if beach_map.has_method("is_forest_trail_return_cell") and beach_map.is_forest_trail_return_cell(beach_target_cell):
			_exit_beach(true)
			return true
		if beach_map.has_method("is_fishing_sign_cell") and beach_map.is_fishing_sign_cell(beach_target_cell):
			status_message = "%s  |  %s" % [_fishing_spot_text(FISH_LOCATION_BEACH), _fishing_tip_text()]
			_play_player_feedback("save", status_message)
			_update_hud()
			return true
		if _try_use_outdoor_discovery(LOCATION_BEACH, beach_target_cell):
			return true
		if beach_map.has_method("is_forage_cell") and beach_map.is_forage_cell(beach_target_cell):
			if beach_map.has_forage_item(beach_target_cell):
				return _pickup_outdoor_forage(LOCATION_BEACH, beach_target_cell)
			if _use_outdoor_landmark_scene(LOCATION_BEACH, beach_target_cell):
				return true
			return _pickup_outdoor_forage(LOCATION_BEACH, beach_target_cell)
			status_message = _text("海滩采集点：贝壳、珊瑚和漂流木会在后续刷新", "Beach forage: shells, coral, and driftwood will refresh in a later pass")
			_play_player_feedback("action", status_message)
			_update_hud()
			return true
		if _use_outdoor_landmark_scene(LOCATION_BEACH, beach_target_cell):
			return true
		return false

	var interior_animal := _interior_animal_at_prompt(world_position, facing_direction)
	if not interior_animal.is_empty():
		return _pet_interior_animal(interior_animal)
	var interior_target_cell := _get_interior_target_cell(world_position, facing_direction)
	if interior_map.is_exit_cell(interior_target_cell):
		_exit_interior()
		return true
	if interior_map.is_sleep_cell(interior_target_cell):
		_sleep_and_advance_day()
		return true
	if interior_map.is_calendar_cell(interior_target_cell):
		_use_home_calendar()
		return true
	if interior_map.is_tv_cell(interior_target_cell):
		_use_home_tv()
		return true
	if interior_map.is_cabinet_cell(interior_target_cell):
		_use_home_cabinet()
		return true
	if interior_map.is_fish_trophy_cell(interior_target_cell):
		_use_fish_trophy_display()
		return true
	if interior_map.has_method("artisan_station_id_for_cell"):
		var artisan_station_id := str(interior_map.artisan_station_id_for_cell(interior_target_cell))
		if not artisan_station_id.is_empty():
			_use_artisan_station(artisan_station_id)
			return true
	if interior_map.is_decor_cell(interior_target_cell):
		_use_home_decor_spot(interior_target_cell)
		return true
	if interior_map.is_kitchen_cell(interior_target_cell):
		_use_home_kitchen()
		return true
	if interior_map.is_shop_counter_cell(interior_target_cell):
		_open_seed_shop_panel()
		return true
	if interior_map.is_community_hall_display_cell(interior_target_cell):
		_use_community_hall_display(interior_target_cell)
		return true
	if interior_map.has_method("is_animal_management_cell") and interior_map.is_animal_management_cell(interior_target_cell):
		_use_animal_room_management()
		return true
	return false

func _use_home_calendar() -> void:
	var lines := [
		_format_calendar(),
		_season_days_left_text(),
		_season_warning_text(),
		_town_calendar_text(),
	]
	if _has_unfinished_board_quest():
		lines.append(_text("公告板委托今日截止", "Board commission is due today"))
	var latest_mine_summary := _latest_mine_run_calendar_text()
	if not latest_mine_summary.is_empty():
		lines.append(latest_mine_summary)
	status_message = "  路  ".join(_non_empty_strings(lines))
	_play_player_feedback("save", status_message)
	_update_hud()

func _use_home_tv() -> void:
	if _try_upgrade_house():
		return
	if _try_learn_tv_recipe():
		return
	status_message = _text(
		"天气预报：今天%s，明天%s" % [_weather_name(current_weather), _weather_name(tomorrow_weather)],
		"Weather: today %s, tomorrow %s" % [_weather_name(current_weather), _weather_name(tomorrow_weather)]
	)
	if _is_rainy_day():
		status_message = "%s  路  %s" % [status_message, _text("今天作物已自动浇水", "Crops are auto-watered today")]
	_play_player_feedback("water", status_message)
	_update_hud()

func _use_home_cabinet() -> void:
	_open_home_cabinet_panel()

func _use_fish_trophy_display() -> void:
	_open_fish_trophy_panel()

func _try_upgrade_house() -> bool:
	if house_level >= HOUSE_MAX_LEVEL:
		return false
	var next_level := house_level + 1
	var upgrade: Dictionary = HOUSE_UPGRADE_DEFINITIONS.get(next_level, {})
	if upgrade.is_empty():
		return false
	if gold < int(upgrade.get("gold", 0)) or wood < int(upgrade.get("wood", 0)) or stone < int(upgrade.get("stone", 0)):
		status_message = _house_upgrade_requirement_text(next_level)
		_play_player_feedback("error", status_message)
		_update_hud()
		return true
	gold -= int(upgrade.get("gold", 0))
	wood -= int(upgrade.get("wood", 0))
	stone -= int(upgrade.get("stone", 0))
	house_level = next_level
	status_message = _text("房屋已升级到 Lv.%d" % house_level, "House upgraded to Lv.%d" % house_level)
	if _greenhouse_auto_water_unlocked():
		status_message = "%s %s" % [status_message, _text("温室水管已接入自动浇水。", "Greenhouse pipes now auto-water.")]
	_play_player_feedback("save", status_message)
	_update_hud()
	return true

func _ensure_tool_levels() -> void:
	for tool_id in TOOL_ORDER:
		tool_levels[tool_id] = clampi(int(tool_levels.get(tool_id, 1)), 1, TOOL_MAX_LEVEL)

func _tool_level(tool_id: String) -> int:
	_ensure_tool_levels()
	return clampi(int(tool_levels.get(tool_id, 1)), 1, TOOL_MAX_LEVEL)

func _tool_name(tool_id: String) -> String:
	if language == "zh" and DISPLAY_TOOL_NAMES_ZH.has(tool_id):
		return str(DISPLAY_TOOL_NAMES_ZH[tool_id])
	var definition: Dictionary = TOOL_UPGRADE_DEFINITIONS.get(tool_id, {})
	return _text(str(definition.get("zh", tool_id)), str(definition.get("en", tool_id)))

func _tool_level_name(level: int) -> String:
	var index := clampi(level, 1, TOOL_MAX_LEVEL)
	if language == "zh":
		return DISPLAY_TOOL_LEVEL_NAMES_ZH[index]
	return _text(TOOL_LEVEL_NAMES_ZH[index], TOOL_LEVEL_NAMES_EN[index])

func _tool_upgrade_recipe_id(tool_id: String) -> String:
	return "tool_upgrade:%s" % tool_id

func _tool_id_from_upgrade_recipe(recipe_id: String) -> String:
	if not recipe_id.begins_with("tool_upgrade:"):
		return ""
	return recipe_id.trim_prefix("tool_upgrade:")

func _tool_upgrade_cost(tool_id: String, next_level: int) -> Dictionary:
	var definition: Dictionary = TOOL_UPGRADE_DEFINITIONS.get(tool_id, {})
	var costs: Dictionary = definition.get("costs", {})
	return costs.get(next_level, {})

func _tool_upgrade_recipes() -> Array[Dictionary]:
	_ensure_tool_levels()
	var recipes: Array[Dictionary] = []
	for tool_id in TOOL_ORDER:
		var current_level := _tool_level(tool_id)
		var next_level := current_level + 1
		if next_level > TOOL_MAX_LEVEL:
			recipes.append({
				"id": _tool_upgrade_recipe_id(tool_id),
				"zh": "%s Lv.%d" % [_tool_name(tool_id), current_level],
				"en": "%s Lv.%d" % [_tool_name(tool_id), current_level],
				"cost": {},
				"effect_zh": "已满级",
				"effect_en": "Max level",
				"unlocked": false,
				"unlock_zh": "已满级",
				"unlock_en": "Max level",
			})
			continue
		recipes.append({
			"id": _tool_upgrade_recipe_id(tool_id),
			"zh": "升级%s到%s Lv.%d" % [_tool_name(tool_id), _tool_level_name(next_level), next_level],
			"en": "Upgrade %s to %s Lv.%d" % [_tool_name(tool_id), _tool_level_name(next_level), next_level],
			"cost": _tool_upgrade_cost(tool_id, next_level),
			"effect_zh": _tool_upgrade_effect_text(tool_id, next_level, "zh"),
			"effect_en": _tool_upgrade_effect_text(tool_id, next_level, "en"),
		})
	return recipes

func _tool_upgrade_effect_text(tool_id: String, next_level: int, target_language: String) -> String:
	var lower_cost := _text_for_language("体力消耗降低", "Lower stamina cost", target_language)
	if tool_id == "pickaxe":
		var damage_text := _text_for_language("采矿伤害 %d" % next_level, "mining damage %d" % next_level, target_language)
		if next_level >= 3:
			return "%s，%s，%s" % [lower_cost, damage_text, _text_for_language("十字范围采矿", "cross-area mining", target_language)]
		return "%s，%s" % [lower_cost, damage_text]
	if next_level >= 3 and ["hoe", "watering_can"].has(tool_id):
		return "%s，%s" % [lower_cost, _text_for_language("前方 3 格", "3 tiles ahead", target_language)]
	if next_level >= 3 and ["axe", "pickaxe", "scythe"].has(tool_id):
		return "%s，%s" % [lower_cost, _text_for_language("十字范围清理", "cross-area clearing", target_language)]
	return lower_cost

func _try_upgrade_tool(tool_id: String) -> bool:
	if not TOOL_ORDER.has(tool_id):
		return false
	var current_level := _tool_level(tool_id)
	var next_level := current_level + 1
	if next_level > TOOL_MAX_LEVEL:
		status_message = _text("%s已满级" % _tool_name(tool_id), "%s is max level" % _tool_name(tool_id))
		_play_player_feedback("error", status_message)
		_update_hud()
		return true
	var cost := _tool_upgrade_cost(tool_id, next_level)
	if not _can_afford_tool_upgrade(cost):
		status_message = _tool_upgrade_requirement_text(tool_id, next_level, cost)
		_play_player_feedback("error", status_message)
		_update_hud()
		return true
	_spend_tool_upgrade_cost(cost)
	tool_levels[tool_id] = next_level
	status_message = _text("%s升级到 Lv.%d" % [_tool_name(tool_id), next_level], "%s upgraded to Lv.%d" % [_tool_name(tool_id), next_level])
	_play_player_feedback("save", status_message)
	_update_hud()
	return true

func _can_afford_tool_upgrade(cost: Dictionary) -> bool:
	return gold >= int(cost.get("gold", 0)) and wood >= int(cost.get("wood", 0)) and stone >= int(cost.get("stone", 0))

func _spend_tool_upgrade_cost(cost: Dictionary) -> void:
	gold -= int(cost.get("gold", 0))
	wood -= int(cost.get("wood", 0))
	stone -= int(cost.get("stone", 0))

func _tool_upgrade_requirement_text(tool_id: String, next_level: int, cost: Dictionary) -> String:
	return _text(
		"升级%s Lv.%d 需要 %dG、%d 木材、%d 石头" % [_tool_name(tool_id), next_level, int(cost.get("gold", 0)), int(cost.get("wood", 0)), int(cost.get("stone", 0))],
		"%s Lv.%d needs %dG, %d wood, %d stone" % [_tool_name(tool_id), next_level, int(cost.get("gold", 0)), int(cost.get("wood", 0)), int(cost.get("stone", 0))]
	)

func _fishing_rod_level() -> int:
	# 鱼竿不占快捷栏，单独保存等级；旧存档缺字段时默认 Lv.1。
	fishing_rod_level = clampi(fishing_rod_level, 1, FISHING_ROD_MAX_LEVEL)
	fishing_rod_level = clampi(fishing_rod_level, 1, FISHING_ROD_MAX_LEVEL)
	return fishing_rod_level

func _fishing_rod_upgrade_recipe_id(next_level: int) -> String:
	return "%s%d" % [FISHING_ROD_UPGRADE_PREFIX, next_level]

func _fishing_rod_upgrade_level_from_recipe(recipe_id: String) -> int:
	if not recipe_id.begins_with(FISHING_ROD_UPGRADE_PREFIX):
		return 0
	return clampi(int(recipe_id.trim_prefix(FISHING_ROD_UPGRADE_PREFIX)), 0, FISHING_ROD_MAX_LEVEL)

func _fishing_rod_upgrade_recipes() -> Array[Dictionary]:
	var recipes: Array[Dictionary] = []
	var current_level := _fishing_rod_level()
	var next_level := current_level + 1
	if next_level > FISHING_ROD_MAX_LEVEL:
		recipes.append({
			"id": _fishing_rod_upgrade_recipe_id(current_level),
			"zh": "鱼竿 Lv.%d" % current_level,
			"en": "Fishing Rod Lv.%d" % current_level,
			"cost": {},
			"effect_zh": "已满级",
			"effect_en": "Max level",
			"unlocked": false,
			"unlock_zh": "已满级",
			"unlock_en": "Max level",
		})
		return recipes
	recipes.append({
		"id": _fishing_rod_upgrade_recipe_id(next_level),
		"zh": "升级鱼竿到 Lv.%d" % next_level,
		"en": "Upgrade Fishing Rod to Lv.%d" % next_level,
		"cost": _fishing_rod_upgrade_cost(next_level),
		"effect_zh": _fishing_rod_upgrade_effect_text(next_level, "zh"),
		"effect_en": _fishing_rod_upgrade_effect_text(next_level, "en"),
	})
	return recipes

func _fishing_rod_upgrade_cost(next_level: int) -> Dictionary:
	return (FISHING_ROD_UPGRADE_COSTS.get(next_level, {}) as Dictionary).duplicate(true)

func _fishing_rod_upgrade_effect_text(next_level: int, target_language: String) -> String:
	if next_level >= 3:
		return "捕获条更大，鱼挣扎明显降低" if target_language == "zh" else "Larger catch bar, much calmer fish"
	return "捕获条变大，鱼挣扎降低" if target_language == "zh" else "Larger catch bar, calmer fish"

func _try_upgrade_fishing_rod(next_level: int) -> bool:
	var current_level := _fishing_rod_level()
	if next_level <= current_level:
		status_message = _text("鱼竿已经达到 Lv.%d" % current_level, "Fishing Rod is already Lv.%d" % current_level)
		_play_player_feedback("error", status_message)
		_update_hud()
		return true
	if next_level != current_level + 1 or next_level > FISHING_ROD_MAX_LEVEL:
		status_message = _text("鱼竿已满级", "Fishing Rod is max level")
		_play_player_feedback("error", status_message)
		_update_hud()
		return true
	var cost := _fishing_rod_upgrade_cost(next_level)
	if not _can_afford_fishing_rod_upgrade(cost):
		status_message = _fishing_rod_upgrade_requirement_text(next_level, cost)
		_play_player_feedback("error", status_message)
		_update_hud()
		return true
	_spend_fishing_rod_upgrade_cost(cost)
	fishing_rod_level = next_level
	status_message = _text("鱼竿升级到 Lv.%d" % fishing_rod_level, "Fishing Rod upgraded to Lv.%d" % fishing_rod_level)
	_play_player_feedback("save", status_message)
	_update_hud()
	return true

func _can_afford_fishing_rod_upgrade(cost: Dictionary) -> bool:
	for item_id in cost.keys():
		if str(item_id) == "gold":
			if gold < int(cost[item_id]):
				return false
			continue
		if _get_inventory_item_count(str(item_id)) < int(cost[item_id]):
			return false
	return true

func _spend_fishing_rod_upgrade_cost(cost: Dictionary) -> void:
	for item_id in cost.keys():
		if str(item_id) == "gold":
			gold -= int(cost[item_id])
			continue
		_remove_inventory_item(str(item_id), int(cost[item_id]))

func _fishing_rod_upgrade_requirement_text(next_level: int, cost: Dictionary) -> String:
	return _text(
		"升级鱼竿 Lv.%d 需要：%s" % [next_level, _format_resource_cost(cost)],
		"Fishing Rod Lv.%d needs: %s" % [next_level, _format_resource_cost(cost)]
	)

func _open_home_cabinet_panel() -> void:
	storage_panel_mode = "home_cabinet"
	opened_chest_cell = Vector2i(-9999, -9999)
	is_paused = true
	inventory_panel.visible = false
	crafting_panel.close_panel()
	bulletin_board_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	food_select_panel.close_panel()
	fish_trophy_panel.close_panel()
	coop_panel.close_panel()
	pause_menu.close_menu()
	settings_panel.close_panel()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_chest_panel()
	chest_panel.open_panel()
	_update_hud()

func _home_cabinet_capacity() -> int:
	return int(HOUSE_UPGRADE_DEFINITIONS.get(house_level, {}).get("cabinet_slots", 12))

func _home_cabinet_used_slots() -> int:
	var used := 0
	for item_id in home_cabinet_items.keys():
		if int(home_cabinet_items[item_id]) > 0:
			used += 1
	return used

func _home_cabinet_space_for_item(item_id: String) -> int:
	var current := int(home_cabinet_items.get(item_id, 0))
	if current > 0:
		return maxi(ITEM_STACK_LIMIT - current, 0)
	if _home_cabinet_used_slots() >= _home_cabinet_capacity():
		return 0
	return ITEM_STACK_LIMIT

func _max_stamina_for_house() -> int:
	return MAX_STAMINA + int(HOUSE_UPGRADE_DEFINITIONS.get(house_level, {}).get("stamina_bonus", 0))

func _house_upgrade_requirement_text(next_level: int) -> String:
	var upgrade: Dictionary = HOUSE_UPGRADE_DEFINITIONS.get(next_level, {})
	return _text(
		"升级 Lv.%d 需要 %d 金币、%d 木材、%d 石头" % [next_level, int(upgrade.get("gold", 0)), int(upgrade.get("wood", 0)), int(upgrade.get("stone", 0))],
		"Lv.%d needs %dG, %d wood, %d stone" % [next_level, int(upgrade.get("gold", 0)), int(upgrade.get("wood", 0)), int(upgrade.get("stone", 0))]
	)

func _house_upgrade_preview_text() -> String:
	if house_level >= HOUSE_MAX_LEVEL:
		return _text("房屋已满级", "House is max level")
	var next_level := house_level + 1
	var upgrade: Dictionary = HOUSE_UPGRADE_DEFINITIONS.get(next_level, {})
	if next_level >= HOUSE_MAX_LEVEL and _has_community_unlock("greenhouse_marker"):
		return _text(
			"升级 Lv.%d：柜子 %d 格，睡醒体力 +%d，接入温室水管" % [next_level, int(upgrade.get("cabinet_slots", 12)), int(upgrade.get("stamina_bonus", 0))],
			"Lv.%d: cabinet %d slots, sleep stamina +%d, greenhouse pipes" % [next_level, int(upgrade.get("cabinet_slots", 12)), int(upgrade.get("stamina_bonus", 0))]
		)
	return _text(
		"升级 Lv.%d：柜子 %d 格，睡醒体力 +%d" % [next_level, int(upgrade.get("cabinet_slots", 12)), int(upgrade.get("stamina_bonus", 0))],
		"Lv.%d: cabinet %d slots, sleep stamina +%d" % [next_level, int(upgrade.get("cabinet_slots", 12)), int(upgrade.get("stamina_bonus", 0))]
	)

func _house_level_text() -> String:
	return _text("房屋 Lv.%d" % house_level, "House Lv.%d" % house_level)

func _has_extra_decor_spot() -> bool:
	return house_level >= 2

func _has_kitchen() -> bool:
	return house_level >= 3

func _kitchen_status_text() -> String:
	if not _has_kitchen():
		return _text("Lv.3 解锁厨房", "Lv.3 unlocks kitchen")
	return _text(
		"食谱书：%d/%d 已解锁；%s 选择料理" % [_unlocked_cooking_recipe_count(), COOKING_RECIPES.size(), _get_action_key_label("eat_food")],
		"Recipe book: %d/%d unlocked; %s choose food" % [_unlocked_cooking_recipe_count(), COOKING_RECIPES.size(), _get_action_key_label("eat_food")]
	)

func _is_home_cabinet_panel_open() -> bool:
	return storage_panel_mode == "home_cabinet"

func _use_legacy_home_cabinet_quick_transfer() -> void:
	var item_id := _first_storable_inventory_item()
	if item_id.is_empty():
		var cabinet_item_id := _first_home_cabinet_item()
		if cabinet_item_id.is_empty():
			status_message = _text("储物柜是空的", "Cabinet is empty")
			_play_player_feedback("error", status_message)
		elif not _can_add_inventory_item(cabinet_item_id, 1):
			status_message = _inventory_full_text()
			_play_player_feedback("error", status_message)
		else:
			home_cabinet_items[cabinet_item_id] = int(home_cabinet_items.get(cabinet_item_id, 0)) - 1
			if int(home_cabinet_items[cabinet_item_id]) <= 0:
				home_cabinet_items.erase(cabinet_item_id)
			_add_inventory_item(cabinet_item_id, 1)
			status_message = _text("储物柜取出：%s x1" % _storage_item_name(cabinet_item_id), "Cabinet withdrew: %s x1" % _storage_item_name(cabinet_item_id))
			_play_player_feedback("save", status_message)
		_update_hud()
		return
	if not _remove_inventory_item(item_id, 1):
		return
	home_cabinet_items[item_id] = int(home_cabinet_items.get(item_id, 0)) + 1
	status_message = _text("储物柜存入：%s x1" % _storage_item_name(item_id), "Cabinet stored: %s x1" % _storage_item_name(item_id))
	_play_player_feedback("save", status_message)
	_update_hud()

func _use_home_decor_spot(target_cell := Vector2i.ZERO) -> void:
	var decor_key := _decor_key_for_cell(target_cell)
	var current_decor := str(home_decor_item_ids.get(decor_key, ""))
	if current_decor.is_empty():
		if int(crafted_items.get("fiber_decor", 0)) <= 0:
			status_message = _text("需要纤维装饰才能布置这里", "Needs Fiber Decor to decorate this spot")
			_play_player_feedback("error", status_message)
			_update_hud()
			return
		crafted_items["fiber_decor"] = int(crafted_items.get("fiber_decor", 0)) - 1
		if int(crafted_items["fiber_decor"]) <= 0:
			crafted_items.erase("fiber_decor")
		home_decor_item_ids[decor_key] = "fiber_decor"
		status_message = _text("已布置：纤维装饰", "Placed: Fiber Decor")
	else:
		if not _can_add_inventory_item(current_decor, 1):
			status_message = _inventory_full_text()
			_play_player_feedback("error", status_message)
			_update_hud()
			return
		_add_inventory_item(current_decor, 1)
		status_message = _text("已收回：%s" % _craft_item_name(current_decor), "Recovered: %s" % _craft_item_name(current_decor))
		home_decor_item_ids.erase(decor_key)
	home_decor_item_id = str(home_decor_item_ids.get("main", ""))
	_refresh_home_decor_visual()
	_play_player_feedback("action", status_message)
	_update_hud()

func _use_home_kitchen() -> void:
	if not _has_kitchen():
		status_message = _text("厨房需要房屋 Lv.3 解锁", "Kitchen unlocks at house Lv.3")
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	_open_kitchen_panel()

func _decor_key_for_cell(cell: Vector2i) -> String:
	if cell == Vector2i(7, 4):
		return "extra"
	return "main"

func _enter_interior(room_id: String) -> void:
	_clear_fishing_recast_cache()
	current_location = LOCATION_INTERIOR
	current_interior_room = _normalize_interior_room_id(room_id)
	_apply_location_state()
	var spawn_cell: Vector2i = interior_map.spawn_cell_for_room(current_interior_room)
	player.global_position = interior_map.cell_to_world_center(spawn_cell)
	player.facing_direction = Vector2.UP
	farm_ground.clear_placement_preview()
	_refresh_interior_animal_nodes()
	status_message = _text("进入%s" % interior_map.room_name(language), "Entered %s" % interior_map.room_name(language))
	_play_player_feedback("action", status_message)
	_try_show_community_hall_entry_feedback()
	_update_hud()

func _exit_interior() -> void:
	_clear_fishing_recast_cache()
	var exited_room := current_interior_room
	current_location = LOCATION_TOWN if exited_room == INTERIOR_COMMUNITY_HALL_ID else LOCATION_FARM
	current_interior_room = ""
	_apply_location_state()
	_refresh_interior_animal_nodes()
	if exited_room == INTERIOR_COMMUNITY_HALL_ID:
		player.global_position = town_map.cell_to_world_center(town_map.COMMUNITY_HALL_DOOR_CELL + Vector2i(0, 1))
		player.facing_direction = Vector2.DOWN
		status_message = _text("回到小镇广场", "Back to town square")
	else:
		var spawn_cell := _farm_spawn_cell_for_exited_interior(exited_room)
		player.global_position = farm_ground.cell_to_world_center(spawn_cell)
		player.facing_direction = Vector2.DOWN
		status_message = _text("回到农场", "Back outside")
	_play_player_feedback("action", status_message)
	_update_hud()

func _farm_spawn_cell_for_exited_interior(room_id: String) -> Vector2i:
	match room_id:
		INTERIOR_SHOP_ID:
			return SEED_SHOP_OUTDOOR_SPAWN_CELL
		INTERIOR_COOP_ID:
			return FarmGround.COOP_CELL + Vector2i(0, 1)
		INTERIOR_BARN_ID:
			return FarmGround.BARN_CELL + Vector2i(0, 1)
		_:
			return PLAYER_HOUSE_OUTDOOR_SPAWN_CELL

func _use_animal_room_management() -> void:
	if current_interior_room == INTERIOR_BARN_ID:
		_open_barn_panel()
		return
	if current_interior_room == INTERIOR_COOP_ID:
		_open_coop_panel()

func _mine_floor_event_preview_rows(start_floor: int, max_rows := 3) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var floor_number := maxi(start_floor, 1)
	if floor_number % 5 != 0:
		floor_number += 5 - (floor_number % 5)
	while rows.size() < max_rows:
		var event_type := _mine_floor_event_type_for_floor(floor_number)
		if not event_type.is_empty():
			rows.append({
				"floor": floor_number,
				"type": event_type,
				"name": _mine_floor_event_name_for_type(event_type),
				"summary": _mine_floor_event_summary_for_type(event_type),
				"tag": "B%d" % floor_number,
			})
		floor_number += 5
	return rows

func _normalize_mine_route_choice(route_id: String) -> String:
	return "balanced"

func _sync_mine_route_to_map() -> void:
	mine_route_choice = "balanced"
	if mine_map != null and mine_map.has_method("set_route_choice"):
		mine_map.set_route_choice("balanced")

func _mine_route_name(route_id := "") -> String:
	return _text("基础矿洞", "Classic Mine")

func _mine_route_summary(route_id := "") -> String:
	return _text("敲矿找梯子，每 5 层解锁电梯", "Break rocks for ladders; elevators unlock every 5 floors")

func _mine_route_hazard_interval_multiplier() -> float:
	return 1.0

func _mine_route_hazard_damage_multiplier() -> float:
	return 1.0

func _mine_route_reward_multiplier() -> float:
	return 1.0

func _is_mine_route_choice_floor(floor_number: int) -> bool:
	return false

func _is_mine_route_sign_cell(cell: Vector2i) -> bool:
	if not _is_in_mine() or not _is_mine_route_choice_floor(mine_map.current_floor):
		return false
	if mine_map.has_method("event_sign_cell"):
		return cell == mine_map.event_sign_cell()
	return cell == Vector2i(8, 1)

func _mine_route_choice_hint() -> String:
	return ""

func _cycle_mine_route_choice() -> void:
	_sync_mine_route_to_map()
	status_message = _text("矿洞路线选择已移除；经典挖矿循环已启用", "Mine route choices removed; classic mine loop active")
	_update_hud()

func _mine_floor_event_type_for_floor(floor_number: int) -> String:
	if floor_number <= 0 or floor_number % 5 != 0:
		return ""
	match (floor_number / 5) % 3:
		1:
			return "safe"
		2:
			return "treasure"
		_:
			return "vein"

func _mine_floor_event_name_for_type(event_type: String) -> String:
	match event_type:
		"safe":
			return _text("安全房", "Safe Room")
		"treasure":
			return _text("宝箱房", "Treasure Room")
		"vein":
			return _text("矿脉房", "Ore Vein Room")
		_:
			return ""

func _mine_floor_event_summary_for_type(event_type: String) -> String:
	match event_type:
		"safe":
			return _text("无落石/敌人", "No hazards")
		"treasure":
			return _text("一次性宝箱", "One chest")
		"vein":
			return _text("额外矿脉", "Extra ore")
		_:
			return ""

func _mine_next_event_preview_text() -> String:
	return ""

func _mine_reputation_level() -> int:
	return 1

func _mine_reputation_next_threshold() -> int:
	var level := _mine_reputation_level()
	if level >= MINE_REPUTATION_LEVEL_THRESHOLDS.size():
		return int(MINE_REPUTATION_LEVEL_THRESHOLDS[MINE_REPUTATION_LEVEL_THRESHOLDS.size() - 1])
	return int(MINE_REPUTATION_LEVEL_THRESHOLDS[level])

func _mine_reputation_summary_text() -> String:
	return _text("基础矿洞循环", "Classic mine loop")

func _mine_reputation_unlock_summary() -> String:
	return _text("敲矿找梯子，每 5 层解锁电梯", "Break rocks for ladders; elevators unlock every 5 floors")

func _mine_reputation_unlock_text(required_level: int, target_language: String) -> String:
	return "当前版本未开放" if target_language == "zh" else "Unavailable in this build"

func _is_mine_supply_recipe(recipe_id: String) -> bool:
	return ["mine_ladder_kit", "mine_bomb"].has(recipe_id)

func _is_mine_supply_unlocked(recipe: Dictionary) -> bool:
	return false

func _mine_risk_target_floor(context: String) -> int:
	if context == "elevator":
		return 1 if mine_map.current_floor > 1 else mine_deepest_unlocked_floor
	return _mine_entry_floor()

func _mine_risk_subtitle(context: String, target_floor: int) -> String:
	if context == "elevator":
		return _text("电梯目标：B%d。确认状态后再移动。", "Elevator target: B%d. Check your status first.") % target_floor
	return _text("入口目标：B%d。今天是否适合下矿？", "Entry target: B%d. Is today a good mine day?") % target_floor

func _mine_risk_action_label(context: String) -> String:
	if context == "elevator":
		var target_floor := _mine_risk_target_floor(context)
		return _text("乘电梯到 B%d" % target_floor, "Elevator to B%d" % target_floor)
	return _text("进入矿洞", "Enter Mine")

func _mine_depth_tier_for_floor(floor_number: int) -> int:
	# 和 MineMap 的楼层分层保持一致，让敌人、风险和奖励围绕同一条深度曲线。
	if mine_map != null and mine_map.has_method("depth_tier_for_floor"):
		return int(mine_map.depth_tier_for_floor(floor_number))
	if floor_number >= 16:
		return MINE_DEPTH_TIER_DEEP
	if floor_number >= 6:
		return MINE_DEPTH_TIER_MID
	return MINE_DEPTH_TIER_SHALLOW

func _mine_depth_tier_name(floor_number: int) -> String:
	match _mine_depth_tier_for_floor(floor_number):
		MINE_DEPTH_TIER_DEEP:
			return _text("深层", "Deep")
		MINE_DEPTH_TIER_MID:
			return _text("中层", "Mid")
		_:
			return _text("浅层", "Shallow")

func _recommended_mine_health(target_floor: int) -> int:
	match _mine_depth_tier_for_floor(target_floor):
		MINE_DEPTH_TIER_DEEP:
			return 36
		MINE_DEPTH_TIER_MID:
			return 28
		_:
			return 22 if target_floor >= MINE_DANGER_START_FLOOR else 14

func _recommended_mine_stamina(target_floor: int) -> int:
	match _mine_depth_tier_for_floor(target_floor):
		MINE_DEPTH_TIER_DEEP:
			return 62
		MINE_DEPTH_TIER_MID:
			return 44
		_:
			return 30 if target_floor >= MINE_DANGER_START_FLOOR else 18

func _mine_possible_drop_rows(target_floor: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = [
		{"tag": _text("矿石", "Ore"), "name": _storage_item_name("stone")},
	]
	var tier := _mine_depth_tier_for_floor(target_floor)
	if target_floor >= 2:
		rows.append({"tag": _text("矿石", "Ore"), "name": _storage_item_name("copper_ore")})
	if tier >= MINE_DEPTH_TIER_MID:
		rows.append({"tag": _text("矿石", "Ore"), "name": _storage_item_name("iron_ore")})
	if tier >= MINE_DEPTH_TIER_DEEP:
		rows.append({"tag": _text("稀有", "Rare"), "name": _storage_item_name("gemstone")})
	if target_floor >= MINE_ENEMY_START_FLOOR:
		rows.append({"tag": _text("敌人", "Enemy"), "name": _storage_item_name("fiber")})
	if tier >= MINE_DEPTH_TIER_MID:
		rows.append({"tag": _text("敌人", "Enemy"), "name": _storage_item_name("copper_ore")})
	if tier >= MINE_DEPTH_TIER_MID:
		rows.append({"tag": _text("敌人", "Enemy"), "name": _storage_item_name("iron_ore")})
	return rows

func _mine_goal_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for goal_id in ["copper_10", "reach_b10", "defeat_3"]:
		var goal := _mine_goal_definition(goal_id)
		goal["selected"] = goal_id == selected_mine_goal_id
		rows.append(goal)
	return rows

func _mine_goal_definition(goal_id: String) -> Dictionary:
	match goal_id:
		"reach_b10":
			return {
				"id": goal_id,
				"title": _text("抵达 B10", "Reach B10"),
				"description": _mine_goal_reward_preview(goal_id),
			}
		"defeat_3":
			return {
				"id": goal_id,
				"title": _text("击败 3 个敌人", "Defeat 3 enemies"),
				"description": _mine_goal_reward_preview(goal_id),
			}
		_:
			return {
				"id": "copper_10",
				"title": _text("采 10 个铜矿", "Mine 10 copper"),
				"description": _mine_goal_reward_preview("copper_10"),
			}

# 记录一趟下矿的起点和初始物品快照。
func _begin_mine_run() -> void:
	mine_run_active = true
	# 当前矿洞主线移除了每日目标，结算只展示本次探索获得与损失。
	active_mine_goal_id = ""
	mine_run_start_floor = int(mine_map.current_floor)
	mine_run_deepest_floor = int(mine_map.current_floor)
	mine_run_started_day = current_day
	mine_run_start_gold = gold
	mine_run_start_items = _mine_run_item_snapshot()
	mine_run_loot.clear()
	mine_run_losses.clear()
	mine_run_enemies_defeated = 0
	mine_run_result = ""

func _update_mine_run_deepest_floor() -> void:
	if not mine_run_active:
		return
	mine_run_deepest_floor = maxi(mine_run_deepest_floor, int(mine_map.current_floor))

func _record_mine_run_loot(item_id: String, amount: int) -> void:
	if not mine_run_active or item_id.is_empty() or amount <= 0:
		return
	mine_run_loot[item_id] = int(mine_run_loot.get(item_id, 0)) + amount

func _record_mine_resource_drop(ore_type: String, item_id: String, amount: int, extra_reward: int) -> void:
	# 矿洞图鉴已从当前主线移除；本函数保留为空操作，兼容旧调用点。
	pass

func _record_mine_run_loss(item_id: String, amount: int) -> void:
	if not mine_run_active or item_id.is_empty() or amount <= 0:
		return
	mine_run_losses[item_id] = int(mine_run_losses.get(item_id, 0)) + amount

func _record_mine_enemy_defeated() -> void:
	if not mine_run_active:
		return
	mine_run_enemies_defeated += 1

func _finish_mine_run(result: String) -> void:
	if not mine_run_active:
		return
	_update_mine_run_deepest_floor()
	mine_run_result = result
	var goal_complete := false
	var goal_rewards := {}
	_record_mine_run_history(result, goal_complete, goal_rewards)
	mine_run_active = false
	active_mine_goal_id = ""
	status_message = _mine_run_result_text(result)
	_play_player_feedback("error" if result == "knockout" else "action", status_message)
	_update_hud()

func _mine_run_summary_data(result: String, goal_complete: bool, goal_rewards: Dictionary) -> Dictionary:
	return {
		"title": _text("下矿总结", "Mine Summary"),
		"subtitle": _mine_run_result_text(result),
		"rewards": [
			_text("最深层：B%d（从 B%d 开始） 击败：%d" % [mine_run_deepest_floor, mine_run_start_floor, mine_run_enemies_defeated], "Deepest: B%d (started B%d) Defeated: %d" % [mine_run_deepest_floor, mine_run_start_floor, mine_run_enemies_defeated]),
			_text("获得：%s" % _mine_run_compact_items_text(mine_run_loot, _text("无", "None")), "Loot: %s" % _mine_run_compact_items_text(mine_run_loot, _text("None", "None"))),
			_text("损失：%s；净收益：%s" % [_mine_run_compact_items_text(mine_run_losses, _text("无", "None")), _mine_run_net_text()], "Lost: %s; Net: %s" % [_mine_run_compact_items_text(mine_run_losses, _text("None", "None")), _mine_run_net_text()]),
		],
	}

func _mine_run_result_text(result: String) -> String:
	if result == "knockout":
		return _text("你在矿洞中昏迷，被送回家休息。", "You were knocked out in the mine and sent home.")
	return _text("你安全撤离了矿洞。", "You evacuated the mine safely.")

func _is_mine_goal_complete() -> bool:
	match active_mine_goal_id:
		"reach_b10":
			return mine_run_deepest_floor >= 10
		"defeat_3":
			return mine_run_enemies_defeated >= 3
		_:
			return int(mine_run_loot.get("copper_ore", 0)) >= 10

func _mine_goal_title(goal_id: String) -> String:
	return str(_mine_goal_definition(goal_id).get("title", _mine_goal_definition("copper_10").get("title", "")))

func _mine_goal_reward_preview(goal_id: String) -> String:
	var rewards := _mine_goal_rewards(goal_id)
	return _text("奖励：%s" % _reward_summary_text_for_history(rewards, "zh"), "Reward: %s" % _reward_summary_text_for_history(rewards, "en"))

func _mine_goal_rewards(goal_id: String) -> Dictionary:
	var rewards: Dictionary = MINE_GOAL_REWARDS.get(goal_id, MINE_GOAL_REWARDS.get("copper_10", {}))
	return rewards.duplicate(true)

func _apply_mine_goal_rewards(rewards: Dictionary) -> void:
	if rewards.is_empty():
		return
	gold += int(rewards.get("gold", 0))
	mine_reputation += int(rewards.get("mine_reputation", 0))
	for item_id in rewards.keys():
		var reward_item_id := str(item_id)
		if _is_non_item_reward_id(reward_item_id):
			continue
		var amount := int(rewards[item_id])
		if amount <= 0:
			continue
		if _can_add_inventory_item(reward_item_id, amount):
			_add_inventory_item(reward_item_id, amount)
		else:
			_drop_item_at_cell(_mine_goal_reward_drop_cell(), reward_item_id, amount)

func _mine_goal_reward_drop_cell() -> Vector2i:
	if _is_on_farm():
		return farm_ground.world_to_cell(_get_player_foot_position())
	return MINE_OUTDOOR_SPAWN_CELL

func _record_mine_run_history(result: String, goal_complete: bool, goal_rewards: Dictionary) -> void:
	var entry := {
		"id": "mine_%d_%d_%d" % [mine_run_started_day, game_minutes, mine_run_history.size()],
		"type": "mine",
		"title_zh": "下矿记录",
		"title_en": "Mine Run",
		"giver_zh": "矿洞",
		"giver_en": "Mine",
		"day": mine_run_started_day,
		"sort_tick": mine_run_started_day * 10000 + game_minutes,
		"reward_zh": _mine_run_history_reward_text(goal_complete, goal_rewards, "zh"),
		"reward_en": _mine_run_history_reward_text(goal_complete, goal_rewards, "en"),
		"status_zh": _mine_run_history_status_text(result, goal_complete, "zh"),
		"status_en": _mine_run_history_status_text(result, goal_complete, "en"),
		"deepest_floor": mine_run_deepest_floor,
		"net_zh": _mine_run_net_text_for_language("zh"),
		"net_en": _mine_run_net_text_for_language("en"),
	}
	mine_run_history.push_front(entry)
	while mine_run_history.size() > MINE_RUN_HISTORY_LIMIT:
		mine_run_history.pop_back()

func _mine_goal_title_for_language(goal_id: String, target_language: String) -> String:
	var previous_language := language
	language = target_language
	var title := _mine_goal_title(goal_id)
	language = previous_language
	return title

func _mine_run_history_reward_text(goal_complete: bool, rewards: Dictionary, target_language: String) -> String:
	return "无额外目标奖励" if target_language == "zh" else "No bonus goal reward"

func _mine_run_history_status_text(result: String, goal_complete: bool, target_language: String) -> String:
	if result == "knockout":
		return "昏迷撤离" if target_language == "zh" else "Knockout"
	return "安全撤离" if target_language == "zh" else "Evacuated"

func _mine_run_net_text_for_language(target_language: String) -> String:
	var previous_language := language
	language = target_language
	var text := _mine_run_net_text()
	language = previous_language
	return text

func _latest_mine_run_calendar_text() -> String:
	return ""

func _mine_run_net_text() -> String:
	var net_items := {}
	var current_items := _mine_run_item_snapshot()
	var gold_delta := gold - mine_run_start_gold
	if gold_delta != 0:
		net_items["gold"] = gold_delta
	for item_id in ["stone", "copper_ore", "iron_ore", "gemstone", "fiber"]:
		var delta := int(current_items.get(item_id, 0)) - int(mine_run_start_items.get(item_id, 0))
		if delta != 0:
			net_items[item_id] = delta
	return _mine_run_compact_items_text(net_items, _text("无变化", "No change"))

func _mine_run_compact_items_text(items: Dictionary, empty_text: String) -> String:
	var parts: Array[String] = []
	var ordered_ids := ["gold", "stone", "copper_ore", "iron_ore", "gemstone", "fiber"]
	for item_id in items.keys():
		if not ordered_ids.has(str(item_id)):
			ordered_ids.append(str(item_id))
	for item_id in ordered_ids:
		var amount := int(items.get(item_id, 0))
		if amount == 0:
			continue
		if parts.size() >= 3:
			parts.append(_text("等", "more"))
			break
		parts.append(_mine_run_item_amount_text(item_id, amount))
	if parts.is_empty():
		return empty_text
	return " / ".join(parts)

func _mine_run_item_amount_text(item_id: String, amount: int) -> String:
	var sign := "+" if amount > 0 else "-"
	var absolute_amount := absi(amount)
	if item_id == "gold":
		return _text("%s%d 金币" % [sign, absolute_amount], "%s%d Gold" % [sign, absolute_amount])
	if amount > 0:
		return "%s x%d" % [_storage_item_name(item_id), absolute_amount]
	return "%s -%d" % [_storage_item_name(item_id), absolute_amount]

func _mine_run_item_snapshot() -> Dictionary:
	var snapshot := {}
	for item_id in CHEST_ITEM_IDS:
		snapshot[item_id] = _get_inventory_item_count(item_id)
	return snapshot

func _enter_mine() -> void:
	_clear_fishing_recast_cache()
	current_location = LOCATION_MINE
	current_interior_room = ""
	mine_hazard_accumulator = 0
	mine_enemy_move_accumulator = 0
	_sync_mine_route_to_map()
	_clear_mine_supply_confirmation()
	mine_health = clampi(mine_health, 1, MINE_MAX_HEALTH)
	_reset_player_damage_feedback()
	_clear_mine_enemy_attack_warning()
	_move_mine_to_floor(_mine_entry_floor())
	_begin_mine_run()
	_apply_location_state()
	player.global_position = mine_map.cell_to_world_center(mine_map.spawn_cell())
	player.facing_direction = Vector2.UP
	_update_mine_exploration()
	farm_ground.clear_placement_preview()
	status_message = _text("进入矿洞 B%d" % mine_map.current_floor, "Entered Mine B%d" % mine_map.current_floor)
	_play_player_feedback("action", status_message)
	_update_hud()

func _exit_mine() -> void:
	_clear_fishing_recast_cache()
	var should_show_summary := mine_run_active
	current_location = LOCATION_FARM
	current_interior_room = ""
	mine_hazard_accumulator = 0
	mine_enemy_move_accumulator = 0
	_clear_mine_supply_confirmation()
	_reset_player_damage_feedback()
	_clear_mine_enemy_attack_warning()
	mine_enemy_hit_feedback.clear()
	_apply_location_state()
	player.global_position = farm_ground.cell_to_world_center(MINE_OUTDOOR_SPAWN_CELL)
	player.facing_direction = Vector2.DOWN
	_reset_mine_exploration()
	status_message = _text("已安全撤离矿洞", "Evacuated safely")
	_play_player_feedback("action", status_message)
	_update_hud()
	if should_show_summary:
		_finish_mine_run("evacuated")

func _enter_town() -> void:
	_clear_fishing_recast_cache()
	current_location = LOCATION_TOWN
	current_interior_room = ""
	_apply_location_state()
	player.global_position = town_map.cell_to_world_center(town_map.spawn_cell())
	player.facing_direction = Vector2.UP
	farm_ground.clear_placement_preview()
	status_message = _text("来到小镇广场", "Arrived at town square")
	_play_player_feedback("action", status_message)
	_play_location_transition(_text("小镇广场", "Town Square"), _text("公告牌和镇民来往的地方", "The notice board and town paths"))
	_update_hud()

func _enter_forest_cave(entry_side: String) -> void:
	_clear_fishing_recast_cache()
	current_location = LOCATION_FOREST_CAVE
	current_interior_room = ""
	_apply_location_state()
	player.global_position = forest_cave_map.cell_to_world_center(forest_cave_map.spawn_cell_for_side(entry_side))
	player.facing_direction = Vector2.UP if entry_side == "bridge" else Vector2.DOWN
	status_message = _text("进入林间旧洞穴", "Entered the old forest cave")
	_play_player_feedback("action", status_message)
	_update_hud()

func _exit_forest_cave(exit_side: String) -> void:
	_clear_fishing_recast_cache()
	current_location = LOCATION_FOREST
	_apply_location_state()
	if exit_side == "grove":
		player.global_position = forest_map.cell_to_world_center(forest_map.FOREST_GROVE_CAVE_ENTRANCE_CELL + Vector2i(-2, 1))
		player.facing_direction = Vector2.LEFT
		status_message = _text("从洞穴来到隐蔽林地", "Emerged into the hidden grove")
	else:
		player.global_position = forest_map.cell_to_world_center(forest_map.FOREST_BRIDGE_CAVE_ENTRANCE_CELL + Vector2i(1, 0))
		player.facing_direction = Vector2.RIGHT
		status_message = _text("回到旧桥西岸", "Returned to the old bridge")
	_play_player_feedback("action", status_message)
	_update_hud()

func _try_use_forest_cave_cell(cell: Vector2i) -> bool:
	if forest_cave_map.is_cracked_wall_cell(cell):
		if forest_cave_map.is_alcove_unlocked():
			return _finish_outdoor_discovery(_text("裂墙已经凿开，后面露出一间低矮夹层。", "The cracked wall is open, revealing a low hidden alcove."), "save", false)
		if _tool_level("pickaxe") < 2:
			return _finish_outdoor_discovery(_text("裂墙里夹着坚硬矿脉，需要镐子 Lv.2。", "A hard vein braces the cracked wall. Pickaxe Lv.2 is required."), "error", false)
		var break_cost := _tool_stamina_cost("pickaxe", CLEAR_RESOURCE_STAMINA_COST)
		if not _has_stamina(break_cost):
			return true
		player.play_tool_action("pickaxe")
		_spend_stamina(break_cost)
		outdoor_secret_events[OutdoorDiscoveryService.FOREST_CAVE_ALCOVE_UNLOCKED] = true
		_sync_outdoor_discovery_visuals()
		return _finish_outdoor_discovery(_text("裂墙崩开，西北夹层里传来潮湿的菌香。", "The wall gives way; damp fungal air drifts from the northwest alcove."), "action")
	if forest_cave_map.is_secret_forage_cell(cell):
		return _pickup_forest_cave_forage()
	if forest_cave_map.is_bridge_exit_cell(cell):
		_exit_forest_cave("bridge")
		return true
	if forest_cave_map.is_grove_exit_cell(cell):
		if forest_cave_map.is_grove_exit_unlocked():
			_exit_forest_cave("grove")
			return true
		if _tool_level("axe") < 2:
			return _finish_outdoor_discovery(_text("盘根封住了北侧裂口，需要斧头 Lv.2。", "Heavy roots seal the north opening. Axe Lv.2 is required."), "error", false)
		outdoor_secret_events[OutdoorDiscoveryService.HIDDEN_GROVE_UNLOCKED] = true
		_sync_outdoor_discovery_visuals()
		return _finish_outdoor_discovery(_text("你从洞内劈开盘根，打通了通往隐蔽林地的出口。", "You cut through the roots and opened the passage to the hidden grove."), "action")
	if forest_cave_map.is_cache_cell(cell):
		if bool(outdoor_secret_events.get(OutdoorDiscoveryService.FOREST_CAVE_CACHE_CLAIMED, false)):
			return _finish_outdoor_discovery(_text("旧补给箱已经空了，箱底刻着修桥队的年份。", "The old cache is empty; the bridge crew's year is carved into its base."), "save", false)
		_add_inventory_item("copper_ore", 2)
		_add_inventory_item("iron_ore", 1)
		gold += 90
		outdoor_secret_events[OutdoorDiscoveryService.FOREST_CAVE_CACHE_CLAIMED] = true
		_sync_outdoor_discovery_visuals()
		return _finish_outdoor_discovery(_text("洞穴旧补给箱：铜矿 x2、铁矿 x1、90G。", "Cave cache: Copper Ore x2, Iron Ore x1, 90G."), "coin")
	if forest_cave_map.is_camp_note_cell(cell):
		return _finish_outdoor_discovery(_text("旧营地记录：修桥队曾借这条洞道绕开涨水的溪谷，北口后来被树根封住。", "Old camp log: the bridge crew used this passage when the stream flooded; roots later sealed the north opening."), "save", false)
	if forest_cave_map.is_mural_cell(cell):
		var first_read := not bool(outdoor_secret_events.get(OutdoorDiscoveryService.FOREST_CAVE_MURAL_READ, false))
		outdoor_secret_events[OutdoorDiscoveryService.FOREST_CAVE_MURAL_READ] = true
		var mural_text := _text(
			"石壁上画着旧桥、林地和同一条地下水线。你第一次看懂了这片森林原本就是一个回路。" if first_read else "壁画仍指向旧桥与北侧林地之间的地下水线。",
			"The mural links the old bridge, the grove, and one underground watercourse. The forest was once a loop." if first_read else "The mural still traces an underground watercourse between the old bridge and northern grove."
		)
		return _finish_outdoor_discovery(mural_text, "save", first_read)
	return false

func _pickup_forest_cave_forage() -> bool:
	var item_id := str(forest_cave_map.get_secret_forage_item())
	if item_id.is_empty():
		return _finish_outdoor_discovery(_text("夹层今天没有新的地下采集物。", "Nothing new has grown in the alcove today."), "action", false)
	if not _can_add_inventory_item(item_id, 1):
		return _finish_outdoor_discovery(_inventory_full_text(), "error", false)
	_add_inventory_item(item_id, 1)
	outdoor_secret_events[OutdoorDiscoveryService.cave_forage_claim_key(current_day)] = true
	var first_discovery := _record_forage_pickup(item_id, LOCATION_FOREST_CAVE)
	_sync_outdoor_discovery_visuals()
	status_message = _forage_pickup_status_text(item_id, first_discovery)
	if _is_today_board_forage_target(item_id):
		status_message = "%s  |  %s" % [status_message, _text("可提交公告板", "Ready for the bulletin board")]
	if first_discovery:
		_claim_available_forage_collection_reward()
	_play_player_feedback("save", status_message)
	_save_game(false)
	_update_inventory_panel()
	_update_quest_log_panel()
	_update_hud()
	return true

func _get_forest_cave_prompt_lines(target_cell: Vector2i) -> Array[String]:
	var lines: Array[String] = []
	if forest_cave_map.is_cracked_wall_cell(target_cell):
		if forest_cave_map.is_alcove_unlocked():
			lines.append(_text("西北夹层入口已经打开。", "The northwest alcove is open."))
		else:
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("凿开裂墙（需要镐子 Lv.2）", "Break cracked wall (Pickaxe Lv.2)")])
	elif forest_cave_map.is_secret_forage_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("采集地下%s" % _storage_item_name(forest_cave_map.get_secret_forage_item()), "Gather underground %s" % _storage_item_name(forest_cave_map.get_secret_forage_item()))])
	elif forest_cave_map.is_bridge_exit_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("返回旧桥西岸", "Return to the old bridge")])
	elif forest_cave_map.is_grove_exit_cell(target_cell):
		if forest_cave_map.is_grove_exit_unlocked():
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("前往隐蔽林地", "Go to the hidden grove")])
		else:
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("清理盘根（需要斧头 Lv.2）", "Clear roots (Axe Lv.2)")])
	elif forest_cave_map.is_cache_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看旧补给箱", "Inspect old supply cache")])
	elif forest_cave_map.is_camp_note_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("阅读修桥队记录", "Read the bridge crew log")])
	elif forest_cave_map.is_mural_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看地下水线壁画", "Inspect the watercourse mural")])
	elif prompt_mode == 2:
		lines.append(_text("林间旧洞穴：%s，西北侧有可疑裂墙" % ("雨后积水，中央短路被淹" if forest_cave_map.is_flooded() else "水位平稳"), "Old forest cave: %s; a suspicious crack marks the northwest wall" % ("post-rain flooding blocks the central shortcut" if forest_cave_map.is_flooded() else "water level stable")))
	return lines
	call_deferred("_try_start_npc_group_event_for_current_location")

func _enter_forest() -> void:
	_clear_fishing_recast_cache()
	current_location = LOCATION_FOREST
	current_interior_room = ""
	_apply_location_state()
	player.global_position = forest_map.cell_to_world_center(forest_map.spawn_cell())
	player.facing_direction = Vector2.UP
	status_message = _text("来到山路森林", "Arrived at the mountain forest")
	_play_player_feedback("action", status_message)
	_play_location_transition(_text("山路森林", "Mountain Forest"), _text("溪流、旧路和季节采集点", "Stream, old trail, and seasonal forage"))
	_update_npc_schedules(true)
	_update_hud()
	call_deferred("_try_start_npc_group_event_for_current_location")

func _exit_forest() -> void:
	_clear_fishing_recast_cache()
	current_location = LOCATION_TOWN
	current_interior_room = ""
	_apply_location_state()
	player.global_position = town_map.cell_to_world_center(town_map.FOREST_GATE_CELL + Vector2i(-1, 0))
	player.facing_direction = Vector2.LEFT
	status_message = _text("回到小镇东路", "Back to the east road")
	_play_player_feedback("action", status_message)
	_play_location_transition(_text("小镇东路", "East Road"), _text("回到小镇边缘", "Back at the town edge"))
	_update_hud()

func _enter_beach(from_forest := false) -> void:
	_clear_fishing_recast_cache()
	current_location = LOCATION_BEACH
	current_interior_room = ""
	_apply_location_state()
	if from_forest and beach_map != null:
		player.global_position = beach_map.cell_to_world_center(beach_map.BEACH_MOUNTAIN_STELE_CELL + Vector2i(0, -2))
	else:
		player.global_position = beach_map.cell_to_world_center(beach_map.spawn_cell())
	player.facing_direction = Vector2.DOWN
	status_message = _text("来到海滩", "Arrived at the beach")
	_play_player_feedback("action", status_message)
	_play_location_transition(_text("海滩", "Beach"), _text("潮池、贝壳线和海风", "Tidepools, shell lines, and sea wind"))
	_update_npc_schedules(true)
	_update_hud()
	call_deferred("_try_start_npc_group_event_for_current_location")

func _exit_beach(to_forest := false) -> void:
	_clear_fishing_recast_cache()
	current_interior_room = ""
	if to_forest:
		current_location = LOCATION_FOREST
		_apply_location_state()
		player.global_position = forest_map.cell_to_world_center(forest_map.FOREST_TRAIL_EXIT_CELL + Vector2i(-1, 0))
		player.facing_direction = Vector2.LEFT
		status_message = _text("回到森林小路", "Back to the forest trail")
	else:
		current_location = LOCATION_TOWN
		_apply_location_state()
		player.global_position = town_map.cell_to_world_center(Vector2i(10, 15))
		player.facing_direction = Vector2.UP
		status_message = _text("回到小镇海滩入口", "Back to the town beach gate")
	_play_player_feedback("action", status_message)
	if to_forest:
		_play_location_transition(_text("森林小路", "Forest Trail"), _text("山路通向海风", "The mountain path meets the sea breeze"))
	else:
		_play_location_transition(_text("小镇海滩入口", "Town Beach Gate"), _text("回到小镇南侧", "Back at the south edge of town"))
	_update_npc_schedules(true)
	_update_hud()

func _exit_town() -> void:
	_clear_fishing_recast_cache()
	current_location = LOCATION_FARM
	current_interior_room = ""
	_apply_location_state()
	player.global_position = farm_ground.cell_to_world_center(FARM_TOWN_RETURN_CELL)
	player.facing_direction = Vector2.UP
	status_message = _text("回到农场", "Back to the farm")
	_play_player_feedback("action", status_message)
	_update_hud()

func _descend_mine_floor(spend_stamina := true, message_template := "") -> void:
	if spend_stamina and mine_map.has_method("has_discovered_ladder") and not mine_map.has_discovered_ladder():
		status_message = _text("先敲碎矿石寻找下层梯子", "Break rocks to find a ladder first")
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	var descend_cost := _mine_descend_stamina_cost()
	if spend_stamina and not _has_stamina(descend_cost):
		return
	_clear_mine_supply_confirmation()
	_clear_mine_enemy_attack_warning()
	mine_enemy_move_accumulator = 0
	mine_map.descend_floor()
	_reset_mine_exploration()
	_generate_mine_enemies_for_floor()
	_update_mine_elevator_unlock()
	_update_mine_run_deepest_floor()
	_refresh_mine_ore_nodes()
	_refresh_mine_enemy_nodes()
	_refresh_dropped_item_nodes()
	player.global_position = mine_map.cell_to_world_center(mine_map.spawn_cell())
	player.facing_direction = Vector2.UP
	_update_mine_exploration()
	if spend_stamina:
		_spend_stamina(descend_cost)
		status_message = _text("下到矿洞 B%d，体力 -%d" % [mine_map.current_floor, descend_cost], "Descended to Mine B%d, stamina -%d" % [mine_map.current_floor, descend_cost])
	else:
		status_message = (message_template % mine_map.current_floor) if not message_template.is_empty() else _text("下到矿洞 B%d", "Descended to Mine B%d") % mine_map.current_floor
	var floor_hook := _mine_floor_hook_text(mine_map.current_floor)
	if not floor_hook.is_empty():
		status_message = "%s  路  %s" % [status_message, floor_hook]
	_play_player_feedback("action", status_message)
	if feedback_layer.has_method("play_screen_flash"):
		feedback_layer.play_screen_flash("mine_descend", 0.28)
	_update_hud()

func _use_mine_elevator() -> void:
	if mine_deepest_unlocked_floor <= 1:
		status_message = _mine_elevator_status_text()
		_play_mine_cell_feedback("error", mine_map.ELEVATOR_CELL, status_message)
		_update_hud()
		return
	var target_floor := 1 if mine_map.current_floor > 1 else mine_deepest_unlocked_floor
	if target_floor == mine_map.current_floor:
		return
	_clear_mine_enemy_attack_warning()
	_move_mine_to_floor(target_floor)
	_update_mine_run_deepest_floor()
	player.global_position = mine_map.cell_to_world_center(mine_map.spawn_cell())
	player.facing_direction = Vector2.DOWN if target_floor == 1 else Vector2.UP
	_update_mine_exploration()
	mine_hazard_accumulator = 0
	mine_enemy_move_accumulator = 0
	status_message = _text("电梯到达 B%d" % target_floor, "Elevator to B%d" % target_floor)
	_play_player_feedback("action", status_message)
	_update_hud()

func _move_mine_to_floor(floor_number: int) -> void:
	_sync_mine_route_to_map()
	mine_map.set_floor(maxi(floor_number, 1))
	_reset_mine_exploration()
	_generate_mine_enemies_for_floor()
	_refresh_mine_ore_nodes()
	_refresh_mine_enemy_nodes()
	_refresh_dropped_item_nodes()

func _reset_mine_exploration() -> void:
	# 换层后迷雾重新开始，避免把上一层探索信息带到新布局。
	mine_explored_cells.clear()
	_update_mine_lighting_overlay()

func _update_mine_exploration() -> void:
	# 矿洞外不更新迷图，避免农场/室内位置被误算成矿洞格子。
	if not _is_in_mine() or mine_map == null:
		return
	var player_cell: Vector2i = mine_map.world_to_cell(_get_player_foot_position())
	var changed := false
	for y_offset in range(-2, 3):
		for x_offset in range(-2, 3):
			var cell := player_cell + Vector2i(x_offset, y_offset)
			if cell.x < 0 or cell.x >= mine_map.WIDTH or cell.y < 0 or cell.y >= mine_map.HEIGHT:
				continue
			changed = _mark_mine_explored_cell(cell) or changed
	if changed and status_hud != null:
		var next_data: Dictionary = status_hud.status_data.duplicate(true)
		next_data["mine_minimap"] = _mine_minimap_data()
		status_hud.set_status_data(next_data)
	_update_mine_lighting_overlay()

func _mark_mine_explored_cell(cell: Vector2i) -> bool:
	# 使用字符串作为键，方便同一套数据直接转换为 JSON 存档。
	var key := "%d,%d" % [cell.x, cell.y]
	if mine_explored_cells.has(key):
		return false
	mine_explored_cells[key] = {"x": cell.x, "y": cell.y}
	return true

func _mine_minimap_data() -> Dictionary:
	if not _is_in_mine() or mine_map == null:
		return {}
	var walkable: Array = []
	var walls: Array = []
	for key in mine_explored_cells.keys():
		var cell := _mine_explored_cell_from_value(mine_explored_cells[key])
		if cell.x < 0 or cell.x >= mine_map.WIDTH or cell.y < 0 or cell.y >= mine_map.HEIGHT:
			continue
		var cell_data := {"x": cell.x, "y": cell.y}
		if mine_map.is_walkable_cell(cell):
			walkable.append(cell_data)
		else:
			walls.append(cell_data)
	var player_cell: Vector2i = mine_map.world_to_cell(_get_player_foot_position())
	var data := {
		"width": mine_map.WIDTH,
		"height": mine_map.HEIGHT,
		"walkable": walkable,
		"walls": walls,
		"player": {"x": player_cell.x, "y": player_cell.y},
	}
	if _is_mine_cell_explored(mine_map.EXIT_CELL):
		data["exit"] = {"x": mine_map.EXIT_CELL.x, "y": mine_map.EXIT_CELL.y}
	if _is_mine_cell_explored(mine_map.ELEVATOR_CELL):
		data["elevator"] = {"x": mine_map.ELEVATOR_CELL.x, "y": mine_map.ELEVATOR_CELL.y}
	if mine_map.has_discovered_ladder():
		var ladder_cell: Vector2i = mine_map.discovered_ladder_cell()
		if _is_mine_cell_explored(ladder_cell):
			data["ladder"] = {"x": ladder_cell.x, "y": ladder_cell.y}
	return data

func _mine_exploration_save_data() -> Array:
	# 存档只保存坐标，楼层布局会由当前楼层重新生成。
	var cells: Array = []
	for value in mine_explored_cells.values():
		var cell := _mine_explored_cell_from_value(value)
		cells.append({"x": cell.x, "y": cell.y})
	return cells

func _apply_mine_exploration_save_data(raw_cells: Variant) -> void:
	mine_explored_cells.clear()
	if typeof(raw_cells) != TYPE_ARRAY:
		return
	for raw_cell in raw_cells:
		var cell := _mine_explored_cell_from_value(raw_cell)
		if cell.x < 0 or cell.x >= mine_map.WIDTH or cell.y < 0 or cell.y >= mine_map.HEIGHT:
			continue
		_mark_mine_explored_cell(cell)

func _mine_explored_cell_from_value(value: Variant) -> Vector2i:
	if value is Vector2i:
		return value
	if typeof(value) == TYPE_DICTIONARY:
		var data: Dictionary = value
		return Vector2i(int(data.get("x", -1)), int(data.get("y", -1)))
	return Vector2i(-1, -1)

func _is_mine_cell_explored(cell: Vector2i) -> bool:
	return mine_explored_cells.has("%d,%d" % [cell.x, cell.y])

func _setup_mine_lighting_overlay() -> void:
	# 遮罩放在世界节点最上层、HUD 下方，用来统一压暗矿洞地图和实体。
	if mine_lighting_overlay != null:
		return
	mine_lighting_overlay = MINE_LIGHTING_OVERLAY_SCRIPT.new()
	mine_lighting_overlay.name = "MineLightingOverlay"
	mine_lighting_overlay.z_index = 90
	mine_lighting_overlay.visible = false
	add_child(mine_lighting_overlay)

func _update_mine_lighting_overlay() -> void:
	if mine_lighting_overlay == null:
		return
	if not _is_in_mine() or mine_map == null:
		mine_lighting_overlay.visible = false
		if mine_lighting_overlay.has_method("clear_lighting"):
			mine_lighting_overlay.clear_lighting()
		return
	var player_cell: Vector2i = mine_map.world_to_cell(_get_player_foot_position())
	mine_lighting_overlay.visible = true
	mine_lighting_overlay.global_position = mine_map.global_position
	mine_lighting_overlay.set_lighting_data(mine_explored_cells, player_cell, mine_map.TILE_SIZE, Vector2i(mine_map.WIDTH, mine_map.HEIGHT))

func _mine_entry_floor() -> int:
	if _has_community_unlock("mine_shortcut"):
		return maxi(_mine_shortcut_entry_floor(), 1)
	return 1

func _mine_shortcut_entry_floor() -> int:
	var deepest_checkpoint := maxi(mine_deepest_unlocked_floor, MINE_ELEVATOR_INTERVAL)
	if deepest_checkpoint % MINE_ELEVATOR_INTERVAL != 0:
		deepest_checkpoint -= deepest_checkpoint % MINE_ELEVATOR_INTERVAL
	if _has_community_unlock("phase2_deep_mine"):
		deepest_checkpoint += MINE_ELEVATOR_INTERVAL
	return maxi(deepest_checkpoint, MINE_ELEVATOR_INTERVAL)

func _update_mine_elevator_unlock() -> void:
	if not _is_mine_elevator_checkpoint_floor(mine_map.current_floor):
		return
	if mine_map.current_floor <= mine_deepest_unlocked_floor:
		return
	mine_deepest_unlocked_floor = mine_map.current_floor
	status_message = _text("电梯已解锁：B%d" % mine_deepest_unlocked_floor, "Elevator unlocked: B%d" % mine_deepest_unlocked_floor)
	_play_player_feedback("save", status_message)

func _is_mine_elevator_checkpoint_floor(floor_number: int) -> bool:
	if floor_number == 1:
		return true
	return floor_number % MINE_ELEVATOR_INTERVAL == 0

func _mine_elevator_status_text() -> String:
	if mine_deepest_unlocked_floor <= 1:
		return _text("电梯尚未解锁，抵达 B5 后可用", "Elevator locked until B5")
	return _text("电梯最深可达 B%d" % mine_deepest_unlocked_floor, "Elevator reaches B%d" % mine_deepest_unlocked_floor)

func _mine_floor_event_type() -> String:
	if mine_map == null:
		return ""
	return _mine_floor_event_type_for_floor(int(mine_map.current_floor))

func _mine_floor_event_name() -> String:
	return _mine_floor_event_name_for_type(_mine_floor_event_type())

func _mine_floor_event_summary() -> String:
	var event_type := _mine_floor_event_type()
	if event_type.is_empty():
		return ""
	if language == "zh":
		return "%s：%s" % [_mine_floor_event_name_for_type(event_type), _mine_floor_event_summary_for_type(event_type)]
	return "%s: %s" % [_mine_floor_event_name_for_type(event_type), _mine_floor_event_summary_for_type(event_type)]

func _mine_event_chest_key() -> String:
	return "B%d" % int(mine_map.current_floor)

func _is_mine_event_chest_claimed() -> bool:
	return bool(claimed_mine_event_chests.get(_mine_event_chest_key(), false))

func _mine_event_chest_rewards() -> Dictionary:
	var floor_number := int(mine_map.current_floor)
	var rewards := {"gold": 80 + floor_number * 8, "copper_ore": 2}
	if floor_number >= 10:
		rewards["iron_ore"] = 1 + floor_number / 10
	if floor_number >= 20:
		rewards["gemstone"] = 1
	var reward_multiplier := _mine_route_reward_multiplier()
	for item_id in rewards.keys():
		rewards[item_id] = maxi(1, roundi(float(rewards[item_id]) * reward_multiplier))
	return rewards

func _mine_reward_compact_text(rewards: Dictionary) -> String:
	var parts: Array[String] = []
	for item_id in rewards.keys():
		var amount := int(rewards[item_id])
		if str(item_id) == "gold":
			parts.append("%dG" % amount)
		else:
			parts.append("%s x%d" % [_storage_item_name(str(item_id)), amount])
	return "，".join(parts) if language == "zh" else ", ".join(parts)

func _claim_mine_event_chest() -> void:
	if _mine_floor_event_type() != "treasure":
		return
	if mine_map.has_method("is_event_chest_cell") and not mine_map.is_event_chest_cell(mine_map.event_chest_cell()):
		return
	if _is_mine_event_chest_claimed():
		status_message = _text("这个宝箱已经打开过了", "This chest is already open")
		_play_mine_cell_feedback("error", mine_map.event_chest_cell(), status_message)
		_update_hud()
		return
	var rewards := _mine_event_chest_rewards()
	var reward_parts: Array[String] = []
	for item_id in rewards.keys():
		var amount := int(rewards[item_id])
		if item_id == "gold":
			gold += amount
			reward_parts.append("%dG" % amount)
			_record_mine_run_loot("gold", amount)
		else:
			_add_inventory_item(str(item_id), amount)
			reward_parts.append("%s x%d" % [_storage_item_name(str(item_id)), amount])
			_record_mine_run_loot(str(item_id), amount)
	claimed_mine_event_chests[_mine_event_chest_key()] = true
	status_message = _text("宝箱奖励：%s" % "，".join(reward_parts), "Chest reward: %s" % ", ".join(reward_parts))
	_play_mine_cell_feedback("coin", mine_map.event_chest_cell(), status_message)
	_update_hud()

func _mine_descend_stamina_cost() -> int:
	return clampi(1 + mine_map.current_floor / 6, 1, 4)

func _current_time_scale() -> float:
	if _is_in_mine():
		var mine_scale := MINE_TIME_SCALE + float(maxi(mine_map.current_floor - 1, 0)) * 0.05
		return mine_scale
	return 1.0

func _tick_mine_supply_buffs(minutes_to_add: int) -> void:
	pass

func _process_mine_time_risk(minutes_to_add: int) -> void:
	if not _is_in_mine():
		mine_hazard_accumulator = 0
		mine_enemy_move_accumulator = 0
		_clear_mine_enemy_attack_warning()
		return

	if mine_health <= MINE_LOW_HEALTH_WARNING and status_message.is_empty():
		status_message = _text("生命偏低，建议撤离矿洞", "Low health, leave the mine soon")

	if stamina <= MINE_LOW_STAMINA_WARNING and status_message.is_empty():
		status_message = _text("体力偏低，建议离开矿洞", "Low stamina, leave the mine soon")

	if game_minutes >= 22 * 60 and game_minutes < DAY_END_MINUTES and status_message.is_empty():
		status_message = _text("夜深了，矿洞内时间流逝更快", "It is late; time runs faster in the mine")

	_process_mine_enemy_movement(minutes_to_add)
	_process_mine_enemy_contact()

	if mine_map.current_floor < MINE_DANGER_START_FLOOR:
		return

	mine_hazard_accumulator += minutes_to_add
	var interval := _mine_hazard_interval_minutes()
	while mine_hazard_accumulator >= interval:
		mine_hazard_accumulator -= interval
		_trigger_mine_hazard()
		if stamina <= 0:
			return

func _mine_hazard_interval_minutes() -> int:
	var tier_pressure := _mine_depth_tier_for_floor(mine_map.current_floor) * 5
	var base_interval := clampi(MINE_HAZARD_BASE_INTERVAL_MINUTES - (mine_map.current_floor - MINE_DANGER_START_FLOOR) * 2 - tier_pressure, 16, MINE_HAZARD_BASE_INTERVAL_MINUTES)
	return clampi(roundi(float(base_interval) * _mine_route_hazard_interval_multiplier()), 12, MINE_HAZARD_BASE_INTERVAL_MINUTES + 30)

func _mine_hazard_stamina_cost() -> int:
	var tier_pressure := _mine_depth_tier_for_floor(mine_map.current_floor) * 2
	var base_cost := clampi(MINE_HAZARD_BASE_STAMINA_COST + mine_map.current_floor / 4 + tier_pressure, MINE_HAZARD_BASE_STAMINA_COST, 16)
	return clampi(roundi(float(base_cost) * _mine_route_hazard_damage_multiplier()), 2, 18)

func _trigger_mine_hazard() -> void:
	var hazard_cost := _mine_hazard_stamina_cost()
	_try_damage_player_from_mine("rockfall", hazard_cost, _text("落石！生命 -%d" % hazard_cost, "Falling rocks! Health -%d" % hazard_cost))

func _process_mine_enemy_contact() -> void:
	var contact_cell := _mine_enemy_cell_near_player()
	if contact_cell == Vector2i(-9999, -9999):
		_clear_mine_enemy_attack_warning()
		return
	if contact_cell == mine_enemy_attack_warning_cell:
		return
	var enemy_data := _mine_enemy_data(mine_enemy_points.get(contact_cell, "slime"))
	var enemy_type := str(enemy_data.get("type", "slime"))
	mine_enemy_attack_warning_cell = contact_cell
	mine_enemy_attack_warning_time = MINE_ENEMY_ATTACK_WARNING_SECONDS
	status_message = _text("%s准备攻击！" % _mine_enemy_name(enemy_type), "%s is about to attack!" % _mine_enemy_name(enemy_type))
	_play_mine_cell_feedback("error", contact_cell, status_message)
	_refresh_mine_enemy_nodes()

func _update_mine_enemy_attack_warning(delta: float) -> void:
	if mine_enemy_attack_warning_cell == Vector2i(-9999, -9999):
		return
	if not _is_in_mine() or not mine_enemy_points.has(mine_enemy_attack_warning_cell):
		_clear_mine_enemy_attack_warning()
		return
	if _mine_enemy_cell_near_player() != mine_enemy_attack_warning_cell:
		_clear_mine_enemy_attack_warning()
		return
	mine_enemy_attack_warning_time -= delta
	if mine_enemy_attack_warning_time > 0.0:
		return
	var enemy_data := _mine_enemy_data(mine_enemy_points.get(mine_enemy_attack_warning_cell, "slime"))
	var enemy_type := str(enemy_data.get("type", "slime"))
	var attack := int(enemy_data.get("attack", 1))
	var attack_cell := mine_enemy_attack_warning_cell
	_clear_mine_enemy_attack_warning()
	_try_damage_player_from_mine("enemy_contact", attack, _text("被%s撞到：生命 -%d" % [_mine_enemy_name(enemy_type), attack], "%s hit you: Health -%d" % [_mine_enemy_name(enemy_type), attack]))
	if _is_in_mine() and mine_enemy_points.has(attack_cell):
		_process_mine_enemy_contact()

func _clear_mine_enemy_attack_warning() -> void:
	if mine_enemy_attack_warning_cell == Vector2i(-9999, -9999) and mine_enemy_attack_warning_time <= 0.0:
		return
	mine_enemy_attack_warning_cell = Vector2i(-9999, -9999)
	mine_enemy_attack_warning_time = 0.0
	_refresh_mine_enemy_nodes()

func _mine_enemy_cell_near_player() -> Vector2i:
	if not _is_in_mine():
		return Vector2i(-9999, -9999)
	var player_cell: Vector2i = mine_map.world_to_cell(_get_player_foot_position())
	for cell: Vector2i in mine_enemy_points.keys():
		if cell.distance_squared_to(player_cell) <= 1:
			return cell
	return Vector2i(-9999, -9999)

func _process_mine_enemy_movement(minutes_to_add: int) -> void:
	if mine_enemy_points.is_empty():
		return
	mine_enemy_move_accumulator += minutes_to_add
	var moved := false
	while mine_enemy_move_accumulator >= MINE_ENEMY_MOVE_INTERVAL_MINUTES:
		mine_enemy_move_accumulator -= MINE_ENEMY_MOVE_INTERVAL_MINUTES
		if _move_mine_enemies_once():
			moved = true
	if moved:
		_refresh_mine_enemy_nodes()

func _move_mine_enemies_once() -> bool:
	var moved := false
	var next_points := {}
	var occupied := {}
	var player_cell: Vector2i = mine_map.world_to_cell(_get_player_foot_position())
	var sorted_cells: Array = mine_enemy_points.keys()
	for occupied_cell: Vector2i in sorted_cells:
		occupied[occupied_cell] = true
	sorted_cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a.y == b.y:
			return a.x < b.x
		return a.y < b.y
	)
	for cell: Vector2i in sorted_cells:
		var enemy_data := _mine_enemy_data(mine_enemy_points[cell])
		if _mine_enemy_origin_cell(enemy_data, Vector2i.ZERO) == Vector2i.ZERO:
			enemy_data["origin"] = {"x": cell.x, "y": cell.y}
		occupied.erase(cell)
		var target_cell := _mine_enemy_next_cell(cell, enemy_data, player_cell, occupied)
		if target_cell != cell:
			moved = true
			if mine_enemy_attack_warning_cell == cell:
				mine_enemy_attack_warning_cell = target_cell
			if mine_enemy_hit_feedback.has(cell):
				mine_enemy_hit_feedback[target_cell] = mine_enemy_hit_feedback[cell]
				mine_enemy_hit_feedback.erase(cell)
		enemy_data["patrol_step"] = int(enemy_data.get("patrol_step", 0)) + 1
		next_points[target_cell] = enemy_data
		occupied[target_cell] = true
	mine_enemy_points = next_points
	return moved

func _mine_enemy_next_cell(cell: Vector2i, enemy_data: Dictionary, player_cell: Vector2i, occupied: Dictionary) -> Vector2i:
	var enemy_type := str(enemy_data.get("type", "slime"))
	if enemy_type == "bat" and cell.distance_squared_to(player_cell) <= MINE_BAT_CHASE_RANGE_SQUARED:
		var chase_cell := _mine_enemy_chase_cell(cell, player_cell, occupied)
		if chase_cell != cell:
			return chase_cell
	return _mine_enemy_patrol_cell(cell, enemy_data, occupied)

func _mine_enemy_chase_cell(cell: Vector2i, player_cell: Vector2i, occupied: Dictionary) -> Vector2i:
	var candidates: Array[Vector2i] = []
	if player_cell.x != cell.x:
		candidates.append(cell + (Vector2i.RIGHT if player_cell.x > cell.x else Vector2i.LEFT))
	if player_cell.y != cell.y:
		candidates.append(cell + (Vector2i.DOWN if player_cell.y > cell.y else Vector2i.UP))
	for candidate in candidates:
		if _can_mine_enemy_move_to(candidate, occupied):
			return candidate
	return cell

func _mine_enemy_patrol_cell(cell: Vector2i, enemy_data: Dictionary, occupied: Dictionary) -> Vector2i:
	var origin := _mine_enemy_origin_cell(enemy_data, cell)
	var patrol_offsets := [
		Vector2i.RIGHT,
		Vector2i.ZERO,
		Vector2i.LEFT,
		Vector2i.ZERO,
		Vector2i.DOWN,
		Vector2i.ZERO,
		Vector2i.UP,
		Vector2i.ZERO,
	]
	var step := int(enemy_data.get("patrol_step", 0))
	for index in range(patrol_offsets.size()):
		var offset: Vector2i = patrol_offsets[(step + index) % patrol_offsets.size()]
		var candidate: Vector2i = origin + offset
		if _can_mine_enemy_move_to(candidate, occupied):
			return candidate
	return cell

func _mine_enemy_origin_cell(enemy_data: Dictionary, fallback_cell: Vector2i) -> Vector2i:
	var raw_origin: Variant = enemy_data.get("origin", {})
	if typeof(raw_origin) == TYPE_DICTIONARY:
		var origin_data: Dictionary = raw_origin
		return Vector2i(int(origin_data.get("x", fallback_cell.x)), int(origin_data.get("y", fallback_cell.y)))
	return fallback_cell

func _can_mine_enemy_move_to(cell: Vector2i, occupied: Dictionary) -> bool:
	if occupied.has(cell):
		return false
	if mine_map.has_method("is_walkable_cell") and not mine_map.is_walkable_cell(cell):
		return false
	if not mine_map.has_method("is_walkable_cell") and (cell.x <= 0 or cell.x >= mine_map.WIDTH - 1 or cell.y <= 0 or cell.y >= mine_map.HEIGHT - 1):
		return false
	if mine_map.has_ore_point(cell):
		return false
	if mine_map.has_method("has_breakable_point") and mine_map.has_breakable_point(cell):
		return false
	if _has_mine_dropped_item(cell):
		return false
	if mine_map.is_exit_cell(cell) or mine_map.is_ladder_cell(cell) or mine_map.is_elevator_cell(cell):
		return false
	var player_cell: Vector2i = mine_map.world_to_cell(_get_player_foot_position())
	if cell == player_cell:
		return false
	return true

func _try_damage_player_from_mine(_source: String, amount: int, text: String) -> bool:
	if amount <= 0 or player_invulnerable_time > 0.0:
		return false
	mine_health = maxi(mine_health - amount, 0)
	player_invulnerable_time = MINE_PLAYER_INVULNERABLE_SECONDS
	player_damage_flash_time = 0.0
	status_message = text
	_play_player_feedback("error", status_message)
	_update_player_damage_feedback(0.0)
	if mine_health <= 0:
		_handle_mine_knockout()
	else:
		_update_hud()
	return true

func _update_player_damage_feedback(delta: float) -> void:
	if player == null:
		return
	if player_invulnerable_time <= 0.0:
		if player.modulate != Color.WHITE:
			player.modulate = Color.WHITE
		return
	player_invulnerable_time = maxf(player_invulnerable_time - delta, 0.0)
	player_damage_flash_time += delta
	var flash_index := int(player_damage_flash_time / PLAYER_DAMAGE_FLASH_INTERVAL)
	if flash_index % 2 == 0:
		player.modulate = Color(1.0, 0.55, 0.55, 1.0)
	else:
		player.modulate = Color(1.0, 1.0, 1.0, 0.55)
	if player_invulnerable_time <= 0.0:
		player.modulate = Color.WHITE

func _reset_player_damage_feedback() -> void:
	player_invulnerable_time = 0.0
	player_damage_flash_time = 0.0
	if player != null:
		player.modulate = Color.WHITE

func _handle_mine_knockout() -> void:
	var penalty := _apply_mine_knockout_penalty()
	var should_show_summary := mine_run_active
	current_location = LOCATION_INTERIOR
	current_interior_room = INTERIOR_HOME_ID
	mine_hazard_accumulator = 0
	mine_enemy_move_accumulator = 0
	mine_health = max(MINE_LOW_HEALTH_WARNING, MINE_MAX_HEALTH / 2)
	game_minutes = maxi(game_minutes, 20 * 60)
	_clear_mine_enemy_attack_warning()
	_reset_player_damage_feedback()
	_apply_location_state()
	player.global_position = interior_map.cell_to_world_center(interior_map.spawn_cell_for_room(current_interior_room))
	player.facing_direction = Vector2.DOWN
	status_message = penalty
	_play_player_feedback("error", status_message)
	_update_hud()
	if should_show_summary:
		_finish_mine_run("knockout")

func _apply_mine_knockout_penalty() -> String:
	var gold_loss := mini(gold, maxi(int(ceil(float(gold) * float(MINE_KNOCKOUT_GOLD_PERCENT) / 100.0)), 0))
	gold -= gold_loss
	_record_mine_run_loss("gold", gold_loss)
	var copper_loss := _remove_percent_resource("copper_ore", MINE_KNOCKOUT_MATERIAL_PERCENT)
	var iron_loss := _remove_percent_resource("iron_ore", MINE_KNOCKOUT_MATERIAL_PERCENT)
	var gem_loss := _remove_percent_resource("gemstone", MINE_KNOCKOUT_MATERIAL_PERCENT)
	_record_mine_run_loss("copper_ore", copper_loss)
	_record_mine_run_loss("iron_ore", iron_loss)
	_record_mine_run_loss("gemstone", gem_loss)
	var material_parts: Array[String] = []
	if copper_loss > 0:
		material_parts.append("%s x%d" % [_storage_item_name("copper_ore"), copper_loss])
	if iron_loss > 0:
		material_parts.append("%s x%d" % [_storage_item_name("iron_ore"), iron_loss])
	if gem_loss > 0:
		material_parts.append("%s x%d" % [_storage_item_name("gemstone"), gem_loss])
	var materials_text := _text("无矿物损失", "no ore lost") if material_parts.is_empty() else ", ".join(material_parts)
	return _text(
		"矿洞昏迷：-%d 金币，丢失 %s" % [gold_loss, materials_text],
		"Knocked out in mine: -%dG, lost %s" % [gold_loss, materials_text]
	)

func _remove_percent_resource(resource_id: String, percent: int) -> int:
	var current := _get_resource_amount(resource_id)
	if current <= 0:
		return 0
	var loss := mini(current, maxi(int(ceil(float(current) * float(percent) / 100.0)), 1))
	_add_resource_amount(resource_id, -loss)
	return loss

func _apply_location_state() -> void:
	if interior_map == null or farm_ground == null or town_map == null or forest_map == null or beach_map == null or forest_cave_map == null:
		return
	var on_farm := _is_on_farm()
	var in_mine := _is_in_mine()
	var in_town := _is_in_town()
	var in_forest := _is_in_forest()
	var at_beach := _is_at_beach()
	var in_forest_cave := _is_in_forest_cave()
	farm_ground.visible = on_farm
	resource_points_root.visible = on_farm
	chickens_root.visible = on_farm
	dropped_items_root.visible = on_farm or in_mine
	npcs_root.visible = on_farm or in_town or in_forest or at_beach
	mine_ores_root.visible = in_mine
	mine_enemies_root.visible = in_mine
	if mine_lighting_overlay != null:
		mine_lighting_overlay.visible = in_mine
		if not in_mine and mine_lighting_overlay.has_method("clear_lighting"):
			mine_lighting_overlay.clear_lighting()
	interior_map.hide_room()
	mine_map.hide_map()
	town_map.hide_map()
	forest_map.hide_map()
	beach_map.hide_map()
	forest_cave_map.hide_map()
	if on_farm:
		_refresh_chicken_nodes()
		_refresh_dropped_item_nodes()
	elif in_mine:
		mine_map.show_map()
		_refresh_mine_ore_nodes()
		_refresh_mine_enemy_nodes()
		_refresh_dropped_item_nodes()
	elif in_town:
		town_map.show_map()
	elif in_forest:
		forest_map.show_map()
	elif at_beach:
		beach_map.show_map()
	elif in_forest_cave:
		forest_cave_map.show_map()
	else:
		current_interior_room = _normalize_interior_room_id(current_interior_room)
		interior_map.show_room(current_interior_room)
		_refresh_home_decor_visual()
		_refresh_interior_animal_nodes()
	_sync_community_hall_visuals()
	_sync_season_visuals()
	_ensure_daily_forage_items()
	_update_weather_visuals()
	_update_outdoor_ambient_audio()
	_update_mine_lighting_overlay()
	_update_npc_schedules(true)

func _is_on_farm() -> bool:
	return current_location == LOCATION_FARM

func _is_in_home_interior() -> bool:
	return current_location == LOCATION_INTERIOR and current_interior_room == INTERIOR_HOME_ID

func _is_in_mine() -> bool:
	return current_location == LOCATION_MINE

func _is_in_town() -> bool:
	return current_location == LOCATION_TOWN

func _is_in_forest() -> bool:
	return current_location == LOCATION_FOREST

func _is_at_beach() -> bool:
	return current_location == LOCATION_BEACH

func _is_in_forest_cave() -> bool:
	return current_location == LOCATION_FOREST_CAVE

func _ensure_daily_forage_items() -> void:
	if forage_spawn_day != current_day:
		_refresh_daily_forage_items()
	else:
		_sync_outdoor_forage_visuals()

func _refresh_daily_forage_items() -> void:
	forage_spawn_day = current_day
	forest_forage_items = _roll_daily_forage_for_map(LOCATION_FOREST)
	beach_forage_items = _roll_daily_forage_for_map(LOCATION_BEACH)
	_apply_daily_forage_events()
	_sync_outdoor_forage_visuals()

func _apply_daily_forage_events() -> void:
	if _is_rainy_day():
		forest_forage_items[_forage_cell_key(Vector2i(20, 10))] = FORAGE_RAIN_MUSHROOM
	elif _get_season_index() == 0:
		forest_forage_items[_forage_cell_key(forest_map.FOREST_CLEARING_CELL)] = FORAGE_SPRING_FLOWER
	elif _get_season_index() == 2:
		forest_forage_items[_forage_cell_key(Vector2i(32, 14))] = FORAGE_CHESTNUT
	else:
		forest_forage_items[_forage_cell_key(forest_map.FOREST_STUMP_CELL)] = FORAGE_HERB
	_apply_forest_route_memory_forage_events()
	if _get_season_index() == 3:
		beach_forage_items[_forage_cell_key(beach_map.BEACH_TIDEPOOL_CELL)] = FORAGE_SEA_GLASS
	elif int(abs(current_day)) % 2 == 0:
		beach_forage_items[_forage_cell_key(beach_map.BEACH_SHELL_LINE_CELL)] = FORAGE_SHELL
	else:
		beach_forage_items[_forage_cell_key(beach_map.BEACH_DRIFTWOOD_CELL)] = FORAGE_DRIFTWOOD
	_apply_beach_route_memory_forage_events()

func _apply_forest_route_memory_forage_events() -> void:
	var old_trail_cell: Vector2i = forest_map.FOREST_OLD_TRAIL_CELL
	var bridge_reward_cell: Vector2i = forest_map.FOREST_BRIDGE_CELL + Vector2i(3, 0)
	var lookout_cell: Vector2i = forest_map.FOREST_LOOKOUT_CELL
	if current_day % 3 == 0:
		forest_forage_items[_forage_cell_key(bridge_reward_cell)] = FORAGE_HERB
	elif _is_rainy_day() and current_day % 2 == 0:
		forest_forage_items[_forage_cell_key(bridge_reward_cell)] = FORAGE_RAIN_MUSHROOM
	if _is_rainy_day() and current_day % 2 == 0:
		forest_forage_items[_forage_cell_key(old_trail_cell)] = FORAGE_RAIN_MUSHROOM
	elif _get_season_index() == 2 and current_day % 3 != 1:
		forest_forage_items[_forage_cell_key(old_trail_cell)] = FORAGE_CHESTNUT
	elif current_day % 5 == 0:
		forest_forage_items[_forage_cell_key(old_trail_cell)] = FORAGE_HERB
	if current_day % 5 == 0:
		match _get_season_index():
			0:
				forest_forage_items[_forage_cell_key(lookout_cell)] = FORAGE_SPRING_FLOWER
			1:
				forest_forage_items[_forage_cell_key(lookout_cell)] = FORAGE_HERB
			2:
				forest_forage_items[_forage_cell_key(lookout_cell)] = FORAGE_CHESTNUT
			_:
				forest_forage_items[_forage_cell_key(lookout_cell)] = FORAGE_MUSHROOM

func _apply_beach_route_memory_forage_events() -> void:
	var tidepool_cell: Vector2i = beach_map.BEACH_TIDEPOOL_CELL
	var tide_end_cell: Vector2i = beach_map.BEACH_TIDE_END_CELL
	if _get_season_index() == 3:
		beach_forage_items[_forage_cell_key(tidepool_cell)] = FORAGE_SEA_GLASS
	elif _is_rainy_day() and current_day % 2 == 1:
		beach_forage_items[_forage_cell_key(tidepool_cell)] = FORAGE_SHELL
	elif _get_season_index() == 1 and current_day % 3 == 0:
		beach_forage_items[_forage_cell_key(tidepool_cell)] = FORAGE_CORAL
	if _get_season_index() == 3 and current_day % 2 == 1:
		beach_forage_items[_forage_cell_key(tide_end_cell)] = FORAGE_SEA_GLASS
	elif _is_rainy_day() and current_day % 2 == 0:
		beach_forage_items[_forage_cell_key(tide_end_cell)] = FORAGE_CORAL
	elif current_day % 4 == 0:
		beach_forage_items[_forage_cell_key(tide_end_cell)] = FORAGE_SHELL

func _roll_daily_forage_for_map(location_id: String) -> Dictionary:
	var result := {}
	var map_node: Node = beach_map if location_id == LOCATION_BEACH else forest_map
	if map_node == null or not map_node.has_method("forage_cells"):
		return result
	var cells: Array = map_node.call("forage_cells")
	if cells.is_empty():
		return result
	var spawn_count := clampi(2 + int(abs(current_day + cells.size()) % 3), 1, cells.size())
	var scored_cells: Array[Dictionary] = []
	for raw_cell in cells:
		var cell: Vector2i = raw_cell
		if _is_route_reward_forage_cell(location_id, cell):
			continue
		var score := absi((current_day * 97) + (_get_season_index() * 31) + (cell.x * 17) + (cell.y * 43) + (19 if location_id == LOCATION_BEACH else 7))
		scored_cells.append({"cell": cell, "score": score})
	scored_cells.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("score", 0)) < int(b.get("score", 0))
	)
	for index in range(spawn_count):
		var cell: Vector2i = scored_cells[index].get("cell", Vector2i.ZERO)
		result[_forage_cell_key(cell)] = _roll_forage_item_for_cell(location_id, cell, index)
	return result

func _is_route_reward_forage_cell(location_id: String, cell: Vector2i) -> bool:
	if location_id == LOCATION_FOREST and forest_map != null:
		return cell == forest_map.FOREST_BRIDGE_CELL + Vector2i(3, 0) or cell == forest_map.FOREST_LOOKOUT_CELL
	if location_id == LOCATION_BEACH and beach_map != null:
		return cell == beach_map.BEACH_TIDE_END_CELL
	return false

func _roll_forage_item_for_cell(location_id: String, cell: Vector2i, index: int) -> String:
	if location_id == LOCATION_BEACH:
		if beach_map != null and cell == beach_map.BEACH_TIDEPOOL_CELL and _get_season_index() == 3:
			return FORAGE_SEA_GLASS
		if beach_map != null and cell == beach_map.BEACH_TIDEPOOL_CELL and _get_season_index() == 1 and current_day % 3 == 0:
			return FORAGE_CORAL
		if beach_map != null and cell == beach_map.BEACH_TIDE_END_CELL:
			if _get_season_index() == 3:
				return FORAGE_SEA_GLASS
			if _is_rainy_day():
				return FORAGE_CORAL
			return FORAGE_SHELL
	if location_id == LOCATION_FOREST:
		if forest_map != null and cell == forest_map.FOREST_BRIDGE_CELL + Vector2i(3, 0):
			return FORAGE_RAIN_MUSHROOM if _is_rainy_day() else FORAGE_HERB
		if forest_map != null and cell == forest_map.FOREST_LOOKOUT_CELL:
			match _get_season_index():
				0:
					return FORAGE_SPRING_FLOWER
				1:
					return FORAGE_HERB
				2:
					return FORAGE_CHESTNUT
				_:
					return FORAGE_MUSHROOM
		if forest_map != null and cell == forest_map.FOREST_CLEARING_CELL and _get_season_index() == 0:
			return FORAGE_SPRING_FLOWER
		if _is_rainy_day() and cell == Vector2i(20, 10):
			return FORAGE_RAIN_MUSHROOM
		if _get_season_index() == 2 and cell == Vector2i(32, 14):
			return FORAGE_CHESTNUT
		if forest_map != null and cell == forest_map.FOREST_OLD_TRAIL_CELL and _get_season_index() == 2:
			return FORAGE_CHESTNUT
	var roll := absi((current_day * 131) + (_get_season_index() * 41) + (cell.x * 23) + (cell.y * 29) + index * 17) % 100
	var rare_roll := absi((current_day * 173) + (_get_season_index() * 59) + (cell.x * 31) + (cell.y * 37) + index * 23 + (11 if _is_rainy_day() else 0)) % 100
	if location_id == LOCATION_BEACH:
		if _get_season_index() == 3 and rare_roll < 18:
			return FORAGE_SEA_GLASS
		if roll < 45:
			return FORAGE_SHELL
		if roll < 72:
			return FORAGE_DRIFTWOOD
		return FORAGE_CORAL
	if _is_rainy_day() and rare_roll < 24:
		return FORAGE_RAIN_MUSHROOM
	if _get_season_index() == 0 and rare_roll < 18:
		return FORAGE_SPRING_FLOWER
	if _get_season_index() == 2 and rare_roll < 22:
		return FORAGE_CHESTNUT
	if _get_season_index() == 3:
		if roll < 52:
			return FORAGE_MUSHROOM
		if roll < 84:
			return FORAGE_HERB
		return FORAGE_WILD_BERRY
	if roll < 48:
		return FORAGE_WILD_BERRY
	if roll < 76:
		return FORAGE_HERB
	return FORAGE_MUSHROOM

func _sync_outdoor_forage_visuals() -> void:
	var highlighted_items := _highlighted_forage_item_ids()
	if forest_map != null and forest_map.has_method("set_forage_items"):
		forest_map.set_forage_items(forest_forage_items)
		if forest_map.has_method("set_highlighted_forage_items"):
			forest_map.set_highlighted_forage_items(highlighted_items)
		if forest_map.has_method("set_visit_markers"):
			forest_map.set_visit_markers(_outdoor_visit_markers_for_location(LOCATION_FOREST))
	if beach_map != null and beach_map.has_method("set_forage_items"):
		beach_map.set_forage_items(beach_forage_items)
		if beach_map.has_method("set_highlighted_forage_items"):
			beach_map.set_highlighted_forage_items(highlighted_items)
		if beach_map.has_method("set_visit_markers"):
			beach_map.set_visit_markers(_outdoor_visit_markers_for_location(LOCATION_BEACH))
	_sync_outdoor_discovery_visuals()

func _outdoor_visit_markers_for_location(location_id: String) -> Dictionary:
	var markers := {}
	for npc_id in ["lina", "orin", "finn"]:
		var schedule := _outdoor_area_visit_schedule_for_npc(npc_id)
		if schedule.is_empty() or str(schedule.get("location", "")) != location_id:
			continue
		var cell: Vector2i = schedule.get("cell", Vector2i(-9999, -9999))
		markers[_forage_cell_key(cell)] = _outdoor_visit_marker_id(npc_id, location_id, cell)
	return markers

func _outdoor_visit_marker_id(npc_id: String, location_id: String, cell: Vector2i) -> String:
	var day_in_season := _get_day_in_season()
	match npc_id:
		"lina":
			if day_in_season == 3:
				return "note"
			if _community_completed_bundle_count() >= 2:
				return "glint"
			return "note" if day_in_season % 2 == 0 else "glint"
		"orin":
			if day_in_season == 3:
				return "footprints"
			if _community_completed_bundle_count() >= 4:
				return "note"
			return "footprints" if day_in_season % 2 == 1 else "glint"
		"finn":
			if day_in_season == 3:
				return "pebble"
			if _community_completed_bundle_count() >= 3:
				return "glint"
			return "pebble" if day_in_season % 2 == 1 else "glint"
		_:
			return "glint"

func _highlighted_forage_item_ids() -> Array[String]:
	var highlighted: Array[String] = []
	var board_item := _today_rare_forage_board_item_id()
	if not board_item.is_empty():
		highlighted.append(board_item)
	var intel := _today_forage_intel()
	var intel_item := str(intel.get("item_id", ""))
	if _is_forage_item(intel_item) and not highlighted.has(intel_item):
		highlighted.append(intel_item)
	return highlighted

func _pickup_outdoor_forage(location_id: String, cell: Vector2i) -> bool:
	_ensure_daily_forage_items()
	var items := beach_forage_items if location_id == LOCATION_BEACH else forest_forage_items
	var key := _forage_cell_key(cell)
	var item_id := str(items.get(key, ""))
	if item_id.is_empty():
		status_message = _text("今天这里已经采过了", "Already picked clean today")
		_play_player_feedback("action", status_message)
		_update_hud()
		return true
	if not _can_add_inventory_item(item_id, 1):
		status_message = _inventory_full_text()
		_play_player_feedback("error", status_message)
		_update_hud()
		return true
	_add_inventory_item(item_id, 1)
	items.erase(key)
	if location_id == LOCATION_BEACH:
		beach_forage_items = items
		if beach_map != null and beach_map.has_method("clear_forage_item"):
			beach_map.clear_forage_item(cell)
	else:
		forest_forage_items = items
		if forest_map != null and forest_map.has_method("clear_forage_item"):
			forest_map.clear_forage_item(cell)
	var first_discovery := _record_forage_pickup(item_id, location_id)
	status_message = _forage_pickup_status_text(item_id, first_discovery)
	if _is_today_board_forage_target(item_id) and _inventory_count_for_requirement(item_id) > 0:
		status_message = "%s  |  %s" % [status_message, _text("可提交公告板", "Ready for the bulletin board")]
	if first_discovery:
		_claim_available_forage_collection_reward()
	_play_player_feedback("save", status_message)
	_update_inventory_panel()
	_update_quest_log_panel()
	_update_hud()
	return true

func _forage_cell_key(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]

func _normalize_forage_items(raw_items: Variant, location_id: String) -> Dictionary:
	var normalized := {}
	if typeof(raw_items) != TYPE_DICTIONARY:
		return normalized
	var valid_items := BEACH_FORAGE_ITEM_IDS if location_id == LOCATION_BEACH else FOREST_FORAGE_ITEM_IDS
	var map_node: Node = beach_map if location_id == LOCATION_BEACH else forest_map
	var valid_keys := {}
	if map_node != null and map_node.has_method("forage_cells"):
		for raw_cell in map_node.call("forage_cells"):
			var cell: Vector2i = raw_cell
			valid_keys[_forage_cell_key(cell)] = true
	for raw_key in (raw_items as Dictionary).keys():
		var key := str(raw_key)
		var item_id := str((raw_items as Dictionary).get(raw_key, ""))
		if not valid_items.has(item_id):
			continue
		if not valid_keys.is_empty() and not valid_keys.has(key):
			continue
		normalized[key] = item_id
	return normalized

func _is_forage_item(item_id: String) -> bool:
	return FORAGE_ITEM_IDS.has(item_id)

func _forage_sell_price(item_id: String) -> int:
	return int(FORAGE_SELL_PRICES.get(item_id, 0))

func _forage_collection_discovered_count() -> int:
	var discovered_count := 0
	for item_id in FORAGE_ITEM_IDS:
		if bool(forage_records.get(item_id, {}).get("discovered", false)):
			discovered_count += 1
	return discovered_count

func _forage_collection_reward_key(tier: int) -> String:
	return "forage_collection_%d" % tier

func _can_claim_forage_collection_reward_tier(tier: int) -> bool:
	if tier <= 0:
		return false
	if bool(claimed_collection_rewards.get(_forage_collection_reward_key(tier), false)):
		return false
	return _forage_collection_discovered_count() >= tier

func _claim_forage_collection_reward_tier(tier: int) -> bool:
	if not _can_claim_forage_collection_reward_tier(tier):
		return false
	var rewards := {}
	var title := _text("采集图鉴奖励", "Forage Collection Reward")
	var subtitle := ""
	match tier:
		5:
			rewards = {"gold": 120, PASTURE_GRASS_SEED_ITEM_ID: 3}
			subtitle = _text("发现 5 种采集物", "Found 5 forage items")
		10:
			rewards = {"gold": 260, FERTILIZER_QUALITY: 2, "friendship": 4}
			subtitle = _text("发现全部 10 种采集物", "Found all 10 forage items")
		_:
			return false
	claimed_collection_rewards[_forage_collection_reward_key(tier)] = true
	gold += int(rewards.get("gold", 0))
	for reward_id in rewards.keys():
		var reward_item_id := str(reward_id)
		if ["gold", "friendship"].has(reward_item_id):
			continue
		_add_inventory_item(reward_item_id, int(rewards[reward_id]))
	if int(rewards.get("friendship", 0)) > 0:
		_set_npc_friendship("lina", _npc_friendship("lina") + int(rewards.get("friendship", 0)))
	_open_reward_summary_panel(title, subtitle, rewards)
	status_message = _text("采集图鉴奖励已领取：%s" % subtitle, "Forage collection reward claimed: %s" % subtitle)
	_play_player_feedback("coin", status_message)
	_update_inventory_panel()
	_update_quest_log_panel()
	_update_hud()
	_save_game()
	return true

func _claim_available_forage_collection_reward() -> bool:
	for tier in [10, 5]:
		if _claim_forage_collection_reward_tier(tier):
			return true
	return false

func _record_forage_pickup(item_id: String, location_id: String) -> bool:
	if not _is_forage_item(item_id):
		return false
	var existing: Dictionary = forage_records.get(item_id, {})
	var first_discovery := existing.is_empty() or not bool(existing.get("discovered", false))
	var count := int(existing.get("count", 0)) + 1
	var record := existing.duplicate(true)
	record["discovered"] = true
	record["count"] = count
	record["last_found_day"] = current_day
	record["last_location"] = location_id
	if first_discovery:
		record["first_found_day"] = current_day
		record["first_season"] = _get_season_index()
		record["first_location"] = location_id
	forage_records[item_id] = record
	return first_discovery

func _forage_pickup_status_text(item_id: String, first_discovery: bool) -> String:
	var item_name := _storage_item_name(item_id)
	if first_discovery and _is_rare_forage_item(item_id):
		return _text("首次发现稀有采集物：%s" % item_name, "First rare forage: %s" % item_name)
	if first_discovery:
		return _text("首次发现：%s" % item_name, "First discovered: %s" % item_name)
	return _text("拾取：%s" % item_name, "Picked up: %s" % item_name)

func _is_rare_forage_item(item_id: String) -> bool:
	return [FORAGE_SPRING_FLOWER, FORAGE_CHESTNUT, FORAGE_RAIN_MUSHROOM, FORAGE_SEA_GLASS].has(item_id)

func _forage_collection_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for item_id in FORAGE_ITEM_IDS:
		var record: Dictionary = forage_records.get(item_id, {})
		var discovered := bool(record.get("discovered", false))
		var first_location := str(record.get("first_location", _forage_default_location(item_id)))
		entries.append({
			"id": item_id,
			"name": _forage_item_name(item_id) if discovered else _text("未知采集物", "Unknown Forage"),
			"hint_name": _forage_item_name(item_id),
			"discovered": discovered,
			"count": int(record.get("count", 0)),
			"rare": _is_rare_forage_item(item_id),
			"location": _forage_location_name(first_location if discovered else _forage_default_location(item_id)),
			"season": _season_name(int(record.get("first_season", _forage_hint_season(item_id)))) if discovered else _season_name(_forage_hint_season(item_id)),
			"first_found": _day_date_text(int(record.get("first_found_day", 0))) if discovered else _text("未发现", "Undiscovered"),
			"hint": _forage_hint_text(item_id),
		})
	return entries

func _forage_default_location(item_id: String) -> String:
	return LOCATION_BEACH if BEACH_FORAGE_ITEM_IDS.has(item_id) else LOCATION_FOREST

func _forage_location_name(location_id: String) -> String:
	match location_id:
		LOCATION_BEACH:
			return _text("海滩", "Beach")
		LOCATION_FOREST:
			return _text("森林", "Forest")
		_:
			return _text("野外", "Wilds")

func _forage_hint_season(item_id: String) -> int:
	match item_id:
		FORAGE_SPRING_FLOWER:
			return 0
		FORAGE_CHESTNUT:
			return 2
		FORAGE_SEA_GLASS:
			return 3
		_:
			return _get_season_index()

func _forage_hint_text(item_id: String) -> String:
	match item_id:
		FORAGE_SPRING_FLOWER:
			return _text("春季森林偶尔出现", "Sometimes appears in spring forests")
		FORAGE_CHESTNUT:
			return _text("秋季森林偶尔出现", "Sometimes appears in fall forests")
		FORAGE_RAIN_MUSHROOM:
			return _text("雨天森林更容易出现", "More likely in rainy forests")
		FORAGE_SEA_GLASS:
			return _text("冬季海滩偶尔出现", "Sometimes appears on winter beaches")
		FORAGE_SHELL, FORAGE_CORAL, FORAGE_DRIFTWOOD:
			return _text("海滩每日可能刷新", "May refresh on the beach each day")
		_:
			return _text("森林每日可能刷新", "May refresh in the forest each day")

func _forage_event_hint_text(location_id: String, cell: Vector2i, item_id: String) -> String:
	if location_id == LOCATION_FOREST:
		if cell == forest_map.FOREST_BRIDGE_CELL + Vector2i(3, 0):
			if item_id == FORAGE_RAIN_MUSHROOM:
				return _text("旧桥后雨影点：溪流雾气把蘑菇推到了桥后的草边。", "Old-bridge rain spot: stream mist pushed mushrooms into the grass beyond the bridge.")
			return _text("旧桥后草药点：过桥后顺手一看，常能找到小草药。", "Old-bridge herb spot: a quick look after crossing often finds a small herb.")
		if cell == forest_map.FOREST_LOOKOUT_CELL:
			return _text("眺望点稀有刷新：远端绕路今天留下了更特别的季节采集物。", "Lookout rare refresh: today's far-end detour left a more special seasonal find.")
		if cell == forest_map.FOREST_OLD_TRAIL_CELL:
			return _text("旧路尽头隐藏点：今天绕到路标旁有额外发现。", "Old trail hideaway: today's detour to the marker paid off.")
		if item_id == FORAGE_RAIN_MUSHROOM and _is_rainy_day():
			return _text("雨后蘑菇点：莉娜提到的潮湿树影。", "Rain mushroom spot: the damp shade Lina mentioned.")
		if item_id == FORAGE_SPRING_FLOWER and _get_season_index() == 0:
			return _text("春花小片区：今天的花色更显眼。", "Spring flower patch: today's blossoms stand out.")
		if item_id == FORAGE_CHESTNUT and _get_season_index() == 2:
			return _text("旧路栗子点：奥林说老路常有惊喜。", "Old-trail chestnut spot: Orin said old paths still surprise.")
		if item_id == FORAGE_HERB and cell == forest_map.FOREST_STUMP_CELL:
			return _text("树根旁草药点：每天绕路时值得看看。", "Root herb spot: worth checking on a daily detour.")
	if location_id == LOCATION_BEACH:
		if cell == beach_map.BEACH_TIDE_END_CELL:
			if item_id == FORAGE_SEA_GLASS:
				return _text("潮线尽头海玻璃：远端湿沙里有一小点冷光。", "Tide-end sea glass: a small cold glint sits in the far wet sand.")
			if item_id == FORAGE_CORAL:
				return _text("潮线尽头珊瑚：雨后浪线把珊瑚推到了最远处。", "Tide-end coral: after rain, the wave line pushed coral to the far end.")
			return _text("潮线尽头贝壳：绕到海滩远端时，退潮留下了小奖励。", "Tide-end shell: the long beach loop paid off with a low-tide shell.")
		if item_id == FORAGE_SEA_GLASS and _get_season_index() == 3:
			return _text("冬季海玻璃闪光：潮线旁有微光。", "Winter sea-glass glint: a small shine near the tide line.")
		if cell == beach_map.BEACH_TIDEPOOL_CELL and [FORAGE_SHELL, FORAGE_CORAL].has(item_id):
			return _text("潮池隐藏点：浪退后留下了小东西。", "Tidepool hideaway: the falling water left something behind.")
		if item_id == FORAGE_SHELL and cell == beach_map.BEACH_SHELL_LINE_CELL:
			return _text("退潮贝壳线：海水退后留下的小奖励。", "Low-tide shell line: a small reward left by the tide.")
		if item_id == FORAGE_DRIFTWOOD:
			return _text("漂流木堆：风浪把木料推上了岸。", "Driftwood pile: wind and waves pushed it ashore.")
	return ""

func _outdoor_landmark_hint_text(location_id: String, cell: Vector2i) -> String:
	if location_id == LOCATION_FOREST and forest_map != null and forest_map.has_method("landmark_key"):
		match str(forest_map.landmark_key(cell)):
			"old_stump":
				return _text("地标：老树桩。莉娜春天常来这里看草药。", "Landmark: old stump. Lina often checks spring herbs here.")
			"forest_clearing":
				return _text("地标：林中空地。春天花色最亮，适合顺路检查。", "Landmark: forest clearing. Spring flowers stand out here.")
			"old_trail":
				return _text("地标：旧山路路标。雨后、秋天或每 5 天绕来看看，可能有隐藏收获。", "Landmark: old trail marker. Check after rain, in fall, or every fifth day for a hidden find.")
			"old_bridge":
				return _text("地标：旧桥。越过溪流后，小镇入口、旧路和海风会分成三条节奏。", "Landmark: old bridge. Crossing the stream splits the route toward town, the old trail, and sea wind.")
			"forest_fork":
				return _text("地标：森林岔路。左边回主路，右边去旧路，往下能接上海滩方向。", "Landmark: forest fork. Left returns to the main path, right reaches the old trail, and down bends toward the beach route.")
			"mountain_lookout":
				return _text("地标：山路眺望点。这里是森林远端目标，能看见海滩潮线和后续山路。", "Landmark: mountain lookout. This far-end goal frames the beach tide line and later mountain paths.")
	if location_id == LOCATION_BEACH and beach_map != null and beach_map.has_method("landmark_key"):
		match str(beach_map.landmark_key(cell)):
			"shell_line":
				return _text("地标：退潮贝壳线。早上绕过来常有收获。", "Landmark: low-tide shell line. A morning detour often pays off.")
			"tidepool":
				return _text("地标：潮池。冬天、雨天或夏季退潮时，常会留下小东西。", "Landmark: tidepool. Winter, rain, and summer low tide can leave small finds.")
			"driftwood_pile":
				return _text("地标：漂流木堆。风浪后这里更值得检查。", "Landmark: driftwood pile. It is worth checking after rough waves.")
			"mountain_trail":
				return _text("地标：海滩山路口。石碑旁的小路能绕回森林旧路。", "Landmark: beach mountain trail. The path by the stele loops back to the forest trail.")
			"tide_end":
				return _text("地标：潮线尽头。退潮后偶尔会留下贝壳、海玻璃或远处鱼影。", "Landmark: tide-line end. Low tide may leave shells, sea glass, or a distant fish shadow.")
	return ""

func _sync_outdoor_discovery_visuals() -> void:
	var rainy := _is_rainy_day()
	var previous_day_rainy := current_day > 1 and _generate_weather_for_day(current_day - 1) == WEATHER_RAIN
	var forest_state := OutdoorDiscoveryService.map_state(LOCATION_FOREST, outdoor_secret_events, current_day, rainy, previous_day_rainy, _get_season_index())
	if forest_map != null and forest_map.has_method("set_discovery_state"):
		forest_map.set_discovery_state(forest_state)
	if beach_map != null and beach_map.has_method("set_discovery_state"):
		beach_map.set_discovery_state(OutdoorDiscoveryService.map_state(LOCATION_BEACH, outdoor_secret_events, current_day, rainy))
	if forest_cave_map != null and forest_cave_map.has_method("set_discovery_state"):
		forest_cave_map.set_discovery_state(forest_state)

func _try_use_outdoor_discovery(location_id: String, cell: Vector2i) -> bool:
	var map_node: Node = beach_map if location_id == LOCATION_BEACH else forest_map
	if map_node == null:
		return false
	if location_id == LOCATION_FOREST and map_node.is_old_bridge_repair_cell(cell):
		if bool(outdoor_secret_events.get(OutdoorDiscoveryService.OLD_BRIDGE_REPAIRED, false)):
			return _finish_outdoor_discovery(_text("旧桥已经修好，桥后的洞口可以通行。", "The old bridge is repaired, and the cave beyond it is reachable."), "save", false)
		if not _can_afford_old_bridge_repair():
			return _finish_outdoor_discovery(_old_bridge_repair_requirement_text(), "error", false)
		gold -= int(OLD_BRIDGE_REPAIR_COST["gold"])
		wood -= int(OLD_BRIDGE_REPAIR_COST["wood"])
		stone -= int(OLD_BRIDGE_REPAIR_COST["stone"])
		outdoor_secret_events[OutdoorDiscoveryService.OLD_BRIDGE_REPAIRED] = true
		_sync_outdoor_discovery_visuals()
		return _finish_outdoor_discovery(_text("旧桥修复完成。溪流西岸的洞口和林地回路已经开放。", "Old bridge repaired. The west-bank cave and forest loop are now open."), "action")
	if location_id == LOCATION_FOREST and map_node.is_hidden_grove_gate_cell(cell):
		if bool(outdoor_secret_events.get(OutdoorDiscoveryService.HIDDEN_GROVE_UNLOCKED, false)):
			return _finish_outdoor_discovery(_text("倒木已经清理，林间岔路可以通行。", "The fallen log is cleared; the grove path is open."), "save", false)
		if _tool_level("axe") < 2:
			return _finish_outdoor_discovery(_text("粗大的倒木挡住岔路，需要斧头 Lv.2。", "A heavy fallen log blocks the branch. Axe Lv.2 is required."), "error", false)
		outdoor_secret_events[OutdoorDiscoveryService.HIDDEN_GROVE_UNLOCKED] = true
		_sync_outdoor_discovery_visuals()
		return _finish_outdoor_discovery(_text("你劈开了倒木，发现一条通往隐蔽林地的旧猎径。", "You cleared the log and uncovered an old track into a hidden grove."), "action")
	if location_id == LOCATION_FOREST and map_node.is_hidden_grove_chest_cell(cell):
		if not bool(outdoor_secret_events.get(OutdoorDiscoveryService.HIDDEN_GROVE_UNLOCKED, false)):
			return false
		if bool(outdoor_secret_events.get(OutdoorDiscoveryService.HIDDEN_GROVE_CHEST_CLAIMED, false)):
			return _finish_outdoor_discovery(_text("旧箱子已经空了，只剩一张褪色的林地草图。", "The old chest is empty except for a faded grove sketch."), "save", false)
		_add_inventory_item("gemstone", 1)
		_add_inventory_item("wood", 5)
		gold += 60
		outdoor_secret_events[OutdoorDiscoveryService.HIDDEN_GROVE_CHEST_CLAIMED] = true
		_sync_outdoor_discovery_visuals()
		return _finish_outdoor_discovery(_text("隐蔽林地宝箱：宝石 x1、木材 x5、60G。", "Hidden grove chest: Gemstone x1, Wood x5, 60G."), "coin")
	if map_node.is_weather_discovery_cell(cell):
		var event_key := OutdoorDiscoveryService.weather_event_key(location_id, current_day)
		if location_id == LOCATION_FOREST:
			_add_inventory_item("wood", 4)
			_add_inventory_item("fiber", 2)
			status_message = _text("你清理了雨后倒枝：木材 x4、纤维 x2。", "You cleared stormfall: Wood x4, Fiber x2.")
		else:
			_add_inventory_item("stone", 2)
			gold += 35
			status_message = _text("浪后木箱里有石料 x2 和 35G。", "The storm cache held Stone x2 and 35G.")
		outdoor_secret_events[event_key] = true
		_sync_outdoor_discovery_visuals()
		return _finish_outdoor_discovery(status_message, "coin")
	if map_node.is_rare_visitor_cell(cell):
		var first_meeting := not bool(outdoor_secret_events.get(OutdoorDiscoveryService.TRAVELING_CARTOGRAPHER_MET, false))
		outdoor_secret_events[OutdoorDiscoveryService.TRAVELING_CARTOGRAPHER_MET] = true
		var visitor_text := _text(
			"旅行制图师：旧路北侧的倒木后还有一片林地。铁斧应该能清出入口。" if first_meeting else "旅行制图师：有些路线只在雨后留下痕迹，别只走地图上画出的路。",
			"Traveling cartographer: there is a grove beyond the log north of the old trail. An iron axe should clear it." if first_meeting else "Traveling cartographer: some routes leave traces only after rain. Do not follow only the lines on a map."
		)
		return _finish_outdoor_discovery(visitor_text, "save", first_meeting)
	return false

func _finish_outdoor_discovery(message: String, feedback_kind: String, persist := true) -> bool:
	status_message = message
	_play_player_feedback(feedback_kind, status_message)
	if persist:
		_save_game(false)
	_update_hud()
	return true

func _can_afford_old_bridge_repair() -> bool:
	return gold >= int(OLD_BRIDGE_REPAIR_COST["gold"]) and wood >= int(OLD_BRIDGE_REPAIR_COST["wood"]) and stone >= int(OLD_BRIDGE_REPAIR_COST["stone"])

func _old_bridge_repair_requirement_text() -> String:
	return _text(
		"修复旧桥需要 %dG、木材 x%d、石头 x%d。" % [int(OLD_BRIDGE_REPAIR_COST["gold"]), int(OLD_BRIDGE_REPAIR_COST["wood"]), int(OLD_BRIDGE_REPAIR_COST["stone"])],
		"Repair needs %dG, Wood x%d, Stone x%d." % [int(OLD_BRIDGE_REPAIR_COST["gold"]), int(OLD_BRIDGE_REPAIR_COST["wood"]), int(OLD_BRIDGE_REPAIR_COST["stone"])]
	)

func _outdoor_discovery_prompt_lines(location_id: String, cell: Vector2i) -> Array[String]:
	var lines: Array[String] = []
	var map_node: Node = beach_map if location_id == LOCATION_BEACH else forest_map
	if map_node == null:
		return lines
	if location_id == LOCATION_FOREST and map_node.is_old_bridge_repair_cell(cell):
		if bool(outdoor_secret_events.get(OutdoorDiscoveryService.OLD_BRIDGE_REPAIRED, false)):
			lines.append(_text("旧桥已修复，西岸洞口可通行。", "Old bridge repaired; the west-bank cave is open."))
		else:
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("修复旧桥", "Repair old bridge")])
			lines.append(_old_bridge_repair_requirement_text())
		return lines
	if location_id == LOCATION_FOREST and map_node.is_hidden_grove_gate_cell(cell):
		if bool(outdoor_secret_events.get(OutdoorDiscoveryService.HIDDEN_GROVE_UNLOCKED, false)):
			lines.append(_text("隐蔽林地入口已清理。", "Hidden grove entrance cleared."))
		else:
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("清理倒木（需要斧头 Lv.2）", "Clear fallen log (Axe Lv.2)")])
		return lines
	if location_id == LOCATION_FOREST and map_node.is_hidden_grove_chest_cell(cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看隐蔽林地旧箱", "Inspect hidden grove chest")])
		return lines
	if map_node.is_weather_discovery_cell(cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("检查雨后留下的异常", "Inspect what the storm left behind")])
		return lines
	if map_node.is_rare_visitor_cell(cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("和旅行制图师交谈", "Talk to the traveling cartographer")])
	return lines

func _use_outdoor_landmark_scene(location_id: String, cell: Vector2i) -> bool:
	var secret_feedback := _try_claim_outdoor_secret_event(location_id, cell)
	if not secret_feedback.is_empty():
		status_message = secret_feedback
		_play_player_feedback("error" if secret_feedback == _inventory_full_text() else "coin", status_message)
		_save_game(false)
		_update_hud()
		return true
	var text := _outdoor_landmark_scene_text(location_id, cell)
	if text.is_empty():
		return false
	var secret_followup := _outdoor_secret_followup_text(location_id, cell)
	if not secret_followup.is_empty():
		text = "%s  |  %s" % [text, secret_followup]
	status_message = text
	_play_player_feedback("save", status_message)
	_update_hud()
	return true

func _outdoor_secret_followup_text(location_id: String, cell: Vector2i) -> String:
	if location_id == LOCATION_FOREST and forest_map != null and forest_map.has_method("landmark_key"):
		if str(forest_map.landmark_key(cell)) == "old_bridge" and bool(outdoor_secret_events.get("forest_bridge_seed_tin", false)):
			return _text("松动木板下只剩铁盒压出的浅痕。", "Only the shallow mark of the seed tin remains beneath the loose plank.")
	if location_id == LOCATION_BEACH and beach_map != null and beach_map.has_method("landmark_key"):
		if str(beach_map.landmark_key(cell)) == "tidepool" and bool(outdoor_secret_events.get("beach_tide_marker", false)):
			return _text("石缝里留着取走旧浮标铜牌后的干净轮廓。", "A clean outline remains where the old float tag was removed from the rocks.")
	return ""

func _try_claim_outdoor_secret_event(location_id: String, cell: Vector2i) -> String:
	if location_id == LOCATION_FOREST and forest_map != null and forest_map.has_method("landmark_key"):
		if str(forest_map.landmark_key(cell)) == "old_bridge" and not bool(outdoor_secret_events.get("forest_bridge_seed_tin", false)):
			if not [0, 2].has(_get_season_index()) or _is_rainy_day():
				return ""
			var crop_id := _first_current_season_crop_id()
			var reward_item := _seed_item_id(crop_id)
			if reward_item.is_empty() or not _can_add_inventory_item(reward_item, 2):
				return _inventory_full_text()
			_add_inventory_item(reward_item, 2)
			outdoor_secret_events["forest_bridge_seed_tin"] = true
			return _text("你在旧桥松动的木板下找到一只种子铁盒：%s x2" % _storage_item_name(reward_item), "You found a seed tin beneath a loose bridge plank: %s x2" % _storage_item_name(reward_item))
	if location_id == LOCATION_BEACH and beach_map != null and beach_map.has_method("landmark_key"):
		if str(beach_map.landmark_key(cell)) == "tidepool" and not bool(outdoor_secret_events.get("beach_tide_marker", false)):
			var valid_tide := (_get_season_index() == 1 and game_minutes >= 17 * 60) or (_get_season_index() == 3 and not _is_rainy_day())
			if not valid_tide:
				return ""
			if not _can_add_inventory_item(FISH_BAIT, 3):
				return _inventory_full_text()
			_add_inventory_item(FISH_BAIT, 3)
			outdoor_secret_events["beach_tide_marker"] = true
			return _text("退潮后的石缝里卡着芬恩旧浮标上的铜牌：鱼饵 x3", "A brass tag from Finn's old float was wedged in the low-tide rocks: Bait x3")
	return ""

func _outdoor_landmark_scene_text(location_id: String, cell: Vector2i) -> String:
	if location_id == LOCATION_FOREST and forest_map != null and forest_map.has_method("landmark_key"):
		match str(forest_map.landmark_key(cell)):
			"old_trail":
				return _old_trail_note_text()
			"forest_clearing":
				return _forest_clearing_bloom_text()
			"old_stump":
				return _old_stump_note_text()
			"old_bridge":
				return _old_bridge_route_text()
			"forest_fork":
				return _text("岔路说明：左侧脚印更密，通向小镇；右侧落叶更厚，通向旧路；南边能听到海风。", "Forest fork note: denser footprints lead toward town, heavier leaves point to the old trail, and sea wind can be heard to the south.")
			"mountain_lookout":
				return _mountain_lookout_route_text()
	if location_id == LOCATION_BEACH and beach_map != null and beach_map.has_method("landmark_key"):
		match str(beach_map.landmark_key(cell)):
			"tidepool":
				return _tidepool_scene_text()
			"shell_line":
				return _shell_line_scene_text()
			"driftwood_pile":
				return _driftwood_pile_scene_text()
			"mountain_trail":
				return _text("山路石碑：石缝里夹着旧地图角标，箭头指回森林旧路。", "Mountain trail stele: an old map corner is tucked into the crack, pointing back to the forest trail.")
			"tide_end":
				return _tide_end_route_text()
	return ""

func _old_bridge_route_text() -> String:
	var text := _text("旧桥说明：桥板被溪水打磨得发亮，过桥后路线不再是一条直线，而是能绕去旧路或海边。", "Old bridge note: the planks are polished by stream spray; beyond it the route stops being a straight line and starts looping toward the old trail or beach.")
	var reward_cell: Vector2i = forest_map.FOREST_BRIDGE_CELL + Vector2i(3, 0)
	var reward_item := str(forest_forage_items.get(_forage_cell_key(reward_cell), ""))
	if not reward_item.is_empty():
		text = "%s  |  %s" % [text, _text("桥后的草边今天有%s。", "The grass beyond the bridge has %s today.") % _storage_item_name(reward_item)]
	return text

func _mountain_lookout_route_text() -> String:
	var text := _text("眺望点说明：从石边能看见潮线、漂流木堆和山路回环。以后这里可以继续接更远的山路。", "Lookout note: from the stones you can read the tide line, driftwood pile, and route loop. Later this can lead into a longer mountain path.")
	var reward_item := str(forest_forage_items.get(_forage_cell_key(forest_map.FOREST_LOOKOUT_CELL), ""))
	if not reward_item.is_empty():
		text = "%s  |  %s" % [text, _text("石边压着一份远端采集物：%s。", "A far-end forage find rests by the stones: %s.") % _storage_item_name(reward_item)]
	return text

func _tide_end_route_text() -> String:
	var text := _text("潮线尽头：湿沙从潮池一路延到这里，适合做每日海滩绕路的收束点。", "Tide-line end: wet sand runs here from the tidepool, making it a natural end point for a beach detour.")
	var reward_item := str(beach_forage_items.get(_forage_cell_key(beach_map.BEACH_TIDE_END_CELL), ""))
	if not reward_item.is_empty():
		text = "%s  |  %s" % [text, _text("潮水留下了%s。", "The tide left %s.") % _storage_item_name(reward_item)]
	if _get_season_index() == 1 or _is_rainy_day():
		text = "%s  |  %s" % [text, _text("远处有一小片鱼影贴着浪线移动。", "A small fish shadow moves along the far wave line.")]
	return text

func _old_trail_note_text() -> String:
	var base := _text("奥林的旧路笔记：路标背面刻着几道浅痕，像是以前樵夫记方向用的。", "Orin's old trail note: shallow marks on the back of the marker look like old woodcutters' directions.")
	if _is_rainy_day():
		base = "%s  |  %s" % [base, _text("雨水顺着旧路往下流，树影下也许会长出蘑菇。", "Rain runs down the old path; mushrooms may push up under the shade.")]
	elif _get_season_index() == 2:
		base = "%s  |  %s" % [base, _text("秋风把栗子吹到路标脚边，绕路看看不会亏。", "Fall wind rolls chestnuts to the marker's foot; the detour can pay off.")]
	else:
		base = "%s  |  %s" % [base, _text("看起来今天很安静，但这条旧路值得隔几天再来。", "It is quiet today, but this old path is worth checking every few days.")]
	if _is_npc_visiting_outdoor_landmark("orin", LOCATION_FOREST, forest_map.FOREST_OLD_TRAIL_CELL):
		base = "%s  |  %s" % [base, _text("奥林刚在旁边补了一句：旧路不怕少走，只怕被忘记。", "Orin added a fresh note nearby: old paths do not mind fewer footsteps, only being forgotten.")]
	if _is_npc_visiting_outdoor_landmark("orin", LOCATION_FOREST, forest_map.FOREST_OLD_TRAIL_CELL):
		base = "%s  |  %s" % [base, _outdoor_visit_landmark_detail("orin")]
	return base

func _forest_clearing_bloom_text() -> String:
	var text := ""
	match _get_season_index():
		0:
			text = _text("林中空地花况：春花贴着草边开，颜色比小路旁更亮。", "Forest clearing bloom: spring flowers hug the grass edge, brighter than the trail flowers.")
		1:
			text = _text("林中空地花况：夏天草叶很厚，草药的气味被晒得更明显。", "Forest clearing bloom: summer grass grows thick, and warm herbs smell stronger.")
		2:
			text = _text("林中空地花况：落叶盖住花茎，栗子偶尔会滚进草丛。", "Forest clearing bloom: fallen leaves cover the stems, and chestnuts sometimes roll into the grass.")
		_:
			text = _text("林中空地花况：冬天几乎没有花，只剩一些耐寒的小叶子。", "Forest clearing bloom: winter leaves little bloom, only a few hardy green tips.")
	if _is_npc_visiting_outdoor_landmark("lina", LOCATION_FOREST, forest_map.FOREST_STUMP_CELL):
		text = "%s  |  %s" % [text, _text("莉娜的纸条夹在草叶间：今天的花色适合记入药草册。", "Lina tucked a note in the grass: today's bloom belongs in the herb ledger.")]
	return text

func _old_stump_note_text() -> String:
	var text := ""
	if _is_rainy_day():
		text = _text("老树桩观察：树皮缝里很湿，莉娜会说今天适合找蘑菇。", "Old stump note: the bark seams are damp; Lina would call this mushroom weather.")
	else:
		text = _text("老树桩观察：树根旁有淡淡草药味，春天最明显。", "Old stump note: a faint herb scent lingers by the roots, strongest in spring.")
	if _is_npc_visiting_outdoor_landmark("lina", LOCATION_FOREST, forest_map.FOREST_STUMP_CELL):
		text = "%s  |  %s" % [text, _text("莉娜刚翻过这里的树皮，留下很轻的草药粉味。", "Lina seems to have checked the bark recently; a faint herbal powder scent remains.")]
	if _is_npc_visiting_outdoor_landmark("lina", LOCATION_FOREST, forest_map.FOREST_STUMP_CELL):
		text = "%s  |  %s" % [text, _outdoor_visit_landmark_detail("lina")]
	return text

func _tidepool_scene_text() -> String:
	var text := ""
	if _get_season_index() == 3:
		text = _text("今日潮线：冷水退得很慢，潮池边有适合找海玻璃的小闪光。", "Today's tide line: cold water recedes slowly, leaving glints where sea glass may rest.")
	elif _is_rainy_day():
		text = _text("今日潮线：雨点把浅水敲得发亮，贝壳更容易露出来。", "Today's tide line: rain brightens the shallows, making shells easier to spot.")
	elif _get_season_index() == 1:
		text = _text("今日潮线：夏天水位低，潮池底部的珊瑚色更明显。", "Today's tide line: summer water sits low, and coral colors show more clearly.")
	else:
		text = _text("今日潮线：水面很平，今天更适合记住潮池的位置。", "Today's tide line: the water is calm; today is better for remembering the pool than finding treasure.")
	if _is_npc_visiting_outdoor_landmark("finn", LOCATION_BEACH, beach_map.BEACH_TIDEPOOL_CELL):
		text = "%s  |  %s" % [text, _text("芬恩刚在水边压了一枚小石子，标着今天退潮的位置。", "Finn left a small stone by the water, marking today's low-tide edge.")]
	if _is_npc_visiting_outdoor_landmark("finn", LOCATION_BEACH, beach_map.BEACH_TIDEPOOL_CELL):
		text = "%s  |  %s" % [text, _outdoor_visit_landmark_detail("finn")]
	return text

func _outdoor_visit_landmark_detail(npc_id: String) -> String:
	var hall_count := _community_completed_bundle_count()
	var day_in_season := _get_day_in_season()
	match npc_id:
		"lina":
			if hall_count >= 2:
				return _text("莉娜把一片压平的叶子夹在树皮边，像是给旧会馆的植物角留样。", "Lina tucked a pressed leaf by the bark, like a sample for the hall's plant corner.")
			if day_in_season % 2 == 0:
				return _text("纸条边沾着一点泥，像是她刚量过树根旁的湿土。", "The note edge holds a little mud, as if she just measured the damp soil.")
			return _text("树根旁多了一小撮粉末，闻起来像晒干的春草。", "A pinch of powder by the roots smells like dried spring grass.")
		"orin":
			if hall_count >= 4:
				return _text("奥林又添了一句：旧路修好一点，镇上的脚步就会多一点。", "Orin added another line: mend an old trail a little, and town footsteps return a little.")
			if day_in_season % 2 == 0:
				return _text("一颗小石子压着纸角，旁边画了今天的风向。", "A small stone pins the note corner, with today's wind direction sketched beside it.")
			return _text("路标下有两串新脚印，像是他刚沿旧路慢慢走过。", "Two fresh footprints below the marker suggest he just walked the old trail slowly.")
		"finn":
			if hall_count >= 3:
				return _text("潮池边多了一道水线记号，像是给会馆鱼类展板补的观察。", "A tide mark by the pool looks like a note for the hall's fish display.")
			if day_in_season % 2 == 0:
				return _text("两枚并排小石子标着今天潮水退得比平时慢。", "Two small stones side by side mark a slower low tide than usual.")
			return _text("石子旁有一点贝壳碎光，说明他蹲在这里看了好一会儿。", "Shell glints near the stone suggest he watched the pool for a while.")
	return ""

func _is_npc_visiting_outdoor_landmark(npc_id: String, location_id: String, cell: Vector2i) -> bool:
	var schedule := _outdoor_area_visit_schedule_for_npc(npc_id)
	if schedule.is_empty():
		return false
	if str(schedule.get("location", "")) != location_id:
		return false
	var visit_cell: Vector2i = schedule.get("cell", Vector2i(-9999, -9999))
	return visit_cell == cell

func _shell_line_scene_text() -> String:
	return _text("退潮线观察：细沙上有一排浅浅弧线，早上来这里最容易看见贝壳。", "Low-tide line note: faint arcs mark the sand; mornings make shells easiest to spot.")

func _driftwood_pile_scene_text() -> String:
	if _is_rainy_day():
		return _text("漂流木堆观察：风雨把新的木枝推上岸，明天也许还会更多。", "Driftwood pile note: wind and rain push fresh branches ashore; tomorrow may bring more.")
	return _text("漂流木堆观察：木头被晒得发白，适合记作海滩路线的尽头。", "Driftwood pile note: the sun-bleached wood makes a good end marker for a beach route.")

func _normalize_forage_records(raw_records: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_records) != TYPE_DICTIONARY:
		return normalized
	var data: Dictionary = raw_records
	for item_id in FORAGE_ITEM_IDS:
		if typeof(data.get(item_id, {})) != TYPE_DICTIONARY:
			continue
		var raw_record: Dictionary = data.get(item_id, {})
		var count := maxi(int(raw_record.get("count", 0)), 0)
		var first_day := maxi(int(raw_record.get("first_found_day", 0)), 0)
		if count <= 0 and first_day <= 0:
			continue
		var first_location := _normalize_location_id(str(raw_record.get("first_location", _forage_default_location(item_id))))
		var last_location := _normalize_location_id(str(raw_record.get("last_location", first_location)))
		normalized[item_id] = {
			"discovered": true,
			"count": count,
			"first_found_day": first_day,
			"first_season": clampi(int(raw_record.get("first_season", _forage_hint_season(item_id))), 0, SEASONS_ZH.size() - 1),
			"first_location": first_location,
			"last_found_day": maxi(int(raw_record.get("last_found_day", first_day)), 0),
			"last_location": last_location,
		}
	return normalized

func _forage_item_name(item_id: String) -> String:
	match item_id:
		FORAGE_WILD_BERRY:
			return _text("野莓", "Wild Berry")
		FORAGE_MUSHROOM:
			return _text("森林蘑菇", "Forest Mushroom")
		FORAGE_HERB:
			return _text("野草药", "Wild Herb")
		FORAGE_SHELL:
			return _text("贝壳", "Beach Shell")
		FORAGE_CORAL:
			return _text("珊瑚", "Coral")
		FORAGE_DRIFTWOOD:
			return _text("漂流木", "Driftwood")
		FORAGE_SPRING_FLOWER:
			return _text("春季野花", "Spring Wildflower")
		FORAGE_CHESTNUT:
			return _text("秋栗", "Autumn Chestnut")
		FORAGE_RAIN_MUSHROOM:
			return _text("雨露蘑菇", "Rain Mushroom")
		FORAGE_SEA_GLASS:
			return _text("冬季海玻璃", "Winter Sea Glass")
		_:
			return item_id

func _update_crab_pot_navigation_focus() -> void:
	if _is_on_farm():
		if farm_ground != null and farm_ground.has_method("set_crab_pot_navigation_focus"):
			farm_ground.set_crab_pot_navigation_focus(farm_ground.world_to_cell(_get_player_foot_position()), CRAB_POT_READY_NAV_RADIUS)
		if town_map != null and town_map.has_method("clear_crab_pot_navigation_focus"):
			town_map.clear_crab_pot_navigation_focus()
		return
	if _is_in_town():
		if town_map != null and town_map.has_method("set_crab_pot_navigation_focus"):
			town_map.set_crab_pot_navigation_focus(town_map.world_to_cell(_get_player_foot_position()), CRAB_POT_READY_NAV_RADIUS)
		if farm_ground != null and farm_ground.has_method("clear_crab_pot_navigation_focus"):
			farm_ground.clear_crab_pot_navigation_focus()
		return
	if farm_ground != null and farm_ground.has_method("clear_crab_pot_navigation_focus"):
		farm_ground.clear_crab_pot_navigation_focus()
	if town_map != null and town_map.has_method("clear_crab_pot_navigation_focus"):
		town_map.clear_crab_pot_navigation_focus()

func _normalize_location_id(location_id: String) -> String:
	if location_id == LOCATION_INTERIOR:
		return LOCATION_INTERIOR
	if location_id == LOCATION_MINE:
		return LOCATION_MINE
	if location_id == LOCATION_TOWN:
		return LOCATION_TOWN
	if location_id == LOCATION_FOREST:
		return LOCATION_FOREST
	if location_id == LOCATION_BEACH:
		return LOCATION_BEACH
	if location_id == LOCATION_FOREST_CAVE:
		return LOCATION_FOREST_CAVE
	return LOCATION_FARM

func _normalize_interior_room_id(room_id: String) -> String:
	if room_id == INTERIOR_SHOP_ID:
		return INTERIOR_SHOP_ID
	if room_id == INTERIOR_COMMUNITY_HALL_ID:
		return INTERIOR_COMMUNITY_HALL_ID
	if room_id == INTERIOR_COOP_ID:
		return INTERIOR_COOP_ID
	if room_id == INTERIOR_BARN_ID:
		return INTERIOR_BARN_ID
	return INTERIOR_HOME_ID

func _sync_community_hall_visuals() -> void:
	if farm_ground != null and farm_ground.has_method("set_greenhouse_marker_visible"):
		farm_ground.set_greenhouse_marker_visible(_has_community_unlock("greenhouse_marker"))
	if farm_ground != null and farm_ground.has_method("set_greenhouse_upgraded"):
		farm_ground.set_greenhouse_upgraded(_greenhouse_advanced_unlocked())
	if farm_ground != null and farm_ground.has_method("set_community_phase_two_world_feedback"):
		farm_ground.set_community_phase_two_world_feedback(
			_has_community_unlock("phase2_greenhouse_exports"),
			_has_community_unlock("phase2_deep_mine"),
			_has_community_unlock("phase2_premium_animals")
		)
	if town_map != null and town_map.has_method("set_community_hall_progress"):
		town_map.set_community_hall_progress(community_bundles_completed)
	if town_map != null and town_map.has_method("set_community_phase_two_tackle_feedback"):
		town_map.set_community_phase_two_tackle_feedback(_has_community_unlock("phase2_rare_fish"))
	if interior_map != null and interior_map.has_method("set_community_hall_progress"):
		interior_map.set_community_hall_progress(community_bundles_completed)
	if interior_map != null and interior_map.has_method("set_community_hall_phase_two_progress"):
		interior_map.set_community_hall_phase_two_progress(_community_phase_two_completed_map())
	if interior_map != null and interior_map.has_method("set_community_hall_cave_research_feedback"):
		interior_map.set_community_hall_cave_research_feedback(bool(outdoor_secret_events.get(OutdoorDiscoveryService.FOREST_CAVE_ORIN_BRIEFED, false)))

func _sync_season_visuals() -> void:
	var season_index := _get_season_index()
	if farm_ground != null and farm_ground.has_method("set_season_visuals"):
		farm_ground.set_season_visuals(season_index)
	if town_map != null and town_map.has_method("set_season_visuals"):
		town_map.set_season_visuals(season_index)
	if town_map != null and town_map.has_method("set_festival_visuals"):
		town_map.set_festival_visuals(season_index, not _today_town_festival().is_empty(), _has_claimed_today_festival())
	if forest_map != null and forest_map.has_method("set_season_visuals"):
		forest_map.set_season_visuals(season_index)
	if beach_map != null and beach_map.has_method("set_season_visuals"):
		beach_map.set_season_visuals(season_index)
	_sync_resource_point_visual_context()
	_update_outdoor_ambient_audio()

func _sync_resource_point_visual_context() -> void:
	if resource_points_root == null:
		return
	for child in resource_points_root.get_children():
		if child.has_method("set_visual_context"):
			child.set_visual_context(_get_season_index())

func _setup_outdoor_ambient_audio() -> void:
	if outdoor_ambient_audio != null:
		return
	outdoor_ambient_audio = OUTDOOR_AMBIENT_AUDIO_SCRIPT.new()
	outdoor_ambient_audio.name = "OutdoorAmbientAudio"
	add_child(outdoor_ambient_audio)

func _update_outdoor_ambient_audio() -> void:
	if outdoor_ambient_audio == null or not outdoor_ambient_audio.has_method("set_ambient"):
		return
	var ambient_mode := ""
	if _is_in_forest():
		ambient_mode = "forest"
	elif _is_at_beach():
		ambient_mode = "beach"
	outdoor_ambient_audio.set_ambient(ambient_mode, _get_season_index())

func _normalize_npc_int_dictionary(raw_value: Variant) -> Dictionary:
	var normalized := {}
	for npc_id in NPC_DEFINITIONS.keys():
		normalized[npc_id] = 0
	if typeof(raw_value) != TYPE_DICTIONARY:
		return normalized
	var raw_dictionary: Dictionary = raw_value
	for npc_id in NPC_DEFINITIONS.keys():
		normalized[npc_id] = maxi(int(raw_dictionary.get(npc_id, 0)), 0)
	return normalized

func _is_player_house_door_cell(cell: Vector2i) -> bool:
	return PLAYER_HOUSE_DOOR_CELLS.has(cell)

func _is_seed_shop_door_cell(cell: Vector2i) -> bool:
	return SEED_SHOP_DOOR_CELLS.has(cell)

func _is_town_gate_cell(cell: Vector2i) -> bool:
	return TOWN_GATE_CELLS.has(cell)

func _get_interior_target_cell(world_position: Vector2, facing_direction: Vector2) -> Vector2i:
	return interior_map.world_to_cell(world_position + facing_direction * INTERIOR_TILE_SIZE)

func _open_bulletin_board_panel() -> void:
	_ensure_daily_board_quest()
	is_paused = true
	inventory_panel.visible = false
	crafting_panel.close_panel()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	food_select_panel.close_panel()
	fish_trophy_panel.close_panel()
	coop_panel.close_panel()
	pause_menu.close_menu()
	settings_panel.close_panel()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_bulletin_board_panel()
	bulletin_board_panel.open_panel()
	_update_hud()

func _close_bulletin_board_panel() -> void:
	reward_summary_panel.close_panel()
	bulletin_board_panel.close_panel()
	is_paused = false
	player.set_input_enabled(true)
	_update_placement_preview()
	_update_hud()

func _on_bulletin_board_quest_selected(quest_id: String) -> void:
	_ensure_daily_board_quest()
	if not board_selected_quest_id.is_empty() or board_quest_completed:
		status_message = _text("今天已经接取过公告板委托", "A board commission is already accepted today")
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	var selected_quest := _find_board_quest_option(quest_id)
	if selected_quest.is_empty():
		return

	board_selected_quest_id = quest_id
	board_quest = selected_quest.duplicate(true)
	status_message = _text("已接取：%s" % _board_quest_title(), "Accepted: %s" % _board_quest_title())
	_play_cell_feedback("action", FarmGround.BULLETIN_BOARD_CELL, status_message)
	_update_hud()

func _on_bulletin_board_submit_requested() -> void:
	_ensure_daily_board_quest()
	if _try_complete_ready_community_phase_two_goal():
		return
	if board_quest.is_empty():
		status_message = _text("请先选择一个公告板委托", "Choose a board commission first")
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	if board_quest_completed:
		status_message = _text("今天的公告板委托已经处理完了", "Today's board commission is already handled")
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	if not _can_complete_board_quest():
		status_message = _text("还没有带够公告板需要的物品", "You do not have enough items for the board")
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	var requirements: Dictionary = board_quest.get("requires", {})
	for item_id in requirements.keys():
		_remove_requirement_item(str(item_id), int(requirements[item_id]))

	var rewards: Dictionary = board_quest.get("rewards", {})
	_apply_quest_rewards(board_quest)
	_handle_cave_board_quest_completed(board_quest)
	_apply_board_progress_rewards(rewards)
	board_quest_completed = true
	_record_board_quest_history(board_quest)
	farm_ground.set_bulletin_board_completed(true)
	_open_reward_summary_panel(_text("委托完成", "Commission Complete"), _board_quest_title(), rewards, str(board_quest.get("preferred_npc", "mira")))
	_play_cell_feedback("coin", FarmGround.BULLETIN_BOARD_CELL, _text("公告板完成", "Board complete"))
	status_message = _text("公告板委托完成：%s" % _board_quest_title(), "Board commission complete: %s" % _board_quest_title())
	_play_player_feedback("coin", status_message)
	_update_hud()

func _handle_cave_board_quest_completed(quest: Dictionary) -> void:
	if str(quest.get("template_id", "")) != "cave_rain_mushroom_sample":
		return
	outdoor_secret_events[OutdoorDiscoveryService.FOREST_CAVE_LINA_SAMPLE_COMPLETED] = true

func _on_seed_shop_purchase_requested(crop_id: String, amount: int) -> void:
	if not _is_seed_selection_id(crop_id):
		return
	if not _is_seed_sold_today(crop_id):
		status_message = _text("当前未出售%s" % _crop_seed_name(crop_id), "%s is not stocked today" % _crop_seed_name(crop_id))
		_play_player_feedback("error", status_message)
		_update_seed_shop_panel()
		_update_hud()
		return

	var seed_item_id := _seed_item_id(crop_id)
	var seed_price := _seed_price(crop_id)
	var purchase_amount := mini(mini(amount, _seed_stock(crop_id)), mini(_get_inventory_space_for_item(seed_item_id), gold / seed_price))
	if purchase_amount <= 0:
		status_message = _text("无法购买：请检查金币、库存或背包空间", "Cannot buy: check gold, stock, or bag space")
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	gold -= purchase_amount * seed_price
	seed_shop_stock[crop_id] = _seed_stock(crop_id) - purchase_amount
	_add_inventory_item(seed_item_id, purchase_amount)
	_add_mira_friendship(1)
	status_message = _text("已购买%s x%d" % [_crop_seed_name(crop_id), purchase_amount], "Bought %s x%d" % [_crop_seed_name(crop_id), purchase_amount])
	_play_player_feedback("coin", status_message)
	_update_seed_shop_panel()
	_update_hud()

func _on_fishing_shop_purchase_requested(product_id: String, amount: int) -> void:
	if FISHING_BAIT_IDS.has(product_id):
		_buy_fishing_bait(product_id, amount)
		return
	if FISHING_TACKLE_IDS.has(product_id):
		_buy_fishing_tackle(product_id, amount)
		return
	if product_id == CRAB_POT_MAINTENANCE_KIT:
		_buy_crab_pot_maintenance_kit(amount)
		return
	var fishing_rod_next_level := _fishing_rod_upgrade_level_from_recipe(product_id)
	if fishing_rod_next_level > 0:
		_try_upgrade_fishing_rod(fishing_rod_next_level)
		_update_fishing_shop_panel()
		return

func _buy_fishing_bait(bait_id: String, amount: int) -> void:
	# 钓具店鱼饵是每日库存商品，仍走背包容量限制，避免购买后溢出。
	if not FISHING_BAIT_IDS.has(bait_id):
		return
	var product: Dictionary = FISHING_BAIT_PRODUCTS.get(bait_id, {})
	var price := maxi(int(product.get("price", FISHING_SHOP_BAIT_PRICE)), 1)
	var stock := _fishing_shop_bait_stock(bait_id)
	var purchase_amount := mini(mini(amount, stock), mini(_get_inventory_space_for_item(bait_id), gold / price))
	if not _is_fishing_bait_unlocked(bait_id) or not _is_fishing_bait_supported(bait_id):
		purchase_amount = 0
	if purchase_amount <= 0:
		var requirement_text := _fishing_bait_requirement_text(bait_id)
		status_message = _text(
			"无法购买鱼饵：%s、金币、库存或背包空间不足" % requirement_text if not requirement_text.is_empty() else "无法购买鱼饵：金币、库存或背包空间不足",
			"Cannot buy bait: %s, gold, stock, or bag space" % requirement_text if not requirement_text.is_empty() else "Cannot buy bait: check gold, stock, or bag space"
		)
		_play_player_feedback("error", status_message)
		_update_fishing_shop_panel()
		_update_hud()
		return
	gold -= purchase_amount * price
	fishing_shop_stock[bait_id] = stock - purchase_amount
	_add_inventory_item(bait_id, purchase_amount)
	status_message = _text("购买%s x%d" % [_storage_item_name(bait_id), purchase_amount], "Bought %s x%d" % [_storage_item_name(bait_id), purchase_amount])
	_play_player_feedback("coin", status_message)
	_update_fishing_shop_panel()
	_update_hud()

func _buy_crab_pot_maintenance_kit(amount: int) -> void:
	var price := maxi(int(CRAB_POT_MAINTENANCE_KIT_PRODUCT.get("price", 1)), 1)
	var stock := _crab_pot_maintenance_kit_stock()
	var purchase_amount := mini(mini(amount, stock), mini(_get_inventory_space_for_item(CRAB_POT_MAINTENANCE_KIT), gold / price))
	if purchase_amount <= 0:
		status_message = _text("无法购买维护包：金币、库存或背包空间不足", "Cannot buy maintenance kit: check gold, stock, or bag space")
		_play_player_feedback("error", status_message)
		_update_fishing_shop_panel()
		_update_hud()
		return
	gold -= purchase_amount * price
	fishing_shop_stock[CRAB_POT_MAINTENANCE_KIT] = stock - purchase_amount
	_add_inventory_item(CRAB_POT_MAINTENANCE_KIT, purchase_amount)
	status_message = _text("购买%s x%d" % [_storage_item_name(CRAB_POT_MAINTENANCE_KIT), purchase_amount], "Bought %s x%d" % [_storage_item_name(CRAB_POT_MAINTENANCE_KIT), purchase_amount])
	_play_player_feedback("coin", status_message)
	_update_fishing_shop_panel()
	_update_hud()

func _buy_fishing_tackle(tackle_id: String, amount: int) -> void:
	if not FISHING_TACKLE_IDS.has(tackle_id):
		return
	var product: Dictionary = FISHING_TACKLE_PRODUCTS.get(tackle_id, {})
	var price := maxi(int(product.get("price", 1)), 1)
	var stock := _fishing_tackle_stock(tackle_id)
	var max_amount := mini(mini(amount, stock), mini(_get_inventory_space_for_item(tackle_id), gold / price))
	if not _is_fishing_tackle_skill_unlocked(tackle_id) or not _is_fishing_tackle_supported(tackle_id):
		max_amount = 0
	if max_amount <= 0:
		var requirement_text := _fishing_tackle_requirement_text(tackle_id)
		status_message = _text(
			"无法购买浮标：%s、金币、库存或背包空间不足" % requirement_text if not requirement_text.is_empty() else "无法购买浮标：金币、库存或背包空间不足",
			"Cannot buy tackle: %s, gold, stock, or bag space" % requirement_text if not requirement_text.is_empty() else "Cannot buy tackle: check gold, stock, or bag space"
		)
		_play_player_feedback("error", status_message)
		_update_fishing_shop_panel()
		_update_hud()
		return
	gold -= max_amount * price
	fishing_shop_stock[tackle_id] = stock - max_amount
	_add_inventory_item(tackle_id, max_amount)
	_ensure_fishing_tackle_durability(tackle_id)
	status_message = _text("购买%s x%d" % [_storage_item_name(tackle_id), max_amount], "Bought %s x%d" % [_storage_item_name(tackle_id), max_amount])
	_play_player_feedback("coin", status_message)
	_update_fishing_shop_panel()
	_update_hud()

func _try_open_chest_panel() -> void:
	if not _is_on_farm():
		return

	var target_cell := _get_target_cell(_get_player_foot_position(), player.facing_direction)
	if farm_ground.get_placed_item_id(target_cell) != "simple_chest":
		return

	_open_chest_panel(target_cell)

func _open_chest_panel(chest_cell: Vector2i) -> void:
	storage_panel_mode = "chest"
	opened_chest_cell = chest_cell
	is_paused = true
	inventory_panel.visible = false
	crafting_panel.close_panel()
	bulletin_board_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	pause_menu.close_menu()
	settings_panel.close_panel()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_chest_panel()
	chest_panel.open_panel()
	_update_hud()

func _close_chest_panel() -> void:
	chest_panel.close_panel()
	opened_chest_cell = Vector2i(-9999, -9999)
	storage_panel_mode = ""
	is_paused = false
	player.set_input_enabled(true)
	_update_placement_preview()
	_update_hud()

func _on_chest_transfer_requested(item_id: String, direction: String, amount: int) -> void:
	if _is_home_cabinet_panel_open():
		_on_home_cabinet_transfer_requested(item_id, direction, amount)
		return

	if opened_chest_cell == Vector2i(-9999, -9999):
		return
	if not CHEST_ITEM_IDS.has(item_id):
		return

	if direction == "to_chest":
		var transfer_amount := mini(amount, _get_inventory_item_count(item_id))
		if transfer_amount > 0 and _remove_inventory_item(item_id, transfer_amount):
			farm_ground.add_chest_item(opened_chest_cell, item_id, transfer_amount)
			status_message = _text("已存入：%s x%d" % [_storage_item_name(item_id), transfer_amount], "Stored: %s x%d" % [_storage_item_name(item_id), transfer_amount])
	elif direction == "to_inventory":
		var chest_items := farm_ground.get_chest_items(opened_chest_cell)
		var transfer_amount := mini(mini(amount, int(chest_items.get(item_id, 0))), _get_inventory_space_for_item(item_id))
		if transfer_amount <= 0:
			status_message = _inventory_full_text()
			_play_player_feedback("error", status_message)
			_update_hud()
			return
		if transfer_amount > 0 and farm_ground.remove_chest_item(opened_chest_cell, item_id, transfer_amount):
			_add_inventory_item(item_id, transfer_amount)
			status_message = _text("已取出：%s x%d" % [_storage_item_name(item_id), transfer_amount], "Withdrew: %s x%d" % [_storage_item_name(item_id), transfer_amount])

	_update_chest_panel()
	_update_hud()

func _on_home_cabinet_transfer_requested(item_id: String, direction: String, amount: int) -> void:
	if not CHEST_ITEM_IDS.has(item_id):
		return

	if direction == "to_chest":
		var transfer_amount := mini(amount, mini(_get_inventory_item_count(item_id), _home_cabinet_space_for_item(item_id)))
		if transfer_amount <= 0:
			status_message = _text("储物柜空间不足", "Cabinet is full")
			_play_player_feedback("error", status_message)
			_update_hud()
			return
		if _remove_inventory_item(item_id, transfer_amount):
			home_cabinet_items[item_id] = int(home_cabinet_items.get(item_id, 0)) + transfer_amount
			status_message = _text("储物柜存入：%s x%d" % [_storage_item_name(item_id), transfer_amount], "Cabinet stored: %s x%d" % [_storage_item_name(item_id), transfer_amount])
	elif direction == "to_inventory":
		var transfer_amount := mini(mini(amount, int(home_cabinet_items.get(item_id, 0))), _get_inventory_space_for_item(item_id))
		if transfer_amount <= 0:
			status_message = _inventory_full_text()
			_play_player_feedback("error", status_message)
			_update_hud()
			return
		home_cabinet_items[item_id] = int(home_cabinet_items.get(item_id, 0)) - transfer_amount
		if int(home_cabinet_items[item_id]) <= 0:
			home_cabinet_items.erase(item_id)
		_add_inventory_item(item_id, transfer_amount)
		status_message = _text("储物柜取出：%s x%d" % [_storage_item_name(item_id), transfer_amount], "Cabinet withdrew: %s x%d" % [_storage_item_name(item_id), transfer_amount])

	_update_chest_panel()
	_update_hud()

func _on_chest_rename_requested(next_name: String) -> void:
	if _is_home_cabinet_panel_open():
		return
	if opened_chest_cell == Vector2i(-9999, -9999):
		return

	farm_ground.set_chest_name(opened_chest_cell, next_name)
	status_message = _text("箱子已命名：%s" % farm_ground.get_chest_name(opened_chest_cell), "Chest renamed: %s" % farm_ground.get_chest_name(opened_chest_cell))
	_update_chest_panel()
	_update_hud()

func _on_chest_locate_requested(cell: Vector2i) -> void:
	if _is_home_cabinet_panel_open():
		return
	if farm_ground.get_placed_item_id(cell) != "simple_chest":
		return

	var chest_name := farm_ground.get_chest_name(cell)
	_close_chest_panel()
	status_message = _text("已在地图上标记：%s" % chest_name, "Marked on map: %s" % chest_name)
	_flash_chest_location(cell, chest_name)
	_update_hud()

func _flash_chest_location(cell: Vector2i, chest_name: String) -> void:
	# 列表点击只做定位反馈，不切换当前箱子，避免远程查看或远程取物。
	for index in range(3):
		await get_tree().create_timer(0.18 * index).timeout
		if farm_ground.get_placed_item_id(cell) != "simple_chest":
			return
		_play_cell_feedback("save", cell, _text("这里：%s" % chest_name, "Here: %s" % chest_name))

func _get_inventory_storage_counts() -> Dictionary:
	var counts := {}
	for item_id in CHEST_ITEM_IDS:
		counts[item_id] = _get_inventory_item_count(item_id)
	return counts

func _inventory_extra_item_counts() -> Dictionary:
	var counts := crafted_items.duplicate(true)
	for crop_id in CROP_ORDER:
		for quality in [QUALITY_SILVER, QUALITY_GOLD]:
			var item_id := _crop_item_id_for_quality(crop_id, quality)
			var count := _quality_crop_count(crop_id, quality)
			if count > 0:
				counts[item_id] = count
	return counts

func _is_known_crop(crop_id: String) -> bool:
	return CROP_DEFINITIONS.has(crop_id)

func _is_seed_selection_id(crop_id: String) -> bool:
	return _is_known_crop(crop_id) or crop_id == PASTURE_GRASS_ID

func _crop_definition(crop_id: String) -> Dictionary:
	if not _is_known_crop(crop_id):
		return {}
	return CROP_DEFINITIONS[crop_id]

func _seed_item_id(crop_id: String) -> String:
	if crop_id == PASTURE_GRASS_ID:
		return PASTURE_GRASS_SEED_ITEM_ID
	return str(_crop_definition(crop_id).get("seed_item", ""))

func _crop_item_id(crop_id: String) -> String:
	return str(_crop_definition(crop_id).get("crop_item", ""))

func _crop_item_id_for_quality(crop_id: String, quality: String) -> String:
	var base_item_id := _crop_item_id(crop_id)
	if quality == QUALITY_NORMAL:
		return base_item_id
	return "%s_%s" % [base_item_id, quality]

func _crop_id_for_seed_item(item_id: String) -> String:
	if item_id == PASTURE_GRASS_SEED_ITEM_ID:
		return PASTURE_GRASS_ID
	for crop_id in CROP_ORDER:
		if _seed_item_id(crop_id) == item_id:
			return crop_id
	return ""

func _crop_id_for_crop_item(item_id: String) -> String:
	var parsed := _parse_crop_item_id(item_id)
	if not parsed.is_empty():
		return str(parsed.get("crop_id", ""))
	return ""

func _crop_quality_for_crop_item(item_id: String) -> String:
	var parsed := _parse_crop_item_id(item_id)
	if parsed.is_empty():
		return QUALITY_NORMAL
	return str(parsed.get("quality", QUALITY_NORMAL))

func _parse_crop_item_id(item_id: String) -> Dictionary:
	for crop_id in CROP_ORDER:
		if _crop_item_id(crop_id) == item_id:
			return {"crop_id": crop_id, "quality": QUALITY_NORMAL}
		for quality in [QUALITY_SILVER, QUALITY_GOLD]:
			if _crop_item_id_for_quality(crop_id, quality) == item_id:
				return {"crop_id": crop_id, "quality": quality}
	return {}

func _food_item_id_for_quality(food_id: String, quality: String) -> String:
	if quality == QUALITY_NORMAL:
		return food_id
	return "%s_%s" % [food_id, quality]

func _food_id_for_food_item(item_id: String) -> String:
	var parsed := _parse_food_item_id(item_id)
	if parsed.is_empty():
		return ""
	return str(parsed.get("food_id", ""))

func _food_quality_for_food_item(item_id: String) -> String:
	var parsed := _parse_food_item_id(item_id)
	if parsed.is_empty():
		return QUALITY_NORMAL
	return str(parsed.get("quality", QUALITY_NORMAL))

func _parse_food_item_id(item_id: String) -> Dictionary:
	for food_id in COOKED_ITEM_IDS:
		if food_id == item_id:
			return {"food_id": food_id, "quality": QUALITY_NORMAL}
		for quality in [QUALITY_SILVER, QUALITY_GOLD]:
			if _food_item_id_for_quality(food_id, quality) == item_id:
				return {"food_id": food_id, "quality": quality}
	return {}

func _total_food_quality_count(food_id: String) -> int:
	var total := 0
	for quality in CROP_QUALITIES:
		total += _get_inventory_item_count(_food_item_id_for_quality(food_id, quality))
	return total

func _remove_food_quality_items(food_id: String, amount: int) -> void:
	var remaining := amount
	for quality in CROP_QUALITIES:
		if remaining <= 0:
			return
		var item_id := _food_item_id_for_quality(food_id, quality)
		var used := mini(_get_inventory_item_count(item_id), remaining)
		if used > 0 and _remove_inventory_item(item_id, used):
			remaining -= used

func _is_base_animal_product_item_id(item_id: String) -> bool:
	return [ANIMAL_PRODUCT_EGG, ANIMAL_PRODUCT_DUCK_EGG, ANIMAL_PRODUCT_MILK, ANIMAL_PRODUCT_GOAT_MILK, ANIMAL_PRODUCT_WOOL].has(item_id)

func _animal_product_quality_item_id(base_item_id: String, quality: String) -> String:
	match base_item_id:
		ANIMAL_PRODUCT_DUCK_EGG:
			return _duck_egg_item_id_for_quality(quality)
		ANIMAL_PRODUCT_MILK:
			return _milk_item_id_for_quality(quality)
		ANIMAL_PRODUCT_GOAT_MILK:
			return _goat_milk_item_id_for_quality(quality)
		ANIMAL_PRODUCT_WOOL:
			return _wool_item_id_for_quality(quality)
		_:
			return _egg_item_id_for_quality(quality)

func _total_animal_product_quality_count(base_item_id: String) -> int:
	var total := 0
	for quality in CROP_QUALITIES:
		total += _get_inventory_item_count(_animal_product_quality_item_id(base_item_id, quality))
	return total

func _remove_animal_product_quality_items(base_item_id: String, amount: int) -> void:
	var remaining := amount
	for quality in CROP_QUALITIES:
		if remaining <= 0:
			return
		var item_id := _animal_product_quality_item_id(base_item_id, quality)
		var used := mini(_get_inventory_item_count(item_id), remaining)
		if used > 0 and _remove_inventory_item(item_id, used):
			remaining -= used

func _seed_count(crop_id: String) -> int:
	return int(seed_counts.get(crop_id, 0))

func _crop_count(crop_id: String) -> int:
	return int(crop_counts.get(crop_id, 0))

func _quality_crop_count(crop_id: String, quality: String) -> int:
	if quality == QUALITY_NORMAL:
		return _crop_count(crop_id)
	var crop_data: Dictionary = quality_crop_counts.get(crop_id, {})
	return int(crop_data.get(quality, 0))

func _sell_box_count(crop_id: String) -> int:
	return int(sell_box_crops.get(crop_id, 0))

func _sell_box_quality_count(crop_id: String, quality: String) -> int:
	if quality == QUALITY_NORMAL:
		return _sell_box_count(crop_id)
	var crop_data: Dictionary = sell_box_quality_crops.get(crop_id, {})
	return int(crop_data.get(quality, 0))

func _egg_quality_for_item(item_id: String) -> String:
	return AnimalService.quality_for_item(
		item_id,
		[ANIMAL_PRODUCT_EGG_SILVER, ANIMAL_PRODUCT_DUCK_EGG_SILVER, ANIMAL_PRODUCT_MILK_SILVER, ANIMAL_PRODUCT_GOAT_MILK_SILVER, ANIMAL_PRODUCT_WOOL_SILVER],
		[ANIMAL_PRODUCT_EGG_GOLD, ANIMAL_PRODUCT_DUCK_EGG_GOLD, ANIMAL_PRODUCT_MILK_GOLD, ANIMAL_PRODUCT_GOAT_MILK_GOLD, ANIMAL_PRODUCT_WOOL_GOLD],
		QUALITY_NORMAL,
		QUALITY_SILVER,
		QUALITY_GOLD
	)

func _egg_item_id_for_quality(quality: String) -> String:
	return AnimalService.item_id_for_quality(quality, ANIMAL_PRODUCT_EGG, ANIMAL_PRODUCT_EGG_SILVER, ANIMAL_PRODUCT_EGG_GOLD, QUALITY_SILVER, QUALITY_GOLD)

func _duck_egg_item_id_for_quality(quality: String) -> String:
	return AnimalService.item_id_for_quality(quality, ANIMAL_PRODUCT_DUCK_EGG, ANIMAL_PRODUCT_DUCK_EGG_SILVER, ANIMAL_PRODUCT_DUCK_EGG_GOLD, QUALITY_SILVER, QUALITY_GOLD)

func _milk_item_id_for_quality(quality: String) -> String:
	return AnimalService.item_id_for_quality(quality, ANIMAL_PRODUCT_MILK, ANIMAL_PRODUCT_MILK_SILVER, ANIMAL_PRODUCT_MILK_GOLD, QUALITY_SILVER, QUALITY_GOLD)

func _goat_milk_item_id_for_quality(quality: String) -> String:
	return AnimalService.item_id_for_quality(quality, ANIMAL_PRODUCT_GOAT_MILK, ANIMAL_PRODUCT_GOAT_MILK_SILVER, ANIMAL_PRODUCT_GOAT_MILK_GOLD, QUALITY_SILVER, QUALITY_GOLD)

func _wool_item_id_for_quality(quality: String) -> String:
	return AnimalService.item_id_for_quality(quality, ANIMAL_PRODUCT_WOOL, ANIMAL_PRODUCT_WOOL_SILVER, ANIMAL_PRODUCT_WOOL_GOLD, QUALITY_SILVER, QUALITY_GOLD)

func _is_barn_product_item(item_id: String) -> bool:
	return ANIMAL_PRODUCT_MILK_IDS.has(item_id) or ANIMAL_PRODUCT_GOAT_MILK_IDS.has(item_id) or ANIMAL_PRODUCT_WOOL_IDS.has(item_id)

func _egg_quality_count(quality: String) -> int:
	return _get_inventory_item_count(_egg_item_id_for_quality(quality))

func _duck_egg_quality_count(quality: String) -> int:
	return _get_inventory_item_count(_duck_egg_item_id_for_quality(quality))

func _milk_quality_count(quality: String) -> int:
	return _get_inventory_item_count(_milk_item_id_for_quality(quality))

func _goat_milk_quality_count(quality: String) -> int:
	return _get_inventory_item_count(_goat_milk_item_id_for_quality(quality))

func _wool_quality_count(quality: String) -> int:
	return _get_inventory_item_count(_wool_item_id_for_quality(quality))

func _sell_box_egg_count(quality: String) -> int:
	if quality == QUALITY_NORMAL:
		return sell_box_eggs
	return int(sell_box_quality_eggs.get(quality, 0))

func _sell_box_duck_egg_count(quality: String) -> int:
	if quality == QUALITY_NORMAL:
		return sell_box_duck_eggs
	return int(sell_box_quality_duck_eggs.get(quality, 0))

func _sell_box_milk_count(quality: String) -> int:
	if quality == QUALITY_NORMAL:
		return sell_box_milk
	return int(sell_box_quality_milk.get(quality, 0))

func _sell_box_goat_milk_count(quality: String) -> int:
	if quality == QUALITY_NORMAL:
		return sell_box_goat_milk
	return int(sell_box_quality_goat_milk.get(quality, 0))

func _sell_box_wool_count(quality: String) -> int:
	if quality == QUALITY_NORMAL:
		return sell_box_wool
	return int(sell_box_quality_wool.get(quality, 0))

func _seed_stock(crop_id: String) -> int:
	return int(seed_shop_stock.get(crop_id, _daily_seed_stock(crop_id)))

func _seed_price(crop_id: String) -> int:
	if crop_id == PASTURE_GRASS_ID:
		return 8
	return int(_crop_definition(crop_id).get("seed_price", 1))

func _crop_sell_price(crop_id: String) -> int:
	if crop_id == PASTURE_GRASS_ID:
		return 0
	return int(_crop_definition(crop_id).get("sell_price", 0))

func _crop_sell_price_for_quality(crop_id: String, quality: String) -> int:
	return int(round(float(_crop_sell_price(crop_id)) * float(QUALITY_SELL_MULTIPLIER.get(quality, 1.0))))

func _egg_sell_price_for_quality(quality: String) -> int:
	return AnimalService.sell_price_for_quality(quality, EGG_SELL_PRICES, QUALITY_NORMAL, EGG_SELL_PRICE)

func _duck_egg_sell_price_for_quality(quality: String) -> int:
	return AnimalService.sell_price_for_quality(quality, DUCK_EGG_SELL_PRICES, QUALITY_NORMAL, 75)

func _milk_sell_price_for_quality(quality: String) -> int:
	return AnimalService.sell_price_for_quality(quality, MILK_SELL_PRICES, QUALITY_NORMAL, 125)

func _goat_milk_sell_price_for_quality(quality: String) -> int:
	return AnimalService.sell_price_for_quality(quality, GOAT_MILK_SELL_PRICES, QUALITY_NORMAL, 150)

func _wool_sell_price_for_quality(quality: String) -> int:
	return AnimalService.sell_price_for_quality(quality, WOOL_SELL_PRICES, QUALITY_NORMAL, 120)

func _daily_seed_stock(crop_id: String) -> int:
	if crop_id == PASTURE_GRASS_ID:
		return 40
	var stock := int(_crop_definition(crop_id).get("daily_stock", 0))
	if crop_id == GREENHOUSE_RARE_CROP_ID and _has_community_unlock("phase2_greenhouse_exports"):
		stock += 2
	return stock

func _is_seed_sold_today(crop_id: String) -> bool:
	if crop_id == PASTURE_GRASS_ID:
		return true
	if _is_greenhouse_only_crop(crop_id):
		return _greenhouse_advanced_unlocked()
	return _crop_can_grow_in_current_season(crop_id)

func _crop_growth_days(crop_id: String) -> int:
	if crop_id == PASTURE_GRASS_ID:
		return 0
	return int(_crop_definition(crop_id).get("growth_days", 3))

func _crop_seasons(crop_id: String) -> Array:
	if crop_id == PASTURE_GRASS_ID:
		return [0, 1, 2, 3]
	return _crop_definition(crop_id).get("seasons", [])

func _crop_can_grow_in_season(crop_id: String, season_index: int) -> bool:
	if crop_id == PASTURE_GRASS_ID:
		return true
	return _crop_seasons(crop_id).has(season_index)

func _crop_can_grow_in_current_season(crop_id: String) -> bool:
	return _crop_can_grow_in_season(crop_id, _get_season_index())

func _is_greenhouse_plot_cell(cell: Vector2i) -> bool:
	return farm_ground != null and farm_ground.has_method("is_greenhouse_plot_cell") and farm_ground.is_greenhouse_plot_cell(cell)

func _is_greenhouse_only_crop(crop_id: String) -> bool:
	return bool(_crop_definition(crop_id).get("greenhouse_only", false))

func _can_crop_grow_at_cell(crop_id: String, cell: Vector2i) -> bool:
	if _is_greenhouse_only_crop(crop_id):
		return _is_greenhouse_plot_cell(cell)
	return _is_greenhouse_plot_cell(cell) or _crop_can_grow_in_current_season(crop_id)

func _season_crop_ids(season_index: int) -> Array[String]:
	var crop_ids: Array[String] = []
	for crop_id in CROP_ORDER:
		if _crop_can_grow_in_season(crop_id, season_index):
			crop_ids.append(crop_id)
	return crop_ids

func _first_current_season_crop_id() -> String:
	var crop_ids := _season_crop_ids(_get_season_index())
	if crop_ids.is_empty():
		return ""
	return crop_ids[0]

func _season_name(season_index: int) -> String:
	if language == "zh":
		return DISPLAY_SEASONS_ZH[clampi(season_index, 0, DISPLAY_SEASONS_ZH.size() - 1)]
	return SEASONS_EN[clampi(season_index, 0, SEASONS_EN.size() - 1)]

func _crop_season_names(crop_id: String) -> String:
	var names: Array[String] = []
	for season in _crop_seasons(crop_id):
		names.append(_season_name(int(season)))
	return " / ".join(names)

func _crop_name(crop_id: String) -> String:
	if crop_id == PASTURE_GRASS_ID:
		return _text("牧草", "Pasture Grass")
	if language == "zh" and DISPLAY_CROP_NAMES_ZH.has(crop_id):
		return str(DISPLAY_CROP_NAMES_ZH[crop_id])
	var definition := _crop_definition(crop_id)
	return str(definition.get("zh" if language == "zh" else "en", crop_id))

func _quality_name(quality: String) -> String:
	match quality:
		QUALITY_SILVER:
			return _text("银星", "Silver")
		QUALITY_GOLD:
			return _text("金星", "Gold")
		_:
			return _text("普通", "Normal")

func _crop_quality_item_name(crop_id: String, quality: String) -> String:
	if quality == QUALITY_NORMAL:
		return _crop_name(crop_id)
	return _text("%s%s" % [_quality_name(quality), _crop_name(crop_id)], "%s %s" % [_quality_name(quality), _crop_name(crop_id)])

func _food_quality_item_name(food_id: String, quality: String) -> String:
	if quality == QUALITY_NORMAL:
		return _cooked_item_name(food_id)
	return _text("%s%s" % [_quality_name(quality), _cooked_item_name(food_id)], "%s %s" % [_quality_name(quality), _cooked_item_name(food_id)])

func _egg_quality_item_name(quality: String) -> String:
	if quality == QUALITY_NORMAL:
		return _text("鸡蛋", "Egg")
	return _text("%s鸡蛋" % _quality_name(quality), "%s Egg" % _quality_name(quality))

func _duck_egg_quality_item_name(quality: String) -> String:
	if quality == QUALITY_NORMAL:
		return _text("鸭蛋", "Duck Egg")
	return _text("%s鸭蛋" % _quality_name(quality), "%s Duck Egg" % _quality_name(quality))

func _milk_quality_item_name(quality: String) -> String:
	if quality == QUALITY_NORMAL:
		return _text("牛奶", "Milk")
	return _text("%s牛奶" % _quality_name(quality), "%s Milk" % _quality_name(quality))

func _goat_milk_quality_item_name(quality: String) -> String:
	if quality == QUALITY_NORMAL:
		return _text("羊奶", "Goat Milk")
	return _text("%s羊奶" % _quality_name(quality), "%s Goat Milk" % _quality_name(quality))

func _wool_quality_item_name(quality: String) -> String:
	if quality == QUALITY_NORMAL:
		return _text("羊毛", "Wool")
	return _text("%s羊毛" % _quality_name(quality), "%s Wool" % _quality_name(quality))

func _egg_reward_summary_text(rewards: Dictionary) -> String:
	var parts: Array[String] = []
	for quality in [QUALITY_GOLD, QUALITY_SILVER, QUALITY_NORMAL]:
		var item_id := _egg_item_id_for_quality(quality)
		var amount := int(rewards.get(item_id, 0))
		if amount > 0:
			parts.append("%s x%d" % [_storage_item_name(item_id), amount])
		var duck_item_id := _duck_egg_item_id_for_quality(quality)
		var duck_amount := int(rewards.get(duck_item_id, 0))
		if duck_amount > 0:
			parts.append("%s x%d" % [_storage_item_name(duck_item_id), duck_amount])
		var milk_item_id := _milk_item_id_for_quality(quality)
		var milk_amount := int(rewards.get(milk_item_id, 0))
		if milk_amount > 0:
			parts.append("%s x%d" % [_storage_item_name(milk_item_id), milk_amount])
		var goat_milk_item_id := _goat_milk_item_id_for_quality(quality)
		var goat_milk_amount := int(rewards.get(goat_milk_item_id, 0))
		if goat_milk_amount > 0:
			parts.append("%s x%d" % [_storage_item_name(goat_milk_item_id), goat_milk_amount])
		var wool_item_id := _wool_item_id_for_quality(quality)
		var wool_amount := int(rewards.get(wool_item_id, 0))
		if wool_amount > 0:
			parts.append("%s x%d" % [_storage_item_name(wool_item_id), wool_amount])
	if parts.is_empty():
		return _text("动物产物 x0", "Animal produce x0")
	return "，".join(parts) if language == "zh" else ", ".join(parts)

func _crop_seed_name(crop_id: String) -> String:
	if crop_id == PASTURE_GRASS_ID:
		return _text("牧草种子", "Grass Starter")
	if language == "zh" and DISPLAY_SEED_NAMES_ZH.has(crop_id):
		return str(DISPLAY_SEED_NAMES_ZH[crop_id])
	var definition := _crop_definition(crop_id)
	return str(definition.get("seed_zh" if language == "zh" else "seed_en", crop_id))

func _total_seed_count() -> int:
	var total := 0
	for crop_id in SEED_SELECTION_ORDER:
		total += _seed_count(crop_id)
	return total

func _total_crop_count() -> int:
	var total := 0
	for crop_id in CROP_ORDER:
		for quality in CROP_QUALITIES:
			total += _quality_crop_count(crop_id, quality)
	return total

func _total_egg_count() -> int:
	var total := 0
	for quality in CROP_QUALITIES:
		total += _egg_quality_count(quality)
		total += _duck_egg_quality_count(quality)
		total += _milk_quality_count(quality)
		total += _goat_milk_quality_count(quality)
		total += _wool_quality_count(quality)
	return total

func _total_sell_box_egg_count() -> int:
	var total := 0
	for quality in CROP_QUALITIES:
		total += _sell_box_egg_count(quality)
		total += _sell_box_duck_egg_count(quality)
		total += _sell_box_milk_count(quality)
		total += _sell_box_goat_milk_count(quality)
		total += _sell_box_wool_count(quality)
	for fish_id in sell_box_fish.keys():
		total += int(sell_box_fish[fish_id])
	return total

func _total_sell_box_count() -> int:
	var total := 0
	for crop_id in CROP_ORDER:
		for quality in CROP_QUALITIES:
			total += _sell_box_quality_count(crop_id, quality)
	for quality in CROP_QUALITIES:
		total += _sell_box_egg_count(quality)
		total += _sell_box_duck_egg_count(quality)
		total += _sell_box_milk_count(quality)
		total += _sell_box_goat_milk_count(quality)
		total += _sell_box_wool_count(quality)
	return total

func _add_crop_item(crop_id: String, quality: String, amount: int) -> void:
	if amount <= 0:
		return
	if quality == QUALITY_NORMAL:
		crop_counts[crop_id] = _crop_count(crop_id) + amount
		return
	var crop_data: Dictionary = quality_crop_counts.get(crop_id, {})
	crop_data[quality] = int(crop_data.get(quality, 0)) + amount
	quality_crop_counts[crop_id] = crop_data

func _remove_crop_item(crop_id: String, quality: String, amount: int) -> bool:
	if amount <= 0 or _quality_crop_count(crop_id, quality) < amount:
		return false
	if quality == QUALITY_NORMAL:
		crop_counts[crop_id] = _crop_count(crop_id) - amount
		return true
	var crop_data: Dictionary = quality_crop_counts.get(crop_id, {})
	crop_data[quality] = int(crop_data.get(quality, 0)) - amount
	if int(crop_data[quality]) <= 0:
		crop_data.erase(quality)
	if crop_data.is_empty():
		quality_crop_counts.erase(crop_id)
	else:
		quality_crop_counts[crop_id] = crop_data
	return true

func _add_sell_box_crop(crop_id: String, quality: String, amount: int) -> void:
	if amount <= 0:
		return
	if quality == QUALITY_NORMAL:
		sell_box_crops[crop_id] = _sell_box_count(crop_id) + amount
		return
	var crop_data: Dictionary = sell_box_quality_crops.get(crop_id, {})
	crop_data[quality] = int(crop_data.get(quality, 0)) + amount
	sell_box_quality_crops[crop_id] = crop_data

func _add_sell_box_egg(quality: String, amount: int) -> void:
	if amount <= 0:
		return
	if quality == QUALITY_NORMAL:
		sell_box_eggs += amount
		return
	sell_box_quality_eggs[quality] = int(sell_box_quality_eggs.get(quality, 0)) + amount

func _add_sell_box_duck_egg(quality: String, amount: int) -> void:
	if amount <= 0:
		return
	if quality == QUALITY_NORMAL:
		sell_box_duck_eggs += amount
		return
	sell_box_quality_duck_eggs[quality] = int(sell_box_quality_duck_eggs.get(quality, 0)) + amount

func _add_sell_box_milk(quality: String, amount: int) -> void:
	if amount <= 0:
		return
	if quality == QUALITY_NORMAL:
		sell_box_milk += amount
		return
	sell_box_quality_milk[quality] = int(sell_box_quality_milk.get(quality, 0)) + amount

func _add_sell_box_goat_milk(quality: String, amount: int) -> void:
	if amount <= 0:
		return
	if quality == QUALITY_NORMAL:
		sell_box_goat_milk += amount
		return
	sell_box_quality_goat_milk[quality] = int(sell_box_quality_goat_milk.get(quality, 0)) + amount

func _add_sell_box_wool(quality: String, amount: int) -> void:
	if amount <= 0:
		return
	if quality == QUALITY_NORMAL:
		sell_box_wool += amount
		return
	sell_box_quality_wool[quality] = int(sell_box_quality_wool.get(quality, 0)) + amount

func _next_sellable_egg_item_id() -> String:
	for quality in [QUALITY_GOLD, QUALITY_SILVER, QUALITY_NORMAL]:
		var item_id := _egg_item_id_for_quality(quality)
		if _get_inventory_item_count(item_id) > 0:
			return item_id
	return ""

func _next_sellable_animal_product_item_id() -> String:
	var candidates: Array[String] = [
		ANIMAL_PRODUCT_DUCK_EGG_GOLD,
		ANIMAL_PRODUCT_DUCK_EGG_SILVER,
		ANIMAL_PRODUCT_DUCK_EGG,
		ANIMAL_PRODUCT_MILK_GOLD,
		ANIMAL_PRODUCT_MILK_SILVER,
		ANIMAL_PRODUCT_MILK,
		ANIMAL_PRODUCT_GOAT_MILK_GOLD,
		ANIMAL_PRODUCT_GOAT_MILK_SILVER,
		ANIMAL_PRODUCT_GOAT_MILK,
		ANIMAL_PRODUCT_WOOL_GOLD,
		ANIMAL_PRODUCT_WOOL_SILVER,
		ANIMAL_PRODUCT_WOOL,
		ANIMAL_PRODUCT_EGG_GOLD,
		ANIMAL_PRODUCT_EGG_SILVER,
		ANIMAL_PRODUCT_EGG,
	]
	for item_id in candidates:
		if _get_inventory_item_count(item_id) > 0:
			return item_id
	return ""

func _next_sellable_fish_item_id() -> String:
	for fish_id in FISH_QUALITY_ITEM_IDS:
		if _get_inventory_item_count(fish_id) > 0:
			return fish_id
	return ""

func _next_sellable_fishing_item_id() -> String:
	var fish_id := _next_sellable_fish_item_id()
	if not fish_id.is_empty():
		return fish_id
	for item_id in CRAB_POT_CATCH_ITEM_IDS:
		if _get_inventory_item_count(item_id) > 0:
			return item_id
	for item_id in FORAGE_ITEM_IDS:
		if _get_inventory_item_count(item_id) > 0:
			return item_id
	return ""

func _clear_sell_box_crops() -> void:
	for crop_id in CROP_ORDER:
		sell_box_crops[crop_id] = 0
	sell_box_quality_crops.clear()
	sell_box_eggs = 0
	sell_box_quality_eggs.clear()
	sell_box_duck_eggs = 0
	sell_box_quality_duck_eggs.clear()
	sell_box_milk = 0
	sell_box_quality_milk.clear()
	sell_box_goat_milk = 0
	sell_box_quality_goat_milk.clear()
	sell_box_wool = 0
	sell_box_quality_wool.clear()
	sell_box_fish.clear()

func _farming_level() -> int:
	return clampi(floori(float(farming_xp) / float(FARMING_XP_PER_LEVEL)), 0, 10)

func _add_farming_xp(amount: int) -> void:
	if amount <= 0:
		return
	var previous_level := _farming_level()
	farming_xp += amount
	var next_level := _farming_level()
	if next_level > previous_level:
		status_message = _text("农业达到 Lv.%d" % next_level, "Farming reached Lv.%d" % next_level)
		_play_player_feedback("save", status_message)

func _fishing_level() -> int:
	return clampi(floori(float(fishing_xp) / float(FISHING_XP_PER_LEVEL)), 0, 10)

func _fishing_level_for_xp(xp: int) -> int:
	return clampi(floori(float(maxi(xp, 0)) / float(FISHING_XP_PER_LEVEL)), 0, 10)

func _add_fishing_xp(amount: int) -> void:
	# 成功钓鱼才会获得经验；升级提示会覆盖普通状态，强化成长反馈。
	if amount <= 0:
		return
	var previous_level := _fishing_level()
	fishing_xp += amount
	var next_level := _fishing_level()
	if next_level > previous_level:
		var unlock_text := _fishing_tackle_unlocks_between_levels(previous_level, next_level)
		status_message = _text("钓鱼等级提升到 Lv.%d" % next_level, "Fishing reached Lv.%d" % next_level)
		if not unlock_text.is_empty():
			status_message = "%s  |  %s" % [status_message, unlock_text]
		_play_player_feedback("save", status_message)

func _fishing_tackle_unlocks_between_levels(previous_level: int, next_level: int) -> String:
	var unlocked_names: Array[String] = []
	for tackle_id in FISHING_TACKLE_IDS:
		var unlock_level := _fishing_tackle_unlock_level(tackle_id)
		if previous_level < unlock_level and next_level >= unlock_level:
			unlocked_names.append(_storage_item_name(tackle_id))
	if unlocked_names.is_empty():
		return ""
	return _text("新浮标解锁：%s" % "、".join(unlocked_names), "New bobber unlocked: %s" % ", ".join(unlocked_names))

func _fishing_level_up_summary_lines(previous_level: int, next_level: int) -> Array[String]:
	var lines: Array[String] = []
	if next_level <= previous_level:
		return lines
	lines.append(_text("Lv.%d 达成" % next_level, "Reached Lv.%d" % next_level))
	lines.append(_text("捕获条更稳，鱼挣脱压力降低", "Catch bar steadier; escape pressure reduced"))
	if _fishing_stamina_cost_for_level(next_level) < _fishing_stamina_cost_for_level(previous_level):
		lines.append(_text("抛竿体力消耗降低", "Casting stamina cost reduced"))
	var unlock_text := _fishing_tackle_unlocks_between_levels(previous_level, next_level)
	if not unlock_text.is_empty():
		lines.append(unlock_text)
	return lines

func _fishing_stamina_cost_for_level(level: int) -> int:
	return maxi(FISHING_STAMINA_COST - floori(float(clampi(level, 0, 10)) / 3.0), 3)

func _fishing_xp_for_catch(fish_id: String, perfect: bool) -> int:
	var xp := FISHING_XP_PER_CATCH
	var fish_price := int((FISH_DEFINITIONS.get(fish_id, {}) as Dictionary).get("price", 0))
	if fish_price >= 80:
		xp += 4
	elif fish_price >= 60:
		xp += 2
	if perfect:
		xp += FISHING_XP_PER_PERFECT
	return xp

func _fishing_level_progress_text() -> String:
	var progress := fishing_xp % FISHING_XP_PER_LEVEL
	return _text(
		"钓鱼 Lv.%d  %d/%d XP" % [_fishing_level(), progress, FISHING_XP_PER_LEVEL],
		"Fishing Lv.%d  %d/%d XP" % [_fishing_level(), progress, FISHING_XP_PER_LEVEL]
	)

func _fishing_tip_text() -> String:
	if _is_in_mine() and _fishing_level() >= 5:
		return _text("矿洞地下湖偶尔会出现洞湖幽灵鱼", "Mine lakes sometimes hide Cave Ghostfish")
	if _is_rainy_day() and _get_season_index() == 0 and _fishing_level() >= 5:
		return _text("春雨河流偶尔会传来雷王鱼的水声", "Spring rain can wake the Thunder King in the river")
	if game_minutes >= 19 * 60 and _get_season_index() == 1 and _fishing_level() >= 6:
		return _text("夏夜海边可能有暮潮枪鱼追浪", "Summer nights can bring Sunset Marlin to the beach")
	# 渔夫提示只基于玩家可观察到的天气、季节和时间，给方向但不直接保证结果。
	var season_index := _get_season_index()
	if _is_rainy_day() and (season_index == 0 or season_index == 2):
		return _text("春秋雨天去小镇河流找鲶鱼", "Spring and fall rain are best for Catfish in the town river")
	if _is_rainy_day():
		return _text("雨天农场水塘和小镇河流更容易遇到雨鳟", "Rain makes Rain Trout more likely in the farm pond and town river")
	if game_minutes >= 20 * 60 and (season_index == 1 or season_index == 2):
		return _text("夏秋夜晚的小镇池塘和海边可能有夜鳗", "Summer and fall nights can bring Night Eel to the town pond and beach")
	if game_minutes >= 10 * 60 and game_minutes < 18 * 60 and (season_index == 1 or season_index == 2):
		return _text("夏秋白天去海边浅滩试试海鲷", "Summer and fall daytime is good for Sea Bream at the beach")
	if game_minutes >= 10 * 60 and game_minutes < 22 * 60:
		return _text("白天的小镇池塘常有小镇鲈鱼", "Town Perch often bite in the town pond during the day")
	return _text("鱼饵能缩短等待，升级鱼竿能让追鱼条更稳", "Bait shortens the wait, and rod upgrades steady the catch bar")

func _finn_rare_fish_intel_text() -> String:
	var candidate := _finn_rare_fish_candidate_for_today()
	if candidate.is_empty():
		if _fishing_level() < 5:
			return _text("芬恩情报：等你钓鱼 Lv.5 后，我再讲那些真正值得追的水面传闻。", "Finn intel: Reach Fishing Lv.5 and I will start sharing true trophy-fish rumors.")
		return _text("芬恩情报：今天没有明显的稀有鱼信号，先补鱼饵或练手感。", "Finn intel: No strong rare-fish signs today; stock bait or practice.")
	var fish_id := str(candidate.get("fish_id", ""))
	var location_id := str(candidate.get("location_id", FISH_LOCATION_FARM_POND))
	var start_minutes := int(candidate.get("start", DAY_START_MINUTES))
	var end_minutes := int(candidate.get("end", DAY_END_MINUTES))
	var fish_name := _fish_name(fish_id)
	var location_name := _fishing_location_name(location_id)
	var time_window := "%s-%s" % [_format_minutes_as_time(start_minutes), _format_minutes_as_time(end_minutes)]
	var legendary_prefix := _text("传说鱼线索：", "Legend clue: ") if bool((FISH_DEFINITIONS.get(fish_id, {}) as Dictionary).get("legendary", false)) else _text("芬恩情报：", "Finn intel: ")
	if bool(candidate.get("active_now", false)):
		return _text(
			"%s现在去%s追%s，%s前仍会咬钩。", 
			"%sTry %s for %s now; bites until %s."
		) % [legendary_prefix, location_name, fish_name, _format_minutes_as_time(end_minutes)]
	if start_minutes >= 20 * 60:
		return _text(
			"%s今晚%s可能有%s，%s。", 
			"%sTonight, %s may have %s, %s."
		) % [legendary_prefix, location_name, fish_name, time_window]
	return _text(
		"%s今天%s可以试试%s，%s。", 
		"%sToday, try %s for %s, %s."
	) % [legendary_prefix, location_name, fish_name, time_window]

func _finn_rare_fish_candidate_for_today() -> Dictionary:
	# 芬恩只从今天剩余时间内能遇到的鱼里挑情报，优先高价值和未发现鱼。
	var best_candidate: Dictionary = {}
	var best_score := -1
	var season_index := _get_season_index()
	for fish_id in FISH_ITEM_IDS:
		var fish_data: Dictionary = FISH_DEFINITIONS.get(fish_id, {})
		if _fishing_level() < int(fish_data.get("intel_level", 0)):
			continue
		var seasons: Array = fish_data.get("seasons", []) as Array
		if not seasons.has(season_index):
			continue
		var weather_rule := str(fish_data.get("weather", "any"))
		if weather_rule == "rain" and not _is_rainy_day():
			continue
		var start_minutes := int(fish_data.get("start", DAY_START_MINUTES))
		var end_minutes := int(fish_data.get("end", DAY_END_MINUTES))
		if end_minutes <= game_minutes:
			continue
		var price := int(fish_data.get("price", 0))
		var locations: Array = fish_data.get("locations", []) as Array
		for raw_location_id in locations:
			var location_id := str(raw_location_id)
			var active_now := game_minutes >= start_minutes and game_minutes < end_minutes
			var score := price * 10
			if bool(fish_data.get("legendary", false)):
				score += 2200
			if price >= 80:
				score += 600
			if active_now:
				score += 260
			elif start_minutes >= game_minutes:
				score += 120
			if not bool((fish_records.get(fish_id, {}) as Dictionary).get("caught", false)):
				score += 220
			score += _water_research_intel_score_bonus(location_id, fish_id, active_now)
			score += posmod(current_day * 31 + FISH_ITEM_IDS.find(fish_id) * 17 + locations.find(raw_location_id) * 7 + active_save_slot, 37)
			if score > best_score:
				best_score = score
				best_candidate = {
					"fish_id": fish_id,
					"location_id": location_id,
					"start": start_minutes,
					"end": end_minutes,
					"active_now": active_now,
				}
	return best_candidate

func _water_research_intel_score_bonus(location_id: String, fish_id: String, active_now: bool) -> int:
	if not _is_water_research_complete(_water_research_id_for_location(location_id)):
		return 0
	if not _is_research_signature_fish(location_id, fish_id):
		return 0
	return 420 if active_now else 180

func _fishing_rod_service_hint_text() -> String:
	var next_level := _fishing_rod_level() + 1
	if next_level > FISHING_ROD_MAX_LEVEL:
		return _text("你的鱼竿已经是店里能调到的最好状态", "Your rod is already as tuned as I can make it")
	return _text(
		"下一次鱼竿升级需要 %s" % _format_resource_cost(_fishing_rod_upgrade_cost(next_level)),
		"Next rod upgrade needs %s" % _format_resource_cost(_fishing_rod_upgrade_cost(next_level))
	)

# 品质判定会受到照料、肥料和农业等级影响。
func _roll_harvest_quality(crop_id: String, cell: Vector2i, harvest_data: Dictionary = {}) -> String:
	var seed_value := current_day * 92821 + cell.x * 371 + cell.y * 719 + CROP_ORDER.find(crop_id) * 101
	var roll := absi(seed_value) % 100
	var care_days := maxi(int(harvest_data.get("care_days", 0)), 0)
	var growth_days := maxi(int(harvest_data.get("growth_days", _crop_growth_days(crop_id))), 1)
	var soil_quality := str(harvest_data.get("soil_quality", SOIL_QUALITY_NORMAL))
	var care_ratio := clampf(float(care_days) / float(growth_days), 0.0, 1.0)
	var level_bonus := _farming_level() * 2
	var soil_bonus := _soil_quality_bonus_score(soil_quality)
	var silver_threshold := 65 - int(round(care_ratio * 18.0)) - level_bonus - soil_bonus * 8
	var gold_threshold := 90 - int(round(care_ratio * 12.0)) - _farming_level() - soil_bonus * 5
	if roll >= clampi(gold_threshold, 70, 95):
		return QUALITY_GOLD
	if roll >= clampi(silver_threshold, 35, 85):
		return QUALITY_SILVER
	return QUALITY_NORMAL

func _selected_seed_crop_id() -> String:
	if _is_seed_selection_id(selected_seed_crop_id):
		return selected_seed_crop_id
	selected_seed_crop_id = "turnip"
	return selected_seed_crop_id

func _ensure_selected_seed_for_current_season() -> void:
	if _selected_seed_crop_id() == PASTURE_GRASS_ID:
		return
	if _is_greenhouse_only_crop(_selected_seed_crop_id()) and _greenhouse_advanced_unlocked():
		return
	if _has_community_unlock("greenhouse_marker"):
		if not _is_greenhouse_only_crop(_selected_seed_crop_id()):
			return
	if _crop_can_grow_in_current_season(_selected_seed_crop_id()):
		return

	var season_crop_id := _first_current_season_crop_id()
	if not season_crop_id.is_empty():
		selected_seed_crop_id = season_crop_id

func _cycle_selected_seed() -> void:
	var current_index := SEED_SELECTION_ORDER.find(_selected_seed_crop_id())
	var found_season_seed := false
	for offset in range(1, SEED_SELECTION_ORDER.size() + 1):
		var candidate: String = SEED_SELECTION_ORDER[(maxi(current_index, 0) + offset) % SEED_SELECTION_ORDER.size()]
		if candidate == PASTURE_GRASS_ID or (_is_greenhouse_only_crop(candidate) and _greenhouse_advanced_unlocked()) or (not _is_greenhouse_only_crop(candidate) and (_has_community_unlock("greenhouse_marker") or _crop_can_grow_in_current_season(candidate))):
			selected_seed_crop_id = candidate
			found_season_seed = true
			break

	if not found_season_seed:
		status_message = _text("%s没有可用种子" % _season_name(_get_season_index()), "No seeds for %s" % _season_name(_get_season_index()))
		_play_player_feedback("error", status_message)
		_update_hotbar()
		_update_hud()
		return

	var seed_name := _crop_seed_name(selected_seed_crop_id)
	status_message = _text("已选择种子：%s x%d" % [seed_name, _seed_count(selected_seed_crop_id)], "Selected seed: %s x%d" % [seed_name, _seed_count(selected_seed_crop_id)])
	_play_player_feedback("action", status_message)
	_update_hotbar()
	_update_hud()

func _get_next_sellable_crop_id() -> String:
	var item := _get_next_sellable_crop_item()
	return str(item.get("crop_id", ""))

func _get_next_sellable_crop_item() -> Dictionary:
	for crop_id in CROP_ORDER:
		for quality in [QUALITY_GOLD, QUALITY_SILVER, QUALITY_NORMAL]:
			if _quality_crop_count(crop_id, quality) > 0:
				return {"crop_id": crop_id, "quality": quality}
	return {}

func _reset_seed_shop_stock() -> void:
	seed_shop_stock = {}
	for crop_id in CROP_ORDER:
		seed_shop_stock[crop_id] = _daily_seed_stock(crop_id)
	_reset_fishing_shop_stock()

func _reset_fishing_shop_stock() -> void:
	fishing_shop_stock = {}
	for bait_id in FISHING_BAIT_IDS:
		var bait_product: Dictionary = FISHING_BAIT_PRODUCTS.get(bait_id, {})
		fishing_shop_stock[bait_id] = int(bait_product.get("stock", FISHING_SHOP_DAILY_BAIT_STOCK))
	for tackle_id in FISHING_TACKLE_IDS:
		var product: Dictionary = FISHING_TACKLE_PRODUCTS.get(tackle_id, {})
		fishing_shop_stock[tackle_id] = int(product.get("stock", 1))
	fishing_shop_stock[CRAB_POT_MAINTENANCE_KIT] = int(CRAB_POT_MAINTENANCE_KIT_PRODUCT.get("stock", 0))

func _fishing_shop_bait_stock(bait_id := FISH_BAIT) -> int:
	var product: Dictionary = FISHING_BAIT_PRODUCTS.get(bait_id, {})
	var max_stock := int(product.get("stock", FISHING_SHOP_DAILY_BAIT_STOCK))
	return clampi(int(fishing_shop_stock.get(bait_id, max_stock)), 0, max_stock)

func _fishing_tackle_stock(tackle_id: String) -> int:
	var product: Dictionary = FISHING_TACKLE_PRODUCTS.get(tackle_id, {})
	var max_stock := int(product.get("stock", 1))
	return clampi(int(fishing_shop_stock.get(tackle_id, max_stock)), 0, max_stock)

func _crab_pot_maintenance_kit_stock() -> int:
	var max_stock := int(CRAB_POT_MAINTENANCE_KIT_PRODUCT.get("stock", 0))
	return clampi(int(fishing_shop_stock.get(CRAB_POT_MAINTENANCE_KIT, max_stock)), 0, max_stock)

func _reset_mine_supply_stock() -> void:
	mine_supply_stock = {}
	for product: Dictionary in MINE_SUPPLY_PRODUCTS:
		mine_supply_stock[str(product.get("id", ""))] = int(product.get("stock", 0))

func _mine_supply_products_for_panel() -> Array[Dictionary]:
	var products: Array[Dictionary] = []
	for product: Dictionary in MINE_SUPPLY_PRODUCTS:
		var product_id := str(product.get("id", ""))
		var required_level := int(product.get("required_level", 1))
		var unlocked := _mine_reputation_level() >= required_level
		products.append({
			"id": product_id,
			"name": _text(str(product.get("zh", product_id)), str(product.get("en", product_id))),
			"description": _text(str(product.get("description_zh", "")), str(product.get("description_en", ""))),
			"icon": product_id,
			"price": int(product.get("price", 0)),
			"stock": int(mine_supply_stock.get(product_id, int(product.get("stock", 0)))),
			"owned": _get_inventory_item_count(product_id),
			"space": _get_inventory_space_for_item(product_id),
			"unlocked": unlocked,
			"requirement": _mine_reputation_unlock_text(required_level, language),
		})
	return products

func _mine_supply_product(product_id: String) -> Dictionary:
	for product: Dictionary in MINE_SUPPLY_PRODUCTS:
		if str(product.get("id", "")) == product_id:
			return product
	return {}

func _mine_supply_max_purchase_amount(product_id: String) -> int:
	var product := _mine_supply_product(product_id)
	if product.is_empty():
		return 0
	if _mine_reputation_level() < int(product.get("required_level", 1)):
		return 0
	var price := maxi(int(product.get("price", 1)), 1)
	return mini(mini(int(mine_supply_stock.get(product_id, int(product.get("stock", 0)))), gold / price), _get_inventory_space_for_item(product_id))

func _mine_supply_elevator_cost() -> int:
	if mine_deepest_unlocked_floor <= 1:
		return 0
	return MINE_SUPPLY_ELEVATOR_BASE_COST + mine_deepest_unlocked_floor * 10

func _can_use_mine_supply_elevator() -> bool:
	var cost := _mine_supply_elevator_cost()
	return mine_deepest_unlocked_floor > 1 and cost > 0 and gold >= cost

func _mine_supply_elevator_text() -> String:
	if mine_deepest_unlocked_floor <= 1:
		return _text("电梯服务：请先解锁一个检查点", "Elevator service: unlock a checkpoint first")
	var cost := _mine_supply_elevator_cost()
	return _text("直达 B%d：%dG" % [mine_deepest_unlocked_floor, cost], "Travel to B%d: %dG" % [mine_deepest_unlocked_floor, cost])

func _weather_name(weather_id: String) -> String:
	if language == "zh" and DISPLAY_WEATHER_NAMES_ZH.has(weather_id):
		return str(DISPLAY_WEATHER_NAMES_ZH[weather_id])
	var definition: Dictionary = WEATHER_DEFINITIONS.get(weather_id, WEATHER_DEFINITIONS[WEATHER_SUNNY])
	return str(definition.get("zh" if language == "zh" else "en", weather_id))

func _is_rainy_day() -> bool:
	return current_weather == WEATHER_RAIN

func _generate_weather_for_day(day: int) -> String:
	var season_index := ((day - 1) / DAYS_PER_SEASON) % SEASONS_ZH.size()
	var rain_chance := int(RAIN_CHANCE_BY_SEASON[clampi(season_index, 0, RAIN_CHANCE_BY_SEASON.size() - 1)])
	var seed_value := day * 928371 + (active_save_slot + 11) * 68917 + season_index * 19211
	var roll: int = absi(int((seed_value * 1103515245 + 12345) % 100))
	return WEATHER_RAIN if roll < rain_chance else WEATHER_SUNNY

func _ensure_weather_forecast() -> void:
	current_weather = _generate_weather_for_day(current_day)
	tomorrow_weather = _generate_weather_for_day(current_day + 1)

func _advance_weather_forecast() -> void:
	current_weather = tomorrow_weather
	tomorrow_weather = _generate_weather_for_day(current_day + 1)

func _normalize_weather_id(raw_weather: Variant, fallback_weather: String) -> String:
	var weather_id := str(raw_weather)
	return weather_id if WEATHER_DEFINITIONS.has(weather_id) else fallback_weather

func _weather_summary_text() -> String:
	return _text(
		"今日%s，明日%s" % [_weather_name(current_weather), _weather_name(tomorrow_weather)],
		"Today %s, Tomorrow %s" % [_weather_name(current_weather), _weather_name(tomorrow_weather)]
	)

func _apply_daily_weather_effect(show_feedback := true) -> int:
	if not _is_rainy_day():
		_update_weather_visuals()
		return 0

	_update_weather_visuals()
	var watered_count := farm_ground.auto_water_planted_crops()
	if watered_count > 0 and show_feedback:
		status_message = _text("雨水浇灌了 %d 株作物" % watered_count, "Rain watered %d crop(s)" % watered_count)
		_play_player_feedback("water", status_message)
		_update_hud()
	return watered_count

func _greenhouse_auto_water_unlocked() -> bool:
	return _has_community_unlock("greenhouse_marker") and house_level >= HOUSE_MAX_LEVEL

func _greenhouse_advanced_unlocked() -> bool:
	return _has_community_unlock("greenhouse_marker") and _community_completed_bundle_count() >= COMMUNITY_BUNDLE_DEFINITIONS.size()

func _greenhouse_plot_size_text() -> String:
	if farm_ground != null and farm_ground.has_method("greenhouse_plot_size"):
		var plot_size: Vector2i = farm_ground.greenhouse_plot_size()
		return "%dx%d" % [plot_size.x, plot_size.y]
	return "5x4" if _greenhouse_advanced_unlocked() else "3x3"

func _greenhouse_auto_water_status_text() -> String:
	if not _has_community_unlock("greenhouse_marker"):
		return ""
	if _greenhouse_auto_water_unlocked():
		return _text("温室水管：已接入，早晨自动浇水。", "Greenhouse pipes: connected, waters each morning.")
	return _text("温室水管：房屋 Lv.3 后接入自动浇水。", "Greenhouse pipes: connect at House Lv.3 for auto-watering.")

func _apply_greenhouse_auto_water(show_feedback := true) -> int:
	if not _greenhouse_auto_water_unlocked() or farm_ground == null or not farm_ground.has_method("auto_water_greenhouse_crops"):
		return 0
	var watered_count := int(farm_ground.auto_water_greenhouse_crops())
	if watered_count > 0 and show_feedback:
		status_message = _text("温室水管浇灌了 %d 株作物" % watered_count, "Greenhouse pipes watered %d crop(s)" % watered_count)
		_play_player_feedback("water", status_message)
		_update_hud()
	return watered_count

func _update_weather_visuals() -> void:
	if weather_effects != null and weather_effects.has_method("set_raining"):
		weather_effects.set_raining(_is_rainy_day() and (_is_on_farm() or _is_in_town() or _is_in_forest() or _is_at_beach()))

func _setup_npcs() -> void:
	if mira_npc == null:
		return
	npc_actors.clear()
	npc_actors["mira"] = mira_npc
	_setup_npc_actor("mira", mira_npc, MIRA_HOME_CELL)
	for npc_id in ["toma", "lina", "orin", "finn"]:
		var npc := npcs_root.get_node_or_null(npc_id.capitalize()) as CharacterBody2D
		if npc == null:
			npc = NPC_ACTOR_SCRIPT.new()
			npc.name = npc_id.capitalize()
			npcs_root.add_child(npc)
		npc_actors[npc_id] = npc
		_setup_npc_actor(npc_id, npc, _npc_schedule_for_now(npc_id).get("cell", Vector2i(15, 10)))
	_ensure_npc_social_state()

func _setup_npc_actor(npc_id: String, npc: CharacterBody2D, start_cell: Vector2i) -> void:
	var definition: Dictionary = NPC_DEFINITIONS.get(npc_id, {})
	npc.setup(_npc_name(npc_id), start_cell, _npc_world_position_for_location(start_cell, _npc_schedule_location(npc_id)))
	if npc.has_method("set_identity"):
		npc.set_identity(npc_id)
	if npc.has_method("set_palette"):
		npc.set_palette(Color(str(definition.get("body", "b85c6a"))), Color(str(definition.get("accent", "f1d86a"))), Color(str(definition.get("hair", "4b2f24"))))
	if npc.has_method("set_visual_context"):
		npc.set_visual_context(_get_season_index(), _is_town_festival_day())

func _update_npc_schedules(force_update := false) -> void:
	for npc_id in npc_actors.keys():
		var npc := npc_actors[npc_id] as CharacterBody2D
		if npc == null:
			continue
		var schedule := _npc_schedule_for_now(str(npc_id))
		var target_cell: Vector2i = schedule.get("cell", MIRA_HOME_CELL)
		var label := str(schedule.get("label", ""))
		var indoors := bool(schedule.get("indoors", false))
		var location_id := str(schedule.get("location", LOCATION_FARM))
		var hidden := indoors or location_id != current_location
		if npc.has_method("set_visual_context"):
			npc.set_visual_context(_get_season_index(), _is_town_festival_day())
		if not force_update and npc.current_cell == target_cell and npc.get_schedule_label() == label and npc.is_indoors == hidden:
			continue
		npc.set_target_cell(target_cell, _npc_world_position_for_location(target_cell, location_id), label, hidden)
	_sync_outdoor_visit_marker_visuals()

func _sync_outdoor_visit_marker_visuals() -> void:
	if forest_map != null and forest_map.has_method("set_visit_markers"):
		forest_map.set_visit_markers(_outdoor_visit_markers_for_location(LOCATION_FOREST))
	if beach_map != null and beach_map.has_method("set_visit_markers"):
		beach_map.set_visit_markers(_outdoor_visit_markers_for_location(LOCATION_BEACH))

func _npc_schedule_for_now(npc_id: String) -> Dictionary:
	return _localized_npc_schedule(NpcScheduleEventService.schedule_for_now(npc_id, _npc_schedule_context(npc_id)))

func _special_town_day_schedule_for_npc(npc_id: String) -> Dictionary:
	return _localized_npc_schedule(NpcScheduleEventService.special_day_schedule(npc_id, _npc_schedule_context(npc_id)))

func _outdoor_area_visit_schedule_for_npc(npc_id: String) -> Dictionary:
	return _localized_npc_schedule(NpcScheduleEventService.outdoor_visit_schedule(npc_id, _npc_schedule_context(npc_id)))

func _is_outdoor_npc_visit_day(npc_id: String) -> bool:
	return NpcScheduleEventService.is_outdoor_visit_day(npc_id, _npc_schedule_context(npc_id))

func _community_hall_visit_schedule_for_npc(npc_id: String) -> Dictionary:
	return _localized_npc_schedule(NpcScheduleEventService.community_hall_schedule(npc_id, _npc_schedule_context(npc_id)))

func _community_hall_restoration_milestone() -> int:
	return NpcScheduleEventService.hall_milestone(_community_completed_bundle_count())

func _festival_schedule_for_npc(npc_id: String) -> Dictionary:
	return _localized_npc_schedule(NpcScheduleEventService.festival_schedule(npc_id, _npc_schedule_context(npc_id)))

func _birthday_schedule_for_npc(npc_id: String) -> Dictionary:
	return _localized_npc_schedule(NpcScheduleEventService.birthday_schedule(npc_id, _npc_schedule_context(npc_id)))

func _npc_schedule_context(npc_id: String) -> Dictionary:
	var festival := _today_town_festival()
	var definition: Dictionary = NPC_DEFINITIONS.get(npc_id, {})
	return {
		"minutes": game_minutes,
		"rainy": _is_rainy_day(),
		"season_index": _get_season_index(),
		"day_in_season": _get_day_in_season(),
		"festival": festival,
		"has_festival": not festival.is_empty(),
		"birthday": _is_npc_birthday(npc_id),
		"hall_milestone": NpcScheduleEventService.hall_milestone(_community_completed_bundle_count()),
		"story_flags": npc_group_events_seen,
		"shop_open_minutes": SHOP_OPEN_MINUTES,
		"shop_close_minutes": SHOP_CLOSE_MINUTES,
		"npc_name_zh": str(definition.get("name_zh", npc_id)),
		"npc_name_en": str(definition.get("name_en", npc_id.capitalize())),
		"locations": {
			"farm": LOCATION_FARM,
			"town": LOCATION_TOWN,
			"forest": LOCATION_FOREST,
			"beach": LOCATION_BEACH,
		},
		"cells": {
			"mira_home": MIRA_HOME_CELL,
			"mira_shop": MIRA_SHOP_CELL,
			"mira_field": MIRA_FIELD_CELL,
			"mira_sell_box": MIRA_SELL_BOX_CELL,
			"forest_stump": forest_map.FOREST_STUMP_CELL,
			"forest_old_trail": forest_map.FOREST_OLD_TRAIL_CELL,
			"beach_tidepool": beach_map.BEACH_TIDEPOOL_CELL,
			"hall_2": Vector2i(13, 7),
			"hall_4": Vector2i(17, 7),
			"hall_6": Vector2i(15, 7),
		},
	}

func _localized_npc_schedule(raw_schedule: Dictionary) -> Dictionary:
	if raw_schedule.is_empty():
		return {}
	var schedule := raw_schedule.duplicate(true)
	schedule["label"] = str(schedule.get("label_zh" if language == "zh" else "label_en", ""))
	return schedule

func _outdoor_route_suggestion_entries(location_filter := "") -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if _is_rainy_day() or not _today_town_festival().is_empty():
		return entries
	if _is_outdoor_npc_visit_day("lina"):
		entries.append({
			"npc_id": "lina",
			"location": LOCATION_FOREST,
			"cell": forest_map.FOREST_STUMP_CELL,
			"zh": "莉娜今天会去森林老树桩",
			"en": "Lina will visit the forest old stump today",
		})
	if _is_outdoor_npc_visit_day("orin"):
		entries.append({
			"npc_id": "orin",
			"location": LOCATION_FOREST,
			"cell": forest_map.FOREST_OLD_TRAIL_CELL,
			"zh": "奥林今天会去旧山路路标",
			"en": "Orin will check the old trail marker today",
		})
	if _is_outdoor_npc_visit_day("finn"):
		entries.append({
			"npc_id": "finn",
			"location": LOCATION_BEACH,
			"cell": beach_map.BEACH_TIDEPOOL_CELL,
			"zh": "芬恩今天会标记海滩潮池",
			"en": "Finn will mark the beach tidepool today",
		})
	entries.append_array(_route_reward_suggestion_entries())
	if location_filter.is_empty():
		return entries
	var filtered: Array[Dictionary] = []
	for entry in entries:
		if str(entry.get("location", "")) == location_filter:
			filtered.append(entry)
	return filtered

func _route_reward_suggestion_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if forest_map != null:
		var bridge_reward_cell: Vector2i = forest_map.FOREST_BRIDGE_CELL + Vector2i(3, 0)
		var bridge_item := str(forest_forage_items.get(_forage_cell_key(bridge_reward_cell), ""))
		if not bridge_item.is_empty():
			entries.append({
				"location": LOCATION_FOREST,
				"cell": bridge_reward_cell,
				"zh": "旧桥后今天有草药味",
				"en": "The old bridge smells of herbs today",
			})
		var lookout_item := str(forest_forage_items.get(_forage_cell_key(forest_map.FOREST_LOOKOUT_CELL), ""))
		if not lookout_item.is_empty():
			entries.append({
				"location": LOCATION_FOREST,
				"cell": forest_map.FOREST_LOOKOUT_CELL,
				"zh": "山路眺望点有亮光",
				"en": "The mountain lookout has a small glint",
			})
	if beach_map != null:
		var tide_end_item := str(beach_forage_items.get(_forage_cell_key(beach_map.BEACH_TIDE_END_CELL), ""))
		if not tide_end_item.is_empty():
			var tide_hint_zh := "海滩潮线尽头有贝壳光"
			var tide_hint_en := "The beach tide-line end is glinting"
			if _get_season_index() == 1 or tide_end_item == FORAGE_CORAL:
				tide_hint_zh = "海滩潮线尽头有鱼影"
				tide_hint_en = "Fish shadows move at the beach tide-line end"
			elif tide_end_item == FORAGE_SEA_GLASS:
				tide_hint_zh = "海滩潮线尽头有冷光"
				tide_hint_en = "Cold glints show at the beach tide-line end"
			entries.append({
				"location": LOCATION_BEACH,
				"cell": beach_map.BEACH_TIDE_END_CELL,
				"zh": tide_hint_zh,
				"en": tide_hint_en,
			})
	return entries

func _outdoor_route_suggestion_text(location_filter := "") -> String:
	var entries := _outdoor_route_suggestion_entries(location_filter)
	if entries.is_empty():
		return ""
	var parts: Array[String] = []
	for entry in entries:
		parts.append(_text(str(entry.get("zh", "")), str(entry.get("en", ""))))
	return _text("路线建议：%s" % "；".join(parts), "Route tip: %s" % "; ".join(parts))

func _npc_name(npc_id: String) -> String:
	if language == "zh" and DISPLAY_NPC_NAMES_ZH.has(npc_id):
		return str(DISPLAY_NPC_NAMES_ZH[npc_id])
	var definition: Dictionary = NPC_DEFINITIONS.get(npc_id, {})
	return _text(str(definition.get("name_zh", npc_id)), str(definition.get("name_en", npc_id.capitalize())))

func _npc_name_for_language(npc_id: String, target_language: String) -> String:
	if target_language == "zh" and DISPLAY_NPC_NAMES_ZH.has(npc_id):
		return str(DISPLAY_NPC_NAMES_ZH[npc_id])
	var definition: Dictionary = NPC_DEFINITIONS.get(npc_id, {})
	return str(definition.get("name_zh" if target_language == "zh" else "name_en", npc_id.capitalize()))

func _ensure_npc_social_state() -> void:
	for npc_id in NPC_DEFINITIONS.keys():
		if not npc_friendships.has(npc_id):
			npc_friendships[npc_id] = mira_friendship if npc_id == "mira" else 0
		if not npc_last_gift_days.has(npc_id):
			npc_last_gift_days[npc_id] = mira_last_gift_day if npc_id == "mira" else 0

func _npc_world_position(cell: Vector2i) -> Vector2:
	return farm_ground.cell_to_world_center(cell) + Vector2(0.0, farm_ground.TILE_SIZE * 0.42)

func _npc_world_position_for_location(cell: Vector2i, location_id: String) -> Vector2:
	if location_id == LOCATION_TOWN and town_map != null:
		return town_map.cell_to_world_center(cell) + Vector2(0.0, town_map.TILE_SIZE * 0.42)
	if location_id == LOCATION_FOREST and forest_map != null:
		return forest_map.cell_to_world_center(cell) + Vector2(0.0, forest_map.TILE_SIZE * 0.42)
	if location_id == LOCATION_BEACH and beach_map != null:
		return beach_map.cell_to_world_center(cell) + Vector2(0.0, beach_map.TILE_SIZE * 0.42)
	return _npc_world_position(cell)

func _npc_schedule_location(npc_id: String) -> String:
	return str(_npc_schedule_for_now(npc_id).get("location", LOCATION_FARM))

func _try_open_npc_dialog(world_position: Vector2, facing_direction: Vector2) -> bool:
	var npc_id := _npc_id_at_prompt(world_position, facing_direction)
	if npc_id.is_empty():
		return false
	_open_npc_dialog(npc_id)
	return true

func _try_open_mira_dialog(world_position: Vector2, facing_direction: Vector2) -> bool:
	return _try_open_npc_dialog(world_position, facing_direction)

func _open_npc_dialog(npc_id: String) -> void:
	active_npc_id = npc_id
	_handle_forest_cave_npc_discovery(npc_id)
	is_paused = true
	inventory_panel.visible = false
	crafting_panel.close_panel()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	reward_summary_panel.close_panel()
	food_select_panel.close_panel()
	fish_trophy_panel.close_panel()
	coop_panel.close_panel()
	settings_panel.close_panel()
	pause_menu.close_menu()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_npc_dialog_panel()
	npc_dialog_panel.open_panel()
	_update_hud()

func _close_npc_dialog_panel() -> void:
	npc_dialog_panel.close_panel()
	is_paused = false
	player.set_input_enabled(true)
	_update_hud()

func _toggle_quest_log_panel() -> void:
	if quest_log_panel.visible:
		_close_quest_log_panel()
	else:
		_open_quest_log_panel()

func _open_quest_log_panel() -> void:
	is_paused = true
	inventory_panel.visible = false
	crafting_panel.close_panel()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	reward_summary_panel.close_panel()
	food_select_panel.close_panel()
	coop_panel.close_panel()
	settings_panel.close_panel()
	pause_menu.close_menu()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_quest_log_panel()
	quest_log_panel.open_panel()
	_update_hud()

func _close_quest_log_panel() -> void:
	quest_log_panel.close_panel()
	is_paused = false
	player.set_input_enabled(true)
	_update_hud()

func _open_reward_summary_panel(title: String, subtitle: String, rewards: Dictionary, friendship_npc_id := "mira") -> void:
	reward_summary_panel.set_language(language)
	reward_summary_panel.open_panel({
		"title": title,
		"subtitle": subtitle,
		"rewards": _reward_summary_lines(rewards, friendship_npc_id),
	})

func _open_festival_activity_panel(festival: Dictionary) -> void:
	is_paused = true
	inventory_panel.visible = false
	crafting_panel.close_panel()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	food_select_panel.close_panel()
	fishing_gear_panel.close_panel()
	fish_trophy_panel.close_panel()
	coop_panel.close_panel()
	settings_panel.close_panel()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	festival_activity_panel.set_language(language)
	festival_activity_panel.set_activity_data(_festival_activity_data(festival))
	festival_activity_panel.open_panel()
	_update_hud()

func _close_festival_activity_panel() -> void:
	festival_activity_panel.close_panel()
	is_paused = false
	player.set_input_enabled(true)
	_update_hud()

func _on_festival_activity_option_selected(option_id: String) -> void:
	_claim_festival_activity(option_id)

func _open_spring_petals_minigame(dev_replay := false) -> void:
	_prepare_festival_world_minigame(dev_replay)
	spring_petals_minigame.start_game(language, current_day * 7919 + active_save_slot * 313)
	_update_hud()

func _prepare_festival_world_minigame(dev_replay := false) -> void:
	festival_minigame_dev_replay = dev_replay and OS.is_debug_build()
	is_paused = true
	inventory_panel.visible = false
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	festival_activity_panel.close_panel()
	interaction_prompt.hide_prompt()
	player.set_input_enabled(false)

func _on_spring_petals_minigame_cancelled() -> void:
	_append_festival_minigame_playtest_log("spring_petals", spring_petals_minigame.get_playtest_result())
	var was_dev_replay := festival_minigame_dev_replay
	festival_minigame_dev_replay = false
	is_paused = false
	player.set_input_enabled(true)
	status_message = _text("开发重试玩已取消", "Developer replay cancelled") if was_dev_replay else _text("春芽接花暂未参加", "Spring Petal Catch left for later")
	_update_hud()

func _on_spring_petals_minigame_finished(score: int) -> void:
	_append_festival_minigame_playtest_log("spring_petals", spring_petals_minigame.get_playtest_result())
	if _finish_festival_minigame_dev_replay(_text("春芽接花", "Spring Petal Catch"), score):
		return
	festival_minigame_scores[_festival_minigame_key()] = maxi(score, 0)
	var reward := _spring_petals_minigame_reward(score)
	_grant_festival_reward(reward)
	is_paused = false
	player.set_input_enabled(true)
	status_message = _text("春芽接花完成：%d 分" % score, "Spring Petal Catch complete: %d" % score)
	_play_player_feedback("coin", status_message)
	_update_inventory_panel()
	_update_npc_schedules(true)
	_save_game(false)
	_open_reward_summary_panel(_text("春芽接花", "Spring Petal Catch"), status_message, reward)
	_update_hud()

func _open_summer_ring_toss_minigame(dev_replay := false) -> void:
	_prepare_festival_world_minigame(dev_replay)
	summer_ring_toss_minigame.start_game(language)
	_update_hud()

func _on_summer_ring_toss_cancelled() -> void:
	_append_festival_minigame_playtest_log("summer_ring_toss", summer_ring_toss_minigame.get_playtest_result())
	var was_dev_replay := festival_minigame_dev_replay
	festival_minigame_dev_replay = false
	is_paused = false
	player.set_input_enabled(true)
	status_message = _text("开发重试玩已取消", "Developer replay cancelled") if was_dev_replay else _text("夏夜投环暂未参加", "Summer Ring Toss left for later")
	_update_hud()

func _on_summer_ring_toss_finished(score: int) -> void:
	_append_festival_minigame_playtest_log("summer_ring_toss", summer_ring_toss_minigame.get_playtest_result())
	if _finish_festival_minigame_dev_replay(_text("夏夜投环", "Summer Ring Toss"), score):
		return
	festival_minigame_scores[_summer_ring_toss_key()] = maxi(score, 0)
	var reward := _summer_ring_toss_reward(score)
	_grant_festival_reward(reward)
	is_paused = false
	player.set_input_enabled(true)
	status_message = _text("夏夜投环完成：%d 分" % score, "Summer Ring Toss complete: %d" % score)
	_play_player_feedback("coin", status_message)
	_update_inventory_panel()
	_update_npc_schedules(true)
	_save_game(false)
	_open_reward_summary_panel(_text("夏夜投环", "Summer Ring Toss"), status_message, reward)
	_update_hud()

func _open_autumn_sorting_minigame(dev_replay := false) -> void:
	_prepare_festival_world_minigame(dev_replay)
	autumn_sorting_minigame.start_game(language, current_day * 6151 + active_save_slot * 227)
	_update_hud()

func _on_autumn_sorting_cancelled() -> void:
	_append_festival_minigame_playtest_log("autumn_sorting", autumn_sorting_minigame.get_playtest_result())
	var was_dev_replay := festival_minigame_dev_replay
	festival_minigame_dev_replay = false
	is_paused = false
	player.set_input_enabled(true)
	status_message = _text("开发重试玩已取消", "Developer replay cancelled") if was_dev_replay else _text("秋收分拣暂未参加", "Harvest Sorting left for later")
	_update_hud()

func _on_autumn_sorting_finished(score: int) -> void:
	_append_festival_minigame_playtest_log("autumn_sorting", autumn_sorting_minigame.get_playtest_result())
	if _finish_festival_minigame_dev_replay(_text("秋收分拣", "Harvest Sorting"), score):
		return
	festival_minigame_scores[_autumn_sorting_key()] = maxi(score, 0)
	var reward := _autumn_sorting_reward(score)
	_grant_festival_reward(reward)
	is_paused = false
	player.set_input_enabled(true)
	status_message = _text("秋收分拣完成：%d 分" % score, "Harvest Sorting complete: %d" % score)
	_play_player_feedback("coin", status_message)
	_update_inventory_panel()
	_update_npc_schedules(true)
	_save_game(false)
	_open_reward_summary_panel(_text("秋收分拣", "Harvest Sorting"), status_message, reward)
	_update_hud()

func _open_winter_lantern_minigame(dev_replay := false) -> void:
	_prepare_festival_world_minigame(dev_replay)
	winter_lantern_minigame.start_game(language, current_day * 6841 + active_save_slot * 197)
	_update_hud()

func _on_winter_lantern_cancelled() -> void:
	_append_festival_minigame_playtest_log("winter_lantern_order", winter_lantern_minigame.get_playtest_result())
	var was_dev_replay := festival_minigame_dev_replay
	festival_minigame_dev_replay = false
	is_paused = false
	player.set_input_enabled(true)
	status_message = _text("开发重试玩已取消", "Developer replay cancelled") if was_dev_replay else _text("冬灯点灯暂未参加", "Winter Lantern Order left for later")
	_update_hud()

func _on_winter_lantern_finished(score: int) -> void:
	_append_festival_minigame_playtest_log("winter_lantern_order", winter_lantern_minigame.get_playtest_result())
	if _finish_festival_minigame_dev_replay(_text("冬灯点灯", "Winter Lantern Order"), score):
		return
	festival_minigame_scores[_winter_lantern_key()] = maxi(score, 0)
	var reward := _winter_lantern_reward(score)
	_grant_festival_reward(reward)
	is_paused = false
	player.set_input_enabled(true)
	status_message = _text("冬灯点灯完成：%d 分" % score, "Winter Lantern Order complete: %d" % score)
	_play_player_feedback("coin", status_message)
	_update_inventory_panel()
	_update_npc_schedules(true)
	_save_game(false)
	_open_reward_summary_panel(_text("冬灯点灯", "Winter Lantern Order"), status_message, reward)
	_update_hud()

func _finish_festival_minigame_dev_replay(game_name: String, score: int) -> bool:
	if not festival_minigame_dev_replay:
		return false
	festival_minigame_dev_replay = false
	is_paused = false
	player.set_input_enabled(true)
	status_message = _text("开发重试玩：%s %d 分，不发奖励" % [game_name, score], "Developer replay: %s %d, no reward" % [game_name, score])
	_play_player_feedback("action", status_message)
	_update_hud()
	return true

func _close_artisan_input_panel() -> void:
	artisan_input_panel.close_panel()
	is_paused = false
	player.set_input_enabled(true)
	_update_hud()

func _on_artisan_input_selected(input_item_id: String) -> void:
	var station_id := str(artisan_input_panel.get("station_id"))
	var definition: Dictionary = ARTISAN_STATION_DEFINITIONS.get(station_id, {})
	if definition.is_empty() or input_item_id.is_empty():
		_close_artisan_input_panel()
		return
	var state: Dictionary = artisan_station_states.get(station_id, {}).duplicate(true)
	if not str(state.get("input_item", "")).is_empty() or not _remove_inventory_item(input_item_id, 1):
		status_message = _text("原料已经无法放入", "That ingredient can no longer be loaded")
		_play_player_feedback("error", status_message)
		_close_artisan_input_panel()
		return
	var recipe := ArtisanStationService.recipe_for_input(definition, input_item_id)
	state["input_item"] = input_item_id
	state["output_item"] = ""
	state["ready"] = false
	state["days_remaining"] = maxi(int(recipe.get("days", 1)), 1)
	artisan_station_states[station_id] = state
	status_message = _text("放入%s，预计 %d 天完成" % [_storage_item_name(input_item_id), int(state["days_remaining"])], "Loaded %s; ready in %d day(s)" % [_storage_item_name(input_item_id), int(state["days_remaining"])])
	_sync_artisan_station_visuals()
	_update_inventory_panel()
	_close_artisan_input_panel()

func _festival_minigame_key() -> String:
	return "spring_petals:%d" % current_day

func _has_completed_today_festival_minigame() -> bool:
	return festival_minigame_scores.has(_festival_minigame_key())

func _spring_petals_minigame_score() -> int:
	return int(festival_minigame_scores.get(_festival_minigame_key(), 0))

func _spring_petals_minigame_reward(score: int) -> Dictionary:
	var reward := {"gold": mini(maxi(score, 0), 24) * 3}
	if score >= 8:
		reward["turnip_seeds"] = 1
	if score >= 18:
		reward["strawberry_seeds"] = 1
	return reward

func _summer_ring_toss_key() -> String:
	return "summer_ring_toss:%d" % current_day

func _has_completed_today_summer_ring_toss() -> bool:
	return festival_minigame_scores.has(_summer_ring_toss_key())

func _summer_ring_toss_score() -> int:
	return int(festival_minigame_scores.get(_summer_ring_toss_key(), 0))

func _summer_ring_toss_reward(score: int) -> Dictionary:
	var reward := {"gold": mini(maxi(score, 0), 24) * 3}
	if score >= 7:
		reward[FISH_BAIT] = 1
	if score >= 16:
		reward[FISH_BAIT_ADVANCED] = 2
	return reward

func _autumn_sorting_key() -> String:
	return "autumn_sorting:%d" % current_day

func _has_completed_today_autumn_sorting() -> bool:
	return festival_minigame_scores.has(_autumn_sorting_key())

func _autumn_sorting_score() -> int:
	return int(festival_minigame_scores.get(_autumn_sorting_key(), 0))

func _autumn_sorting_reward(score: int) -> Dictionary:
	var reward := {"gold": mini(maxi(score, 0), 28) * 3}
	if score >= 10:
		reward[FERTILIZER_QUALITY] = 1
	if score >= 25:
		reward["pumpkin_seeds"] = 1
	return reward

func _winter_lantern_key() -> String:
	return "winter_lantern_order:%d" % current_day

func _has_completed_today_winter_lantern() -> bool:
	return festival_minigame_scores.has(_winter_lantern_key())

func _winter_lantern_score() -> int:
	return int(festival_minigame_scores.get(_winter_lantern_key(), 0))

func _winter_lantern_reward(score: int) -> Dictionary:
	var reward := {"gold": mini(maxi(score, 0), 24) * 3}
	if score >= 8:
		reward["fiber"] = 2
	if score >= 17:
		reward["snow_yam_seeds"] = 1
	return reward

func _append_festival_minigame_playtest_log(game_id: String, result: Dictionary) -> void:
	if str(result.get("end_reason", "")) == "debug":
		return
	var score := int(result.get("score", 0))
	var first_reward_score := _festival_minigame_first_reward_score(game_id)
	var high_reward_score := _festival_minigame_high_reward_score(game_id)
	var end_reason := str(result.get("end_reason", ""))
	var objective_completed := bool(result.get("objective_completed", false))
	var outcome := "below_reward"
	if end_reason == "cancelled":
		outcome = "cancelled"
	elif score >= high_reward_score:
		outcome = "high_reward"
	elif score >= first_reward_score:
		outcome = "reward"
	var failure_reason := _festival_minigame_failure_reason(game_id, score, first_reward_score, end_reason, objective_completed)
	var file_exists := FileAccess.file_exists(FESTIVAL_MINIGAME_PLAYTEST_LOG_PATH)
	var file := FileAccess.open(FESTIVAL_MINIGAME_PLAYTEST_LOG_PATH, FileAccess.READ_WRITE if file_exists else FileAccess.WRITE)
	if file == null:
		return
	if file_exists:
		file.seek_end()
	else:
		file.store_line(",".join([
			"timestamp",
			"save_slot",
			"day",
			"season",
			"season_day",
			"game_id",
			"score",
			"duration_seconds",
			"outcome",
			"failure_reason",
			"end_reason",
			"input_method",
			"attempts",
			"correct_actions",
			"mistakes",
			"objective_completed",
			"first_reward_score",
			"high_reward_score",
		]))
	var row := [
		Time.get_datetime_string_from_system(false, true),
		str(active_save_slot),
		str(current_day),
		str(_get_season_index()),
		str(_get_day_in_season()),
		game_id,
		str(score),
		"%.2f" % float(result.get("duration_seconds", 0.0)),
		outcome,
		failure_reason,
		end_reason,
		str(result.get("input_method", "none")),
		str(result.get("attempts", 0)),
		str(result.get("correct_actions", 0)),
		str(result.get("mistakes", 0)),
		str(objective_completed),
		str(first_reward_score),
		str(high_reward_score),
	]
	file.store_line(",".join(_csv_escape_values(row)))

func _festival_minigame_first_reward_score(game_id: String) -> int:
	match game_id:
		"spring_petals": return 8
		"summer_ring_toss": return 7
		"autumn_sorting": return 10
		"winter_lantern_order": return 8
	return 0

func _festival_minigame_high_reward_score(game_id: String) -> int:
	match game_id:
		"spring_petals": return 18
		"summer_ring_toss": return 16
		"autumn_sorting": return 25
		"winter_lantern_order": return 17
	return 0

func _festival_minigame_failure_reason(game_id: String, score: int, first_reward_score: int, end_reason: String, objective_completed: bool) -> String:
	if end_reason == "cancelled":
		return "cancelled"
	if not objective_completed:
		return "timeout_before_objective"
	if score >= first_reward_score:
		return ""
	match game_id:
		"spring_petals": return "too_many_missed_petals"
		"summer_ring_toss": return "too_many_missed_targets"
		"autumn_sorting": return "too_many_wrong_baskets"
		"winter_lantern_order": return "too_many_wrong_lanterns"
	return "below_first_reward"

func _close_reward_summary_panel() -> void:
	if reward_summary_panel.display_mode == "fishing":
		_extend_fishing_recast_window()
		if _can_use_cached_fishing_cast(_get_player_foot_position()):
			status_message = _text("可继续按%s连钓上次钓点" % _get_action_key_label("use_tool"), "Press %s to recast at the last spot" % _get_action_key_label("use_tool"))
	reward_summary_panel.close_panel()
	_update_hud()

func _open_fish_trophy_panel() -> void:
	if _claim_aquatic_display_reward():
		_update_hud()
		return
	is_paused = true
	inventory_panel.visible = false
	crafting_panel.close_panel()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	food_select_panel.close_panel()
	fishing_gear_panel.close_panel()
	coop_panel.close_panel()
	pause_menu.close_menu()
	settings_panel.close_panel()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_fish_trophy_panel()
	fish_trophy_panel.open_panel()
	_update_hud()

func _close_fish_trophy_panel() -> void:
	fish_trophy_panel.close_panel()
	is_paused = false
	player.set_input_enabled(true)
	_update_hud()

func _is_reward_summary_quick_accept_event(event: InputEvent) -> bool:
	# 钓鱼结算和奖励弹窗都允许快速收下，避免连续操作时被面板节奏卡住。
	if event.is_action_pressed("toggle_pause") or event.is_action_pressed("use_tool") or event.is_action_pressed("ui_accept"):
		return true
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return key_event.pressed and not key_event.echo and (key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER)
	return false

func _update_quest_log_panel() -> void:
	quest_log_panel.set_language(language)
	quest_log_panel.set_quest_data(_quest_log_data())

func _update_fish_trophy_panel() -> void:
	fish_trophy_panel.set_language(language)
	var legendary_count := _caught_legendary_fish_count()
	var aquatic_count := _aquatic_display_caught_count()
	fish_trophy_panel.set_trophy_data(_aquatic_display_entries_all(), {
		"caught": legendary_count + aquatic_count,
		"total": _legendary_fish_count() + CRAB_POT_CATCH_ITEM_IDS.size(),
		"legendary": legendary_count,
		"legendary_total": _legendary_fish_count(),
		"aquatic": aquatic_count,
		"aquatic_total": CRAB_POT_CATCH_ITEM_IDS.size(),
		"display_level": _aquatic_display_level(),
		"display_title": _aquatic_display_title_text(),
		"next_reward": _aquatic_display_next_reward_text(),
	})

func _update_npc_dialog_panel() -> void:
	var npc_id := active_npc_id
	var gift_item_id := _next_npc_gift_item_id(npc_id)
	var gift_item_name := ""
	if _npc_last_gift_day(npc_id) != current_day and not gift_item_id.is_empty():
		gift_item_name = _text("选择礼物", "Choose Gift")
	var current_quest := _current_npc_quest(npc_id)
	var relation_event := _available_npc_relation_event(npc_id)
	npc_dialog_panel.set_language(language)
	npc_dialog_panel.set_dialog_data({
		"npc_id": npc_id,
		"name": _npc_name(npc_id),
		"portrait_emotion": _npc_portrait_emotion(npc_id, relation_event),
		"portrait_event": str(relation_event.get("portrait_event", "")),
		"season_index": _get_season_index(),
		"festival_outfit": _is_town_festival_day(),
		"dialogue": _npc_dialogue_text(npc_id, relation_event),
		"schedule": _npc_schedule_label(npc_id),
		"friendship": _npc_friendship(npc_id),
		"friendship_level": _npc_friendship_level_name(npc_id),
		"intel_cards": _npc_intel_cards(npc_id),
		"gift_item_name": gift_item_name,
		"gift_options": _npc_gift_options(npc_id),
		"quest_title": _quest_title(current_quest),
		"quest_description": _quest_description(current_quest),
		"quest_progress": _quest_progress_text(current_quest),
		"quest_reward": _quest_reward_text(current_quest),
		"quest_button_label": _quest_button_label(current_quest),
		"can_complete_quest": _can_complete_quest(current_quest),
		"shop_button_label": _finn_shop_button_label() if npc_id == "finn" else _text("打开商店", "Open Shop"),
	})

func _npc_portrait_emotion(npc_id: String, relation_event: Dictionary = {}) -> String:
	if not relation_event.is_empty():
		return str(relation_event.get("portrait_emotion", "warm"))
	if _is_npc_birthday(npc_id):
		return "birthday"
	if _is_town_festival_day():
		return "festival"
	var current_quest := _current_npc_quest(npc_id)
	if not current_quest.is_empty():
		return "happy" if _can_complete_quest(current_quest) else "worried"
	if _npc_friendship_level_index(npc_id) >= 2:
		return "warm"
	return "neutral"

func _finn_shop_button_label() -> String:
	if _can_claim_crab_pot_collection_reward():
		return _text("领取收集奖励", "Claim Collection Reward")
	return _text("打开钓具店", "Open Tackle Shop")

func _mira_dialogue_text() -> String:
	if _is_npc_birthday("mira"):
		return _birthday_dialogue_text("mira")
	var current_quest := _current_mira_quest()
	if not current_quest.is_empty():
		return _quest_dialogue(current_quest)
	var last_completed_quest := _last_completed_mira_quest()
	if not last_completed_quest.is_empty():
		return _quest_complete_dialogue(last_completed_quest)
	var phase_two_dialogue := _community_phase_two_npc_dialogue_text("mira")
	if not phase_two_dialogue.is_empty():
		return phase_two_dialogue
	if _is_rainy_day():
		return _text("雨声适合整理账本。今天你的作物已经不用再浇水了，省下来的体力别浪费。", "Rain is good bookkeeping weather. Your crops are watered today, so spend that stamina wisely.")
	if mira_friendship >= 20:
		return _text("你把农场打理得越来越像样了。等集市开起来，我想把你的作物放在最显眼的位置。", "Your farm is really coming together. When the market opens, I want your crops in the best spot.")
	if game_minutes < 12 * 60:
		return _text("早上好！新鲜种子已经摆出来了。记得看季节和剩余天数再下地。", "Morning! Fresh seeds are out. Check the season and days left before planting.")
	if game_minutes < 16 * 60:
		return _text("中午的田地最容易看出长势。浇过水的地块，明天就会给你一点回报。", "Noon light makes growth easy to read. Watered crops will reward you tomorrow.")
	return _text("我下午会核对出售箱的记录。稳定卖出作物，是农场最踏实的第一笔收入。", "I tally the sell box in the afternoon. Steady crop sales are the farm's first reliable income.")
func _npc_dialogue_text(npc_id: String, pending_relation_event: Dictionary = {}) -> String:
	var relation_event := pending_relation_event if not pending_relation_event.is_empty() else _available_npc_relation_event(npc_id)
	if not relation_event.is_empty():
		var event_id := str(relation_event.get("id", ""))
		npc_seen_events[event_id] = true
		return _text(
			"《%s》%s" % [str(relation_event.get("title_zh", "")), str(relation_event.get("text_zh", ""))],
			"[%s] %s" % [str(relation_event.get("title_en", "")), str(relation_event.get("text_en", ""))]
		)
	if npc_id == "mira":
		return _mira_dialogue_text()
	if _is_npc_birthday(npc_id):
		return _birthday_dialogue_text(npc_id)
	if not _today_town_festival().is_empty():
		return _festival_dialogue_text(npc_id)
	if _weekly_town_event_text().contains(_npc_name(npc_id)):
		return _text("这周镇上有我的安排，公告牌旁应该已经写出来了。", "I have something on the town board this week.")
	var cave_dialogue := _forest_cave_npc_dialogue_text(npc_id)
	if not cave_dialogue.is_empty():
		return cave_dialogue
	var community_hall_visit_dialogue := _community_hall_visit_dialogue_text(npc_id)
	if not community_hall_visit_dialogue.is_empty():
		return community_hall_visit_dialogue
	var outdoor_visit_dialogue := _outdoor_area_visit_dialogue_text(npc_id)
	if not outdoor_visit_dialogue.is_empty():
		return outdoor_visit_dialogue
	var phase_two_dialogue := _community_phase_two_npc_dialogue_text(npc_id)
	if not phase_two_dialogue.is_empty():
		return phase_two_dialogue
	var forage_dialogue := _forage_npc_dialogue_text(npc_id)
	if not forage_dialogue.is_empty():
		return forage_dialogue
	if _has_community_unlock("town_dialogue"):
		return _community_npc_dialogue_text(npc_id)
	var friendship_dialogue := _friendship_level_dialogue_text(npc_id)
	if not friendship_dialogue.is_empty():
		return friendship_dialogue
	if npc_id != "finn":
		var seasonal_dialogue := _seasonal_npc_dialogue_text(npc_id)
		if not seasonal_dialogue.is_empty():
			return seasonal_dialogue
	match npc_id:
		"toma":
			return _text("工具好不好用，手一握就知道。等你矿石稳定了，我能帮镇上修不少旧东西。", "You can feel a good tool the moment you hold it. With steady ore, we can fix a lot around town.")
		"lina":
			return _text("季节和天气会改变草药味道。你的农场如果有多余作物，我很想做些记录。", "Season and weather change the scent of herbs. If your farm has spare crops, I'd love to study them.")
		"orin":
			return _text("小镇慢慢热闹起来就好。人不必很多，常常路过打个招呼就够了。", "The town only needs to grow lively little by little. A few familiar hellos can be enough.")
		"finn":
			return _finn_dialogue_text()
		_:
			return _text("你好，农场主。", "Hello, farmer.")

func _handle_forest_cave_npc_discovery(npc_id: String) -> void:
	if npc_id != "orin" or not bool(outdoor_secret_events.get(OutdoorDiscoveryService.FOREST_CAVE_MURAL_READ, false)):
		return
	if bool(outdoor_secret_events.get(OutdoorDiscoveryService.FOREST_CAVE_ORIN_BRIEFED, false)):
		return
	outdoor_secret_events[OutdoorDiscoveryService.FOREST_CAVE_ORIN_BRIEFED] = true
	pending_cave_orin_briefing = true
	_set_npc_friendship("orin", _npc_friendship("orin") + 4)
	_save_game(false)

func _forest_cave_npc_dialogue_text(npc_id: String) -> String:
	if npc_id == "orin" and bool(outdoor_secret_events.get(OutdoorDiscoveryService.FOREST_CAVE_ORIN_BRIEFED, false)):
		if pending_cave_orin_briefing:
			pending_cave_orin_briefing = false
			return _text("那幅壁画把旧桥、林地和地下溪流画成了同一条回路。谢谢你告诉我，我会去做一份拓片，也许会馆能替它留个位置。", "The mural links the old bridge, grove, and underground stream into one loop. Thank you for telling me. I will make a rubbing for the hall.")
		if current_day % 6 != 2:
			return ""
		if current_day > 1 and _generate_weather_for_day(current_day - 1) == WEATHER_RAIN:
			return _text("你画下的壁画水线很关键。昨夜的雨会抬高洞内水位，但右侧石台应当仍能通行。我会把这段旧溪谷记录整理进会馆。", "Your mural sketch matters. Last night's rain raises the cave water, but the eastern ledge should remain passable. I will add this old valley record to the hall.")
		return _text("我核对过壁画拓片了。旧溪流的方向和桥下岩层一致，下一步要看不同季节的水线会偏多少。", "I checked the mural rubbing. The old stream follows the same rock layer beneath the bridge; next I want to compare its seasonal waterlines.")
	if npc_id != "lina":
		return ""
	if _is_active_cave_sample_board_quest():
		return _text("我想要一株洞穴夹层里的雨露蘑菇。它吸收的是雨后岩缝渗水，不是地表雨水；样本完整的话，请交到公告板。", "I need a rain mushroom from the cave alcove. It drinks post-rain seepage through stone, not surface rain. Please leave an intact sample at the board.")
	if bool(outdoor_secret_events.get(OutdoorDiscoveryService.FOREST_CAVE_LINA_SAMPLE_COMPLETED, false)) and current_day % 6 == 4:
		return _text("地下样本的菌褶比森林里的更厚，说明夹层湿度很稳定。下次雨后经过那里，留意石壁根部，往往比空地更容易找到。", "The underground sample has thicker gills than forest mushrooms, which means the alcove stays reliably damp. After rain, check the foot of the wall before the open floor.")
	if bool(outdoor_secret_events.get(OutdoorDiscoveryService.FOREST_CAVE_ALCOVE_UNLOCKED, false)) and current_day % 7 == 4:
		return _text("听说你打开了洞穴里的裂墙。雨后若在那里见到雨露蘑菇，先别急着切开；完整菌褶对我的记录更有用。", "I heard you opened the cracked cave wall. If you find a rain mushroom there after rain, keep it whole; intact gills are more useful for my notes.")
	return ""

func _is_active_cave_sample_board_quest() -> bool:
	return not board_quest_completed and str(board_quest.get("template_id", "")) == "cave_rain_mushroom_sample"

func _community_npc_dialogue_text(npc_id: String) -> String:
	match npc_id:
		"mira":
			return _text("旧会馆亮起来以后，大家终于有地方讨论下一季的种子了。你的作物会是最好的样品。", "With the old hall lit again, we finally have a place to plan next season's seeds. Your crops will be the best samples.")
		"toma":
			return _text("会馆的梁柱还能撑很多年。矿物修复包用得正好，镇上的旧工具也有地方集中修了。", "The hall beams will hold for years. That mineral bundle did good work; now town tools have a proper repair corner.")
		"lina":
			return _text("我把会馆一角留给草药和料理记录。下次节日，味道会比从前更完整。", "I kept a hall corner for herb and cooking notes. The next festival should taste more complete.")
		"orin":
			return _text("旧会馆不是新建筑，但它让人愿意停下来。小镇就是从这种停顿里恢复的。", "The old hall is not a new building, but it makes people pause. Towns recover in pauses like that.")
		"finn":
			return _text("会馆里那张水域图不错。等鱼拓挂满，外地渔夫也会知道这里的水不简单。", "That water map in the hall is good. Once the fish prints fill it, visiting fishers will know these waters are special.")
		_:
			return _text("旧会馆修好后，小镇像是多了一盏灯。", "Since the old hall was restored, town feels like it has one more light.")

func _outdoor_area_visit_dialogue_text(npc_id: String) -> String:
	var schedule := _outdoor_area_visit_schedule_for_npc(npc_id)
	if schedule.is_empty():
		return ""
	match npc_id:
		"lina":
			return _outdoor_visit_dialogue_with_detail(npc_id, _text("老树桩边的土更湿，春天的草药先从这里冒头。路过时多看一眼，常有小东西能采。", "The soil by the old stump stays damp, so spring herbs show here first. It is worth a quick look when you pass."))
		"orin":
			return _outdoor_visit_dialogue_with_detail(npc_id, _text("这块旧路标以前给樵夫指路。现在路窄了，但秋天的栗子还是会滚到这里。", "This old marker once guided woodcutters. The trail is narrow now, but fall chestnuts still roll this way."))
		"finn":
			return _outdoor_visit_dialogue_with_detail(npc_id, _text("潮池会留下昨晚的海。看浪线和小闪光，比只看牌子更准。", "A tidepool keeps a little of last night's sea. The wave line and tiny glints tell more than a sign."))
	return ""

func _outdoor_visit_dialogue_with_detail(npc_id: String, base: String) -> String:
	var detail := _outdoor_visit_dialogue_detail(npc_id)
	if detail.is_empty():
		return base
	return "%s  |  %s" % [base, detail]

func _outdoor_visit_dialogue_detail(npc_id: String) -> String:
	var hall_count := _community_completed_bundle_count()
	var day_in_season := _get_day_in_season()
	match npc_id:
		"lina":
			if hall_count >= 2:
				return _text("我想把今天的叶脉样本带回旧会馆，那里终于像个能存放记录的地方了。", "I want to bring today's leaf-vein sample back to the old hall; it finally feels like a place for records.")
			if day_in_season % 2 == 0:
				return _text("今天土很松，我只翻了一点点，就闻到草药味了。", "The soil is loose today. I only turned a little and caught the herb scent.")
			return _text("我在树根边留了小纸条，不显眼，但你走近会看到。", "I left a small note by the roots. It is subtle, but you will spot it up close.")
		"orin":
			if hall_count >= 4:
				return _text("会馆亮起来以后，旧路也像有人重新记得它了。", "Since the hall lit up, even the old trail feels remembered again.")
			if day_in_season % 2 == 0:
				return _text("今天风从山路那边来，脚印很快就会被落叶盖住。", "The wind comes from the mountain path today; leaves will cover footprints quickly.")
			return _text("我慢慢走了一段旧路，确认路标旁还能安全绕过去。", "I walked the old trail slowly and checked that the marker path is still safe to pass.")
		"finn":
			if hall_count >= 3:
				return _text("会馆鱼类展板还缺这种潮线记录，今天这道水痕挺清楚。", "The hall's fish board still needs tide notes like this; today's waterline is clear.")
			if day_in_season % 2 == 0:
				return _text("退潮慢的时候别急着走，第二道浪线常会露出小东西。", "When the tide pulls back slowly, do not rush off; the second line often reveals small things.")
			return _text("我压了枚小石子当记号，等太阳偏一点再看，颜色会更明显。", "I pressed a small stone as a mark. Check again when the sun shifts and the colors stand out.")
	return ""

func _seasonal_npc_dialogue_text(npc_id: String) -> String:
	var hall_hint := _text("旧会馆修复后，", "Since the Old Hall came back, ") if _community_completed_bundle_count() >= 2 else ""
	match npc_id:
		"mira":
			match _get_season_index():
				0:
					return _text("%s春天适合稳住萝卜和草莓，别把种子全压在最后几天。" % hall_hint, "%sspring is best for steady turnips and strawberries. Do not leave planting too late." % hall_hint)
				1:
					return _text("%s夏季番茄很适合公告板订单，商店会多备一些。" % hall_hint, "%ssummer tomatoes fit board orders well, so the shop stocks extra." % hall_hint)
				2:
					return _text("%s秋天的南瓜周转慢，但一成熟就很值钱。" % hall_hint, "%sfall pumpkins are slow, but they pay well once ready." % hall_hint)
				_:
					return _text("%s冬天也能试种雪薯，温室之外总算不那么空了。" % hall_hint, "%swinter snow yams keep the fields from feeling empty outside the greenhouse." % hall_hint)
		"toma":
			return _text("这个季节下矿前先看天气和体力。会馆矿物角亮起来后，大家更愿意修旧路。", "Check weather and stamina before mining this season. With the hall's mineral corner lit, people talk about old routes again.")
		"lina":
			return _text("每季的作物味道都不一样。料理桌有记录后，节日摊位也开始像样了。", "Each season tastes different. With the cooking table recorded, festival stalls feel more real.")
		"finn":
			return _text("鱼表会跟季节换气。今天钓什么，最好先看水边牌和天气。", "Fish tables breathe with the season. Check the water sign and weather before choosing a target.")
		"orin":
			return _text("以前的小镇就是靠季节活动记住年份的。现在会馆亮了，这种感觉慢慢回来了。", "The town used to remember years by seasonal gatherings. With the hall lit, that feeling is returning.")
	return ""

func _community_phase_two_npc_dialogue_text(npc_id: String) -> String:
	match npc_id:
		"mira":
			if _has_community_unlock("phase2_greenhouse_exports"):
				return _text("星果出口记录很有用。我把种子进货单改了，之后每天都会多留几包给你。", "The starfruit export notes help. I updated the stock sheet, so I will keep a few extra seed packs for you each day.")
		"toma":
			if _has_community_unlock("phase2_deep_mine"):
				return _text("那些深层矿物够硬。旧矿道的新标记已经刻好了，入口会把你带到更深的检查点。", "Those deep samples are sturdy. I marked the old shaft again; the entrance should carry you to a deeper checkpoint.")
		"finn":
			if _has_community_unlock("phase2_rare_fish"):
				return _text("风暴梭鱼和月鳗都进了会馆记录。拿这份记录来我的钓具摊，折扣会更好看一点。", "Storm Pike and Moon Eel are both in the hall records. Bring that reputation to my tackle stall and the discount looks a little better.")
		"lina":
			if _has_community_unlock("phase2_premium_animals"):
				return _text("金星畜产说明你的照料已经很稳定了。自动喂食改造会让早晨少一点手忙脚乱。", "Gold-quality animal goods mean your care is steady. The feeder retrofit should make mornings a little calmer.")
	return ""

func _community_hall_visit_dialogue_text(npc_id: String) -> String:
	var schedule := _community_hall_visit_schedule_for_npc(npc_id)
	if schedule.is_empty():
		return ""
	match _community_hall_restoration_milestone():
		2:
			return _text("两个修复角亮起来后，旧梁柱看着都稳了些。再添几组，小镇就能真把这里用起来。", "With two corners restored, even the old beams look steadier. A few more bundles and town will truly use this place again.")
		4:
			return _text("现在已经有人会在这里停下来看说明牌了。会馆恢复得越多，镇民的日程也越有理由绕到这边。", "People are already stopping here to read the signs. The more the hall recovers, the more reason town has to pass this way.")
		6:
			return _text("六个角都亮了，这里终于不像旧屋子了，像一个能等到明天的小镇客厅。", "All six corners are lit now. It no longer feels like an old building; it feels like a town room waiting for tomorrow.")
		_:
			return ""

func _finn_dialogue_text() -> String:
	var current_quest := _current_npc_quest("finn")
	if not current_quest.is_empty():
		return _quest_dialogue(current_quest)
	var last_completed_quest := _last_completed_npc_quest("finn")
	if not last_completed_quest.is_empty():
		return _quest_complete_dialogue(last_completed_quest)
	if _can_claim_crab_pot_collection_reward():
		return _text(
			"你把四种蟹笼水产都记进图鉴了？不错。打开我的钓具摊，我给你留了一份收集奖励。",
			"You logged all four crab pot catches? Good work. Open my tackle stall; I kept a collection reward for you."
		)
	if _caught_legendary_fish_count() > 0:
		return _text(
			"你钓到传说鱼了？水面会记住这种事。把那条鱼的尺寸记好，下次我给你讲更深的水纹。",
			"You caught a legendary fish? Water remembers that kind of thing. Keep its size written down; next time I will tell you about deeper ripples."
		)
	return _text(
		"水面会说话，只是声音很轻。今天先看下面这三条情报。",
		"Water talks, just quietly. Start with these three notes today."
	)

func _finn_intel_cards() -> Array[Dictionary]:
	var candidate := _finn_rare_fish_candidate_for_today()
	var location_id := FISH_LOCATION_FARM_POND
	var focus_body := _text("没有强烈稀有鱼信号", "No strong rare signal")
	if not candidate.is_empty():
		location_id = str(candidate.get("location_id", FISH_LOCATION_FARM_POND))
		var fish_id := str(candidate.get("fish_id", ""))
		focus_body = "%s / %s" % [_fishing_location_name(location_id), _fish_name(fish_id)]
	return [
		{"kind": "focus", "title": _text("今日重点", "Focus"), "body": focus_body},
		{"kind": "condition", "title": _text("条件线索", "Condition"), "body": _strip_intel_prefix(_fishing_intel_condition_line(location_id))},
		{"kind": "known", "title": _text("已知鱼表", "Known"), "body": _strip_intel_prefix(_fishing_intel_known_fish_line(location_id))},
	]

func _npc_intel_cards(npc_id: String) -> Array[Dictionary]:
	var cards: Array[Dictionary] = []
	if npc_id == "finn" and _current_npc_quest("finn").is_empty() and _last_completed_npc_quest("finn").is_empty() and not _can_claim_crab_pot_collection_reward() and _caught_legendary_fish_count() <= 0:
		cards.append_array(_finn_intel_cards())
	if ["lina", "orin", "finn"].has(npc_id):
		cards.append_array(_forage_intel_cards(npc_id))
	return cards.slice(0, 3)

func _forage_intel_cards(npc_id := "") -> Array[Dictionary]:
	var intel := _today_forage_intel()
	if intel.is_empty():
		return []
	var cards: Array[Dictionary] = []
	cards.append({
		"kind": "focus",
		"title": _text("采集线索", "Forage"),
		"body": "%s / %s" % [_forage_location_name(str(intel.get("location_id", LOCATION_FOREST))), _forage_item_name(str(intel.get("item_id", "")))]
	})
	cards.append({
		"kind": "condition",
		"title": _text("条件", "Condition"),
		"body": str(intel.get("condition", ""))
	})
	if not npc_id.is_empty():
		cards.append({
			"kind": "known",
			"title": _npc_name(npc_id),
			"body": _forage_npc_hint_body(npc_id, str(intel.get("item_id", "")))
		})
	return cards

func _forage_npc_dialogue_text(npc_id: String) -> String:
	if not ["lina", "orin", "finn"].has(npc_id):
		return ""
	var intel := _today_forage_intel()
	if intel.is_empty():
		return ""
	var item_name := _forage_item_name(str(intel.get("item_id", "")))
	var location_name := _forage_location_name(str(intel.get("location_id", LOCATION_FOREST)))
	match npc_id:
		"lina":
			return _text("今天的气味很适合去%s找%s。公告板如果点名采集物，最好当天就绕过去看一眼。" % [location_name, item_name], "Today's scent points toward %s for %s. If the board names forage, it is worth a same-day detour." % [location_name, item_name])
		"orin":
			return _text("老路有时比新路更会给人惊喜。今天若经过%s，留意%s。" % [location_name, item_name], "Old paths can still surprise you. If you pass %s today, watch for %s." % [location_name, item_name])
		"finn":
			return _text("潮线和树影都会留下线索。今天%s的%s可能正好能接上公告板。" % [location_name, item_name], "Tide lines and tree shade both leave clues. Today's %s at %s may line up with the board." % [item_name, location_name])
	return ""

func _forage_npc_hint_body(npc_id: String, item_id: String) -> String:
	match npc_id:
		"lina":
			return _text("看天气和季节", "Check weather and season")
		"orin":
			return _text("绕旧路时顺手看看", "Check while taking the old path")
		"finn":
			return _text("水边和潮线会提示方向", "Waterlines hint at the route")
	return _forage_hint_text(item_id)

func _today_forage_intel() -> Dictionary:
	var board_item := _today_rare_forage_board_item_id()
	if not board_item.is_empty():
		return {
			"item_id": board_item,
			"location_id": _forage_default_location(board_item),
			"condition": _text("今日公告板点名需要", "Named on today's board"),
			"source": "board",
		}
	var item_id := ""
	if _is_rainy_day():
		item_id = FORAGE_RAIN_MUSHROOM
	elif _get_season_index() == 0:
		item_id = FORAGE_SPRING_FLOWER
	elif _get_season_index() == 2:
		item_id = FORAGE_CHESTNUT
	elif _get_season_index() == 3:
		item_id = FORAGE_SEA_GLASS
	if item_id.is_empty():
		return {}
	return {
		"item_id": item_id,
		"location_id": _forage_default_location(item_id),
		"condition": _forage_hint_text(item_id),
		"source": "season",
	}

func _today_rare_forage_board_item_id() -> String:
	_ensure_daily_board_quest()
	var quests: Array = []
	if not board_quest.is_empty() and not board_quest_completed:
		quests.append(board_quest)
	quests.append_array(board_quest_options)
	for raw_quest in quests:
		if typeof(raw_quest) != TYPE_DICTIONARY:
			continue
		var quest: Dictionary = raw_quest
		if _board_quest_type_key_for(quest) != "forage":
			continue
		var requirements: Dictionary = quest.get("requires", {})
		for item_id in requirements.keys():
			var forage_id := str(item_id)
			if _is_rare_forage_item(forage_id):
				return forage_id
	return ""

func _is_today_board_forage_target(item_id: String) -> bool:
	return _is_forage_item(item_id) and _today_rare_forage_board_item_id() == item_id

func _town_notice_forage_alert_text() -> String:
	var item_id := _today_rare_forage_board_item_id()
	if item_id.is_empty():
		return ""
	var ready_prefix := _text("可提交：", "Ready: ") if _inventory_count_for_requirement(item_id) > 0 else ""
	return _text(
		"%s今日采集委托：%s，建议去%s查看" % [ready_prefix, _forage_item_name(item_id), _forage_location_name(_forage_default_location(item_id))],
		"%sForage commission today: %s; check %s" % [ready_prefix, _forage_item_name(item_id), _forage_location_name(_forage_default_location(item_id))]
	)

func _strip_intel_prefix(text: String) -> String:
	for prefix in ["今日重点：", "Focus: ", "条件线索：", "Condition clue: ", "已知鱼表：", "Known table: "]:
		if text.begins_with(prefix):
			return text.substr(prefix.length())
	return text

func _finn_intel_layered_text() -> String:
	var candidate := _finn_rare_fish_candidate_for_today()
	if candidate.is_empty():
		return _text(
			"今日重点：没有强烈稀有鱼信号。\n条件线索：补鱼饵或练手感更稳。\n已知鱼表：去钓点牌查看当前水域。",
			"Focus: no strong rare-fish signal today.\nCondition clue: stock bait or practice timing.\nKnown table: check fishing signs for local tables."
		)
	var location_id := str(candidate.get("location_id", FISH_LOCATION_FARM_POND))
	var fish_id := str(candidate.get("fish_id", ""))
	var focus := _text("今日重点：%s / %s" % [_fishing_location_name(location_id), _fish_name(fish_id)], "Focus: %s / %s" % [_fishing_location_name(location_id), _fish_name(fish_id)])
	var condition := _fishing_intel_condition_line(location_id)
	var known := _fishing_intel_known_fish_line(location_id)
	return "%s\n%s\n%s" % [focus, condition, known]

func _friendship_level_dialogue_text(npc_id: String) -> String:
	var level_index := _npc_friendship_level_index(npc_id)
	if level_index >= 3:
		match npc_id:
			"toma":
				return _text("你来得正好。我给你留了一块顺手的磨刀石，下次工具升级可以少走点弯路。", "Good timing. I kept a handy whetstone for you; it'll make the next tool job easier.")
			"lina":
				return _text("我把你的农场记进观察笔记了。那里现在已经像一片真正会呼吸的地。", "I added your farm to my field notes. It feels like land that really breathes now.")
			"orin":
				return _text("现在看到你路过，会觉得小镇又多了一盏灯。这样的变化挺好。", "When I see you pass by now, it feels like the town gained another light. That's a good change.")
	if level_index >= 2:
		match npc_id:
			"toma":
				return _text("朋友之间就直说：你的矿石挑得越来越有眼光了。", "Since we're friends, I'll say it straight: you're getting better at choosing ore.")
			"lina":
				return _text("如果你种出特别好的作物，记得给我看看。我想记录它的气味。", "If you grow something special, show me. I'd like to record its scent.")
			"orin":
				return _text("有空坐一会儿吧。老故事不急，听的人到了才算开始。", "Sit for a while sometime. Old stories only begin when someone is there to hear them.")
	return ""

func _on_npc_gift_requested() -> void:
	# 旧入口保留为自动选择礼物，新的 UI 会通过 _on_npc_gift_selected 传入具体物品。
	var npc_id := active_npc_id
	var gift_item_id := _next_npc_gift_item_id(npc_id)
	_gift_item_to_npc(npc_id, gift_item_id)

func _on_npc_gift_selected(item_id: String) -> void:
	_gift_item_to_npc(active_npc_id, item_id)

func _gift_item_to_npc(npc_id: String, gift_item_id: String) -> void:
	if _npc_last_gift_day(npc_id) == current_day:
		status_message = _text("今天已经送过%s礼物了" % _npc_name(npc_id), "%s already received a gift today" % _npc_name(npc_id))
		_play_player_feedback("error", status_message)
		_update_npc_dialog_panel()
		_update_hud()
		return

	if gift_item_id.is_empty() or not _remove_inventory_item(gift_item_id, 1):
		status_message = _text("背包里没有适合送给%s的礼物" % _npc_name(npc_id), "No suitable gift for %s" % _npc_name(npc_id))
		_play_player_feedback("error", status_message)
		_update_npc_dialog_panel()
		_update_hud()
		return

	var gain := _npc_gift_friendship_gain(npc_id, gift_item_id)
	_set_npc_friendship(npc_id, _npc_friendship(npc_id) + gain)
	_set_npc_last_gift_day(npc_id, current_day)
	_record_npc_discovered_gift(npc_id, gift_item_id)
	status_message = _npc_gift_feedback_text(npc_id, gift_item_id, gain)
	_play_player_feedback("coin", status_message)
	_update_inventory_panel()
	_update_npc_dialog_panel()
	_update_hud()

func _on_npc_shop_requested() -> void:
	_close_npc_dialog_panel()
	if active_npc_id == "finn":
		_open_fishing_shop_panel()
		return
	_open_seed_shop_panel()

func _on_npc_quest_requested() -> void:
	var quest := _current_npc_quest(active_npc_id)
	if quest.is_empty():
		status_message = _text("%s 暂时没有新任务" % _npc_name(active_npc_id), "%s has no new quest right now" % _npc_name(active_npc_id))
		_play_player_feedback("error", status_message)
		_update_npc_dialog_panel()
		_update_hud()
		return
	if not _can_complete_quest(quest):
		status_message = _text("任务物品还不够", "You do not have enough for this quest yet")
		_play_player_feedback("error", status_message)
		_update_npc_dialog_panel()
		_update_hud()
		return

	_complete_quest(quest)
	_open_reward_summary_panel(_text("任务完成", "Quest Complete"), _quest_title(quest), quest.get("rewards", {}))
	status_message = _text(
		"任务完成：%s" % _quest_title(quest),
		"Quest complete: %s" % _quest_title(quest)
	)
	_play_player_feedback("coin", status_message)
	_update_inventory_panel()
	_update_npc_dialog_panel()
	_update_hud()

func _quest_log_data() -> Dictionary:
	return {
		"quests": _visible_quest_log_entries(),
		"history": _quest_history_entries(),
		"social": _social_log_entries(),
		"fish": _fish_collection_entries(),
		"forage": _forage_collection_entries(),
		"research": _water_research_log_entries(),
		"community": _community_log_entries(),
		"community_summary": _community_log_summary(),
	}

func _community_log_summary() -> Dictionary:
	var phase_two_open := _community_phase_two_unlocked()
	var completed_count := _community_phase_two_completed_count() if phase_two_open else _community_completed_bundle_count()
	var total_count := COMMUNITY_PHASE_TWO_DEFINITIONS.size() if phase_two_open else COMMUNITY_BUNDLE_DEFINITIONS.size()
	return {
		"completed": completed_count,
		"total": total_count,
		"phase_two": phase_two_open,
		"hint": _next_community_bundle_hint(),
	}

func _community_log_entries() -> Array[Dictionary]:
	if _community_phase_two_unlocked():
		return _community_phase_two_log_entries()
	var entries: Array[Dictionary] = []
	for bundle in COMMUNITY_BUNDLE_DEFINITIONS:
		var bundle_data: Dictionary = bundle
		var bundle_id := str(bundle_data.get("id", ""))
		var completed := _is_community_bundle_completed(bundle_id)
		var ready := not completed and _can_complete_community_bundle(bundle_data)
		entries.append({
			"id": bundle_id,
			"title": _community_bundle_title(bundle_data),
			"progress": _community_bundle_progress_text(bundle_data),
			"reward": _community_bundle_reward_text(bundle_data),
			"status": _community_bundle_status_text(completed, ready),
			"completed": completed,
			"ready": ready,
		})
	return entries

func _community_phase_two_log_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for goal in COMMUNITY_PHASE_TWO_DEFINITIONS:
		var goal_data: Dictionary = goal
		var goal_id := str(goal_data.get("id", ""))
		var completed := _is_community_phase_two_goal_completed(goal_id)
		var ready := not completed and _can_complete_community_phase_two_goal(goal_data)
		entries.append({
			"id": goal_id,
			"title": _community_phase_two_goal_title(goal_data),
			"progress": _community_phase_two_goal_progress_text(goal_data),
			"source_hint": _community_phase_two_goal_source_hint(goal_id),
			"reward": _community_phase_two_goal_reward_text(goal_data),
			"status": _community_bundle_status_text(completed, ready),
			"completed": completed,
			"ready": ready,
		})
	return entries

func _community_bundle_title(bundle: Dictionary) -> String:
	return BoardCommunityTextService.definition_title(bundle, language)

func _community_bundle_reward_text(bundle: Dictionary) -> String:
	return BoardCommunityTextService.definition_reward_text(bundle, language)

func _community_bundle_by_id(bundle_id: String) -> Dictionary:
	return BoardCommunityTaskService.definition_by_id(COMMUNITY_BUNDLE_DEFINITIONS, bundle_id)

func _community_bundle_status_text(completed: bool, ready: bool) -> String:
	return BoardCommunityTextService.community_status_text(completed, ready, language)

func _is_community_bundle_completed(bundle_id: String) -> bool:
	return bool(community_bundles_completed.get(bundle_id, false))

func _community_bundle_requirement_count(item_id: String) -> int:
	if item_id.begins_with("friendship:"):
		return _npc_friendship(item_id.trim_prefix("friendship:"))
	if _is_base_fish_item_id(item_id):
		return _total_fish_quality_count(item_id)
	if COOKED_ITEM_IDS.has(item_id):
		return _total_food_quality_count(item_id)
	if _is_base_animal_product_item_id(item_id):
		return _total_animal_product_quality_count(item_id)
	return _get_inventory_item_count(item_id)

func _can_complete_community_bundle(bundle: Dictionary) -> bool:
	return BoardCommunityTaskService.can_complete_definition(
		bundle,
		_is_community_bundle_completed(str(bundle.get("id", ""))),
		Callable(self, "_community_bundle_requirement_count")
	)

func _community_bundle_progress_text(bundle: Dictionary) -> String:
	return BoardCommunityTextService.definition_progress_text(
		bundle,
		language,
		Callable(self, "_community_bundle_requirement_count"),
		Callable(self, "_community_requirement_name")
	)

func _community_requirement_name(item_id: String) -> String:
	return BoardCommunityTextService.community_requirement_name(
		item_id,
		language,
		Callable(self, "_npc_name"),
		Callable(self, "_storage_item_name")
	)

func _next_ready_community_bundle() -> Dictionary:
	return BoardCommunityTaskService.next_ready_definition(COMMUNITY_BUNDLE_DEFINITIONS, Callable(self, "_can_complete_community_bundle"))

func _community_phase_two_unlocked() -> bool:
	return BoardCommunityTaskService.phase_two_unlocked(COMMUNITY_BUNDLE_DEFINITIONS, community_bundles_completed)

func _community_phase_two_goal_title(goal: Dictionary) -> String:
	return BoardCommunityTextService.definition_title(goal, language)

func _community_phase_two_goal_reward_text(goal: Dictionary) -> String:
	return BoardCommunityTextService.definition_reward_text(goal, language)

func _community_phase_two_goal_source_hint(goal_id: String) -> String:
	return BoardCommunityTextService.community_phase_two_source_hint(goal_id, language)

func _is_community_phase_two_goal_completed(goal_id: String) -> bool:
	return _has_community_unlock(_community_phase_two_goal_unlock_key(goal_id))

func _community_phase_two_goal_unlock_key(goal_id: String) -> String:
	return BoardCommunityTaskService.phase_two_goal_unlock_key(COMMUNITY_PHASE_TWO_DEFINITIONS, goal_id)

func _community_phase_two_goal_by_id(goal_id: String) -> Dictionary:
	return BoardCommunityTaskService.definition_by_id(COMMUNITY_PHASE_TWO_DEFINITIONS, goal_id)

func _can_complete_community_phase_two_goal(goal: Dictionary) -> bool:
	return _community_phase_two_unlocked() and BoardCommunityTaskService.can_complete_definition(
		goal,
		_is_community_phase_two_goal_completed(str(goal.get("id", ""))),
		Callable(self, "_community_bundle_requirement_count")
	)

func _community_phase_two_goal_progress_text(goal: Dictionary) -> String:
	return BoardCommunityTextService.definition_progress_text(
		goal,
		language,
		Callable(self, "_community_bundle_requirement_count"),
		Callable(self, "_community_requirement_name")
	)

func _next_ready_community_phase_two_goal() -> Dictionary:
	return BoardCommunityTaskService.next_ready_definition(COMMUNITY_PHASE_TWO_DEFINITIONS, Callable(self, "_can_complete_community_phase_two_goal"))

func _next_incomplete_community_phase_two_goal() -> Dictionary:
	for goal in COMMUNITY_PHASE_TWO_DEFINITIONS:
		var goal_data: Dictionary = goal
		if not _is_community_phase_two_goal_completed(str(goal_data.get("id", ""))):
			return goal_data
	return {}

func _community_phase_two_completed_count() -> int:
	return BoardCommunityTaskService.phase_two_goal_completed_map(COMMUNITY_PHASE_TWO_DEFINITIONS, community_unlocks).size()

func _community_phase_two_completed_map() -> Dictionary:
	return BoardCommunityTaskService.phase_two_goal_completed_map(COMMUNITY_PHASE_TWO_DEFINITIONS, community_unlocks)

func _next_community_bundle_hint() -> String:
	var turn_in_alert := _community_turn_in_alert_text()
	if not turn_in_alert.is_empty():
		return turn_in_alert
	var completed_count := _community_completed_bundle_count()
	if completed_count >= COMMUNITY_BUNDLE_DEFINITIONS.size():
		return BoardCommunityTextService.community_phase_two_hint(
			_next_incomplete_community_phase_two_goal(),
			_community_phase_two_completed_count(),
			COMMUNITY_PHASE_TWO_DEFINITIONS.size(),
			language
		)
	return BoardCommunityTextService.community_collection_hint(language)

func _community_turn_in_alert_text() -> String:
	return BoardCommunityTextService.community_turn_in_alert_text(
		_next_ready_community_phase_two_goal(),
		_next_ready_community_bundle(),
		language
	)

func _community_completed_bundle_count() -> int:
	return BoardCommunityTaskService.completed_definition_count(COMMUNITY_BUNDLE_DEFINITIONS, community_bundles_completed)

func _community_restoration_summary_text() -> String:
	var phase_two := _community_phase_two_unlocked()
	return BoardCommunityTextService.community_restoration_summary(
		phase_two,
		_community_phase_two_completed_count() if phase_two else _community_completed_bundle_count(),
		COMMUNITY_PHASE_TWO_DEFINITIONS.size() if phase_two else COMMUNITY_BUNDLE_DEFINITIONS.size(),
		language
	)

func _try_show_community_hall_entry_feedback() -> void:
	if current_interior_room != INTERIOR_COMMUNITY_HALL_ID:
		return
	var phase_two_count := _community_phase_two_completed_count()
	if phase_two_count > 0:
		var phase_two_event_id := "community_hall_entry_phase2_%d" % phase_two_count
		if not bool(npc_seen_events.get(phase_two_event_id, false)):
			npc_seen_events[phase_two_event_id] = true
			_save_game(false)
			status_message = _community_hall_phase_two_entry_feedback_text(phase_two_count)
			_play_player_feedback("save", status_message)
			return
	var milestone := _community_hall_restoration_milestone()
	if milestone <= 0:
		return
	var event_id := "community_hall_entry_milestone_%d" % milestone
	if bool(npc_seen_events.get(event_id, false)):
		return
	npc_seen_events[event_id] = true
	_save_game(false)
	status_message = _community_hall_entry_feedback_text(milestone)
	_play_player_feedback("save", status_message)

func _community_hall_entry_feedback_text(milestone: int) -> String:
	return BoardCommunityTextService.community_hall_entry_feedback(milestone, _community_restoration_summary_text(), language)

func _community_hall_phase_two_entry_feedback_text(completed_count: int) -> String:
	return BoardCommunityTextService.community_hall_phase_two_entry_feedback(completed_count, language)

func _community_hall_display_name(bundle_id: String) -> String:
	return BoardCommunityTextService.community_hall_display_name(bundle_id, language)

func _community_hall_display_description(bundle_id: String) -> String:
	var description := BoardCommunityTextService.community_hall_display_description(
		bundle_id,
		_is_community_bundle_completed(bundle_id),
		{
			"phase2_greenhouse_exports": _has_community_unlock("phase2_greenhouse_exports"),
			"advanced_greenhouse": _greenhouse_advanced_unlocked(),
			"phase2_deep_mine": _has_community_unlock("phase2_deep_mine"),
			"phase2_rare_fish": _has_community_unlock("phase2_rare_fish"),
			"phase2_premium_animals": _has_community_unlock("phase2_premium_animals"),
		},
		_community_restoration_summary_text(),
		language
	)
	if bundle_id == "minerals" and bool(outdoor_secret_events.get(OutdoorDiscoveryService.FOREST_CAVE_ORIN_BRIEFED, false)):
		description += _text(" 奥林的壁画拓片记录了旧桥与地下水线，蓝色线条标出洞穴夹层的雨后水路。", " Orin's mural rubbing records the old bridge and underground waterline; the blue line marks the post-rain route through the cave alcove.")
	return description

func _community_hall_display_status_text(bundle_id: String) -> String:
	var bundle := _community_bundle_by_id(bundle_id)
	if bundle.is_empty():
		return _community_restoration_summary_text()
	var completed := _is_community_bundle_completed(bundle_id)
	var phase_two_goal := _community_phase_two_goal_for_bundle(bundle_id)
	if completed and _community_phase_two_unlocked() and not phase_two_goal.is_empty():
		var goal_id := str(phase_two_goal.get("id", ""))
		var phase_two_completed := _is_community_phase_two_goal_completed(goal_id)
		var phase_two_ready := not phase_two_completed and _can_complete_community_phase_two_goal(phase_two_goal)
		return BoardCommunityTextService.community_hall_display_status([
			_community_bundle_status_text(phase_two_completed, phase_two_ready),
			_community_phase_two_goal_progress_text(phase_two_goal),
			_community_phase_two_goal_source_hint(goal_id),
			_community_phase_two_goal_reward_text(phase_two_goal),
		])
	var ready := not completed and _can_complete_community_bundle(bundle)
	return BoardCommunityTextService.community_hall_display_status([
		_community_bundle_status_text(completed, ready),
		_community_bundle_progress_text(bundle),
		_community_bundle_reward_text(bundle),
	])

func _community_phase_two_goal_for_bundle(bundle_id: String) -> Dictionary:
	var goal_id := ""
	match bundle_id:
		"agriculture":
			goal_id = "greenhouse_exports"
		"minerals":
			goal_id = "deep_mine_samples"
		"fish":
			goal_id = "rare_fish_records"
		"animals":
			goal_id = "premium_animal_goods"
	if goal_id.is_empty():
		return {}
	for goal in COMMUNITY_PHASE_TWO_DEFINITIONS:
		var goal_data: Dictionary = goal
		if str(goal_data.get("id", "")) == goal_id:
			return goal_data
	return {}

func _use_community_hall_display(cell: Vector2i) -> void:
	var bundle_id := ""
	if interior_map.has_method("community_hall_bundle_id_for_cell"):
		bundle_id = str(interior_map.community_hall_bundle_id_for_cell(cell))
	if bundle_id.is_empty():
		return
	status_message = "%s：%s" % [_community_hall_display_name(bundle_id), _community_hall_display_description(bundle_id)]
	_play_player_feedback("save", status_message)
	_update_hud()

func _social_log_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for npc_id in NPC_DEFINITIONS.keys():
		var npc_id_string := str(npc_id)
		entries.append({
			"id": npc_id_string,
			"name": _npc_name(npc_id_string),
			"birthday": _npc_birthday_date_text(npc_id_string),
			"friendship": _npc_friendship(npc_id_string),
			"level": _npc_friendship_level_name(npc_id_string),
			"last_gift": _npc_last_gift_text(npc_id_string),
			"known_gifts": _npc_known_gifts_text(npc_id_string),
		})
	return entries

func _current_mira_quest() -> Dictionary:
	return _current_npc_quest("mira")

func _current_npc_quest(npc_id: String) -> Dictionary:
	for quest in QUEST_DEFINITIONS:
		var quest_data: Dictionary = quest
		if str(quest_data.get("giver", "")) == npc_id and _is_quest_available(quest_data) and not _is_quest_completed(str(quest_data.get("id", ""))):
			return quest_data
	return {}

func _last_completed_mira_quest() -> Dictionary:
	return _last_completed_npc_quest("mira")

func _last_completed_npc_quest(npc_id: String) -> Dictionary:
	for index in range(QUEST_DEFINITIONS.size() - 1, -1, -1):
		var quest: Dictionary = QUEST_DEFINITIONS[index]
		if str(quest.get("giver", "")) == npc_id and _is_quest_completed(str(quest.get("id", ""))):
			return quest
	return {}

func _visible_quest_log_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for quest in QUEST_DEFINITIONS:
		var quest_data: Dictionary = quest
		if _is_quest_available(quest_data) or _is_quest_completed(str(quest_data.get("id", ""))):
			entries.append(_quest_log_entry(quest_data))
	if not board_quest.is_empty():
		entries.append(_board_quest_log_entry())
	return entries

func _quest_history_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var combined_history: Array[Dictionary] = []
	for entry in quest_history:
		combined_history.append(entry)
	for entry in mine_run_history:
		combined_history.append(entry)
	combined_history.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("sort_tick", int(a.get("day", 0)) * 10000)) > int(b.get("sort_tick", int(b.get("day", 0)) * 10000))
	)
	for entry in combined_history:
		entries.append({
			"id": str(entry.get("id", "")),
			"type": str(entry.get("type", "quest")),
			"title": str(entry.get("title_zh" if language == "zh" else "title_en", "")),
			"giver": str(entry.get("giver_zh" if language == "zh" else "giver_en", "")),
			"day": int(entry.get("day", 0)),
			"reward": str(entry.get("reward_zh" if language == "zh" else "reward_en", "")),
			"status": str(entry.get("status_zh" if language == "zh" else "status_en", _text("已完成", "Completed"))),
		})
		if entries.size() >= QUEST_HISTORY_LIMIT:
			break
	return entries

func _ensure_daily_board_quest() -> void:
	if board_quest_day == current_day and not board_quest_options.is_empty():
		return
	_refresh_daily_board_quest()

func _refresh_daily_board_quest() -> void:
	board_quest_options = _generate_board_quest_options_for_day(current_day)
	board_selected_quest_id = ""
	board_quest = {}
	board_quest_day = current_day
	board_quest_completed = false
	farm_ground.set_bulletin_board_completed(false)

func _show_new_board_quest_feedback() -> void:
	if board_quest_options.is_empty():
		return
	_play_cell_feedback("action", FarmGround.BULLETIN_BOARD_CELL, _text("新委托可选 x%d" % board_quest_options.size(), "%d commissions available" % board_quest_options.size()))
	_play_player_feedback("action", _text("公告板有新的可选委托", "New commissions on the board"))

func _has_unfinished_board_quest() -> bool:
	return not board_quest.is_empty() and not board_quest_completed and not board_selected_quest_id.is_empty()

func _expire_unfinished_board_quest() -> String:
	if not _has_unfinished_board_quest():
		return ""

	var expired_title := _board_quest_title_for(board_quest)
	_record_board_quest_expired_history(board_quest)
	_reset_board_completion_streak()
	_play_cell_feedback("error", FarmGround.BULLETIN_BOARD_CELL, _text("委托过期", "Commission expired"))
	return expired_title

func _apply_board_progress_rewards(rewards: Dictionary) -> void:
	var previous_level := _board_reputation_level()
	board_total_completed += 1
	board_completion_streak += 1
	board_reputation += BOARD_REPUTATION_PER_COMPLETION
	rewards["board_reputation"] = BOARD_REPUTATION_PER_COMPLETION
	rewards["board_streak"] = board_completion_streak

	var bonus_rewards := _board_streak_bonus_rewards(board_completion_streak)
	for reward_id in bonus_rewards.keys():
		var amount := int(bonus_rewards[reward_id])
		rewards[reward_id] = int(rewards.get(reward_id, 0)) + amount
	_apply_reward_items(bonus_rewards)

	var next_level := _board_reputation_level()
	if next_level > previous_level:
		_play_cell_feedback("coin", FarmGround.BULLETIN_BOARD_CELL, _text("声望等级 %d" % next_level, "Reputation Lv.%d" % next_level))

func _reset_board_completion_streak() -> void:
	if board_completion_streak <= 0:
		return
	board_completion_streak = 0

func _board_streak_bonus_rewards(streak: int) -> Dictionary:
	var rewards := {}
	if streak >= 3:
		rewards["gold"] = 20 + (streak - 3) * 5
	if streak >= 5:
		rewards[_seed_item_id("potato")] = 1
	if streak >= 7 and _board_reputation_level() >= 3:
		rewards[_seed_item_id("strawberry")] = 1
	return rewards

func _board_quest_generation_state() -> Dictionary:
	var crop_item_to_seed := {}
	var crop_item_ids: Array[String] = []
	for crop_id in CROP_ORDER:
		var crop_item_id := _crop_item_id(crop_id)
		if crop_item_id.is_empty():
			continue
		crop_item_ids.append(crop_item_id)
		crop_item_to_seed[crop_item_id] = _seed_item_id(crop_id)
	return {
		"active_save_slot": active_save_slot,
		"season_index": _get_season_index(),
		"reputation_points": board_reputation,
		"reputation_thresholds": BOARD_REPUTATION_LEVEL_THRESHOLDS,
		"classifier_sets": {
			"crop_item_ids": crop_item_ids,
			"base_fish_item_ids": FISH_ITEM_IDS,
			"crab_pot_item_ids": CRAB_POT_CATCH_ITEM_IDS,
			"forage_item_ids": FORAGE_ITEM_IDS,
		},
		"crop_item_to_seed": crop_item_to_seed,
		"default_seed_item_id": _seed_item_id(CROP_ORDER[0]),
		"strawberry_seed_item_id": _seed_item_id("strawberry"),
		"fish_bait_id": FISH_BAIT,
		"greenhouse_advanced": _greenhouse_advanced_unlocked(),
		"greenhouse_rare_crop_item_id": _crop_item_id(GREENHOUSE_RARE_CROP_ID),
		"greenhouse_rare_seed_item_id": _seed_item_id(GREENHOUSE_RARE_CROP_ID),
		"unlocked_recipes": {
			"berry_tart": _is_cooking_recipe_unlocked("berry_tart"),
			"starfruit_pie": _is_cooking_recipe_unlocked("starfruit_pie"),
			"rain_trout_soup": _is_cooking_recipe_unlocked("rain_trout_soup"),
		},
	}

func _generate_board_quest_for_day(day: int) -> Dictionary:
	if BOARD_QUEST_TEMPLATES.is_empty():
		return {}

	var season_index := _get_season_index()
	var seed_value := day * 73471 + active_save_slot * 9187 + season_index * 3671
	var index := absi(seed_value) % BOARD_QUEST_TEMPLATES.size()
	return _generate_board_quest_from_template(day, BOARD_QUEST_TEMPLATES[index], 0)

func _generate_board_quest_options_for_day(day: int) -> Array[Dictionary]:
	var options := BoardCommunityTaskService.generate_board_quest_options_for_day(
		day,
		BOARD_QUEST_TEMPLATES,
		_board_quest_generation_state(),
		Callable(self, "_is_board_quest_template_available"),
		Callable(self, "_route_reward_board_template_for_today")
	)
	BoardCommunityTaskService.add_cave_commission_for_day(
		options,
		day,
		BoardCommunityTaskService.board_option_count(board_reputation, BOARD_REPUTATION_LEVEL_THRESHOLDS),
		_board_quest_generation_state(),
		_cave_board_template_for_today(day)
	)
	return options
	# 每天稳定抽取候选，读档不会改变候选列表；声望提高后会解锁第 4 个候选。
func _is_board_quest_template_available(template: Dictionary) -> bool:
	if bool(template.get("requires_advanced_greenhouse", false)) and not _greenhouse_advanced_unlocked():
		return false
	if template.has("season") and int(template.get("season", -1)) != _get_season_index():
		return false
	if template.has("weather") and str(template.get("weather", "")) != current_weather:
		return false
	if template.has("route_reward") and not _is_route_reward_board_template_available(str(template.get("route_reward", ""))):
		return false
	if bool(template.get("requires_cave_alcove", false)) and not bool(outdoor_secret_events.get(OutdoorDiscoveryService.FOREST_CAVE_ALCOVE_UNLOCKED, false)):
		return false
	var required_station := str(template.get("requires_artisan_station", ""))
	if not required_station.is_empty() and not _is_artisan_station_unlocked(required_station):
		return false
	if bool(template.get("cave_commission", false)) and (current_day <= 0 or current_day % 7 != 4):
		return false
	return true

func _cave_board_template_for_today(day: int) -> Dictionary:
	return BoardCommunityTaskService.cave_commission_template_for_day(
		day,
		active_save_slot,
		BOARD_QUEST_TEMPLATES,
		bool(outdoor_secret_events.get(OutdoorDiscoveryService.FOREST_CAVE_ALCOVE_UNLOCKED, false)),
		Callable(self, "_is_board_quest_template_available")
	)

func _maybe_add_route_reward_board_quest(options: Array[Dictionary], day: int, option_count: int) -> void:
	var template := _route_reward_board_template_for_today(day)
	if template.is_empty():
		return
	var template_id := str(template.get("id", ""))
	for option in options:
		if str(option.get("template_id", option.get("source_template_id", ""))) == template_id or str(option.get("id", "")).ends_with("_%s" % template_id):
			return
	var quest := _generate_board_quest_from_template(day, template, max(options.size(), 0))
	quest["route_reward_commission"] = true
	if options.size() < option_count:
		options.append(quest)
		return
	if options.is_empty():
		options.append(quest)
		return
	quest["option_index"] = options.size() - 1
	quest["id"] = "board_%d_%d_%s" % [day, int(quest.get("option_index", 0)), template_id]
	options[options.size() - 1] = quest

func _route_reward_board_template_for_today(day: int) -> Dictionary:
	return BoardCommunityTaskService.route_reward_template_for_day(
		day,
		active_save_slot,
		BOARD_QUEST_TEMPLATES,
		Callable(self, "_is_board_quest_template_available"),
		Callable(self, "_is_route_reward_board_commission_day")
	)
	var candidates: Array[Dictionary] = []
	if _is_route_reward_board_commission_day("forest_lookout", day):
		candidates.append(_board_quest_template_by_id("route_lookout_flower_request"))
	if _is_route_reward_board_commission_day("beach_tide_end", day):
		candidates.append(_board_quest_template_by_id("route_tide_sea_glass_request"))
	if _is_route_reward_board_commission_day("forest_bridge", day):
		candidates.append(_board_quest_template_by_id("route_bridge_herb_request"))
	var available: Array[Dictionary] = []
	for candidate in candidates:
		if candidate.is_empty():
			continue
		if _is_board_quest_template_available(candidate):
			available.append(candidate)
	if available.is_empty():
		return {}
	return available[absi(day + active_save_slot * 11) % available.size()]

func _is_route_reward_board_commission_day(route_id: String, day: int) -> bool:
	return BoardCommunityTaskService.is_route_reward_board_commission_day(route_id, day, _is_route_reward_board_template_available(route_id))
	match route_id:
		"forest_bridge":
			return _is_route_reward_board_template_available(route_id) and day % 6 == 3
		"forest_lookout":
			return _is_route_reward_board_template_available(route_id) and day % 10 == 5
		"beach_tide_end":
			return _is_route_reward_board_template_available(route_id) and day % 4 == 1
		_:
			return false

func _board_quest_template_by_id(template_id: String) -> Dictionary:
	return BoardCommunityTaskService.definition_by_id(BOARD_QUEST_TEMPLATES, template_id)
	for raw_template in BOARD_QUEST_TEMPLATES:
		var template: Dictionary = raw_template
		if str(template.get("id", "")) == template_id:
			return template
	return {}

func _is_route_reward_board_template_available(route_id: String) -> bool:
	match route_id:
		"forest_bridge":
			return current_day % 3 == 0
		"forest_lookout":
			return _get_season_index() == 0 and current_day % 5 == 0
		"beach_tide_end":
			return _get_season_index() == 3 and current_day % 2 == 1
		_:
			return false

func _generate_board_quest_from_template(day: int, template: Dictionary, option_index: int) -> Dictionary:
	return BoardCommunityTaskService.generate_board_quest_from_template(day, template, option_index, _board_quest_generation_state())
	var quest := template.duplicate(true)
	var difficulty_level := _board_quest_difficulty_level(day)
	quest["requires"] = _scaled_board_requirements(template.get("requires", {}), difficulty_level, int(template.get("amount_growth", 0)))
	var base_rewards := _scaled_board_rewards(template.get("rewards", {}), difficulty_level, int(template.get("gold_growth", 0)), int(template.get("friendship_growth_every", 0)))
	quest["rewards"] = _apply_board_quest_reward_preference(base_rewards, quest, difficulty_level)
	quest["id"] = "board_%d_%d_%s" % [day, option_index, str(template.get("id", "daily"))]
	quest["giver"] = "bulletin_board"
	quest["day"] = day
	quest["option_index"] = option_index
	quest["template_id"] = str(template.get("id", ""))
	quest["difficulty_level"] = difficulty_level
	return quest

func _board_quest_difficulty_level(day: int) -> int:
	return BoardCommunityTaskService.board_difficulty_level(day, board_reputation, BOARD_REPUTATION_LEVEL_THRESHOLDS)
	# 每 7 天提高一档，第一周保持基础委托，避免开局压力过大。
	return maxi(floori(float(day - 1) / 7.0), 0) + maxi(_board_reputation_level() - 1, 0)

func _scaled_board_requirements(raw_requirements: Variant, difficulty_level: int, amount_growth: int) -> Dictionary:
	return BoardCommunityTaskService.scaled_board_requirements(raw_requirements, difficulty_level, amount_growth)
	var requirements := {}
	if typeof(raw_requirements) != TYPE_DICTIONARY:
		return requirements

	var requirement_data: Dictionary = raw_requirements
	for item_id in requirement_data.keys():
		var base_amount := int(requirement_data[item_id])
		requirements[str(item_id)] = maxi(base_amount + difficulty_level * amount_growth, 1)
	return requirements

func _scaled_board_rewards(raw_rewards: Variant, difficulty_level: int, gold_growth: int, friendship_growth_every: int) -> Dictionary:
	return BoardCommunityTaskService.scaled_board_rewards(raw_rewards, difficulty_level, gold_growth, friendship_growth_every)
	var rewards := {}
	if typeof(raw_rewards) != TYPE_DICTIONARY:
		return rewards

	var reward_data: Dictionary = raw_rewards
	for reward_id in reward_data.keys():
		var key := str(reward_id)
		var base_amount := int(reward_data[reward_id])
		if key == "gold":
			rewards[key] = base_amount + difficulty_level * gold_growth
		elif key == "friendship" and friendship_growth_every > 0:
			rewards[key] = base_amount + floori(float(difficulty_level) / float(friendship_growth_every))
		else:
			rewards[key] = base_amount
	return rewards

# 不同公告板类型使用不同奖励偏好。
func _apply_board_quest_reward_preference(base_rewards: Dictionary, quest: Dictionary, difficulty_level: int) -> Dictionary:
	var state := _board_quest_generation_state()
	state["type_key"] = _board_quest_type_key_for(quest)
	return BoardCommunityTaskService.apply_board_quest_reward_preference(base_rewards, quest, difficulty_level, state)
	var rewards := base_rewards.duplicate(true)
	var type_key := _board_quest_type_key_for(quest)
	var reputation_level := _board_reputation_level()
	match type_key:
		"wood", "stone", "resource":
			rewards["gold"] = int(round(float(int(rewards.get("gold", 0))) * 1.20)) + 5 * difficulty_level + 8 * (reputation_level - 1)
		"forage":
			rewards["gold"] = int(round(float(int(rewards.get("gold", 0))) * 1.12)) + 6 * difficulty_level + 8 * (reputation_level - 1)
			rewards["friendship"] = int(rewards.get("friendship", 0)) + floori(float(difficulty_level) / 3.0)
		"crop":
			rewards["friendship"] = int(rewards.get("friendship", 0)) + 1 + floori(float(difficulty_level) / 2.0) + maxi(reputation_level - 2, 0)
			_add_board_quest_seed_reward(rewards, quest, 1 + difficulty_level)
		"fish", "aquatic":
			rewards["gold"] = int(round(float(int(rewards.get("gold", 0))) * 1.10)) + 6 * difficulty_level + 8 * (reputation_level - 1)
			rewards["friendship"] = int(rewards.get("friendship", 0)) + floori(float(difficulty_level) / 3.0)
			rewards[FISH_BAIT] = int(rewards.get(FISH_BAIT, 0)) + 1 + floori(float(difficulty_level) / 2.0)
		"mixed":
			rewards["gold"] = int(round(float(int(rewards.get("gold", 0))) * 1.15)) + 8 * difficulty_level + 10 * (reputation_level - 1)
			rewards["friendship"] = int(rewards.get("friendship", 0)) + 1 + floori(float(difficulty_level) / 2.0) + maxi(reputation_level - 2, 0)
			_add_board_quest_seed_reward(rewards, quest, 1 + ceili(float(difficulty_level) / 2.0))
	if reputation_level >= 3 and ["crop", "mixed"].has(type_key):
		rewards[_seed_item_id("strawberry")] = int(rewards.get(_seed_item_id("strawberry"), 0)) + 1
		if not _is_cooking_recipe_unlocked("berry_tart"):
			rewards["recipe:berry_tart"] = 1
	if _greenhouse_advanced_unlocked() and _board_quest_requires_item(quest, _crop_item_id(GREENHOUSE_RARE_CROP_ID)):
		rewards[_seed_item_id(GREENHOUSE_RARE_CROP_ID)] = int(rewards.get(_seed_item_id(GREENHOUSE_RARE_CROP_ID), 0)) + 1
		if not _is_cooking_recipe_unlocked("starfruit_pie"):
			rewards["recipe:starfruit_pie"] = 1
	if reputation_level >= 3 and type_key == "fish" and not _is_cooking_recipe_unlocked("rain_trout_soup"):
		rewards["recipe:rain_trout_soup"] = 1
	return rewards

func _board_quest_requires_item(quest: Dictionary, item_id: String) -> bool:
	var requirements: Dictionary = quest.get("requires", {})
	return requirements.has(item_id)

func _add_board_quest_seed_reward(rewards: Dictionary, quest: Dictionary, amount: int) -> void:
	var seed_item_id := _preferred_seed_reward_for_board_quest(quest)
	if seed_item_id.is_empty() or amount <= 0:
		return
	rewards[seed_item_id] = int(rewards.get(seed_item_id, 0)) + amount

func _preferred_seed_reward_for_board_quest(quest: Dictionary) -> String:
	var requirements: Dictionary = quest.get("requires", {})
	for item_id in requirements.keys():
		var crop_id := _crop_id_for_crop_item(str(item_id))
		if not crop_id.is_empty():
			return _seed_item_id(crop_id)
	return _seed_item_id(CROP_ORDER[0])

func _board_reputation_level() -> int:
	return _board_reputation_level_for_points(board_reputation)

func _board_reputation_level_for_points(points: int) -> int:
	return BoardCommunityTaskService.reputation_level_for_points(points, BOARD_REPUTATION_LEVEL_THRESHOLDS)
	var level := 1
	for index in range(BOARD_REPUTATION_LEVEL_THRESHOLDS.size()):
		if points >= int(BOARD_REPUTATION_LEVEL_THRESHOLDS[index]):
			level = index + 1
	return level

func _board_reputation_next_threshold() -> int:
	return BoardCommunityTaskService.reputation_next_threshold(board_reputation, BOARD_REPUTATION_LEVEL_THRESHOLDS)
	var level := _board_reputation_level()
	if level >= BOARD_REPUTATION_LEVEL_THRESHOLDS.size():
		return -1
	return int(BOARD_REPUTATION_LEVEL_THRESHOLDS[level])

func _board_quest_option_count() -> int:
	return BoardCommunityTaskService.board_option_count(board_reputation, BOARD_REPUTATION_LEVEL_THRESHOLDS)
	return 4 if _board_reputation_level() >= 2 else 3

func _board_reputation_summary_text() -> String:
	return BoardCommunityTextService.board_reputation_summary(
		_board_reputation_level(),
		board_reputation,
		_board_reputation_next_threshold(),
		board_completion_streak,
		language
	)

func _board_next_unlock_text() -> String:
	return BoardCommunityTextService.board_next_unlock_text(_board_reputation_level(), language)

func _board_streak_preview_text() -> String:
	return BoardCommunityTextService.board_streak_preview_text(board_completion_streak, language)

func _bulletin_board_data() -> Dictionary:
	_ensure_daily_board_quest()
	if board_quest_options.is_empty():
		return {
			"has_quest": false,
			"day_label": BoardCommunityTextService.board_day_label(current_day, false, language),
			"reputation": _board_reputation_summary_text(),
			"next_unlock": _board_next_unlock_text(),
			"streak_preview": _board_streak_preview_text(),
			"options": [],
		}
	return {
		"has_quest": true,
		"day_label": BoardCommunityTextService.board_day_label(current_day, true, language),
		"reputation": _board_reputation_summary_text(),
		"next_unlock": _board_next_unlock_text(),
		"streak_preview": _board_streak_preview_text(),
		"options": _board_quest_option_entries(),
		"selected_quest_id": board_selected_quest_id,
		"status": BoardCommunityTextService.board_status_text(board_quest_completed, language),
		"deadline": _board_quest_deadline_text(),
		"completed": board_quest_completed,
		"can_submit": _can_complete_board_quest() or not _community_phase_two_confirm_data().is_empty(),
		"hall_confirm": _community_phase_two_confirm_data(),
	}

func _board_quest_option_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for option in board_quest_options:
		var quest: Dictionary = option
		entries.append({
			"id": str(quest.get("id", "")),
			"title": _board_quest_title_for(quest),
			"description": _board_quest_description_for(quest),
			"progress": _board_quest_progress_text_for(quest),
			"reward": _board_quest_reward_text_for(quest),
			"deadline": _board_quest_deadline_text(),
			"type_label": _board_quest_type_label_for(quest),
			"type_key": _board_quest_type_key_for(quest),
			"gold_reward": int(quest.get("rewards", {}).get("gold", 0)),
			"friendship_reward": int(quest.get("rewards", {}).get("friendship", 0)),
			"item_reward_count": _board_quest_item_reward_count(quest),
			"detail_lines": _board_quest_detail_lines_for(quest),
			"recommend_key": _board_quest_recommendation_key_for(quest),
			"recommend_label": _board_quest_recommendation_label_for(quest),
			"recommend_detail": _board_quest_recommendation_detail_for(quest),
		})
	return entries

func _board_quest_log_entry() -> Dictionary:
	return {
		"id": str(board_quest.get("id", "")),
		"title": BoardCommunityTextService.board_log_title(_board_quest_title(), language),
		"giver": BoardCommunityTextService.board_log_giver(language),
		"description": _board_quest_description(),
		"progress": _board_quest_progress_text(),
		"reward": _board_quest_reward_text(),
		"status": BoardCommunityTextService.board_status_text(board_quest_completed, language),
		"deadline": _board_quest_deadline_text(),
		"type_label": _board_quest_type_label_for(board_quest),
		"type_key": _board_quest_type_key_for(board_quest),
		"completed": board_quest_completed,
	}

func _board_quest_deadline_text() -> String:
	return BoardCommunityTextService.board_deadline_text(board_quest_completed, language)

# 根据需求物品生成公告板类型标签。
func _board_quest_type_label_for(quest: Dictionary) -> String:
	return BoardCommunityTextService.board_type_label(_board_quest_type_key_for(quest), language)

# 类型 key 保持语言无关，方便 UI 复用颜色规则。
func _board_quest_type_key_for(quest: Dictionary) -> String:
	return BoardCommunityTaskService.board_quest_type_key(quest, _board_quest_generation_state().get("classifier_sets", {}))
	var requirements: Dictionary = quest.get("requires", {})
	var has_wood := false
	var has_stone := false
	var has_fiber := false
	var has_crop := false
	var has_fish := false
	var has_aquatic := false
	var has_forage := false
	for item_id in requirements.keys():
		match str(item_id):
			"wood":
				has_wood = true
			"stone":
				has_stone = true
			"fiber":
				has_fiber = true
			_:
				if not _crop_id_for_crop_item(str(item_id)).is_empty():
					has_crop = true
				elif _is_base_fish_item_id(str(item_id)):
					has_fish = true
				elif _is_crab_pot_catch_item(str(item_id)):
					has_aquatic = true
				elif _is_forage_item(str(item_id)):
					has_forage = true

	var resource_type_count := int(has_wood) + int(has_stone) + int(has_fiber)
	var major_type_count := int(has_crop) + int(has_fish) + int(has_aquatic) + int(has_forage) + (1 if resource_type_count > 0 else 0)
	if major_type_count > 1:
		return "mixed"
	if has_crop:
		return "crop"
	if has_fish:
		return "fish"
	if has_aquatic:
		return "aquatic"
	if has_forage:
		return "forage"
	if resource_type_count > 1:
		return "resource"
	if has_wood:
		return "wood"
	if has_stone:
		return "stone"
	if has_fiber:
		return "resource"
	return "task"

func _can_complete_board_quest() -> bool:
	if board_quest.is_empty() or board_quest_completed:
		return false
	var requirements: Dictionary = board_quest.get("requires", {})
	for item_id in requirements.keys():
		if _inventory_count_for_requirement(str(item_id)) < int(requirements[item_id]):
			return false
	return true

func _inventory_count_for_requirement(item_id: String) -> int:
	# 委托显示和提交使用同一套统计，鱼类按鱼种合并普通/银星/金星数量。
	if _is_base_fish_item_id(item_id):
		return _total_fish_quality_count(item_id)
	return _get_inventory_item_count(item_id)

func _remove_requirement_item(item_id: String, amount: int) -> bool:
	if _is_base_fish_item_id(item_id):
		if _total_fish_quality_count(item_id) < amount:
			return false
		_remove_fish_ingredients(item_id, amount)
		return true
	return _remove_inventory_item(item_id, amount)

func _find_board_quest_option(quest_id: String) -> Dictionary:
	for option in board_quest_options:
		var quest: Dictionary = option
		if str(quest.get("id", "")) == quest_id:
			return quest
	return {}

func _board_quest_title() -> String:
	return BoardCommunityTextService.board_quest_title(board_quest, language)

func _board_quest_description() -> String:
	return BoardCommunityTextService.board_quest_description(
		board_quest,
		board_quest_completed,
		language,
		Callable(self, "_storage_item_name")
	)

func _board_quest_progress_text() -> String:
	return BoardCommunityTextService.board_quest_progress(
		board_quest,
		board_quest_completed,
		language,
		Callable(self, "_inventory_count_for_requirement"),
		Callable(self, "_storage_item_name")
	)

func _board_quest_reward_text() -> String:
	if board_quest.is_empty():
		return ""
	return BoardCommunityTextService.board_reward_text(_board_quest_reward_parts(board_quest.get("rewards", {})), language)

func _board_quest_title_for(quest: Dictionary) -> String:
	return BoardCommunityTextService.board_quest_title(quest, language)

func _board_quest_description_for(quest: Dictionary) -> String:
	return BoardCommunityTextService.board_quest_description(
		quest,
		false,
		language,
		Callable(self, "_storage_item_name")
	)

func _board_quest_progress_text_for(quest: Dictionary) -> String:
	return BoardCommunityTextService.board_quest_progress(
		quest,
		board_quest_completed and str(quest.get("id", "")) == board_selected_quest_id,
		language,
		Callable(self, "_inventory_count_for_requirement"),
		Callable(self, "_storage_item_name")
	)

func _board_quest_reward_text_for(quest: Dictionary) -> String:
	if quest.is_empty():
		return ""
	return BoardCommunityTextService.board_reward_text(_board_quest_reward_parts(quest.get("rewards", {})), language)

func _board_quest_reward_parts(raw_rewards: Variant) -> Array[String]:
	return BoardCommunityTextService.board_reward_parts(
		raw_rewards,
		language,
		Callable(self, "_storage_item_name"),
		Callable(self, "_is_recipe_reward_id"),
		Callable(self, "_recipe_reward_text"),
		Callable(self, "_is_non_item_reward_id")
	)

func _board_quest_item_reward_count(quest: Dictionary) -> int:
	var rewards: Dictionary = quest.get("rewards", {})
	var count := 0
	for item_id in rewards.keys():
		var reward_item_id := str(item_id)
		if _is_non_item_reward_id(reward_item_id):
			continue
		count += int(rewards[item_id])
	return count

func _board_quest_detail_lines_for(quest: Dictionary) -> Array[String]:
	return BoardCommunityTextService.board_detail_lines(
		_board_quest_requirement_summary(quest),
		_board_quest_reward_parts(quest.get("rewards", {})),
		_board_quest_recommendation_detail_for(quest),
		_board_completion_preview_text(),
		_board_streak_bonus_preview_text(),
		language
	)

func _board_quest_requirement_summary(quest: Dictionary) -> String:
	return BoardCommunityTextService.board_requirement_summary(quest, Callable(self, "_storage_item_name"))

func _board_quest_recommendation_key_for(quest: Dictionary) -> String:
	return BoardCommunityTextService.board_recommendation_key(quest, Callable(self, "_inventory_count_for_requirement"))

func _board_quest_recommendation_label_for(quest: Dictionary) -> String:
	return BoardCommunityTextService.board_recommendation_label(_board_quest_recommendation_key_for(quest), language)

func _board_quest_recommendation_detail_for(quest: Dictionary) -> String:
	return BoardCommunityTextService.board_recommendation_detail(
		quest,
		language,
		Callable(self, "_inventory_count_for_requirement"),
		Callable(self, "_storage_item_name")
	)

func _board_completion_preview_text() -> String:
	var next_reputation := board_reputation + BOARD_REPUTATION_PER_COMPLETION
	var current_level := _board_reputation_level()
	var next_level := _board_reputation_level_for_points(next_reputation)
	return BoardCommunityTextService.board_completion_preview(
		BOARD_REPUTATION_PER_COMPLETION,
		current_level,
		next_level,
		board_completion_streak + 1,
		language
	)

func _board_streak_bonus_preview_text() -> String:
	var next_streak := board_completion_streak + 1
	var bonus_rewards := _board_streak_bonus_rewards(next_streak)
	return BoardCommunityTextService.board_streak_bonus_preview(_board_quest_reward_parts(bonus_rewards), language)

func _reward_summary_lines(rewards: Dictionary, friendship_npc_id := "mira") -> Array[String]:
	var lines: Array[String] = []
	if int(rewards.get("gold", 0)) > 0:
		lines.append(_text("+%d 金币" % int(rewards.get("gold", 0)), "+%d Gold" % int(rewards.get("gold", 0))))
	if int(rewards.get("friendship", 0)) > 0:
		lines.append(_text("%s好感 +%d" % [_npc_name_for_language(friendship_npc_id, "zh"), int(rewards.get("friendship", 0))], "%s friendship +%d" % [_npc_name_for_language(friendship_npc_id, "en"), int(rewards.get("friendship", 0))]))
	if int(rewards.get("board_reputation", 0)) > 0:
		lines.append(_text("公告板声望 +%d" % int(rewards.get("board_reputation", 0)), "Board reputation +%d" % int(rewards.get("board_reputation", 0))))
	if int(rewards.get("board_streak", 0)) > 0:
		lines.append(_text("连续完成 %d 天" % int(rewards.get("board_streak", 0)), "%d-day board streak" % int(rewards.get("board_streak", 0))))
	for item_id in rewards.keys():
		var reward_item_id := str(item_id)
		if _is_community_unlock_reward_id(reward_item_id):
			lines.append("+%s" % _community_unlock_reward_text(_community_unlock_key_from_reward_id(reward_item_id), language))
			continue
		if _is_recipe_reward_id(reward_item_id):
			lines.append("+%s" % _recipe_reward_text(reward_item_id))
			continue
		if _is_water_research_reward_id(reward_item_id):
			lines.append("+%s" % _water_research_reward_text(reward_item_id))
			continue
		if _is_non_item_reward_id(reward_item_id):
			continue
		var amount := int(rewards[item_id])
		if amount > 0:
			lines.append("%s x%d" % [_storage_item_name(reward_item_id), amount])
	return lines

func _record_quest_history(quest: Dictionary) -> void:
	var giver_id := str(quest.get("giver", ""))
	_add_quest_history_entry({
		"id": str(quest.get("id", "")),
		"type": giver_id,
		"title_zh": str(quest.get("title_zh", "")),
		"title_en": str(quest.get("title_en", "")),
		"giver_zh": _npc_name_for_language(giver_id, "zh"),
		"giver_en": _npc_name_for_language(giver_id, "en"),
		"day": current_day,
		"reward_zh": _reward_summary_text_for_history(quest.get("rewards", {}), "zh", giver_id),
		"reward_en": _reward_summary_text_for_history(quest.get("rewards", {}), "en", giver_id),
		"status_zh": "已完成",
		"status_en": "Completed",
	})

func _record_board_quest_history(quest: Dictionary) -> void:
	var friendship_npc_id := str(quest.get("preferred_npc", "mira"))
	_add_quest_history_entry({
		"id": str(quest.get("id", "")),
		"type": "board",
		"title_zh": str(quest.get("title_zh", "")),
		"title_en": str(quest.get("title_en", "")),
		"giver_zh": "公告板",
		"giver_en": "Bulletin Board",
		"day": current_day,
		"reward_zh": _reward_summary_text_for_history(quest.get("rewards", {}), "zh", friendship_npc_id),
		"reward_en": _reward_summary_text_for_history(quest.get("rewards", {}), "en", friendship_npc_id),
		"status_zh": "已完成",
		"status_en": "Completed",
	})

func _record_board_quest_expired_history(quest: Dictionary) -> void:
	_add_quest_history_entry({
		"id": "%s_expired" % str(quest.get("id", "")),
		"type": "board_expired",
		"title_zh": str(quest.get("title_zh", "")),
		"title_en": str(quest.get("title_en", "")),
		"giver_zh": "公告板",
		"giver_en": "Bulletin Board",
		"day": board_quest_day,
		"reward_zh": "未完成",
		"reward_en": "Not completed",
		"status_zh": "已过期",
		"status_en": "Expired",
	})

func _add_quest_history_entry(entry: Dictionary) -> void:
	var entry_id := str(entry.get("id", ""))
	if entry_id.is_empty():
		return
	if not entry.has("sort_tick"):
		entry["sort_tick"] = current_day * 10000 + game_minutes

	for index in range(quest_history.size() - 1, -1, -1):
		if str(quest_history[index].get("id", "")) == entry_id:
			quest_history.remove_at(index)
	quest_history.push_front(entry)
	while quest_history.size() > QUEST_HISTORY_LIMIT:
		quest_history.pop_back()

func _reward_summary_text_for_history(rewards: Dictionary, target_language: String, friendship_npc_id := "mira") -> String:
	var parts: Array[String] = []
	if int(rewards.get("gold", 0)) > 0:
		parts.append("%d金币" % int(rewards.get("gold", 0)) if target_language == "zh" else "%dG" % int(rewards.get("gold", 0)))
	if int(rewards.get("friendship", 0)) > 0:
		parts.append("%s好感 +%d" % [_npc_name_for_language(friendship_npc_id, "zh"), int(rewards.get("friendship", 0))] if target_language == "zh" else "%s friendship +%d" % [_npc_name_for_language(friendship_npc_id, "en"), int(rewards.get("friendship", 0))])
	for item_id in rewards.keys():
		var reward_item_id := str(item_id)
		if _is_community_unlock_reward_id(reward_item_id):
			parts.append(_community_unlock_reward_text(_community_unlock_key_from_reward_id(reward_item_id), target_language))
			continue
		if _is_recipe_reward_id(reward_item_id):
			parts.append(_recipe_reward_text_for_language(reward_item_id, target_language))
			continue
		if _is_water_research_reward_id(reward_item_id):
			parts.append(_water_research_reward_text_for_language(reward_item_id, target_language))
			continue
		if _is_non_item_reward_id(reward_item_id):
			continue
		var amount := int(rewards[item_id])
		if amount > 0:
			parts.append("%s x%d" % [_storage_item_name_for_language(reward_item_id, target_language), amount])
	return " / ".join(parts)

func _storage_item_name_for_language(item_id: String, target_language: String) -> String:
	var previous_language := language
	language = target_language
	var item_name := _storage_item_name(item_id)
	language = previous_language
	return item_name

func _quest_log_entry(quest: Dictionary) -> Dictionary:
	var completed := _is_quest_completed(str(quest.get("id", "")))
	return {
		"id": str(quest.get("id", "")),
		"title": _quest_title(quest),
		"giver": _quest_giver_name(quest),
		"description": _quest_description(quest),
		"progress": _quest_progress_text(quest),
		"reward": _quest_reward_text(quest),
		"status": _text("已完成", "Completed") if completed else _text("进行中", "Active"),
		"completed": completed,
	}

func _is_quest_available(quest: Dictionary) -> bool:
	for prerequisite in quest.get("prerequisites", []):
		if not _is_quest_prerequisite_met(str(prerequisite)):
			return false
	return true

func _is_quest_prerequisite_met(prerequisite: String) -> bool:
	if prerequisite.begins_with("collection_reward:"):
		return bool(claimed_collection_rewards.get(prerequisite.trim_prefix("collection_reward:"), false))
	return _is_quest_completed(prerequisite)

func _is_quest_completed(quest_id: String) -> bool:
	return bool(completed_quests.get(quest_id, false))

func _can_complete_quest(quest: Dictionary) -> bool:
	if quest.is_empty() or _is_quest_completed(str(quest.get("id", ""))):
		return false
	var requirements: Dictionary = quest.get("requires", {})
	for item_id in requirements.keys():
		if _quest_requirement_count(str(item_id)) < int(requirements[item_id]):
			return false
	return true

func _complete_quest(quest: Dictionary) -> void:
	var requirements: Dictionary = quest.get("requires", {})
	for item_id in requirements.keys():
		_remove_quest_requirement_items(str(item_id), int(requirements[item_id]))
	completed_quests[str(quest.get("id", ""))] = true
	_record_quest_history(quest)
	_apply_quest_rewards(quest)

func _quest_requirement_count(item_id: String) -> int:
	if _is_base_fish_item_id(item_id):
		return _total_fish_quality_count(item_id)
	return _get_inventory_item_count(item_id)

func _remove_quest_requirement_items(item_id: String, amount: int) -> void:
	if _is_base_fish_item_id(item_id):
		_remove_fish_ingredients(item_id, amount)
	else:
		_remove_inventory_item(item_id, amount)

func _apply_quest_rewards(quest: Dictionary) -> void:
	var rewards: Dictionary = quest.get("rewards", {})
	gold += int(rewards.get("gold", 0))
	var friendship_reward := int(rewards.get("friendship", 0))
	var giver_id := str(quest.get("giver", "mira"))
	if giver_id == "bulletin_board":
		giver_id = "mira"
	if friendship_reward > 0:
		_set_npc_friendship(giver_id, _npc_friendship(giver_id) + friendship_reward)
	for reward_id in rewards.keys():
		var reward_item_id := str(reward_id)
		if _is_water_research_reward_id(reward_item_id):
			_claim_water_research_reward(_water_research_id_from_reward_id(reward_item_id))
	_apply_reward_items(rewards)

func _apply_reward_items(rewards: Dictionary) -> void:
	for item_id in rewards.keys():
		var reward_item_id := str(item_id)
		if _is_recipe_reward_id(reward_item_id):
			_learn_cooking_recipe(_recipe_id_from_reward_id(reward_item_id), _text("奖励", "reward"))
			continue
		if _is_non_item_reward_id(reward_item_id):
			continue
		var amount := int(rewards[item_id])
		if _can_add_inventory_item(reward_item_id, amount):
			_add_inventory_item(reward_item_id, amount)
		else:
			_drop_item_at_cell(farm_ground.world_to_cell(_get_player_foot_position()), reward_item_id, amount)

func _quest_title(quest: Dictionary) -> String:
	if quest.is_empty():
		return ""
	return _text("任务：%s" % str(quest.get("title_zh", "")), "Quest: %s" % str(quest.get("title_en", "")))

func _quest_description(quest: Dictionary) -> String:
	if quest.is_empty():
		return ""
	if _is_quest_completed(str(quest.get("id", ""))):
		return _text("这个任务已经完成。", "This quest is complete.")
	return str(quest.get("description_zh" if language == "zh" else "description_en", ""))

func _quest_dialogue(quest: Dictionary) -> String:
	return str(quest.get("dialogue_zh" if language == "zh" else "dialogue_en", ""))

func _quest_complete_dialogue(quest: Dictionary) -> String:
	return str(quest.get("complete_dialogue_zh" if language == "zh" else "complete_dialogue_en", ""))

func _quest_progress_text(quest: Dictionary) -> String:
	if quest.is_empty():
		return ""
	if _is_quest_completed(str(quest.get("id", ""))):
		return _text("已完成", "Completed")
	var parts: Array[String] = []
	var requirements: Dictionary = quest.get("requires", {})
	for item_id in requirements.keys():
		var required_amount := int(requirements[item_id])
		parts.append("%s %d/%d" % [_storage_item_name(str(item_id)), mini(_quest_requirement_count(str(item_id)), required_amount), required_amount])
	return "  ".join(parts)

func _quest_reward_text(quest: Dictionary) -> String:
	if quest.is_empty():
		return ""
	var rewards: Dictionary = quest.get("rewards", {})
	var parts: Array[String] = []
	if int(rewards.get("gold", 0)) > 0:
		parts.append(_text("%d金币" % int(rewards.get("gold", 0)), "%dG" % int(rewards.get("gold", 0))))
	if int(rewards.get("friendship", 0)) > 0:
		parts.append(_text("%d好感" % int(rewards.get("friendship", 0)), "%d friendship" % int(rewards.get("friendship", 0))))
	for item_id in rewards.keys():
		var reward_item_id := str(item_id)
		if _is_recipe_reward_id(reward_item_id):
			parts.append(_recipe_reward_text(reward_item_id))
			continue
		if _is_water_research_reward_id(reward_item_id):
			parts.append(_water_research_reward_text(reward_item_id))
			continue
		if _is_non_item_reward_id(reward_item_id):
			continue
		parts.append("%s x%d" % [_storage_item_name(reward_item_id), int(rewards[item_id])])
	return _text("奖励：%s" % " / ".join(parts), "Reward: %s" % " / ".join(parts))

func _quest_button_label(quest: Dictionary) -> String:
	if quest.is_empty():
		return _text("暂无任务", "No Quest")
	if _is_quest_completed(str(quest.get("id", ""))):
		return _text("已完成", "Done")
	return _text("提交任务", "Turn In")

func _quest_giver_name(quest: Dictionary) -> String:
	match str(quest.get("giver", "")):
		"mira":
			return _text("委托人：米拉", "Giver: Mira")
		"finn":
			return _text("委托人：芬恩", "Giver: Finn")
		_:
			return _text("委托人：未知", "Giver: Unknown")

func _npc_id_at_prompt(world_position: Vector2, facing_direction: Vector2) -> String:
	var target_cell := _get_target_cell(world_position, facing_direction)
	var foot_cell := _location_world_to_cell(world_position)
	for npc_id in npc_actors.keys():
		if _is_npc_at_prompt_cell(str(npc_id), foot_cell, target_cell):
			return str(npc_id)
	return ""

func _is_npc_at_prompt_cell(npc_id: String, foot_cell: Vector2i, target_cell: Vector2i) -> bool:
	var npc := npc_actors.get(npc_id, null) as CharacterBody2D
	if npc == null or npc.is_indoors or not npc.visible:
		return false
	var npc_cell := _location_world_to_cell(npc.global_position)
	return npc_cell == target_cell or npc_cell == foot_cell

func _location_world_to_cell(world_position: Vector2) -> Vector2i:
	if _is_in_town():
		return town_map.world_to_cell(world_position)
	if _is_in_mine():
		return mine_map.world_to_cell(world_position)
	if _is_in_forest_cave():
		return forest_cave_map.world_to_cell(world_position)
	if current_location == LOCATION_FOREST and forest_map != null:
		return forest_map.world_to_cell(world_position)
	if current_location == LOCATION_BEACH and beach_map != null:
		return beach_map.world_to_cell(world_position)
	return farm_ground.world_to_cell(world_position)

func _npc_schedule_label(npc_id: String) -> String:
	var npc := npc_actors.get(npc_id, null) as CharacterBody2D
	return npc.get_schedule_label() if npc != null else ""

func _npc_friendship(npc_id: String) -> int:
	_ensure_npc_social_state()
	return int(npc_friendships.get(npc_id, 0))

func _set_npc_friendship(npc_id: String, amount: int) -> void:
	var previous_amount := _npc_friendship(npc_id)
	var next_amount := maxi(amount, 0)
	var previous_level := _npc_friendship_level_index_for_value(previous_amount)
	var next_level := _npc_friendship_level_index_for_value(next_amount)
	npc_friendships[npc_id] = next_amount
	if npc_id == "mira":
		mira_friendship = int(npc_friendships[npc_id])
	if next_level > previous_level:
		_handle_npc_friendship_level_up(npc_id, next_level)

func _npc_friendship_level_index(npc_id: String) -> int:
	return _npc_friendship_level_index_for_value(_npc_friendship(npc_id))

func _npc_friendship_level_index_for_value(friendship_value: int) -> int:
	var level_index := 0
	for index in range(NPC_FRIENDSHIP_LEVELS.size()):
		var level_data: Dictionary = NPC_FRIENDSHIP_LEVELS[index]
		if friendship_value >= int(level_data.get("threshold", 0)):
			level_index = index
	return level_index

func _npc_friendship_level_name(npc_id: String) -> String:
	var level_data: Dictionary = NPC_FRIENDSHIP_LEVELS[_npc_friendship_level_index(npc_id)]
	return str(level_data.get("zh" if language == "zh" else "en", ""))

func _npc_birthday_date_text(npc_id: String) -> String:
	var birthday: Dictionary = NPC_DEFINITIONS.get(npc_id, {}).get("birthday", {})
	var season_index := int(birthday.get("season", 0))
	var day := int(birthday.get("day", 1))
	return _text("%s %d日" % [SEASONS_ZH[season_index], day], "%s %d" % [SEASONS_EN[season_index], day])

func _npc_last_gift_text(npc_id: String) -> String:
	var gift_day := _npc_last_gift_day(npc_id)
	if gift_day <= 0:
		return _text("尚未送礼", "No gift yet")
	return _text("第 %d 天" % gift_day, "Day %d" % gift_day)

func _record_npc_discovered_gift(npc_id: String, item_id: String) -> void:
	if item_id.is_empty():
		return
	var npc_gifts: Dictionary = npc_discovered_gifts.get(npc_id, {})
	var lookup_id := _gift_preference_lookup_id(item_id)
	npc_gifts[lookup_id] = _npc_gift_preference(npc_id, item_id)
	npc_discovered_gifts[npc_id] = npc_gifts

func _npc_known_gifts_text(npc_id: String) -> String:
	var npc_gifts: Dictionary = npc_discovered_gifts.get(npc_id, {})
	if npc_gifts.is_empty():
		return _text("尚未发现偏好", "No preferences discovered")
	var parts: Array[String] = []
	for preference in ["loved", "liked", "neutral", "disliked"]:
		var item_names: Array[String] = []
		for item_id in npc_gifts.keys():
			if str(npc_gifts[item_id]) == preference:
				item_names.append(_storage_item_name(str(item_id)))
		if not item_names.is_empty():
			parts.append("%s：%s" % [_npc_gift_preference_label(preference), "、".join(item_names)] if language == "zh" else "%s: %s" % [_npc_gift_preference_label(preference), ", ".join(item_names)])
	return "；".join(parts) if language == "zh" else "; ".join(parts)

func _npc_gift_preference_label(preference: String) -> String:
	match preference:
		"loved":
			return _text("最爱", "Loved")
		"liked":
			return _text("喜欢", "Liked")
		"disliked":
			return _text("不喜欢", "Disliked")
		_:
			return _text("普通", "Neutral")

func _handle_npc_friendship_level_up(npc_id: String, level_index: int) -> void:
	var level_data: Dictionary = NPC_FRIENDSHIP_LEVELS[level_index]
	var level_name := str(level_data.get("zh" if language == "zh" else "en", ""))
	var unlock_text := _npc_friendship_unlock_text(npc_id, level_index)
	var base_message := _text("%s关系提升：%s" % [_npc_name(npc_id), level_name], "%s relationship: %s" % [_npc_name(npc_id), level_name])
	status_message = base_message if unlock_text.is_empty() else "%s  |  %s" % [base_message, unlock_text]
	_play_player_feedback("coin", status_message)

func _npc_friendship_unlock_text(npc_id: String, level_index: int) -> String:
	if level_index < 2:
		return ""
	match npc_id:
		"mira":
			if _learn_cooking_recipe("root_stew", _text("米拉好感", "Mira friendship")):
				return _text("解锁料理：根菜炖汤", "Unlocked recipe: Root Stew")
		"lina":
			if _learn_cooking_recipe("berry_tart", _text("莉娜好感", "Lina friendship")):
				return _text("解锁料理：莓果挞", "Unlocked recipe: Berry Tart")
		_:
			return _text("解锁新的关系台词", "New relationship dialogue unlocked")
	return _text("解锁新的关系台词", "New relationship dialogue unlocked")

func _npc_last_gift_day(npc_id: String) -> int:
	_ensure_npc_social_state()
	return int(npc_last_gift_days.get(npc_id, 0))

func _set_npc_last_gift_day(npc_id: String, day: int) -> void:
	npc_last_gift_days[npc_id] = maxi(day, 0)
	if npc_id == "mira":
		mira_last_gift_day = int(npc_last_gift_days[npc_id])

# 关系事件达到好感阈值后只触发一次。
func _available_npc_relation_event(npc_id: String) -> Dictionary:
	_ensure_npc_social_state()
	return NpcScheduleEventService.available_relation_event(NPC_RELATION_EVENT_DEFINITIONS, npc_id, _npc_friendship(npc_id), npc_seen_events, {"day": current_day, "season_index": _get_season_index(), "location": current_location})

func _setup_npc_story_scene_player() -> void:
	if npc_story_scene_player != null:
		return
	npc_story_scene_player = NPC_STORY_SCENE_PLAYER_SCRIPT.new()
	npc_story_scene_player.name = "NpcStoryScenePlayer"
	npc_story_scene_player.z_index = 120
	add_child(npc_story_scene_player)
	npc_story_scene_player.finished.connect(_on_npc_story_scene_finished)

func _npc_group_event_context() -> Dictionary:
	return {
		"day": current_day,
		"minutes": game_minutes,
		"rainy": _is_rainy_day(),
		"season_index": _get_season_index(),
		"day_in_season": _get_day_in_season(),
		"location": current_location,
		"hall_bundles": _community_completed_bundle_count(),
		"relation_events": npc_seen_events,
	}

func _try_start_npc_group_event_for_current_location() -> bool:
	if npc_story_scene_player == null or bool(npc_story_scene_player.get("active")) or is_paused:
		return false
	if not [LOCATION_TOWN, LOCATION_FOREST, LOCATION_BEACH].has(current_location):
		return false
	var event := NpcStoryEventService.available_group_event(NPC_GROUP_EVENT_DEFINITIONS, npc_group_events_seen, _npc_group_event_context())
	if event.is_empty():
		return false
	var stage_positions := {}
	var stage_cells: Dictionary = event.get("stage_cells", {})
	for npc_id in event.get("participants", []):
		var actor_id := str(npc_id)
		if not npc_actors.has(actor_id):
			continue
		var cell := NpcStoryEventService.cell_from_data(stage_cells.get(actor_id, []), Vector2i.ZERO)
		stage_positions[actor_id] = _npc_world_position_for_location(cell, current_location)
	var observer_cell := NpcStoryEventService.cell_from_data(event.get("observer_cell", []), _location_world_to_cell(player.global_position))
	player.global_position = _npc_world_position_for_location(observer_cell, current_location)
	player.facing_direction = Vector2.UP
	npcs_root.visible = true
	npc_group_events_seen[str(event.get("id", ""))] = true
	var staged_event := event.duplicate(true)
	var staged_lines: Array = staged_event.get("lines", [])
	for line_index in range(staged_lines.size()):
		var line: Dictionary = staged_lines[line_index]
		var speaker_id := str(line.get("speaker", ""))
		line["speaker_name_zh"] = _npc_name_for_language(speaker_id, "zh")
		line["speaker_name_en"] = _npc_name_for_language(speaker_id, "en")
		staged_lines[line_index] = line
	staged_event["lines"] = staged_lines
	is_paused = true
	player.set_input_enabled(false)
	interaction_prompt.hide_prompt()
	npc_story_scene_player.call("start_event", staged_event, npc_actors, stage_positions, language)
	status_message = str(event.get("title_zh" if language == "zh" else "title_en", ""))
	_update_hud()
	return true

func _on_npc_story_scene_finished(event_id: String) -> void:
	is_paused = false
	player.set_input_enabled(true)
	_update_npc_schedules(true)
	var event_title := event_id
	for raw_event in NPC_GROUP_EVENT_DEFINITIONS:
		if typeof(raw_event) == TYPE_DICTIONARY and str((raw_event as Dictionary).get("id", "")) == event_id:
			event_title = str((raw_event as Dictionary).get("title_zh" if language == "zh" else "title_en", event_id))
			break
	status_message = _text("人物事件结束：%s" % event_title, "Story event complete: %s" % event_title)
	_play_player_feedback("save", status_message)
	_save_game(false)
	_update_hud()

func _next_npc_gift_item_id(npc_id: String) -> String:
	for preference in ["loved", "liked", "neutral", "disliked"]:
		for item_id in _npc_gift_items_for_preference(npc_id, preference):
			if _get_inventory_item_count(str(item_id)) > 0:
				return str(item_id)
	return ""

func _npc_gift_options(npc_id: String) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for preference in ["loved", "liked", "neutral", "disliked"]:
		for item_id in _npc_gift_items_for_preference(npc_id, preference):
			var item_id_string := str(item_id)
			var count := _get_inventory_item_count(item_id_string)
			if count <= 0:
				continue
			options.append({
				"item_id": item_id_string,
				"name": _storage_item_name(item_id_string),
				"count": count,
				"preference": _npc_gift_option_preference_text(npc_id, item_id_string),
			})
	return options

func _npc_gift_option_preference_text(npc_id: String, item_id: String) -> String:
	var npc_gifts: Dictionary = npc_discovered_gifts.get(npc_id, {})
	if npc_gifts.has(_gift_preference_lookup_id(item_id)):
		return _npc_gift_preference_name(npc_id, item_id)
	return _text("未知", "Unknown")

func _npc_gift_friendship_gain(npc_id: String, item_id: String) -> int:
	var gain := _npc_gift_base_friendship(npc_id, item_id)
	if _is_npc_birthday(npc_id):
		gain = gain * 2 + NPC_BIRTHDAY_GIFT_BONUS
	return gain

func _npc_gift_items_for_preference(npc_id: String, preference: String) -> Array:
	var definition: Dictionary = NPC_DEFINITIONS.get(npc_id, {})
	match preference:
		"loved":
			return _expanded_gift_items(definition.get("loved_gifts", []))
		"liked":
			return _expanded_gift_items(definition.get("liked_gifts", []))
		"disliked":
			return _expanded_gift_items(definition.get("disliked_gifts", []))
		_:
			var preferred_items: Array = []
			preferred_items.append_array(_expanded_gift_items(definition.get("loved_gifts", [])))
			preferred_items.append_array(_expanded_gift_items(definition.get("liked_gifts", [])))
			preferred_items.append_array(_expanded_gift_items(definition.get("disliked_gifts", [])))
			var neutral_items: Array = []
			for item_id in CHEST_ITEM_IDS:
				if not preferred_items.has(item_id):
					neutral_items.append(item_id)
			return neutral_items

func _npc_gift_preference(npc_id: String, item_id: String) -> String:
	var lookup_id := _gift_preference_lookup_id(item_id)
	for preference in ["loved", "liked", "disliked"]:
		var preference_items := _npc_gift_items_for_preference(npc_id, preference)
		if preference_items.has(item_id) or preference_items.has(lookup_id):
			return preference
	return "neutral"

func _expanded_gift_items(raw_items: Array) -> Array:
	var expanded_items: Array = []
	for raw_item_id in raw_items:
		for item_id in _gift_item_variants(str(raw_item_id)):
			if not expanded_items.has(item_id):
				expanded_items.append(item_id)
	return expanded_items

func _gift_item_variants(item_id: String) -> Array:
	# 鱼、料理和作物按基础物品配置偏好，实际送礼时普通/银星/金星都继承同一喜好。
	if FISH_ITEM_IDS.has(item_id):
		var fish_variants: Array = []
		for quality in CROP_QUALITIES:
			fish_variants.append(_fish_item_id_for_quality(item_id, quality))
		return fish_variants
	if COOKED_ITEM_IDS.has(item_id):
		var food_variants: Array = []
		for quality in CROP_QUALITIES:
			food_variants.append(_food_item_id_for_quality(item_id, quality))
		return food_variants
	var crop_id := _crop_id_for_crop_item(item_id)
	if not crop_id.is_empty():
		var crop_variants: Array = []
		for quality in CROP_QUALITIES:
			crop_variants.append(_crop_item_id_for_quality(crop_id, quality))
		return crop_variants
	return [item_id]

func _gift_preference_lookup_id(item_id: String) -> String:
	if FISH_QUALITY_ITEM_IDS.has(item_id):
		return _base_fish_id_for_item(item_id)
	var food_id := _food_id_for_food_item(item_id)
	if not food_id.is_empty():
		return food_id
	var crop_id := _crop_id_for_crop_item(item_id)
	if not crop_id.is_empty():
		return _crop_item_id(crop_id)
	return item_id

func _npc_gift_base_friendship(npc_id: String, item_id: String) -> int:
	match _npc_gift_preference(npc_id, item_id):
		"loved":
			return 8
		"liked":
			return 4
		"disliked":
			return 1
		_:
			return 2

func _npc_gift_preference_name(npc_id: String, item_id: String) -> String:
	match _npc_gift_preference(npc_id, item_id):
		"loved":
			return _text("最爱", "Loved")
		"liked":
			return _text("喜欢", "Liked")
		"disliked":
			return _text("不喜欢", "Disliked")
		_:
			return _text("普通", "Neutral")

func _birthday_dialogue_text(npc_id: String) -> String:
	return _text(
		"今天是我的生日。要是收到礼物，我会记很久。",
		"It's my birthday today. A gift would mean a lot."
	)

func _festival_dialogue_text(npc_id: String) -> String:
	var festival := _today_town_festival()
	var festival_name := str(festival.get("title_zh" if language == "zh" else "title_en", ""))
	var stage_dialogue := _festival_stage_dialogue_text(npc_id, festival_name)
	if not stage_dialogue.is_empty():
		return stage_dialogue
	match npc_id:
		"mira":
			return _text("今天是%s，收店后我会去广场看看大家需要什么种子。" % festival_name, "It's %s today. After closing, I'll check what seeds people need in the square." % festival_name)
		"toma":
			return _text("%s人一多，坏掉的摊架也会变多。还好我带了工具。" % festival_name, "%s brings crowds, and crowds bring broken stall frames. Good thing I brought tools." % festival_name)
		"lina":
			return _text("我给%s准备了草药茶。忙一整天的人很需要这个。" % festival_name, "I made herb tea for %s. People need it after a long day." % festival_name)
		"orin":
			return _text("%s这样的日子，总会让我想起小镇以前热闹的时候。" % festival_name, "Days like %s remind me of when the town used to be livelier." % festival_name)
		_:
			return _text("今天镇上比平时热闹。", "The town feels livelier than usual today.")

func _festival_stage_dialogue_text(npc_id: String, festival_name: String) -> String:
	match _festival_world_phase():
		"setup":
			match npc_id:
				"mira": return _text("%s还在布置。我先把商店照看好，傍晚再把备用种子送过去。" % festival_name, "%s is still setting up. I will mind the shop, then bring spare seeds over later." % festival_name)
				"toma": return _text("主摊的横梁还差最后一颗钉子，10 点前能稳稳立起来。", "The main stall needs one last nail. It will be standing firm before ten.")
				"lina": return _text("茶壶还在温着，等第一批人到广场再端出去。", "The tea is still warming. I will carry it out when the first people reach the square.")
				"orin": return _text("旗子刚挂上时广场最安静，过一会儿这里就会换一种声音。", "The square is quietest just after the flags go up. Soon it will sound entirely different.")
		"closing":
			match npc_id:
				"mira": return _text("今天的种子账已经记完了，剩下的明早再收进商店。", "Today's seed ledger is done. I will return the leftovers to the shop tomorrow morning.")
				"toma": return _text("先拆灯绳，再收桌腿。节日结束后，广场也得好好留给明天。", "Lantern cord first, table legs second. After a festival, the square still has to be ready for tomorrow.")
				"lina": return _text("最后一壶茶已经分完了，杯底还留着一点春草香。", "The last pot is gone, though the cups still carry a trace of spring herbs.")
				"orin": return _text("人群散去后，脚印和花瓣会替今天多留一会儿。", "After the crowd leaves, footprints and petals keep the day here a little longer.")
	if _festival_world_activity_id() == "spring_petals" and _has_completed_today_festival_minigame():
		var score := _spring_petals_minigame_score()
		match npc_id:
			"mira": return _text("接到 %d 分很不错，明年我会让摊位多备一个篮子。" % score, "%d points is a fine catch. Next year I will have the stall keep another basket ready." % score)
			"toma": return _text("篮子跑得挺稳，%d 分可不是靠运气。" % score, "You kept that basket steady. %d points was not just luck." % score)
			"lina": return _text("你接住的花瓣没有被踩坏，%d 分里有几片正好能拿来压花。" % score, "Your petals were not bruised. A few from that %d-point catch will press beautifully." % score)
			"orin": return _text("%d 分。广场以前也办过接花赛，你把那阵热闹接回来一点。" % score, "%d points. The square once held petal games too; you brought a little of that noise back." % score)
	if _festival_world_activity_id() == "summer_ring_toss" and _has_completed_today_summer_ring_toss():
		var ring_score := _summer_ring_toss_score()
		match npc_id:
			"mira": return _text("%d 分已经记进夏夜榜了，冷饮摊给你留了一包鱼饵。" % ring_score, "%d points is on the summer board, and the cooler stall saved a bait pack for you." % ring_score)
			"toma": return _text("投环落点很稳，%d 分说明你没有被水面的反光晃到。" % ring_score, "Those rings landed cleanly. %d points means the water glare did not fool you." % ring_score)
			"lina": return _text("你投中的木桩旁刚好有薄荷灯，%d 分看起来很适合今晚。" % ring_score, "The pegs you caught sit beside the mint lanterns. %d points suits the evening nicely." % ring_score)
			"orin": return _text("%d 分。以前大家用旧渔网圈做投环，今晚总算又听见它落地的声音。" % ring_score, "%d points. People once tossed old net hoops here; tonight that sound finally returned." % ring_score)
	if _festival_world_activity_id() == "autumn_sorting" and _has_completed_today_autumn_sorting():
		var sorting_score := _autumn_sorting_score()
		match npc_id:
			"mira": return _text("%d 分已经记进交换账了，货筐分得清楚，明天盘点会轻松很多。" % sorting_score, "%d points is in the swap ledger. Clear baskets will make tomorrow's count easier." % sorting_score)
			"toma": return _text("你把重货和料理分得很稳，%d 分说明货筐没有白加固。" % sorting_score, "You kept heavy goods and dishes sorted. %d points means those reinforced crates did their job." % sorting_score)
			"lina": return _text("%d 分里没有把料理压在南瓜下面，这一点比速度更重要。" % sorting_score, "At %d points, you never buried a dish under pumpkins. That matters more than speed." % sorting_score)
			"orin": return _text("%d 分。秋收交换以前就靠这些货筐维持秩序，你把老规矩用活了。" % sorting_score, "%d points. These baskets kept the old harvest swaps orderly; you made that custom useful again." % sorting_score)
	if _festival_world_activity_id() == "winter_lantern_order" and _has_completed_today_winter_lantern():
		var lantern_score := _winter_lantern_score()
		match npc_id:
			"mira": return _text("%d 分已经写进冬灯名册，店门口也照着你的顺序挂了一小串。" % lantern_score, "%d points is in the winter ledger. I hung a small string by the shop in your order." % lantern_score)
			"toma": return _text("灯线一盏都没绞住，%d 分说明你点得又快又稳。" % lantern_score, "Not one lantern cord tangled. %d points means you lit them quickly and cleanly." % lantern_score)
			"lina": return _text("%d 分的灯色很暖，热汤摊那边看着也亮了一点。" % lantern_score, "That %d-point lantern line feels warm. Even the soup stall looks brighter." % lantern_score)
			"orin": return _text("%d 分。以前冬灯的顺序由每户轮流决定，今年这一串会记住你。" % lantern_score, "%d points. Families once took turns choosing the order; this year's lights will remember you." % lantern_score)
	if _has_claimed_today_festival():
		match npc_id:
			"mira": return _text("你的展示已经登记好了。等收摊时，我会把评分写进今年的集市账。", "Your entry is registered. I will add its score to this year's market ledger when we close.")
			"toma": return _text("主摊那边已经挂上完成标记了，今天可以慢慢逛。", "The main stall has its completion mark up. You can take your time around the square now.")
			"lina": return _text("活动交完以后别急着走，茶摊还有一杯给参赛的人。", "Do not rush off after entering. The tea stall keeps a cup for participants.")
			"orin": return _text("今年的名册里已经有你的名字了。小镇就是这样一点点把人记住的。", "Your name is in this year's ledger now. That is how a town remembers people, one line at a time.")
	return ""

func _npc_gift_feedback_text(npc_id: String, gift_item_id: String, gain: int) -> String:
	var preference_name := _npc_gift_preference_name(npc_id, gift_item_id)
	var reaction_text := _npc_gift_reaction_text(npc_id, gift_item_id)
	var reaction_suffix := "" if reaction_text.is_empty() else "  %s" % reaction_text
	if _is_npc_birthday(npc_id):
		return _text(
			"送给%s：%s（%s），好感 +%d（生日加成）%s" % [_npc_name(npc_id), _storage_item_name(gift_item_id), preference_name, gain, reaction_suffix],
			"Gifted %s: %s (%s), friendship +%d (birthday bonus)%s" % [_npc_name(npc_id), _storage_item_name(gift_item_id), preference_name, gain, reaction_suffix]
		)
	return _text(
		"送给%s：%s（%s），好感 +%d%s" % [_npc_name(npc_id), _storage_item_name(gift_item_id), preference_name, gain, reaction_suffix],
		"Gifted %s: %s (%s), friendship +%d%s" % [_npc_name(npc_id), _storage_item_name(gift_item_id), preference_name, gain, reaction_suffix]
	)

func _npc_gift_reaction_text(npc_id: String, gift_item_id: String) -> String:
	var lookup_id := _gift_preference_lookup_id(gift_item_id)
	if lookup_id == "inventory_starfruit":
		match npc_id:
			"mira":
				return _text("这种温室果实很少见，我想把种植记录补进账本。", "This greenhouse fruit is rare; I want to add it to my planting ledger.")
			"finn":
				return _text("甜味很亮，像晴天照进水面。", "It tastes bright, like sun hitting the water.")
			_:
				return _text("温室能种出这样的果实，真让人惊讶。", "It is surprising the greenhouse can grow fruit like this.")
	if lookup_id == "starfruit_pie":
		match npc_id:
			"mira":
				return _text("星果做成派后香气更稳，节日摊位一定会很受欢迎。", "Starfruit pie has a steady aroma; it would be popular at a festival stall.")
			"lina":
				return _text("甜味不重，草药茶旁边正好配这一块。", "It is not too sweet; this would pair well with herb tea.")
			_:
				return _text("这道点心有种会馆修复后的热闹味道。", "This dessert tastes like the hall after its restoration.")
	if ["fish_skewer", "seafood_skewer", "rain_trout_soup"].has(lookup_id):
		match npc_id:
			"mira":
				return _text("这道鱼料理很适合摆在雨天的店里。", "This fish dish would be perfect in the shop on a rainy day.")
			"toma":
				return _text("烟火味很足，下矿前吃正合适。", "That smoky fish dish feels right before a mine run.")
			"lina":
				return _text("鱼汤的香气很清楚，我想把配方记下来。", "The fish aroma is clear; I want to write the recipe down.")
			"orin":
				return _text("热乎的鱼料理让人想慢慢坐一会儿。", "A warm fish dish makes a person want to sit for a while.")
	if FISH_ITEM_IDS.has(lookup_id):
		match npc_id:
			"mira":
				return _text("新鲜鱼能让今天的货架更有变化。", "Fresh fish gives today's shelves a bit more variety.")
			"toma":
				return _text("鱼鳞比矿渣难清理，不过这份挺精神。", "Fish scales are harder to clean than ore dust, but this one has spirit.")
			"lina":
				return _text("鱼的鳞色会记录天气，很适合观察。", "A fish's scales remember the weather; perfect for observation.")
			"orin":
				return _text("这让我想起以前在河边等晚风的日子。", "This reminds me of waiting for the evening wind by the river.")
	if _is_crab_pot_catch_item(lookup_id):
		match npc_id:
			"mira":
				return _text("这种小水产很适合做成店里的今日小菜。", "This small catch would make a nice daily shop dish.")
			"toma":
				return _text("蟹笼收获不用追鱼，倒是很适合忙碌的日子。", "Crab pot catches are good for busy days when you cannot chase fish.")
			"lina":
				return _text("水边的小生物很能说明今天的水质。", "Small aquatic life says a lot about today's water.")
			"orin":
				return _text("这类小水产以前常出现在镇上的晚饭桌。", "These little catches used to show up often at town dinners.")
	return ""

func _is_npc_birthday(npc_id: String) -> bool:
	var birthday: Dictionary = NPC_DEFINITIONS.get(npc_id, {}).get("birthday", {})
	return int(birthday.get("season", -1)) == _get_season_index() and int(birthday.get("day", -1)) == _get_day_in_season()

func _festival_days_until(festival: Dictionary) -> int:
	var festival_season := int(festival.get("season", -1))
	var festival_day := int(festival.get("day", -1))
	if festival_season < 0 or festival_day < 1:
		return 999
	var today_index := _get_season_index() * DAYS_PER_SEASON + (_get_day_in_season() - 1)
	var festival_index := festival_season * DAYS_PER_SEASON + (festival_day - 1)
	var year_days := DAYS_PER_SEASON * SEASONS_ZH.size()
	var days_until := festival_index - today_index
	if days_until < 0:
		days_until += year_days
	return days_until

func _today_town_festival() -> Dictionary:
	for festival in TOWN_FESTIVAL_DEFINITIONS:
		var festival_data: Dictionary = festival
		if _festival_days_until(festival_data) == 0:
			return festival_data
	return {}

func _is_town_festival_day() -> bool:
	return not _today_town_festival().is_empty()

func _upcoming_town_festival_text() -> String:
	var best_festival: Dictionary = {}
	var best_days := 999
	for festival in TOWN_FESTIVAL_DEFINITIONS:
		var festival_data: Dictionary = festival
		var days_until := _festival_days_until(festival_data)
		if days_until <= 7 and days_until < best_days:
			best_days = days_until
			best_festival = festival_data
	if best_festival.is_empty():
		return _text("近期无小镇活动", "No town festival soon")
	var title := str(best_festival.get("title_zh" if language == "zh" else "title_en", ""))
	if best_days == 0:
		return _text("今日活动：%s" % title, "Festival today: %s" % title)
	return _text("%d 天后活动：%s" % [best_days, title], "Festival in %d day(s): %s" % [best_days, title])

func _today_town_festival_text() -> String:
	var festival := _today_town_festival()
	if festival.is_empty():
		return ""
	return _text(
		"今日活动：%s：%s" % [str(festival.get("title_zh", "")), str(festival.get("summary_zh", ""))],
		"Festival today: %s. %s" % [str(festival.get("title_en", "")), str(festival.get("summary_en", ""))]
	)

func _festival_claim_key() -> String:
	return "day_%d" % current_day

func _festival_world_phase() -> String:
	if game_minutes < 10 * 60:
		return "setup"
	if game_minutes >= 20 * 60:
		return "closing"
	return "open"

func _festival_world_activity_id() -> String:
	return str(_today_town_festival().get("world_activity", ""))

func _use_festival_main_stall() -> void:
	var festival := _today_town_festival()
	if festival.is_empty():
		return
	if _festival_world_phase() != "open":
		status_message = _text("摊位正在布置，10:00 开始" if _festival_world_phase() == "setup" else "摊位已经开始收拾", "The stall opens at 10:00" if _festival_world_phase() == "setup" else "The stall is closing for the day")
		_play_player_feedback("action", status_message)
		_update_hud()
		return
	if _has_claimed_today_festival():
		status_message = _text("你今天已经参加，节日展示也已登记完成", "You already joined today; your festival entry is registered")
		_play_player_feedback("action", status_message)
		_update_hud()
		return
	_open_festival_activity_panel(festival)

func _use_festival_activity_table() -> void:
	var festival := _today_town_festival()
	if festival.is_empty():
		return
	if _festival_world_phase() != "open":
		status_message = _text("活动桌 10:00 开放" if _festival_world_phase() == "setup" else "今天的场地活动已经结束", "The activity table opens at 10:00" if _festival_world_phase() == "setup" else "Today's field activity has ended")
		_play_player_feedback("action", status_message)
		_update_hud()
		return
	match _festival_world_activity_id():
		"spring_petals":
			if _has_completed_today_festival_minigame():
				if OS.is_debug_build():
					_open_spring_petals_minigame(true)
					return
				status_message = _text("春芽接花已完成：%d 分" % _spring_petals_minigame_score(), "Spring Petal Catch complete: %d" % _spring_petals_minigame_score())
				_play_player_feedback("action", status_message)
				_update_hud()
				return
			_open_spring_petals_minigame()
		"summer_ring_toss":
			if _has_completed_today_summer_ring_toss():
				if OS.is_debug_build():
					_open_summer_ring_toss_minigame(true)
					return
				status_message = _text("夏夜投环已完成：%d 分" % _summer_ring_toss_score(), "Summer Ring Toss complete: %d" % _summer_ring_toss_score())
				_play_player_feedback("action", status_message)
				_update_hud()
				return
			_open_summer_ring_toss_minigame()
		"autumn_sorting":
			if _has_completed_today_autumn_sorting():
				if OS.is_debug_build():
					_open_autumn_sorting_minigame(true)
					return
				status_message = _text("秋收分拣已完成：%d 分" % _autumn_sorting_score(), "Harvest Sorting complete: %d" % _autumn_sorting_score())
				_play_player_feedback("action", status_message)
				_update_hud()
				return
			_open_autumn_sorting_minigame()
		"winter_lantern_order":
			if _has_completed_today_winter_lantern():
				if OS.is_debug_build():
					_open_winter_lantern_minigame(true)
					return
				status_message = _text("冬灯点灯已完成：%d 分" % _winter_lantern_score(), "Winter Lantern Order complete: %d" % _winter_lantern_score())
				_play_player_feedback("action", status_message)
				_update_hud()
				return
			_open_winter_lantern_minigame()
		_:
			_open_festival_activity_panel(festival)

func _has_claimed_today_festival() -> bool:
	return bool(festival_claimed_days.get(_festival_claim_key(), false))

func _festival_reward_seed_item_id() -> String:
	match _get_season_index():
		0:
			return "turnip_seeds"
		1:
			return "tomato_seeds"
		2:
			return "pumpkin_seeds"
		_:
			return "snow_yam_seeds"

func _festival_reward_data(include_sample := true) -> Dictionary:
	var seed_amount := 2 + (1 if _has_community_unlock("festival_boost") else 0)
	var rewards := {
		"gold": 35 + _get_season_index() * 10,
		"friendship": 2,
		"seed_item_id": _festival_reward_seed_item_id(),
		"seed_amount": seed_amount,
	}
	var festival := _today_town_festival()
	if include_sample and not festival.is_empty() and _can_submit_festival_sample(festival):
		var submit_reward: Dictionary = festival.get("submit_reward", {})
		rewards["gold"] = int(rewards.get("gold", 0)) + int(submit_reward.get("gold", 0))
		rewards["friendship"] = int(rewards.get("friendship", 0)) + int(submit_reward.get("friendship", 0))
		for reward_id in submit_reward.keys():
			var reward_key := str(reward_id)
			if reward_key == "gold" or reward_key == "friendship":
				continue
			rewards[reward_key] = int(rewards.get(reward_key, 0)) + int(submit_reward[reward_id])
	return rewards

func _festival_activity_data(festival: Dictionary) -> Dictionary:
	return {
		"title": str(festival.get("title_zh" if language == "zh" else "title_en", "")),
		"subtitle": _festival_activity_subtitle(),
		"summary": _festival_activity_summary(),
		"score_hint": _festival_activity_score_hint(),
		"base_reward": _text("基础奖励：%s", "Base reward: %s") % _festival_reward_text(_festival_reward_data(false)),
		"options": _festival_activity_options(festival),
	}

func _festival_activity_subtitle() -> String:
	match _get_season_index():
		0:
			return _text("作物展示：品质越高评分越高", "Crop showcase: higher quality scores better")
		1:
			return _text("水边小赛：鱼越稀有、品质越高评分越高", "Waterside contest: rare and quality fish score better")
		2:
			return _text("收获交换：作物和料理都可参评", "Harvest swap: crops and cooked dishes are welcome")
		_:
			return _text("冬灯捐赠：暖身料理和矿物都可参评", "Lantern offering: warm dishes and minerals are welcome")

func _festival_activity_summary() -> String:
	match _get_season_index():
		0:
			return _text("提交一份春季作物，镇民会按新鲜度和品质给分。", "Submit one spring crop; townsfolk score freshness and quality.")
		1:
			return _text("提交一条鱼参加夏夜水边小赛。", "Submit one fish for the summer waterside contest.")
		2:
			return _text("提交秋季作物或料理，换取收获日额外评价。", "Submit a fall crop or dish for extra harvest-day credit.")
		_:
			return _text("提交料理或矿物点亮冬灯，给小镇一点暖意。", "Submit a dish or mineral to brighten the winter lanterns.")

func _festival_activity_score_hint() -> String:
	return _text("普通 1 星，银星 2 星，金星 3 星；价值越高追加少量分数。", "Normal 1 star, silver 2, gold 3; higher value adds a small bonus.")

func _festival_activity_options(festival: Dictionary) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	options.append({
		"id": "join",
		"label": _text("只参加活动", "Join the activity"),
		"detail": _text("不提交额外材料，领取基础奖励。", "No extra entry; claim the base reward."),
		"score_text": _text("评分 0", "Score 0"),
		"enabled": true,
	})
	var entry_ids := _festival_entry_candidate_item_ids(festival)
	var added := 0
	for item_id in entry_ids:
		var best_item := _best_festival_entry_item(str(item_id))
		if best_item.is_empty():
			continue
		options.append({
			"id": str(best_item.get("item_id", "")),
			"label": _storage_item_name(str(best_item.get("item_id", ""))),
			"detail": _festival_entry_detail_text(best_item),
			"score_text": _text("评分 %d" % int(best_item.get("score", 0)), "Score %d" % int(best_item.get("score", 0))),
			"enabled": true,
		})
		added += 1
		if added >= 3:
			break
	if options.size() == 1:
		options.append({
			"id": "missing",
			"label": _text("没有可提交材料", "No entry item ready"),
			"detail": _festival_missing_entry_hint(),
			"score_text": _text("不可提交", "Unavailable"),
			"enabled": false,
		})
	return options

func _festival_entry_candidate_item_ids(festival: Dictionary) -> Array[String]:
	var candidates: Array[String] = []
	var requirements: Dictionary = festival.get("submit_requires", {})
	for item_id in requirements.keys():
		candidates.append(str(item_id))
	match _get_season_index():
		0:
			candidates.append_array(["inventory_turnips", "inventory_potatoes", "inventory_strawberries"])
		1:
			candidates.append_array([FISH_CARP, FISH_RAIN_TROUT, FISH_TOWN_PERCH, FISH_RIVER_DACE, FISH_SEA_BREAM])
		2:
			candidates.append_array(["inventory_pumpkins", "inventory_strawberries", "pumpkin_soup", "berry_tart", "root_stew"])
		_:
			candidates.append_array(["winter_stew", "root_stew", "rain_trout_soup", "iron_ore", "gemstone", "inventory_snow_yams"])
	var unique: Array[String] = []
	for item_id in candidates:
		if not unique.has(item_id):
			unique.append(item_id)
	return unique

func _best_festival_entry_item(base_item_id: String) -> Dictionary:
	if _crop_id_for_crop_item(base_item_id) != "":
		var crop_id := _crop_id_for_crop_item(base_item_id)
		return _best_quality_entry_for(base_item_id, crop_id, "crop")
	if _is_base_fish_item_id(base_item_id):
		return _best_quality_entry_for(base_item_id, base_item_id, "fish")
	if COOKED_ITEM_IDS.has(base_item_id):
		return _best_quality_entry_for(base_item_id, base_item_id, "food")
	if _get_inventory_item_count(base_item_id) > 0:
		return {
			"item_id": base_item_id,
			"base_item_id": base_item_id,
			"quality": QUALITY_NORMAL,
			"score": _festival_entry_score(base_item_id, QUALITY_NORMAL, "resource"),
			"category": "resource",
		}
	return {}

func _best_quality_entry_for(base_item_id: String, base_key: String, category: String) -> Dictionary:
	for quality in [QUALITY_GOLD, QUALITY_SILVER, QUALITY_NORMAL]:
		var item_id := base_item_id
		if category == "crop":
			item_id = _crop_item_id_for_quality(base_key, quality)
		elif category == "fish":
			item_id = _fish_item_id_for_quality(base_key, quality)
		elif category == "food":
			item_id = _food_item_id_for_quality(base_key, quality)
		if _get_inventory_item_count(item_id) <= 0:
			continue
		return {
			"item_id": item_id,
			"base_item_id": base_item_id,
			"quality": quality,
			"score": _festival_entry_score(base_key, quality, category),
			"category": category,
		}
	return {}

func _festival_entry_score(base_id: String, quality: String, category: String) -> int:
	var quality_score := int(QUALITY_SCORE.get(quality, 0))
	var value_bonus := 0
	match category:
		"crop":
			value_bonus = floori(float(_crop_sell_price(base_id)) / 45.0)
		"fish":
			value_bonus = floori(float(_fish_base_price(base_id)) / 45.0)
		"food":
			value_bonus = floori(float(_food_stamina_restore(base_id, quality)) / 25.0)
		"resource":
			value_bonus = 3 if base_id == "gemstone" else 2 if base_id == "iron_ore" else 1
	return maxi(1 + quality_score * 2 + value_bonus, 1)

func _festival_entry_detail_text(entry: Dictionary) -> String:
	var quality := str(entry.get("quality", QUALITY_NORMAL))
	var quality_text := _quality_name(quality)
	var category := str(entry.get("category", ""))
	match category:
		"crop":
			return _text("%s作物展示项，按品质和售价评分。" % quality_text, "%s crop entry; scored by quality and value." % quality_text)
		"fish":
			return _text("%s鱼类参赛项，按品质和鱼价评分。" % quality_text, "%s fish entry; scored by quality and value." % quality_text)
		"food":
			return _text("%s料理参评，按品质和恢复量评分。" % quality_text, "%s dish entry; scored by quality and stamina." % quality_text)
		_:
			return _text("小镇捐赠项，按稀有度评分。", "Town offering; scored by rarity.")

func _festival_missing_entry_hint() -> String:
	match _get_season_index():
		0:
			return _text("准备萝卜、土豆或草莓。", "Bring turnips, potatoes, or strawberries.")
		1:
			return _text("准备一条鱼。", "Bring a fish.")
		2:
			return _text("准备南瓜、秋季作物或料理。", "Bring pumpkins, fall crops, or cooked dishes.")
		_:
			return _text("准备冬季料理、雪薯或矿物。", "Bring winter dishes, snow yams, or minerals.")

func _festival_activity_bonus_rewards(score: int) -> Dictionary:
	var rewards := {}
	if score <= 0:
		return rewards
	rewards["gold"] = score * (8 + _get_season_index() * 2)
	rewards["friendship"] = 1 + floori(float(score) / 6.0)
	if score >= 5:
		match _get_season_index():
			0:
				rewards["strawberry_seeds"] = 1
			1:
				rewards[FISH_BAIT] = 1 + floori(float(score) / 6.0)
			2:
				rewards[FERTILIZER_QUALITY] = 1
			_:
				rewards["fiber"] = 2 + floori(float(score) / 5.0)
	if score >= 8 and _has_community_unlock("festival_boost"):
		rewards["gold"] = int(rewards.get("gold", 0)) + 25
	return rewards

func _merge_festival_reward_data(base_reward: Dictionary, extra_reward: Dictionary) -> Dictionary:
	var merged := base_reward.duplicate(true)
	for reward_id in extra_reward.keys():
		var reward_key := str(reward_id)
		merged[reward_key] = int(merged.get(reward_key, 0)) + int(extra_reward[reward_id])
	return merged

func _grant_festival_reward(reward: Dictionary) -> void:
	gold += int(reward.get("gold", 0))
	var friendship_gain := int(reward.get("friendship", 0))
	for npc_id in NPC_DEFINITIONS.keys():
		_set_npc_friendship(str(npc_id), _npc_friendship(str(npc_id)) + friendship_gain)
	var seed_item_id := str(reward.get("seed_item_id", ""))
	var seed_amount := int(reward.get("seed_amount", 0))
	if not seed_item_id.is_empty() and seed_amount > 0:
		if _can_add_inventory_item(seed_item_id, seed_amount):
			_add_inventory_item(seed_item_id, seed_amount)
		else:
			_drop_item_at_cell(town_map.BOARD_CELL, seed_item_id, seed_amount)
	for reward_id in reward.keys():
		var reward_key := str(reward_id)
		if ["gold", "friendship", "seed_item_id", "seed_amount"].has(reward_key):
			continue
		var amount := int(reward[reward_id])
		if amount <= 0:
			continue
		if _can_add_inventory_item(reward_key, amount):
			_add_inventory_item(reward_key, amount)
		else:
			_drop_item_at_cell(town_map.BOARD_CELL, reward_key, amount)

func _festival_entry_for_item_id(item_id: String) -> Dictionary:
	if _get_inventory_item_count(item_id) <= 0:
		return {}
	var crop_id := _crop_id_for_crop_item(item_id)
	if not crop_id.is_empty():
		var quality := _crop_quality_for_crop_item(item_id)
		return {
			"item_id": item_id,
			"base_item_id": _crop_item_id(crop_id),
			"quality": quality,
			"score": _festival_entry_score(crop_id, quality, "crop"),
			"category": "crop",
		}
	if FISH_QUALITY_ITEM_IDS.has(item_id) or _is_base_fish_item_id(item_id):
		var fish_id := _base_fish_id_for_item(item_id)
		var fish_quality := _fish_quality_for_item(item_id)
		return {
			"item_id": item_id,
			"base_item_id": fish_id,
			"quality": fish_quality,
			"score": _festival_entry_score(fish_id, fish_quality, "fish"),
			"category": "fish",
		}
	var food_id := _food_id_for_food_item(item_id)
	if not food_id.is_empty():
		var food_quality := _food_quality_for_food_item(item_id)
		return {
			"item_id": item_id,
			"base_item_id": food_id,
			"quality": food_quality,
			"score": _festival_entry_score(food_id, food_quality, "food"),
			"category": "food",
		}
	return {
		"item_id": item_id,
		"base_item_id": item_id,
		"quality": QUALITY_NORMAL,
		"score": _festival_entry_score(item_id, QUALITY_NORMAL, "resource"),
		"category": "resource",
	}

func _claim_festival_activity(option_id: String) -> void:
	var festival := _today_town_festival()
	if festival.is_empty() or _has_claimed_today_festival():
		_close_festival_activity_panel()
		return
	var festival_name := str(festival.get("title_zh" if language == "zh" else "title_en", ""))
	var submitted_sample := false
	var submitted_entry := false
	var entry_score := 0
	var entry_name := ""
	var reward := _festival_reward_data(false)
	if option_id == "join":
		submitted_sample = _can_submit_festival_sample(festival)
		if submitted_sample:
			reward = _festival_reward_data(true)
			_remove_festival_sample_requirements(festival)
	else:
		var entry := _festival_entry_for_item_id(option_id)
		if entry.is_empty():
			status_message = _text("提交项目已经不在背包里。", "That entry is no longer in your bag.")
			_play_player_feedback("error", status_message)
			_update_hud()
			return
		if not _remove_inventory_item(option_id, 1):
			status_message = _text("提交项目已经不在背包里。", "That entry is no longer in your bag.")
			_play_player_feedback("error", status_message)
			_update_hud()
			return
		submitted_entry = true
		entry_score = int(entry.get("score", 0))
		entry_name = _storage_item_name(option_id)
		reward = _merge_festival_reward_data(reward, _festival_activity_bonus_rewards(entry_score))
	_grant_festival_reward(reward)
	festival_claimed_days[_festival_claim_key()] = true
	_sync_season_visuals()
	if submitted_entry:
		status_message = _text("提交%s参加%s：评分 %d，%s" % [entry_name, festival_name, entry_score, _festival_reward_text(reward)], "Submitted %s to %s: score %d, %s" % [entry_name, festival_name, entry_score, _festival_reward_text(reward)])
	elif submitted_sample:
		status_message = _text("提交节日样品并参加%s：%s" % [festival_name, _festival_reward_text(reward)], "Submitted festival sample and joined %s: %s" % [festival_name, _festival_reward_text(reward)])
	else:
		status_message = _text("参加%s：%s" % [festival_name, _festival_reward_text(reward)], "Joined %s: %s" % [festival_name, _festival_reward_text(reward)])
	_play_player_feedback("coin", status_message)
	_update_inventory_panel()
	_update_quest_log_panel()
	festival_activity_panel.close_panel()
	is_paused = false
	player.set_input_enabled(true)
	_open_reward_summary_panel(_text("节日活动", "Festival Activity"), status_message, reward)
	_update_hud()

func _festival_reward_text(reward: Dictionary) -> String:
	var parts: Array[String] = [
		_text("%d金币" % int(reward.get("gold", 0)), "%dG" % int(reward.get("gold", 0))),
		_text("全体好感 +%d" % int(reward.get("friendship", 0)), "all friendship +%d" % int(reward.get("friendship", 0))),
	]
	var seed_item_id := str(reward.get("seed_item_id", ""))
	if not seed_item_id.is_empty() and int(reward.get("seed_amount", 0)) > 0:
		parts.append("%s x%d" % [_storage_item_name(seed_item_id), int(reward.get("seed_amount", 0))])
	for reward_id in reward.keys():
		var reward_key := str(reward_id)
		if ["gold", "friendship", "seed_item_id", "seed_amount"].has(reward_key):
			continue
		var amount := int(reward.get(reward_id, 0))
		if amount > 0:
			parts.append("%s x%d" % [_storage_item_name(reward_key), amount])
	return "、".join(parts) if language == "zh" else ", ".join(parts)

func _festival_sample_requirement_text(festival: Dictionary) -> String:
	var requirements: Dictionary = festival.get("submit_requires", {})
	if requirements.is_empty():
		return _text("没有样品提交", "No sample turn-in")
	var parts: Array[String] = []
	for item_id in requirements.keys():
		var required := int(requirements[item_id])
		var owned := mini(_inventory_count_for_requirement(str(item_id)), required)
		parts.append("%s %d/%d" % [_storage_item_name(str(item_id)), owned, required])
	return " / ".join(parts)

func _can_submit_festival_sample(festival: Dictionary) -> bool:
	var requirements: Dictionary = festival.get("submit_requires", {})
	if requirements.is_empty():
		return false
	for item_id in requirements.keys():
		if _inventory_count_for_requirement(str(item_id)) < int(requirements[item_id]):
			return false
	return true

func _remove_festival_sample_requirements(festival: Dictionary) -> void:
	var requirements: Dictionary = festival.get("submit_requires", {})
	for item_id in requirements.keys():
		_remove_requirement_item(str(item_id), int(requirements[item_id]))

func _town_notice_intel_lines() -> Array[String]:
	var forage_alert := _town_notice_forage_alert_text()
	if not forage_alert.is_empty():
		var intel := _today_forage_intel()
		return [
			_text("今日重点：%s" % forage_alert, "Focus: %s" % forage_alert),
			_text("条件线索：%s" % str(intel.get("condition", "")), "Condition clue: %s" % str(intel.get("condition", ""))),
			_text("已知信息：%s；%s" % [_forage_hint_text(str(intel.get("item_id", ""))), _town_notice_text()], "Known info: %s; %s" % [_forage_hint_text(str(intel.get("item_id", ""))), _town_notice_text()]),
		]
	var ready_phase_two := _next_ready_community_phase_two_goal()
	if not ready_phase_two.is_empty():
		return [
			_text("今日重点：旧会馆可提交", "Focus: Old Hall turn-in ready"),
			_text("条件线索：%s 已备齐" % _community_phase_two_goal_title(ready_phase_two), "Condition clue: %s is ready" % _community_phase_two_goal_title(ready_phase_two)),
			_text("已知信息：%s；%s" % [_community_phase_two_goal_reward_text(ready_phase_two), _town_notice_text()], "Known info: %s; %s" % [_community_phase_two_goal_reward_text(ready_phase_two), _town_notice_text()]),
		]
	var ready_bundle := _next_ready_community_bundle()
	if not ready_bundle.is_empty():
		return [
			_text("今日重点：旧会馆可提交", "Focus: Old Hall turn-in ready"),
			_text("条件线索：可提交 %s" % _community_bundle_title(ready_bundle), "Condition clue: %s is ready" % _community_bundle_title(ready_bundle)),
			_text("已知信息：%s；%s" % [_community_restoration_summary_text(), _town_notice_text()], "Known info: %s; %s" % [_community_restoration_summary_text(), _town_notice_text()]),
		]
	var festival := _today_town_festival()
	if festival.is_empty():
		if _community_phase_two_unlocked():
			var next_phase_two := _next_incomplete_community_phase_two_goal()
			if not next_phase_two.is_empty():
				var next_goal_id := str(next_phase_two.get("id", ""))
				return [
					_text("今日重点：%s" % _community_restoration_summary_text(), "Focus: %s" % _community_restoration_summary_text()),
					_text("条件线索：%s" % _community_phase_two_goal_source_hint(next_goal_id), "Condition clue: %s" % _community_phase_two_goal_source_hint(next_goal_id)),
					_text("已知信息：%s；%s" % [_next_community_bundle_hint(), _town_notice_text()], "Known info: %s; %s" % [_next_community_bundle_hint(), _town_notice_text()]),
				]
		return [
			_text("今日重点：%s" % _community_restoration_summary_text(), "Focus: %s" % _community_restoration_summary_text()),
			_text("条件线索：本周活动、生日与会馆修复目标", "Condition clue: weekly events, birthdays, and hall bundles"),
			_text("已知信息：%s；%s" % [_next_community_bundle_hint(), _town_notice_text()], "Known info: %s; %s" % [_next_community_bundle_hint(), _town_notice_text()]),
		]
	var festival_name := str(festival.get("title_zh" if language == "zh" else "title_en", ""))
	var condition := _text("今日可参加，奖励：%s" % _festival_reward_text(_festival_reward_data()), "Join today; reward: %s" % _festival_reward_text(_festival_reward_data()))
	if _has_claimed_today_festival():
		condition = _text("今日已参加，可继续查看公告", "Joined today; notice remains available")
	elif _can_submit_festival_sample(festival):
		condition = _text("可提交节日样品：%s；奖励：%s" % [_festival_sample_requirement_text(festival), _festival_reward_text(_festival_reward_data())], "Festival sample ready: %s; reward: %s" % [_festival_sample_requirement_text(festival), _festival_reward_text(_festival_reward_data())])
	else:
		condition = _text("样品目标：%s；基础奖励：%s" % [_festival_sample_requirement_text(festival), _festival_reward_text(_festival_reward_data())], "Sample goal: %s; base reward: %s" % [_festival_sample_requirement_text(festival), _festival_reward_text(_festival_reward_data())])
	return [
		_text("今日重点：%s" % festival_name, "Focus: %s" % festival_name),
		_text("条件线索：%s" % condition, "Condition clue: %s" % condition),
		_text("已知信息：%s；%s" % [str(festival.get("stall_zh" if language == "zh" else "stall_en", "")), _town_notice_text()], "Known info: %s; %s" % [str(festival.get("stall_zh" if language == "zh" else "stall_en", "")), _town_notice_text()]),
	]

func _use_town_notice_board() -> void:
	if _try_complete_ready_community_bundle():
		return
	var ready_phase_two := _next_ready_community_phase_two_goal()
	if not ready_phase_two.is_empty():
		_open_bulletin_board_panel()
		return
	var festival := _today_town_festival()
	if festival.is_empty():
		var forage_alert := _town_notice_forage_alert_text()
		status_message = forage_alert if not forage_alert.is_empty() else _town_notice_text()
		_play_player_feedback("action", status_message)
		_update_hud()
		return
	if _has_claimed_today_festival():
		status_message = "%s  |  %s" % [_town_notice_text(), _text("你今天已经参加过活动", "You already joined today's festival")]
		_play_player_feedback("action", status_message)
		_update_hud()
		return

	_open_festival_activity_panel(festival)
	return

	var submitted_sample := _can_submit_festival_sample(festival)
	var reward := _festival_reward_data()
	if submitted_sample:
		_remove_festival_sample_requirements(festival)
	gold += int(reward.get("gold", 0))
	var friendship_gain := int(reward.get("friendship", 0))
	for npc_id in NPC_DEFINITIONS.keys():
		_set_npc_friendship(str(npc_id), _npc_friendship(str(npc_id)) + friendship_gain)
	var seed_item_id := str(reward.get("seed_item_id", ""))
	var seed_amount := int(reward.get("seed_amount", 0))
	if _can_add_inventory_item(seed_item_id, seed_amount):
		_add_inventory_item(seed_item_id, seed_amount)
	else:
		_drop_item_at_cell(town_map.BOARD_CELL, seed_item_id, seed_amount)
	for reward_id in reward.keys():
		var reward_key := str(reward_id)
		if ["gold", "friendship", "seed_item_id", "seed_amount"].has(reward_key):
			continue
		var amount := int(reward[reward_id])
		if amount <= 0:
			continue
		if _can_add_inventory_item(reward_key, amount):
			_add_inventory_item(reward_key, amount)
		else:
			_drop_item_at_cell(town_map.BOARD_CELL, reward_key, amount)
	festival_claimed_days[_festival_claim_key()] = true
	var festival_name := str(festival.get("title_zh" if language == "zh" else "title_en", ""))
	status_message = _text("提交节日样品并参加%s：%s" % [festival_name, _festival_reward_text(reward)], "Submitted festival sample and joined %s: %s" % [festival_name, _festival_reward_text(reward)]) if submitted_sample else _text("参加%s：%s" % [festival_name, _festival_reward_text(reward)], "Joined %s: %s" % [festival_name, _festival_reward_text(reward)])
	_play_player_feedback("coin", status_message)
	_update_inventory_panel()
	_update_hud()

func _try_complete_ready_community_bundle() -> bool:
	var bundle := _next_ready_community_bundle()
	if bundle.is_empty():
		return false
	var bundle_id := str(bundle.get("id", ""))
	_remove_community_bundle_requirements(bundle)
	community_bundles_completed[bundle_id] = true
	_apply_community_bundle_reward(bundle)
	status_message = _text("旧会馆修复：%s，解锁%s" % [_community_bundle_title(bundle), _community_bundle_reward_text(bundle)], "Old Hall restored: %s, unlocked %s" % [_community_bundle_title(bundle), _community_bundle_reward_text(bundle)])
	if _greenhouse_advanced_unlocked():
		status_message = "%s %s" % [status_message, _text("温室扩建完成，星果种子进货。", "Greenhouse expanded; starfruit seeds are stocked.")]
	_play_player_feedback("coin", status_message)
	var summary_rewards := {}
	summary_rewards[_community_unlock_reward_id(str(bundle.get("unlock_key", bundle_id)))] = 1
	_open_reward_summary_panel(_text("旧会馆修复", "Old Hall Restored"), _community_bundle_title(bundle), summary_rewards)
	_sync_community_hall_visuals()
	_update_npc_schedules(true)
	_update_inventory_panel()
	_update_quest_log_panel()
	_update_hud()
	_save_game(false)
	return true

func _try_complete_ready_community_phase_two_goal() -> bool:
	var goal := _next_ready_community_phase_two_goal()
	if goal.is_empty():
		return false
	var goal_id := str(goal.get("id", ""))
	_remove_community_bundle_requirements(goal)
	_apply_community_phase_two_reward(goal)
	status_message = _text("旧会馆二阶段：%s，解锁%s" % [_community_phase_two_goal_title(goal), _community_phase_two_goal_reward_text(goal)], "Old Hall phase two: %s, unlocked %s" % [_community_phase_two_goal_title(goal), _community_phase_two_goal_reward_text(goal)])
	_play_player_feedback("coin", status_message)
	var summary_rewards := {}
	summary_rewards[_community_unlock_reward_id(_community_phase_two_goal_unlock_key(goal_id))] = 1
	_open_reward_summary_panel(_text("旧会馆二阶段", "Old Hall Phase Two"), _community_phase_two_goal_title(goal), summary_rewards)
	_sync_community_hall_visuals()
	_update_npc_schedules(true)
	_update_inventory_panel()
	_update_quest_log_panel()
	_save_game(false)
	_play_community_phase_two_completion_feedback(goal)
	_update_hud()
	return true

func _play_community_phase_two_completion_feedback(goal: Dictionary) -> void:
	var goal_id := str(goal.get("id", ""))
	if interior_map != null and interior_map.has_method("highlight_community_phase_two_goal"):
		interior_map.highlight_community_phase_two_goal(goal_id, 5.0)
	if feedback_layer != null and feedback_layer.has_method("play_screen_flash"):
		feedback_layer.play_screen_flash("community_hall", 0.42)
	var title := _community_phase_two_goal_title(goal)
	var message := _text("展台点亮：%s" % title, "Display lit: %s" % title)
	var comment := _community_phase_two_completion_comment(goal_id)
	var ceremony_text := "%s  |  %s" % [message, comment] if not comment.is_empty() else message
	status_message = "%s  |  %s" % [status_message, ceremony_text] if not status_message.is_empty() else ceremony_text
	_play_player_feedback("community_hall", message)

func _community_phase_two_completion_comment(goal_id: String) -> String:
	match goal_id:
		"greenhouse_exports":
			return _text("米拉会去更新进货单。", "Mira will update the stock sheet.")
		"deep_mine_samples":
			return _text("托马会把新矿道标到入口。", "Toma will mark the new shaft route.")
		"rare_fish_records":
			return _text("芬恩会在钓具摊挂上记录牌。", "Finn will hang the record sign by the tackle stall.")
		"premium_animal_goods":
			return _text("莉娜会检查动物屋改造箱。", "Lina will check the animal-house retrofit crate.")
		_:
			return ""

func _community_phase_two_confirm_data() -> Dictionary:
	var goal := _next_ready_community_phase_two_goal()
	if goal.is_empty():
		return {}
	var goal_id := str(goal.get("id", ""))
	return {
		"id": goal_id,
		"title": _community_phase_two_goal_title(goal),
		"warning": _text("提交后会扣除这些高价值材料。", "These valuable materials will be removed."),
		"cost_lines": _community_requirement_preview_lines(goal),
		"reward_lines": [_community_phase_two_goal_reward_text(goal)],
		"world_lines": _community_phase_two_world_change_lines(goal_id),
	}

func _community_requirement_preview_lines(bundle: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var requirements: Dictionary = bundle.get("requires", {})
	for item_id in requirements.keys():
		lines.append_array(_requirement_consumption_preview_lines(str(item_id), int(requirements[item_id])))
	return lines

func _requirement_consumption_preview_lines(item_id: String, amount: int) -> Array[String]:
	var lines: Array[String] = []
	if item_id.begins_with("friendship:"):
		lines.append(_text("%s好感达到 %d（不会扣除）" % [_npc_name(item_id.trim_prefix("friendship:")), amount], "%s bond reaches %d (not consumed)" % [_npc_name(item_id.trim_prefix("friendship:")), amount]))
		return lines
	if _is_base_fish_item_id(item_id):
		for quality in CROP_QUALITIES:
			var quality_item_id := _fish_item_id_for_quality(item_id, quality)
			var used := mini(_get_inventory_item_count(quality_item_id), amount - _preview_line_total_amount(lines))
			if used > 0:
				lines.append("%s x%d" % [_storage_item_name(quality_item_id), used])
		return lines
	if COOKED_ITEM_IDS.has(item_id):
		for quality in CROP_QUALITIES:
			var food_item_id := _food_item_id_for_quality(item_id, quality)
			var used := mini(_get_inventory_item_count(food_item_id), amount - _preview_line_total_amount(lines))
			if used > 0:
				lines.append("%s x%d" % [_storage_item_name(food_item_id), used])
		return lines
	if _is_base_animal_product_item_id(item_id):
		for quality in CROP_QUALITIES:
			var animal_item_id := _animal_product_quality_item_id(item_id, quality)
			var used := mini(_get_inventory_item_count(animal_item_id), amount - _preview_line_total_amount(lines))
			if used > 0:
				lines.append("%s x%d" % [_storage_item_name(animal_item_id), used])
		return lines
	lines.append("%s x%d" % [_storage_item_name(item_id), amount])
	return lines

func _preview_line_total_amount(lines: Array[String]) -> int:
	var total := 0
	for line in lines:
		var text := str(line)
		var marker := text.rfind("x")
		if marker >= 0:
			total += int(text.substr(marker + 1).strip_edges())
	return total

func _community_phase_two_world_change_lines(goal_id: String) -> Array[String]:
	match goal_id:
		"greenhouse_exports":
			return [_text("种子商店星果种子每日进货 +2", "Seed shop stocks +2 starfruit seeds daily"), _text("农场温室旁出现星果出口箱", "Starfruit export crate appears by the greenhouse")]
		"deep_mine_samples":
			return [_text("旧矿道入口额外下探 5 层", "Old mine shaft starts 5 floors deeper"), _text("矿洞入口标记更新", "Mine entrance marker updates")]
		"rare_fish_records":
			return [_text("钓具店会馆折扣额外 +5%", "Tackle shop hall discount gains +5%"), _text("小镇钓具摊出现稀有鱼记录牌", "Rare-fish record sign appears by the tackle stall")]
		"premium_animal_goods":
			return [_text("基础自动喂食额外覆盖 1 只动物", "Basic auto-feeding covers +1 animal"), _text("鸡舍和牛棚旁出现改造箱", "Upgrade crates appear by coop and barn")]
		_:
			return [_community_phase_two_goal_reward_text(_community_phase_two_goal_by_id(goal_id))]

func _remove_community_bundle_requirements(bundle: Dictionary) -> void:
	var requirements: Dictionary = bundle.get("requires", {})
	for item_id in requirements.keys():
		var requirement_id := str(item_id)
		var amount := int(requirements[item_id])
		if requirement_id.begins_with("friendship:"):
			continue
		if _is_base_fish_item_id(requirement_id):
			_remove_fish_ingredients(requirement_id, amount)
		elif COOKED_ITEM_IDS.has(requirement_id):
			_remove_food_quality_items(requirement_id, amount)
		elif _is_base_animal_product_item_id(requirement_id):
			_remove_animal_product_quality_items(requirement_id, amount)
		else:
			_remove_inventory_item(requirement_id, amount)

func _apply_community_bundle_reward(bundle: Dictionary) -> void:
	var unlock_key := str(bundle.get("unlock_key", ""))
	if unlock_key.is_empty():
		return
	community_unlocks[unlock_key] = true
	match unlock_key:
		"greenhouse_marker":
			_add_inventory_item("pasture_grass_seeds", 4)
		"mine_shortcut":
			mine_deepest_unlocked_floor = maxi(mine_deepest_unlocked_floor, 5)
		"tackle_discount":
			_add_inventory_item(FISH_BAIT_ADVANCED, 2)
		"auto_feed_boost":
			if coop_built:
				coop_feed_stock = mini(_coop_feed_capacity(), coop_feed_stock + 4)
			if barn_built:
				barn_feed_stock = mini(_barn_feed_capacity(), barn_feed_stock + 4)
		"festival_boost":
			_add_inventory_item("turnip_seeds", 3)
		"town_dialogue":
			for npc_id in NPC_DEFINITIONS.keys():
				_set_npc_friendship(str(npc_id), _npc_friendship(str(npc_id)) + 3)

func _apply_community_phase_two_reward(goal: Dictionary) -> void:
	var unlock_key := str(goal.get("unlock_key", ""))
	if unlock_key.is_empty():
		return
	community_unlocks[unlock_key] = true
	match unlock_key:
		"phase2_greenhouse_exports":
			_add_inventory_item(_seed_item_id(GREENHOUSE_RARE_CROP_ID), 2)
			seed_shop_stock[GREENHOUSE_RARE_CROP_ID] = _daily_seed_stock(GREENHOUSE_RARE_CROP_ID)
		"phase2_deep_mine":
			mine_deepest_unlocked_floor = maxi(mine_deepest_unlocked_floor, MINE_ELEVATOR_INTERVAL)
		"phase2_rare_fish":
			_add_inventory_item(FISH_BAIT_ADVANCED, 2)
		"phase2_premium_animals":
			if coop_built:
				coop_feed_stock = mini(_coop_feed_capacity(), coop_feed_stock + 2)
			if barn_built:
				barn_feed_stock = mini(_barn_feed_capacity(), barn_feed_stock + 2)

func _is_community_unlock_reward_id(reward_id: String) -> bool:
	return reward_id.begins_with("community_unlock:")

func _community_unlock_reward_id(unlock_key: String) -> String:
	return "community_unlock:%s" % unlock_key

func _community_unlock_key_from_reward_id(reward_id: String) -> String:
	return reward_id.trim_prefix("community_unlock:")

func _community_unlock_reward_text(unlock_key: String, target_language: String) -> String:
	match unlock_key:
		"greenhouse_marker":
			return "温室占位已标记" if target_language == "zh" else "Greenhouse marker placed"
		"mine_shortcut":
			return "矿洞入口捷径" if target_language == "zh" else "Mine entrance shortcut"
		"tackle_discount":
			return "钓具折扣 +5%" if target_language == "zh" else "Tackle discount +5%"
		"auto_feed_boost":
			return "基础自动喂食改造" if target_language == "zh" else "Basic auto-feeder retrofit"
		"festival_boost":
			return "节日奖励扩展" if target_language == "zh" else "Festival reward boost"
		"town_dialogue":
			return "镇民新对话" if target_language == "zh" else "New town dialogue"
		"phase2_greenhouse_exports":
			return "星果种子每日进货 +2" if target_language == "zh" else "Starfruit seed daily stock +2"
		"phase2_deep_mine":
			return "旧矿道额外下探 5 层" if target_language == "zh" else "Old shaft starts 5 floors deeper"
		"phase2_rare_fish":
			return "钓具折扣额外 +5%" if target_language == "zh" else "Extra tackle discount +5%"
		"phase2_premium_animals":
			return "基础自动喂食额外 +1 只" if target_language == "zh" else "Basic auto-feed covers +1 animal"
		_:
			return "旧会馆便利解锁" if target_language == "zh" else "Old Hall perk unlocked"

func _has_community_unlock(unlock_key: String) -> bool:
	return bool(community_unlocks.get(unlock_key, false))

func _weekly_town_event_text() -> String:
	var weekday := ((current_day - 1) % WEEKDAYS_ZH.size())
	match weekday:
		2:
			return _text("周三：托马会在广场收集矿石订单", "Wednesday: Toma collects ore orders in the square")
		5:
			return _text("周六：莉娜会在公告牌旁记录天气和作物", "Saturday: Lina records weather and crops by the board")
		_:
			return _text("本周公告：镇民正在熟悉新来的农场主", "Weekly notice: townsfolk are getting to know the new farmer")

func _npc_birthday_days_until(npc_id: String) -> int:
	var birthday: Dictionary = NPC_DEFINITIONS.get(npc_id, {}).get("birthday", {})
	var birthday_season := int(birthday.get("season", -1))
	var birthday_day := int(birthday.get("day", -1))
	if birthday_season < 0 or birthday_day < 1:
		return 999
	var today_index := _get_season_index() * DAYS_PER_SEASON + (_get_day_in_season() - 1)
	var birthday_index := birthday_season * DAYS_PER_SEASON + (birthday_day - 1)
	var year_days := DAYS_PER_SEASON * SEASONS_ZH.size()
	var days_until := birthday_index - today_index
	if days_until < 0:
		days_until += year_days
	return days_until

func _upcoming_npc_birthday_text() -> String:
	var birthday_lines: Array[String] = []
	for npc_id in NPC_DEFINITIONS.keys():
		var days_until := _npc_birthday_days_until(str(npc_id))
		if days_until > 7:
			continue
		if days_until == 0:
			birthday_lines.append(_text("今天%s生日" % _npc_name(str(npc_id)), "%s birthday today" % _npc_name(str(npc_id))))
		else:
			birthday_lines.append(_text("%d 天后%s生日" % [days_until, _npc_name(str(npc_id))], "%s birthday in %d day(s)" % [_npc_name(str(npc_id)), days_until]))
	if birthday_lines.is_empty():
		return _text("近期无生日", "No birthdays soon")
	return _text("生日：%s" % "、".join(birthday_lines), "Birthdays: %s" % "; ".join(birthday_lines))

func _available_relation_events_text() -> String:
	var npc_names: Array[String] = []
	for npc_id in NPC_DEFINITIONS.keys():
		if not _available_npc_relation_event(str(npc_id)).is_empty():
			npc_names.append(_npc_name(str(npc_id)))
	if npc_names.is_empty():
		return ""
	return _text("可触发关系事件：%s" % "、".join(npc_names), "Relationship event ready: %s" % ", ".join(npc_names))

func _town_calendar_text() -> String:
	var lines := [
		_upcoming_town_festival_text(),
		_weekly_town_event_text(),
		_upcoming_npc_birthday_text(),
		_available_relation_events_text(),
	]
	return "；".join(_non_empty_strings(lines)) if language == "zh" else "; ".join(_non_empty_strings(lines))

func _town_notice_text() -> String:
	var birthday_lines: Array[String] = []
	for npc_id in NPC_DEFINITIONS.keys():
		if _is_npc_birthday(str(npc_id)):
			birthday_lines.append(_text("今天是%s的生日，送礼好感额外 +%d" % [_npc_name(str(npc_id)), NPC_BIRTHDAY_GIFT_BONUS], "Today is %s's birthday; gifts gain +%d bonus friendship" % [_npc_name(str(npc_id)), NPC_BIRTHDAY_GIFT_BONUS]))
	var lines := [
		_community_restoration_summary_text(),
		_today_town_festival_text(),
		_weekly_town_event_text(),
		_outdoor_route_suggestion_text(),
	]
	lines.append_array(birthday_lines)
	return "；".join(_non_empty_strings(lines)) if language == "zh" else "; ".join(_non_empty_strings(lines))

func _town_notice_prompt_action_text() -> String:
	var ready_bundle := _next_ready_community_bundle()
	if not ready_bundle.is_empty():
		return _text("提交%s" % _community_bundle_title(ready_bundle), "Turn in %s" % _community_bundle_title(ready_bundle))
	var ready_phase_two := _next_ready_community_phase_two_goal()
	if not ready_phase_two.is_empty():
		return _text("提交%s" % _community_phase_two_goal_title(ready_phase_two), "Turn in %s" % _community_phase_two_goal_title(ready_phase_two))
	if _today_town_festival().is_empty():
		return _text("查看小镇公告", "Read town notice")
	if _has_claimed_today_festival():
		return _text("查看活动公告（已参加）", "Read festival notice (joined)")
	return _text("参加今日活动", "Join today's festival")

func _next_mira_gift_item_id() -> String:
	return _next_npc_gift_item_id("mira")

func _add_mira_friendship(amount: int, show_feedback := false) -> void:
	if amount <= 0:
		return
	_set_npc_friendship("mira", _npc_friendship("mira") + amount)
	if show_feedback:
		status_message = _text("米拉好感 +%d" % amount, "Mira friendship +%d" % amount)
		_play_player_feedback("coin", status_message)

func _normalize_crop_counts(raw_counts: Variant, fallback_turnip := 0) -> Dictionary:
	var normalized := {}
	for crop_id in CROP_ORDER:
		normalized[crop_id] = 0

	if typeof(raw_counts) == TYPE_DICTIONARY:
		var count_data: Dictionary = raw_counts
		for crop_id in CROP_ORDER:
			normalized[crop_id] = maxi(int(count_data.get(crop_id, 0)), 0)
	else:
		normalized["turnip"] = maxi(fallback_turnip, 0)
	return normalized

func _normalize_seed_counts(raw_counts: Variant, fallback_turnip := 0) -> Dictionary:
	var normalized := {}
	for crop_id in SEED_SELECTION_ORDER:
		normalized[crop_id] = 0
	if typeof(raw_counts) == TYPE_DICTIONARY:
		var count_data: Dictionary = raw_counts
		for crop_id in SEED_SELECTION_ORDER:
			normalized[crop_id] = maxi(int(count_data.get(crop_id, 0)), 0)
	else:
		normalized["turnip"] = maxi(fallback_turnip, 0)
	return normalized

func _normalize_quality_crop_counts(raw_counts: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_counts) != TYPE_DICTIONARY:
		return normalized
	var count_data: Dictionary = raw_counts
	for crop_id in count_data.keys():
		var crop_key := str(crop_id)
		if not CROP_ORDER.has(crop_key) or typeof(count_data[crop_id]) != TYPE_DICTIONARY:
			continue
		var quality_data: Dictionary = count_data[crop_id]
		var normalized_quality := {}
		for quality in [QUALITY_SILVER, QUALITY_GOLD]:
			var count := maxi(int(quality_data.get(quality, 0)), 0)
			if count > 0:
				normalized_quality[quality] = count
		if not normalized_quality.is_empty():
			normalized[crop_key] = normalized_quality
	return normalized

func _normalize_quality_egg_counts(raw_counts: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_counts) != TYPE_DICTIONARY:
		return normalized
	var count_data: Dictionary = raw_counts
	for quality in [QUALITY_SILVER, QUALITY_GOLD]:
		var count := maxi(int(count_data.get(quality, 0)), 0)
		if count > 0:
			normalized[quality] = count
	return normalized

func _normalize_fish_counts(raw_counts: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_counts) != TYPE_DICTIONARY:
		return normalized
	var count_data: Dictionary = raw_counts
	var valid_item_ids := FISH_QUALITY_ITEM_IDS.duplicate()
	valid_item_ids.append_array(CRAB_POT_CATCH_ITEM_IDS)
	valid_item_ids.append_array(FORAGE_ITEM_IDS)
	for fish_id in valid_item_ids:
		var count := maxi(int(count_data.get(fish_id, 0)), 0)
		if count > 0:
			normalized[fish_id] = count
	return normalized

func _normalize_fish_records(raw_records: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_records) != TYPE_DICTIONARY:
		return normalized
	var record_data: Dictionary = raw_records
	for fish_id in FISH_ITEM_IDS:
		if typeof(record_data.get(fish_id, {})) != TYPE_DICTIONARY:
			continue
		var raw_record: Dictionary = record_data.get(fish_id, {})
		var count := maxi(int(raw_record.get("count", 0)), 0)
		var max_size := maxi(int(raw_record.get("max_size", 0)), 0)
		if count <= 0 and max_size <= 0:
			continue
		var quality := str(raw_record.get("best_quality", QUALITY_NORMAL))
		if not QUALITY_SCORE.has(quality):
			quality = QUALITY_NORMAL
		normalized[fish_id] = {
			"caught": true,
			"count": count,
			"max_size": max_size,
			"best_quality": quality,
			"perfect_count": maxi(int(raw_record.get("perfect_count", 0)), 0),
			"first_caught_day": maxi(int(raw_record.get("first_caught_day", 0)), 0),
		}
	return normalized

func _normalize_seed_stock(raw_stock: Variant, fallback_turnip := -1) -> Dictionary:
	var normalized := {}
	for crop_id in SEED_SELECTION_ORDER:
		normalized[crop_id] = _daily_seed_stock(crop_id)

	if typeof(raw_stock) == TYPE_DICTIONARY:
		var stock_data: Dictionary = raw_stock
		for crop_id in SEED_SELECTION_ORDER:
			normalized[crop_id] = clampi(int(stock_data.get(crop_id, _daily_seed_stock(crop_id))), 0, _daily_seed_stock(crop_id))
	elif fallback_turnip >= 0:
		normalized["turnip"] = clampi(fallback_turnip, 0, _daily_seed_stock("turnip"))
	return normalized

func _normalize_fishing_shop_stock(raw_stock: Variant) -> Dictionary:
	var normalized := {}
	for bait_id in FISHING_BAIT_IDS:
		var bait_product: Dictionary = FISHING_BAIT_PRODUCTS.get(bait_id, {})
		normalized[bait_id] = int(bait_product.get("stock", FISHING_SHOP_DAILY_BAIT_STOCK))
	for tackle_id in FISHING_TACKLE_IDS:
		var product: Dictionary = FISHING_TACKLE_PRODUCTS.get(tackle_id, {})
		normalized[tackle_id] = int(product.get("stock", 1))
	normalized[CRAB_POT_MAINTENANCE_KIT] = int(CRAB_POT_MAINTENANCE_KIT_PRODUCT.get("stock", 0))
	if typeof(raw_stock) == TYPE_DICTIONARY:
		var stock_data: Dictionary = raw_stock
		for bait_id in FISHING_BAIT_IDS:
			var bait_product: Dictionary = FISHING_BAIT_PRODUCTS.get(bait_id, {})
			var max_bait_stock := int(bait_product.get("stock", FISHING_SHOP_DAILY_BAIT_STOCK))
			normalized[bait_id] = clampi(int(stock_data.get(bait_id, max_bait_stock)), 0, max_bait_stock)
		for tackle_id in FISHING_TACKLE_IDS:
			var product: Dictionary = FISHING_TACKLE_PRODUCTS.get(tackle_id, {})
			var max_stock := int(product.get("stock", 1))
			normalized[tackle_id] = clampi(int(stock_data.get(tackle_id, max_stock)), 0, max_stock)
		var kit_max_stock := int(CRAB_POT_MAINTENANCE_KIT_PRODUCT.get("stock", 0))
		normalized[CRAB_POT_MAINTENANCE_KIT] = clampi(int(stock_data.get(CRAB_POT_MAINTENANCE_KIT, kit_max_stock)), 0, kit_max_stock)
	return normalized

func _normalize_mine_supply_stock(raw_stock: Variant) -> Dictionary:
	var normalized := {}
	for product: Dictionary in MINE_SUPPLY_PRODUCTS:
		var product_id := str(product.get("id", ""))
		normalized[product_id] = int(product.get("stock", 0))
	if typeof(raw_stock) == TYPE_DICTIONARY:
		var stock_data: Dictionary = raw_stock
		for product: Dictionary in MINE_SUPPLY_PRODUCTS:
			var product_id := str(product.get("id", ""))
			normalized[product_id] = clampi(int(stock_data.get(product_id, normalized[product_id])), 0, int(product.get("stock", 0)))
	return normalized

func _normalize_mine_supply_strategy(strategy_id: String) -> String:
	if MINE_SUPPLY_STRATEGIES.has(strategy_id):
		return strategy_id
	return "potion"

func _normalize_mine_supply_wheel_item(item_id: String) -> String:
	if MINE_SUPPLY_WHEEL_ITEMS.has(item_id):
		return item_id
	return ""

func _normalize_completed_quests(raw_completed: Variant, legacy_mira_quest_completed := false) -> Dictionary:
	var normalized := {}
	if typeof(raw_completed) == TYPE_DICTIONARY:
		var completed_data: Dictionary = raw_completed
		for quest_id in completed_data.keys():
			normalized[str(quest_id)] = bool(completed_data[quest_id])
	if legacy_mira_quest_completed:
		normalized["mira_turnip_delivery"] = true
	return normalized

func _normalize_bool_dictionary(raw_data: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_data) != TYPE_DICTIONARY:
		return normalized
	var data: Dictionary = raw_data
	for key in data.keys():
		normalized[str(key)] = bool(data[key])
	return normalized

func _normalize_nonnegative_int_dictionary(raw_data: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_data) != TYPE_DICTIONARY:
		return normalized
	var data: Dictionary = raw_data
	for key in data.keys():
		normalized[str(key)] = maxi(int(data[key]), 0)
	return normalized

func _normalize_npc_discovered_gifts(raw_data: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_data) != TYPE_DICTIONARY:
		return normalized
	var data: Dictionary = raw_data
	for npc_id in data.keys():
		if typeof(data[npc_id]) != TYPE_DICTIONARY:
			continue
		var gift_data: Dictionary = data[npc_id]
		var normalized_gifts := {}
		for item_id in gift_data.keys():
			var item_id_string := _gift_preference_lookup_id(str(item_id))
			if CHEST_ITEM_IDS.has(item_id_string):
				normalized_gifts[item_id_string] = _normalize_npc_gift_preference(str(gift_data[item_id]))
		if not normalized_gifts.is_empty():
			normalized[str(npc_id)] = normalized_gifts
	return normalized

func _normalize_npc_gift_preference(preference: String) -> String:
	if ["loved", "liked", "neutral", "disliked"].has(preference):
		return preference
	return "neutral"

func _normalize_board_quest(raw_quest: Variant, day: int) -> Dictionary:
	if typeof(raw_quest) != TYPE_DICTIONARY or day != current_day:
		return {}

	var quest_data: Dictionary = raw_quest
	if typeof(quest_data.get("requires", {})) != TYPE_DICTIONARY or typeof(quest_data.get("rewards", {})) != TYPE_DICTIONARY:
		return {}
	if str(quest_data.get("id", "")).is_empty():
		return {}
	return quest_data.duplicate(true)

func _normalize_board_quest_options(raw_options: Variant, day: int) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	if typeof(raw_options) != TYPE_ARRAY or day != current_day:
		return options

	for raw_option in raw_options:
		var quest := _normalize_board_quest(raw_option, day)
		if not quest.is_empty():
			options.append(quest)
	return options

func _normalize_quest_history(raw_history: Variant) -> Array[Dictionary]:
	var history: Array[Dictionary] = []
	if typeof(raw_history) != TYPE_ARRAY:
		return history

	for raw_entry in raw_history:
		if typeof(raw_entry) != TYPE_DICTIONARY:
			continue
		var entry_data: Dictionary = raw_entry
		var entry := {
			"id": str(entry_data.get("id", "")),
			"type": str(entry_data.get("type", "quest")),
			"title_zh": str(entry_data.get("title_zh", "")),
			"title_en": str(entry_data.get("title_en", "")),
			"giver_zh": str(entry_data.get("giver_zh", "")),
			"giver_en": str(entry_data.get("giver_en", "")),
			"day": maxi(int(entry_data.get("day", 0)), 0),
			"sort_tick": maxi(int(entry_data.get("sort_tick", int(entry_data.get("day", 0)) * 10000)), 0),
			"reward_zh": str(entry_data.get("reward_zh", "")),
			"reward_en": str(entry_data.get("reward_en", "")),
			"status_zh": str(entry_data.get("status_zh", "已完成")),
			"status_en": str(entry_data.get("status_en", "Completed")),
			"deepest_floor": maxi(int(entry_data.get("deepest_floor", 1)), 1),
			"net_zh": str(entry_data.get("net_zh", "")),
			"net_en": str(entry_data.get("net_en", "")),
		}
		if not str(entry["id"]).is_empty() and not str(entry["title_zh"]).is_empty():
			history.append(entry)
		if history.size() >= QUEST_HISTORY_LIMIT:
			break
	return history

func _normalize_mine_resource_log(raw_log: Variant) -> Dictionary:
	var normalized := {
		"totals": {},
		"ore_counts": {},
		"first_floors": {},
		"rare_counts": {},
		"gem_drops": 0,
		"extra_drops": 0,
	}
	if typeof(raw_log) != TYPE_DICTIONARY:
		return normalized
	var log_data: Dictionary = raw_log
	if typeof(log_data.get("totals", {})) == TYPE_DICTIONARY:
		var totals: Dictionary = log_data.get("totals", {})
		for item_id in totals.keys():
			normalized["totals"][str(item_id)] = maxi(int(totals[item_id]), 0)
	if typeof(log_data.get("ore_counts", {})) == TYPE_DICTIONARY:
		var ore_counts: Dictionary = log_data.get("ore_counts", {})
		for ore_type in ore_counts.keys():
			normalized["ore_counts"][str(ore_type)] = maxi(int(ore_counts[ore_type]), 0)
	if typeof(log_data.get("first_floors", {})) == TYPE_DICTIONARY:
		var first_floors: Dictionary = log_data.get("first_floors", {})
		for ore_type in first_floors.keys():
			var first_floor := int(first_floors[ore_type])
			if first_floor > 0:
				normalized["first_floors"][str(ore_type)] = first_floor
	if typeof(log_data.get("rare_counts", {})) == TYPE_DICTIONARY:
		var rare_counts: Dictionary = log_data.get("rare_counts", {})
		for ore_type in rare_counts.keys():
			normalized["rare_counts"][str(ore_type)] = maxi(int(rare_counts[ore_type]), 0)
	normalized["gem_drops"] = maxi(int(log_data.get("gem_drops", 0)), 0)
	normalized["extra_drops"] = maxi(int(log_data.get("extra_drops", 0)), 0)
	return normalized

func _get_inventory_used_slots() -> int:
	var used_slots := 0
	for item_id in CHEST_ITEM_IDS:
		if _get_inventory_item_count(item_id) > 0:
			used_slots += 1
	return used_slots

func _get_inventory_space_for_item(item_id: String) -> int:
	if not CHEST_ITEM_IDS.has(item_id):
		return 0

	var current_count := _get_inventory_item_count(item_id)
	if current_count > 0:
		return maxi(ITEM_STACK_LIMIT - current_count, 0)
	if _get_inventory_used_slots() >= INVENTORY_SLOT_LIMIT:
		return 0
	return ITEM_STACK_LIMIT

func _can_add_inventory_item(item_id: String, amount: int) -> bool:
	return amount > 0 and _get_inventory_space_for_item(item_id) >= amount

func _get_inventory_item_count(item_id: String) -> int:
	var seed_crop_id := _crop_id_for_seed_item(item_id)
	if not seed_crop_id.is_empty():
		return _seed_count(seed_crop_id)
	var crop_id := _crop_id_for_crop_item(item_id)
	if not crop_id.is_empty():
		return _quality_crop_count(crop_id, _crop_quality_for_crop_item(item_id))
	if ANIMAL_PRODUCT_EGG_IDS.has(item_id):
		return int(crafted_items.get(item_id, 0))
	if ANIMAL_PRODUCT_DUCK_EGG_IDS.has(item_id):
		return int(crafted_items.get(item_id, 0))
	if ANIMAL_PRODUCT_MILK_IDS.has(item_id):
		return int(crafted_items.get(item_id, 0))
	if ANIMAL_PRODUCT_GOAT_MILK_IDS.has(item_id):
		return int(crafted_items.get(item_id, 0))
	if ANIMAL_PRODUCT_WOOL_IDS.has(item_id):
		return int(crafted_items.get(item_id, 0))

	match item_id:
		"wood":
			return wood
		"stone":
			return stone
		"fiber":
			return fiber
		"copper_ore":
			return copper_ore
		"iron_ore":
			return iron_ore
		"gemstone":
			return gemstone
		_:
			return int(crafted_items.get(item_id, 0))

func _add_inventory_item(item_id: String, amount: int) -> void:
	if amount <= 0:
		return

	var seed_crop_id := _crop_id_for_seed_item(item_id)
	if not seed_crop_id.is_empty():
		seed_counts[seed_crop_id] = _seed_count(seed_crop_id) + amount
		return
	var crop_id := _crop_id_for_crop_item(item_id)
	if not crop_id.is_empty():
		_add_crop_item(crop_id, _crop_quality_for_crop_item(item_id), amount)
		return
	if ANIMAL_PRODUCT_EGG_IDS.has(item_id):
		crafted_items[item_id] = int(crafted_items.get(item_id, 0)) + amount
		return
	if ANIMAL_PRODUCT_DUCK_EGG_IDS.has(item_id):
		crafted_items[item_id] = int(crafted_items.get(item_id, 0)) + amount
		return
	if ANIMAL_PRODUCT_MILK_IDS.has(item_id):
		crafted_items[item_id] = int(crafted_items.get(item_id, 0)) + amount
		return
	if ANIMAL_PRODUCT_GOAT_MILK_IDS.has(item_id):
		crafted_items[item_id] = int(crafted_items.get(item_id, 0)) + amount
		return
	if ANIMAL_PRODUCT_WOOL_IDS.has(item_id):
		crafted_items[item_id] = int(crafted_items.get(item_id, 0)) + amount
		return

	match item_id:
		"wood":
			wood += amount
		"stone":
			stone += amount
		"fiber":
			fiber += amount
		"copper_ore":
			copper_ore += amount
		"iron_ore":
			iron_ore += amount
		"gemstone":
			gemstone += amount
		_:
			crafted_items[item_id] = int(crafted_items.get(item_id, 0)) + amount

func _remove_inventory_item(item_id: String, amount: int) -> bool:
	if amount <= 0 or _get_inventory_item_count(item_id) < amount:
		return false

	var seed_crop_id := _crop_id_for_seed_item(item_id)
	if not seed_crop_id.is_empty():
		seed_counts[seed_crop_id] = _seed_count(seed_crop_id) - amount
		return true
	var crop_id := _crop_id_for_crop_item(item_id)
	if not crop_id.is_empty():
		return _remove_crop_item(crop_id, _crop_quality_for_crop_item(item_id), amount)
	if ANIMAL_PRODUCT_EGG_IDS.has(item_id):
		crafted_items[item_id] = int(crafted_items.get(item_id, 0)) - amount
		if int(crafted_items[item_id]) <= 0:
			crafted_items.erase(item_id)
		return true
	if ANIMAL_PRODUCT_DUCK_EGG_IDS.has(item_id):
		crafted_items[item_id] = int(crafted_items.get(item_id, 0)) - amount
		if int(crafted_items[item_id]) <= 0:
			crafted_items.erase(item_id)
		return true
	if ANIMAL_PRODUCT_MILK_IDS.has(item_id):
		crafted_items[item_id] = int(crafted_items.get(item_id, 0)) - amount
		if int(crafted_items[item_id]) <= 0:
			crafted_items.erase(item_id)
		return true
	if ANIMAL_PRODUCT_GOAT_MILK_IDS.has(item_id):
		crafted_items[item_id] = int(crafted_items.get(item_id, 0)) - amount
		if int(crafted_items[item_id]) <= 0:
			crafted_items.erase(item_id)
		return true
	if ANIMAL_PRODUCT_WOOL_IDS.has(item_id):
		crafted_items[item_id] = int(crafted_items.get(item_id, 0)) - amount
		if int(crafted_items[item_id]) <= 0:
			crafted_items.erase(item_id)
		return true

	match item_id:
		"wood":
			wood -= amount
		"stone":
			stone -= amount
		"fiber":
			fiber -= amount
		"copper_ore":
			copper_ore -= amount
		"iron_ore":
			iron_ore -= amount
		"gemstone":
			gemstone -= amount
		_:
			crafted_items[item_id] = int(crafted_items.get(item_id, 0)) - amount
			if int(crafted_items[item_id]) <= 0:
				crafted_items.erase(item_id)
	return true

func _inventory_full_text() -> String:
	return _text("背包已满或堆叠已达上限", "Inventory full or stack limit reached")

func _show_inventory_full_feedback(target_cell: Vector2i) -> void:
	status_message = _inventory_full_text()
	_play_cell_feedback("error", target_cell, status_message)
	_update_hud()

func _storage_item_name(item_id: String) -> String:
	if not ArtisanStationService.product_definition(ARTISAN_STATION_DEFINITIONS, item_id).is_empty():
		return _artisan_output_name(item_id)
	var seed_crop_id := _crop_id_for_seed_item(item_id)
	if not seed_crop_id.is_empty():
		return _crop_seed_name(seed_crop_id)
	var crop_id := _crop_id_for_crop_item(item_id)
	if not crop_id.is_empty():
		return _crop_quality_item_name(crop_id, _crop_quality_for_crop_item(item_id))
	if ANIMAL_PRODUCT_EGG_IDS.has(item_id):
		return _egg_quality_item_name(_egg_quality_for_item(item_id))
	if ANIMAL_PRODUCT_DUCK_EGG_IDS.has(item_id):
		return _duck_egg_quality_item_name(_egg_quality_for_item(item_id))
	if ANIMAL_PRODUCT_MILK_IDS.has(item_id):
		return _milk_quality_item_name(_egg_quality_for_item(item_id))
	if ANIMAL_PRODUCT_GOAT_MILK_IDS.has(item_id):
		return _goat_milk_quality_item_name(_egg_quality_for_item(item_id))
	if ANIMAL_PRODUCT_WOOL_IDS.has(item_id):
		return _wool_quality_item_name(_egg_quality_for_item(item_id))
	if _is_crab_pot_catch_item(item_id):
		return _crab_pot_catch_name(item_id)
	if _is_forage_item(item_id):
		return _forage_item_name(item_id)
	if item_id == FISHING_TRASH_ITEM:
		return _text("漂来的垃圾", "Drift Trash")
	if FISH_QUALITY_ITEM_IDS.has(item_id):
		return _fish_quality_item_name(_base_fish_id_for_item(item_id), _fish_quality_for_item(item_id))

	match item_id:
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
		FERTILIZER_BASIC:
			return _text("基础肥料", "Basic Fertilizer")
		FERTILIZER_QUALITY:
			return _text("优质肥料", "Quality Fertilizer")
		FISH_BAIT:
			return _text("鱼饵", "Bait")
		FISH_BAIT_ADVANCED:
			return _text("高级鱼饵", "Advanced Bait")
		FISH_BAIT_MAGNET:
			return _text("磁铁鱼饵", "Magnet Bait")
		CRAB_POT_MAINTENANCE_KIT:
			return _text("蟹笼维护包", "Crab Pot Kit")
		TACKLE_CORK_BOBBER:
			return _text("软木浮标", "Cork Bobber")
		TACKLE_TREASURE_BOBBER:
			return _text("宝箱浮标", "Treasure Bobber")
		TACKLE_STEADY_BOBBER:
			return _text("稳定浮标", "Steady Bobber")
		"mine_ladder_kit":
			return _text("临时梯子", "Ladder Kit")
		"mine_bomb":
			return _text("简易炸弹", "Simple Bomb")
		_:
			var food_id := _food_id_for_food_item(item_id)
			if not food_id.is_empty():
				return _food_quality_item_name(food_id, _food_quality_for_food_item(item_id))
			return _craft_item_name(item_id)

func _storage_item_names() -> Dictionary:
	var names := {}
	for item_id in CHEST_ITEM_IDS:
		names[item_id] = _storage_item_name(item_id)
	return names

func _best_available_fertilizer_id() -> String:
	if _get_inventory_item_count(FERTILIZER_QUALITY) > 0:
		return FERTILIZER_QUALITY
	if _get_inventory_item_count(FERTILIZER_BASIC) > 0:
		return FERTILIZER_BASIC
	return ""

func _soil_quality_for_fertilizer(fertilizer_id: String) -> String:
	if fertilizer_id == FERTILIZER_QUALITY:
		return SOIL_QUALITY_QUALITY
	if fertilizer_id == FERTILIZER_BASIC:
		return SOIL_QUALITY_FERTILIZED
	return SOIL_QUALITY_NORMAL

func _soil_quality_bonus_score(soil_quality: String) -> int:
	match soil_quality:
		SOIL_QUALITY_QUALITY:
			return 2
		SOIL_QUALITY_FERTILIZED:
			return 1
		_:
			return 0

func _soil_quality_name(soil_quality: String) -> String:
	match soil_quality:
		SOIL_QUALITY_QUALITY:
			return _text("优质土壤", "Quality soil")
		SOIL_QUALITY_FERTILIZED:
			return _text("已施肥", "Fertilized")
		_:
			return _text("普通", "Normal")

# 制作消耗基础资源，成品进入背包并可进入放置模式。
func _on_craft_requested(recipe_id: String) -> void:
	if recipe_panel_mode == "kitchen":
		_on_cook_requested(recipe_id)
		return
	var fishing_rod_next_level := _fishing_rod_upgrade_level_from_recipe(recipe_id)
	if fishing_rod_next_level > 0:
		_try_upgrade_fishing_rod(fishing_rod_next_level)
		return
	var tool_id := _tool_id_from_upgrade_recipe(recipe_id)
	if not tool_id.is_empty():
		_try_upgrade_tool(tool_id)
		return

	var recipe := _get_crafting_recipe(recipe_id)
	if recipe.is_empty():
		return
	if not _is_crafting_recipe_unlocked(recipe):
		status_message = _crafting_recipe_unlock_text(recipe, language)
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	if not _can_afford_recipe(recipe):
		status_message = _text("材料不足", "Not enough materials")
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	if not _can_add_inventory_item(recipe_id, 1):
		status_message = _inventory_full_text()
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	_spend_recipe_cost(recipe)
	_add_inventory_item(recipe_id, 1)
	status_message = _text("制作完成：%s" % str(recipe.get("zh", "")), "Crafted: %s" % str(recipe.get("en", "")))
	_play_player_feedback("action", status_message)
	_update_hud()

func _on_cook_requested(recipe_id: String) -> void:
	var recipe := _get_cooking_recipe(recipe_id)
	if recipe.is_empty():
		return
	if not _is_cooking_recipe_unlocked(recipe_id):
		status_message = _text("配方未解锁：%s" % _cooking_recipe_unlock_text(recipe_id, "zh"), "Recipe locked: %s" % _cooking_recipe_unlock_text(recipe_id, "en"))
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	if not _can_afford_inventory_recipe(recipe):
		status_message = _text("食材不足", "Not enough ingredients")
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	var output_quality := _recipe_output_quality(recipe)
	var output_item_id := _food_item_id_for_quality(recipe_id, output_quality)
	if not _can_add_inventory_item(output_item_id, 1):
		status_message = _inventory_full_text()
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	_spend_inventory_recipe_cost(recipe)
	_add_inventory_item(output_item_id, 1)
	cooked_counts[recipe_id] = int(cooked_counts.get(recipe_id, 0)) + 1
	status_message = _text("料理完成：%s" % _food_quality_item_name(recipe_id, output_quality), "Cooked: %s" % _food_quality_item_name(recipe_id, output_quality))
	var gift_hint := _known_gift_hint_text(output_item_id)
	if not gift_hint.is_empty():
		status_message = "%s  |  %s" % [status_message, gift_hint]
	_play_player_feedback("action", status_message)
	_update_hud()

func _on_player_eat_food_requested() -> void:
	if _available_foods().is_empty():
		status_message = _text("背包里没有料理", "No food in bag")
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	_open_food_select_panel()

func _use_quick_mine_supply() -> void:
	status_message = _text("矿洞补给已移除；破坏石头来找梯子", "Mine supplies removed: break rocks to find ladders")
	_play_player_feedback("error", status_message)
	_update_hud()

func _use_bound_mine_supply(item_id: String) -> void:
	# 绑定槽优先尊重玩家选择；不可用时给出明确反馈。
	if _is_mine_supply_item(item_id):
		if _get_inventory_item_count(item_id) <= 0:
			status_message = _text("绑定的%s数量不足" % _storage_item_name(item_id), "Bound %s is out of stock" % _storage_item_name(item_id))
			_play_player_feedback("error", status_message)
			_update_hud()
			return
		if _needs_mine_supply_confirmation(item_id) and not _is_mine_supply_confirmation_ready(item_id):
			_start_mine_supply_confirmation(item_id)
			return
		_clear_mine_supply_confirmation()
		_try_use_mine_supply_item(item_id)
		return
	if _get_inventory_item_count(item_id) <= 0:
		status_message = _text("绑定的%s数量不足" % _storage_item_name(item_id), "Bound %s is out of stock" % _storage_item_name(item_id))
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	if mine_supply_cooldown > 0.0:
		status_message = _text("补给冷却中：%.1f 秒" % mine_supply_cooldown, "Supply cooldown: %.1fs" % mine_supply_cooldown)
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	if not _is_quick_mine_supply_useful(item_id):
		status_message = _text("现在暂不需要%s" % _storage_item_name(item_id), "%s is not useful right now" % _storage_item_name(item_id))
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	_eat_food(item_id)
	mine_supply_cooldown = MINE_SUPPLY_FOOD_COOLDOWN_SECONDS
	_update_hud()

func _update_mine_supply_timers(delta: float) -> void:
	pass

func _needs_mine_supply_confirmation(item_id: String) -> bool:
	return false

func _is_mine_supply_confirmation_ready(item_id: String) -> bool:
	if pending_mine_supply_item_id != item_id or pending_mine_supply_time <= 0.0:
		return false
	if item_id == "mine_bomb":
		return pending_mine_supply_target_cell == _mine_bomb_target_cell()
	return true

func _start_mine_supply_confirmation(item_id: String) -> void:
	pending_mine_supply_item_id = item_id
	pending_mine_supply_time = MINE_SUPPLY_CONFIRM_SECONDS
	if item_id == "mine_bomb":
		pending_mine_supply_target_cell = _mine_bomb_target_cell()
		mine_map.show_supply_preview(_mine_bomb_preview_cells(pending_mine_supply_target_cell), "bomb")
		status_message = _text("预览炸弹范围，再按 %s 确认投放" % _get_action_key_label("quick_mine_supply"), "Preview bomb range, press %s again to confirm" % _get_action_key_label("quick_mine_supply"))
	else:
		pending_mine_supply_target_cell = Vector2i(-9999, -9999)
		status_message = _text("再按 %s 使用临时梯子下到 B%d（今日 %d/%d）" % [_get_action_key_label("quick_mine_supply"), mine_map.current_floor + 1, mine_ladder_uses_today, MINE_LADDER_DAILY_LIMIT], "Press %s again to use ladder to B%d (today %d/%d)" % [_get_action_key_label("quick_mine_supply"), mine_map.current_floor + 1, mine_ladder_uses_today, MINE_LADDER_DAILY_LIMIT])
	_play_player_feedback("action", status_message)
	_update_hud()

func _clear_mine_supply_confirmation() -> void:
	pending_mine_supply_item_id = ""
	pending_mine_supply_target_cell = Vector2i(-9999, -9999)
	pending_mine_supply_time = 0.0
	if mine_map != null:
		mine_map.clear_supply_preview()

func _mine_bomb_target_cell() -> Vector2i:
	return _get_target_cell(_get_player_foot_position(), player.facing_direction)

func _mine_bomb_preview_cells(center_cell: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if _mine_bomb_radius() <= 1:
		return [center_cell, center_cell + Vector2i.RIGHT, center_cell + Vector2i.LEFT, center_cell + Vector2i.UP, center_cell + Vector2i.DOWN]
	for y in range(-1, 2):
		for x in range(-1, 2):
			cells.append(center_cell + Vector2i(x, y))
	return cells

func _mine_bomb_radius() -> int:
	return 2 if _mine_reputation_level() >= 4 else 1

func _mine_bomb_tier_name() -> String:
	return _text("中型 3x3", "Medium 3x3") if _mine_bomb_radius() > 1 else _text("小型十字", "Small cross")

func _open_mine_supply_wheel() -> void:
	status_message = _text("矿洞补给轮盘已移除", "Mine supply wheel removed")
	_play_player_feedback("error", status_message)
	_update_hud()

func _close_mine_supply_wheel() -> void:
	if not mine_supply_wheel_open:
		return
	mine_supply_wheel_open = false
	_update_hud()

func _bind_mine_supply_slot(item_id: String) -> void:
	item_id = _normalize_mine_supply_wheel_item(item_id)
	if item_id.is_empty():
		return
	mine_supply_bound_item_id = item_id
	mine_supply_wheel_open = false
	status_message = _text("矿洞快捷槽绑定：%s" % _storage_item_name(item_id), "Mine quick slot bound: %s" % _storage_item_name(item_id))
	_play_player_feedback("save", status_message)
	_update_hud()

func _cycle_mine_supply_strategy() -> void:
	status_message = _text("矿洞补给策略已移除", "Mine supply strategy removed")
	_play_player_feedback("action", status_message)
	_update_hud()

func _best_quick_mine_supply_item() -> String:
	return ""

func _mine_supply_strategy_order() -> Array[String]:
	return []

func _is_quick_mine_supply_useful(item_id: String) -> bool:
	return false

func _mine_supply_strategy_name(strategy_id: String) -> String:
	match strategy_id:
		"coffee":
			return _text("咖啡优先", "Coffee First")
		"drop":
			return _text("掉落优先", "Drop First")
		_:
			return _text("药水优先", "Potion First")

func _mine_quick_supply_hud_data() -> Dictionary:
	return {}

func _mine_supply_wheel_hud_items() -> Array[Dictionary]:
	return []

func _mine_supply_pending_hud_text() -> String:
	if pending_mine_supply_item_id.is_empty() or pending_mine_supply_time <= 0.0:
		return ""
	if pending_mine_supply_item_id == "mine_bomb":
		return _text("再按确认炸弹 %.1fs" % pending_mine_supply_time, "Confirm bomb %.1fs" % pending_mine_supply_time)
	if pending_mine_supply_item_id == "mine_ladder_kit":
		return _text("再按确认下楼 %.1fs" % pending_mine_supply_time, "Confirm ladder %.1fs" % pending_mine_supply_time)
	return ""

func _mine_supply_buff_hud_text() -> String:
	var parts: Array[String] = []
	if mine_time_slow_bonus > 0.0 and mine_time_slow_minutes_remaining > 0:
		parts.append(_text("咖啡 %s" % _format_minutes_short(mine_time_slow_minutes_remaining), "Coffee %s" % _format_minutes_short(mine_time_slow_minutes_remaining)))
	if mine_drop_bonus > 0 and mine_drop_bonus_minutes_remaining > 0:
		parts.append(_text("炖汤 +%d / 梯子 +%d%% %s" % [mine_drop_bonus, int(_mine_ladder_luck_bonus() * 100.0), _format_minutes_short(mine_drop_bonus_minutes_remaining)], "Stew +%d / ladder +%d%% %s" % [mine_drop_bonus, int(_mine_ladder_luck_bonus() * 100.0), _format_minutes_short(mine_drop_bonus_minutes_remaining)]))
	return "  ".join(parts)

func _is_bound_mine_supply_available(item_id: String) -> bool:
	return false

func _eat_food_from_inventory_panel(food_id: String) -> void:
	_eat_food(food_id)
	_update_inventory_panel()

func _on_food_selected(food_id: String) -> void:
	_eat_food(food_id)
	if _available_foods().is_empty():
		_close_food_select_panel()
	else:
		_update_food_select_panel()

func _open_food_select_panel() -> void:
	is_paused = true
	inventory_panel.visible = false
	crafting_panel.close_panel()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	coop_panel.close_panel()
	pause_menu.close_menu()
	settings_panel.close_panel()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_food_select_panel()
	food_select_panel.open_panel()
	_update_hud()

func _close_food_select_panel() -> void:
	food_select_panel.close_panel()
	is_paused = false
	player.set_input_enabled(true)
	_update_hud()

func _toggle_fishing_gear_panel() -> void:
	if fishing_gear_panel.visible:
		_close_fishing_gear_panel()
	else:
		_open_fishing_gear_panel()

func _open_fishing_gear_panel() -> void:
	if settings_panel.visible or pause_menu.visible or fishing_minigame.visible:
		return
	is_paused = true
	inventory_panel.visible = false
	crafting_panel.close_panel()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	food_select_panel.close_panel()
	coop_panel.close_panel()
	pause_menu.close_menu()
	settings_panel.close_panel()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_fishing_gear_panel()
	fishing_gear_panel.open_panel()
	_update_hud()

func _close_fishing_gear_panel() -> void:
	fishing_gear_panel.close_panel()
	is_paused = false
	player.set_input_enabled(true)
	_update_hud()

func _on_fishing_bait_selected(bait_id: String) -> void:
	if not _can_select_fishing_bait(bait_id):
		var requirement_text := _fishing_bait_requirement_text(bait_id)
		status_message = _text(
			"暂不能装备鱼饵：%s" % requirement_text if not requirement_text.is_empty() else "还没有这种鱼饵",
			"Cannot equip bait: %s" % requirement_text if not requirement_text.is_empty() else "You do not own this bait"
		)
		_play_player_feedback("error", status_message)
		_update_fishing_gear_panel()
		_update_hud()
		return
	equipped_fishing_bait_id = bait_id
	fishing_bait_enabled = not bait_id.is_empty()
	status_message = _text("鱼饵：不使用" if bait_id.is_empty() else "装备鱼饵：%s" % _storage_item_name(bait_id), "Bait: none" if bait_id.is_empty() else "Equipped bait: %s" % _storage_item_name(bait_id))
	_play_player_feedback("action", status_message)
	_update_fishing_gear_panel()
	_update_hud()

func _on_fishing_tackle_selected(tackle_id: String) -> void:
	if not _can_equip_fishing_tackle(tackle_id):
		var requirement_text := _fishing_tackle_requirement_text(tackle_id)
		status_message = _text(
			"暂不能装备：%s" % requirement_text if not requirement_text.is_empty() else "还没有这个浮标",
			"Cannot equip: %s" % requirement_text if not requirement_text.is_empty() else "You do not own this bobber"
		)
		_play_player_feedback("error", status_message)
		_update_fishing_gear_panel()
		_update_hud()
		return
	equipped_fishing_tackle_id = tackle_id
	status_message = _text("浮标：无" if tackle_id.is_empty() else "装备浮标：%s" % _storage_item_name(tackle_id), "Bobber: none" if tackle_id.is_empty() else "Equipped: %s" % _storage_item_name(tackle_id))
	_play_player_feedback("action", status_message)
	_update_fishing_gear_panel()
	_update_hud()

func _open_coop_panel() -> void:
	if (not _is_on_farm() and current_interior_room != INTERIOR_COOP_ID) or not coop_built:
		return
	animal_panel_mode = "coop"
	is_paused = true
	inventory_panel.visible = false
	crafting_panel.close_panel()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	food_select_panel.close_panel()
	coop_panel.close_panel()
	pause_menu.close_menu()
	settings_panel.close_panel()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_coop_panel()
	coop_panel.open_panel()
	_update_hud()

func _open_barn_panel() -> void:
	if (not _is_on_farm() and current_interior_room != INTERIOR_BARN_ID) or not barn_built:
		return
	animal_panel_mode = "barn"
	is_paused = true
	inventory_panel.visible = false
	crafting_panel.close_panel()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	food_select_panel.close_panel()
	coop_panel.close_panel()
	pause_menu.close_menu()
	settings_panel.close_panel()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_barn_panel()
	coop_panel.open_panel()
	_update_hud()

func _close_coop_panel() -> void:
	coop_panel.close_panel()
	animal_panel_mode = ""
	is_paused = false
	player.set_input_enabled(true)
	_update_placement_preview()
	_update_hud()

func _on_coop_panel_feed_requested() -> void:
	if animal_panel_mode == "barn":
		if _feed_cows(FarmGround.BARN_CELL):
			_update_barn_panel()
		return
	if _feed_chickens(FarmGround.COOP_CELL):
		_update_coop_panel()

func _on_coop_panel_stock_feed_requested() -> void:
	if animal_panel_mode == "barn":
		if _stock_barn_feed(FarmGround.BARN_CELL):
			_update_barn_panel()
		return
	if _stock_coop_feed(FarmGround.COOP_CELL):
		_update_coop_panel()

func _on_coop_panel_buy_requested() -> void:
	if animal_panel_mode == "barn":
		if _buy_cow(FarmGround.BARN_CELL):
			_update_barn_panel()
		return
	if _buy_chicken(FarmGround.COOP_CELL):
		_update_coop_panel()

func _on_coop_panel_buy_duck_requested() -> void:
	if _buy_duck(FarmGround.COOP_CELL):
		_update_coop_panel()

func _on_coop_panel_buy_goat_requested() -> void:
	if animal_panel_mode != "barn":
		return
	if _buy_goat_or_sheep(FarmGround.BARN_CELL):
		_update_barn_panel()

func _on_coop_panel_upgrade_requested() -> void:
	if animal_panel_mode == "barn":
		if _try_upgrade_barn(FarmGround.BARN_CELL):
			_update_barn_panel()
		return
	if _try_upgrade_coop(FarmGround.COOP_CELL):
		_update_coop_panel()

func _on_coop_panel_door_toggled() -> void:
	if animal_panel_mode == "barn":
		_toggle_pasture_door("barn")
		_update_barn_panel()
		return
	_toggle_pasture_door("coop")
	_update_coop_panel()

func _on_coop_panel_rename_requested(animal_index: int, next_name: String) -> void:
	if animal_panel_mode == "barn":
		var animal := _barn_animal_from_row_index(animal_index)
		var animal_type := str(animal.get("animal_type", "cow"))
		var renamed := false
		if animal_type == "goat" or animal_type == "sheep":
			renamed = _rename_barn_small_animal(animal_type, int(animal.get("index", -1)), next_name)
		else:
			renamed = _rename_cow(int(animal.get("index", -1)), next_name)
		if renamed:
			_update_barn_panel()
		return
	var animal := _coop_animal_from_row_index(animal_index)
	var renamed := false
	if str(animal.get("animal_type", "chicken")) == "duck":
		renamed = _rename_duck(int(animal.get("index", -1)), next_name)
	else:
		renamed = _rename_chicken(int(animal.get("index", -1)), next_name)
	if renamed:
		_update_coop_panel()

func _eat_food(food_id: String) -> void:
	var item_id := food_id
	var base_food_id := _food_id_for_food_item(item_id)
	if base_food_id.is_empty():
		base_food_id = food_id
	var quality := _food_quality_for_food_item(item_id)
	var recipe := _get_cooking_recipe(base_food_id)
	if recipe.is_empty():
		return
	if not _remove_inventory_item(item_id, 1):
		status_message = _text("背包里没有这份料理", "That food is not in your bag")
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	var max_stamina := _max_stamina_for_house()
	var restore := _food_stamina_restore(base_food_id, quality)
	var before_stamina := stamina
	stamina = mini(stamina + restore, max_stamina)
	var mine_health_restore := maxi(int(recipe.get("mine_health_restore", 0)), 0)
	var before_mine_health := mine_health
	if mine_health_restore > 0:
		mine_health = mini(mine_health + mine_health_restore, MINE_MAX_HEALTH)
	var discount := maxi(int(recipe.get("stamina_discount", 0)), 0)
	if discount > daily_stamina_discount:
		daily_stamina_discount = discount
	var time_slow := maxf(float(recipe.get("mine_time_slow", 0.0)), 0.0)
	if time_slow > mine_time_slow_bonus:
		mine_time_slow_bonus = time_slow
	if time_slow > 0.0:
		mine_time_slow_minutes_remaining = MINE_SUPPLY_BUFF_DURATION_MINUTES
	var drop_bonus := maxi(int(recipe.get("mine_drop_bonus", 0)), 0)
	if drop_bonus > mine_drop_bonus:
		mine_drop_bonus = drop_bonus
	if drop_bonus > 0:
		mine_drop_bonus_minutes_remaining = MINE_SUPPLY_BUFF_DURATION_MINUTES
	food_buff_message = _active_food_buff_message()

	var restored := stamina - before_stamina
	var mine_health_restored := mine_health - before_mine_health
	var effect_parts: Array[String] = []
	if restored > 0:
		effect_parts.append(_text("体力 +%d" % restored, "stamina +%d" % restored))
	if mine_health_restored > 0:
		effect_parts.append(_text("生命 +%d" % mine_health_restored, "health +%d" % mine_health_restored))
	if discount > 0:
		effect_parts.append(_text("行动消耗 -%d" % daily_stamina_discount, "costs -%d" % daily_stamina_discount))
	if time_slow > 0.0:
		effect_parts.append(_text("矿洞时间压力降低 3 小时", "mine time pressure down 3h"))
	if drop_bonus > 0:
		effect_parts.append(_text("矿石掉落 +%d，梯子概率 +%d%% 3 小时" % [mine_drop_bonus, int(_mine_ladder_luck_bonus() * 100.0)], "ore drops +%d, ladder +%d%% 3h" % [mine_drop_bonus, int(_mine_ladder_luck_bonus() * 100.0)]))
	var effect_text := "，".join(effect_parts) if language == "zh" else ", ".join(effect_parts)
	status_message = _text(
		"使用%s：%s" % [_food_quality_item_name(base_food_id, quality), effect_text],
		"Used %s: %s" % [_food_quality_item_name(base_food_id, quality), effect_text]
	)
	_play_player_feedback("water", status_message)
	_update_hud()

func _active_food_buff_message() -> String:
	var parts: Array[String] = []
	if daily_stamina_discount > 0:
		parts.append(_text("行动体力 -%d" % daily_stamina_discount, "stamina costs -%d" % daily_stamina_discount))
	if parts.is_empty():
		return ""
	return _text("今日增益：%s" % "，".join(parts), "Today buffs: %s" % ", ".join(parts))

func _begin_place_mode(item_id: String) -> void:
	if not _is_placeable_crafted_item(item_id):
		status_message = _text("%s暂不能直接使用" % _craft_item_name(item_id), "%s cannot be used directly yet" % _craft_item_name(item_id))
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	if int(crafted_items.get(item_id, 0)) <= 0:
		status_message = _text("没有可放置的成品", "No item to place")
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	selected_place_item_id = item_id
	if selected_place_direction.is_empty():
		selected_place_direction = "down"
	inventory_panel.visible = false
	if crafting_panel.visible:
		_close_crafting_panel()
	status_message = _text("已选择：%s" % _craft_item_name(item_id), "Selected: %s" % _craft_item_name(item_id))
	_play_player_feedback("action", status_message)
	_update_placement_preview()
	_update_hud()

func _try_place_selected_item(world_position: Vector2, facing_direction: Vector2) -> void:
	var item_id := selected_place_item_id
	if item_id.is_empty():
		return
	if _is_in_town() and CRAB_POT_ITEM_IDS.has(item_id):
		_try_place_town_crab_pot(world_position, facing_direction)
		return
	if not _is_on_farm():
		status_message = _text("这里只能在农场放置成品；蟹笼可放在小镇水域", "Place crafted items on the farm; crab pots also work in town water")
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	var target_cell := _get_target_cell(world_position, facing_direction)
	if int(crafted_items.get(item_id, 0)) <= 0:
		_cancel_place_mode()
		return

	if CRAB_POT_ITEM_IDS.has(item_id) and not _can_place_crab_pot_in_capacity(target_cell):
		status_message = _crab_pot_capacity_block_text(_crab_pot_location_id_for_current_location(target_cell))
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return
	if _is_chicken_cell(target_cell) or not farm_ground.place_crafted_item(item_id, target_cell, selected_place_direction):
		status_message = _text("这里不能放置", "Cannot place here")
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return

	crafted_items[item_id] = int(crafted_items.get(item_id, 0)) - 1
	if int(crafted_items[item_id]) <= 0:
		crafted_items.erase(item_id)
		selected_place_item_id = ""
		farm_ground.clear_placement_preview()
	else:
		_update_placement_preview()
	status_message = _text("已放置：%s" % _craft_item_name(item_id), "Placed: %s" % _craft_item_name(item_id))
	_play_cell_feedback("action", target_cell, status_message)
	_update_hud()

func _select_next_placeable_item() -> void:
	var placeable_items: Array[String] = []
	for recipe: Dictionary in CRAFTING_RECIPES:
		var item_id := str(recipe.get("id", ""))
		if _is_placeable_crafted_item(item_id) and int(crafted_items.get(item_id, 0)) > 0:
			placeable_items.append(item_id)

	if placeable_items.is_empty():
		selected_place_item_id = ""
		farm_ground.clear_placement_preview()
		status_message = _text("背包没有可放置成品", "No placeable crafted items")
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	var next_index := 0
	if placeable_items.has(selected_place_item_id):
		next_index = (placeable_items.find(selected_place_item_id) + 1) % placeable_items.size()
	_begin_place_mode(placeable_items[next_index])

func _cancel_place_mode() -> void:
	if selected_place_item_id.is_empty():
		return
	selected_place_item_id = ""
	farm_ground.clear_placement_preview()
	status_message = _text("已取消放置", "Placement canceled")
	_play_player_feedback("action", status_message)
	_update_hud()

func _rotate_place_direction() -> void:
	if selected_place_item_id.is_empty():
		status_message = _text("未选择放置物", "No placement selected")
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	var directions := ["down", "right", "up", "left"]
	var current_index := directions.find(selected_place_direction)
	selected_place_direction = directions[(maxi(current_index, 0) + 1) % directions.size()]
	status_message = _text("朝向：%s" % _place_direction_name(selected_place_direction), "Facing: %s" % _place_direction_name(selected_place_direction))
	_play_player_feedback("action", status_message)
	_update_placement_preview()
	_update_hud()

func _update_placement_preview() -> void:
	if selected_place_item_id.is_empty() or settings_panel.visible or crafting_panel.visible or not _is_on_farm():
		farm_ground.clear_placement_preview()
		return

	var target_cell := _get_target_cell(_get_player_foot_position(), player.facing_direction)
	var can_place := farm_ground.can_place_crafted_item(selected_place_item_id, target_cell) and not _is_chicken_cell(target_cell)
	if CRAB_POT_ITEM_IDS.has(selected_place_item_id) and can_place:
		can_place = _can_place_crab_pot_in_capacity(target_cell)
	farm_ground.show_placement_preview(selected_place_item_id, target_cell, selected_place_direction, can_place)

func _try_place_town_crab_pot(world_position: Vector2, facing_direction: Vector2) -> void:
	if town_map == null or not town_map.has_method("place_crab_pot"):
		return
	var target_cell := _get_target_cell(world_position, facing_direction)
	var item_id := selected_place_item_id
	if not CRAB_POT_ITEM_IDS.has(item_id):
		return
	if int(crafted_items.get(item_id, 0)) <= 0:
		_cancel_place_mode()
		return
	if town_map.can_place_crab_pot(target_cell) and not _can_place_crab_pot_in_capacity(target_cell):
		status_message = _crab_pot_capacity_block_text(_crab_pot_location_id_for_current_location(target_cell))
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return
	if not town_map.place_crab_pot(target_cell, item_id):
		status_message = _text("蟹笼需要放在小镇池塘、河流或海边水格", "Crab pots need town pond, river, or beach water")
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return
	crafted_items[item_id] = int(crafted_items.get(item_id, 0)) - 1
	if int(crafted_items[item_id]) <= 0:
		crafted_items.erase(item_id)
		selected_place_item_id = ""
	else:
		_update_placement_preview()
	status_message = _text("已放置%s：%s" % [_craft_item_name(item_id), _fishing_location_name(_town_crab_pot_location_id(target_cell))], "Placed %s: %s" % [_craft_item_name(item_id), _fishing_location_name(_town_crab_pot_location_id(target_cell))])
	_play_cell_feedback("action", target_cell, status_message)
	_update_hud()

func _craft_item_name(item_id: String) -> String:
	var recipe := _get_crafting_recipe(item_id)
	if recipe.is_empty():
		return item_id
	return str(recipe.get("zh" if language == "zh" else "en", item_id))

func _is_placeable_crafted_item(item_id: String) -> bool:
	return ["wood_fence", "stone_path", "simple_chest", "fiber_decor"].has(item_id) or CRAB_POT_ITEM_IDS.has(item_id)

func _is_mine_supply_item(item_id: String) -> bool:
	return false

func _try_use_mine_supply_item(item_id: String) -> void:
	if not _is_in_mine():
		status_message = _text("%s只能在矿洞使用" % _craft_item_name(item_id), "%s can only be used in the mine" % _craft_item_name(item_id))
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	if int(crafted_items.get(item_id, 0)) <= 0:
		_cancel_place_mode()
		return
	match item_id:
		"mine_ladder_kit":
			_use_mine_ladder_kit()
		"mine_bomb":
			_use_mine_bomb()

func _consume_selected_mine_supply(item_id: String) -> void:
	crafted_items[item_id] = int(crafted_items.get(item_id, 0)) - 1
	if int(crafted_items[item_id]) <= 0:
		crafted_items.erase(item_id)
		selected_place_item_id = ""

func _use_mine_ladder_kit() -> void:
	if mine_ladder_uses_today >= MINE_LADDER_DAILY_LIMIT:
		status_message = _text("今日梯子使用已达上限：%d/%d" % [mine_ladder_uses_today, MINE_LADDER_DAILY_LIMIT], "Daily ladder limit reached: %d/%d" % [mine_ladder_uses_today, MINE_LADDER_DAILY_LIMIT])
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	_consume_selected_mine_supply("mine_ladder_kit")
	mine_ladder_uses_today += 1
	_descend_mine_floor(false, _text("临时梯子到 B%d", "Ladder kit to B%d"))

func _use_mine_bomb() -> void:
	var center_cell := _mine_bomb_target_cell()
	var cleared_items := {}
	var cleared_count := 0
	for cell in _mine_bomb_preview_cells(center_cell):
		if not mine_map.has_ore_point(cell):
			continue
		var ore_type: String = mine_map.get_ore_type(cell)
		var reward: Dictionary = MINE_ORE_REWARDS.get(ore_type, MINE_ORE_REWARDS.get("stone", {}))
		var reward_item := str(reward.get("item", "stone"))
		var reward_amount := _mine_ore_reward_amount(ore_type)
		if not _can_add_inventory_item(reward_item, reward_amount):
			continue
		if mine_map.clear_ore_point(cell):
			_add_inventory_item(reward_item, reward_amount)
			_record_mine_run_loot(reward_item, reward_amount)
			cleared_items[reward_item] = int(cleared_items.get(reward_item, 0)) + reward_amount
			cleared_count += 1
	if cleared_count <= 0:
		status_message = _text("炸弹范围内没有可获得的矿石，或背包已满", "No collectible ore in bomb range, or bag is full")
		_play_mine_cell_feedback("error", center_cell, status_message)
		_update_hud()
		return
	_consume_selected_mine_supply("mine_bomb")
	_refresh_mine_ore_nodes()
	status_message = _text("炸开矿石 x%d：%s" % [cleared_count, _mine_run_compact_items_text(cleared_items, "")], "Bombed ore x%d: %s" % [cleared_count, _mine_run_compact_items_text(cleared_items, "")])
	_play_mine_cell_feedback("action", center_cell, status_message)
	_update_hud()

func _cooked_item_name(item_id: String) -> String:
	var recipe := _get_cooking_recipe(item_id)
	if recipe.is_empty():
		return item_id
	return str(recipe.get("zh" if language == "zh" else "en", item_id))

func _place_direction_name(direction: String) -> String:
	match direction:
		"right":
			return _text("右", "Right")
		"up":
			return _text("上", "Up")
		"left":
			return _text("左", "Left")
		_:
			return _text("下", "Down")

func _get_crafting_recipe(recipe_id: String) -> Dictionary:
	for recipe: Dictionary in CRAFTING_RECIPES:
		if str(recipe.get("id", "")) == recipe_id:
			return recipe
	return {}

func _get_cooking_recipe(recipe_id: String) -> Dictionary:
	for recipe: Dictionary in COOKING_RECIPES:
		if str(recipe.get("id", "")) == recipe_id:
			return recipe
	return {}

func _ensure_default_cooking_recipes() -> void:
	for recipe_id in DEFAULT_COOKING_RECIPES:
		unlocked_cooking_recipes[str(recipe_id)] = true

func _learn_cooking_recipe(recipe_id: String, source_text := "") -> bool:
	if not COOKED_ITEM_IDS.has(recipe_id) or _is_cooking_recipe_unlocked(recipe_id):
		return false
	unlocked_cooking_recipes[recipe_id] = true
	var source_suffix := "" if source_text.is_empty() else _text("（%s）" % source_text, " (%s)" % source_text)
	status_message = _text("学会料理：%s%s" % [_cooked_item_name(recipe_id), source_suffix], "Learned recipe: %s%s" % [_cooked_item_name(recipe_id), source_suffix])
	_play_player_feedback("save", status_message)
	return true

func _try_learn_tv_recipe() -> bool:
	if not _has_kitchen():
		return false
	if last_tv_recipe_day == current_day:
		return false
	for recipe: Dictionary in COOKING_RECIPES:
		var recipe_id := str(recipe.get("id", ""))
		if str(recipe.get("source", "")) == "tv" and not _is_cooking_recipe_unlocked(recipe_id):
			last_tv_recipe_day = current_day
			if _learn_cooking_recipe(recipe_id, _text("电视料理节目", "TV cooking show")):
				_update_hud()
				return true
	last_tv_recipe_day = current_day
	return false

func _is_recipe_reward_id(reward_id: String) -> bool:
	return reward_id.begins_with(RECIPE_REWARD_PREFIX)

func _recipe_id_from_reward_id(reward_id: String) -> String:
	return reward_id.substr(RECIPE_REWARD_PREFIX.length())

func _is_water_research_reward_id(reward_id: String) -> bool:
	return reward_id.begins_with(WATER_RESEARCH_REWARD_PREFIX)

func _water_research_id_from_reward_id(reward_id: String) -> String:
	return reward_id.substr(WATER_RESEARCH_REWARD_PREFIX.length())

func _is_non_item_reward_id(reward_id: String) -> bool:
	return SPECIAL_REWARD_IDS.has(reward_id) or _is_recipe_reward_id(reward_id) or _is_water_research_reward_id(reward_id) or _is_community_unlock_reward_id(reward_id)

func _recipe_reward_text(reward_id: String) -> String:
	return _text("配方：%s" % _cooked_item_name(_recipe_id_from_reward_id(reward_id)), "Recipe: %s" % _cooked_item_name(_recipe_id_from_reward_id(reward_id)))

func _recipe_reward_text_for_language(reward_id: String, target_language: String) -> String:
	var recipe := _get_cooking_recipe(_recipe_id_from_reward_id(reward_id))
	var recipe_name := str(recipe.get("zh" if target_language == "zh" else "en", _recipe_id_from_reward_id(reward_id)))
	return "配方：%s" % recipe_name if target_language == "zh" else "Recipe: %s" % recipe_name

func _water_research_reward_text(reward_id: String) -> String:
	return "水域研究：%s" % _water_research_name(_water_research_id_from_reward_id(reward_id), language) if language == "zh" else "Water research: %s" % _water_research_name(_water_research_id_from_reward_id(reward_id), language)

func _water_research_reward_text_for_language(reward_id: String, target_language: String) -> String:
	return "水域研究：%s" % _water_research_name(_water_research_id_from_reward_id(reward_id), target_language) if target_language == "zh" else "Water research: %s" % _water_research_name(_water_research_id_from_reward_id(reward_id), target_language)

func _cooking_recipes_for_panel() -> Array[Dictionary]:
	var panel_recipes: Array[Dictionary] = []
	for recipe: Dictionary in COOKING_RECIPES:
		var recipe_id := str(recipe.get("id", ""))
		var panel_recipe := recipe.duplicate(true)
		panel_recipe["unlocked"] = _is_cooking_recipe_unlocked(recipe_id)
		panel_recipe["unlock_zh"] = _cooking_recipe_unlock_text(recipe_id, "zh")
		panel_recipe["unlock_en"] = _cooking_recipe_unlock_text(recipe_id, "en")
		panel_recipes.append(panel_recipe)
	return panel_recipes

func _is_cooking_recipe_unlocked(recipe_id: String) -> bool:
	return bool(unlocked_cooking_recipes.get(recipe_id, false))

func _unlocked_cooking_recipe_count() -> int:
	var count := 0
	for recipe_id in COOKED_ITEM_IDS:
		if _is_cooking_recipe_unlocked(recipe_id):
			count += 1
	return count

func _cooking_recipe_unlock_text(recipe_id: String, target_language: String) -> String:
	var recipe := _get_cooking_recipe(recipe_id)
	match str(recipe.get("source", "")):
		"starter":
			return "默认掌握" if target_language == "zh" else "Known by default"
		"tv":
			return "房屋 Lv.3 后看电视料理节目学习" if target_language == "zh" else "Learn from the TV cooking show after House Lv.3"
		"mira":
			return "完成米拉任务或收到米拉赠送" if target_language == "zh" else "Earn from Mira quests or gifts"
		"board":
			return "公告板高声望委托奖励" if target_language == "zh" else "Reward from high-reputation board commissions"
		"greenhouse_board":
			return "高级温室星果委托奖励" if target_language == "zh" else "Reward from advanced greenhouse starfruit commissions"
		_:
			return "需要先解锁配方" if target_language == "zh" else "Unlock this recipe first"

func _can_afford_recipe(recipe: Dictionary) -> bool:
	var costs: Dictionary = recipe.get("cost", {})
	for resource in costs.keys():
		if _get_inventory_item_count(str(resource)) < int(costs[resource]):
			return false
	return true

func _can_afford_inventory_recipe(recipe: Dictionary) -> bool:
	var costs: Dictionary = recipe.get("cost", {})
	for item_id in costs.keys():
		var crop_id := _crop_id_for_crop_item(str(item_id))
		if not crop_id.is_empty():
			if _total_crop_quality_count(crop_id) < int(costs[item_id]):
				return false
		elif _is_base_fish_item_id(str(item_id)):
			if _total_fish_quality_count(str(item_id)) < int(costs[item_id]):
				return false
		elif _inventory_count_for_recipe_ingredient(recipe, str(item_id)) < int(costs[item_id]):
			return false
		elif _get_inventory_item_count(str(item_id)) < int(costs[item_id]):
			return false
	return true

func _spend_recipe_cost(recipe: Dictionary) -> void:
	var costs: Dictionary = recipe.get("cost", {})
	for item_id in costs.keys():
		_remove_inventory_item(str(item_id), int(costs[item_id]))

func _spend_inventory_recipe_cost(recipe: Dictionary) -> void:
	var costs: Dictionary = recipe.get("cost", {})
	for item_id in costs.keys():
		var crop_id := _crop_id_for_crop_item(str(item_id))
		if not crop_id.is_empty():
			_remove_crop_ingredients(crop_id, int(costs[item_id]))
		elif _is_base_fish_item_id(str(item_id)):
			_remove_fish_ingredients(str(item_id), int(costs[item_id]))
		elif _has_recipe_ingredient_substitute(recipe, str(item_id)):
			_remove_recipe_ingredient_with_substitute(recipe, str(item_id), int(costs[item_id]))
		else:
			_remove_inventory_item(str(item_id), int(costs[item_id]))

func _inventory_count_for_recipe_ingredient(recipe: Dictionary, item_id: String) -> int:
	var total := _get_inventory_item_count(item_id)
	var substitute_id := _recipe_ingredient_substitute(recipe, item_id)
	if not substitute_id.is_empty():
		total += _get_inventory_item_count(substitute_id)
	return total

func _has_recipe_ingredient_substitute(recipe: Dictionary, item_id: String) -> bool:
	return not _recipe_ingredient_substitute(recipe, item_id).is_empty()

func _recipe_ingredient_substitute(recipe: Dictionary, item_id: String) -> String:
	if str(recipe.get("id", "")) == "field_salad" and item_id == "fiber":
		return FORAGE_HERB
	return ""

func _remove_recipe_ingredient_with_substitute(recipe: Dictionary, item_id: String, amount: int) -> void:
	var remaining := amount
	var used_primary := mini(_get_inventory_item_count(item_id), remaining)
	if used_primary > 0:
		_remove_inventory_item(item_id, used_primary)
		remaining -= used_primary
	var substitute_id := _recipe_ingredient_substitute(recipe, item_id)
	if remaining > 0 and not substitute_id.is_empty():
		_remove_inventory_item(substitute_id, remaining)

func _total_crop_quality_count(crop_id: String) -> int:
	var total := 0
	for quality in CROP_QUALITIES:
		total += _quality_crop_count(crop_id, quality)
	return total

func _remove_crop_ingredients(crop_id: String, amount: int) -> void:
	var remaining := amount
	for quality in CROP_QUALITIES:
		if remaining <= 0:
			return
		var used := mini(_quality_crop_count(crop_id, quality), remaining)
		if used > 0:
			_remove_crop_item(crop_id, quality, used)
			remaining -= used

func _recipe_output_quality(recipe: Dictionary) -> String:
	var total_score := 0
	var total_amount := 0
	var costs: Dictionary = recipe.get("cost", {})
	for item_id in costs.keys():
		var crop_id := _crop_id_for_crop_item(str(item_id))
		var needed := int(costs[item_id])
		var remaining := needed
		if not crop_id.is_empty():
			for quality in CROP_QUALITIES:
				if remaining <= 0:
					break
				var used := mini(_quality_crop_count(crop_id, quality), remaining)
				total_score += used * int(QUALITY_SCORE.get(quality, 0))
				total_amount += used
				remaining -= used
		elif _is_base_fish_item_id(str(item_id)):
			for quality in CROP_QUALITIES:
				if remaining <= 0:
					break
				var fish_item_id := _fish_item_id_for_quality(str(item_id), quality)
				var used := mini(_get_inventory_item_count(fish_item_id), remaining)
				total_score += used * int(QUALITY_SCORE.get(quality, 0))
				total_amount += used
				remaining -= used
	if total_amount <= 0:
		return QUALITY_NORMAL
	var average := float(total_score) / float(total_amount)
	if average >= 1.5:
		return QUALITY_GOLD
	if average >= 0.5:
		return QUALITY_SILVER
	return QUALITY_NORMAL

func _get_resource_amount(resource: String) -> int:
	match resource:
		"wood":
			return wood
		"stone":
			return stone
		"fiber":
			return fiber
		"copper_ore":
			return copper_ore
		"iron_ore":
			return iron_ore
		"gemstone":
			return gemstone
		_:
			return 0

func _add_resource_amount(resource: String, delta: int) -> void:
	match resource:
		"wood":
			wood = maxi(wood + delta, 0)
		"stone":
			stone = maxi(stone + delta, 0)
		"fiber":
			fiber = maxi(fiber + delta, 0)
		"copper_ore":
			copper_ore = maxi(copper_ore + delta, 0)
		"iron_ore":
			iron_ore = maxi(iron_ore + delta, 0)
		"gemstone":
			gemstone = maxi(gemstone + delta, 0)

func _first_available_food() -> String:
	for food_id in FOOD_EAT_PRIORITY:
		for quality in CROP_QUALITIES:
			var item_id := _food_item_id_for_quality(food_id, quality)
			if _get_inventory_item_count(item_id) > 0:
				return item_id
	return ""

func _available_foods() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for food_id in FOOD_EAT_PRIORITY:
		for quality in CROP_QUALITIES:
			var item_id := _food_item_id_for_quality(food_id, quality)
			var count := _get_inventory_item_count(item_id)
			if count <= 0:
				continue
			result.append({
				"id": item_id,
				"name": _food_quality_item_name(food_id, quality),
				"count": count,
				"effect": _food_effect_text(food_id, quality),
			})
	return result

func _food_effect_text(food_id: String, quality := QUALITY_NORMAL) -> String:
	var recipe := _get_cooking_recipe(food_id)
	if recipe.is_empty():
		return ""
	var parts: Array[String] = []
	var restore := _food_stamina_restore(food_id, quality)
	if restore > 0:
		parts.append(_text("体力 +%d" % restore, "Stamina +%d" % restore))
	var mine_health_restore := maxi(int(recipe.get("mine_health_restore", 0)), 0)
	if mine_health_restore > 0:
		parts.append(_text("矿洞生命 +%d" % mine_health_restore, "Mine health +%d" % mine_health_restore))
	var discount := int(recipe.get("stamina_discount", 0))
	if discount > 0:
		parts.append(_text("今日消耗 -%d" % discount, "Costs -%d today" % discount))
	if float(recipe.get("mine_time_slow", 0.0)) > 0.0:
		parts.append(_text("今日矿洞时间压力降低", "Mine time pressure down today"))
	var drop_bonus := maxi(int(recipe.get("mine_drop_bonus", 0)), 0)
	if drop_bonus > 0:
		parts.append(_text("今日矿石掉落 +%d" % drop_bonus, "Ore drops +%d today" % drop_bonus))
	return "；".join(parts) if language == "zh" else ", ".join(parts)

func _mine_supply_effect_text(item_id: String) -> String:
	# 矿洞补给槽曾支持料理补给和矿洞道具，这里保留简短 HUD 说明以兼容旧存档。
	match item_id:
		"mine_ladder_kit":
			return _text("下一层，今日 %d/%d" % [mine_ladder_uses_today, MINE_LADDER_DAILY_LIMIT], "Descend 1 floor, today %d/%d" % [mine_ladder_uses_today, MINE_LADDER_DAILY_LIMIT])
		"mine_bomb":
			return _text("范围：%s" % _mine_bomb_tier_name(), "Range: %s" % _mine_bomb_tier_name())
		_:
			return _food_effect_text(item_id)

func _format_minutes_short(minutes: int) -> String:
	minutes = maxi(minutes, 0)
	var hours := minutes / 60
	var remaining_minutes := minutes % 60
	if hours > 0:
		return "%d:%02d" % [hours, remaining_minutes]
	return "%dm" % remaining_minutes

func _food_stamina_restore(food_id: String, quality: String) -> int:
	var recipe := _get_cooking_recipe(food_id)
	return int(round(float(maxi(int(recipe.get("stamina_restore", 0)), 0)) * float(QUALITY_STAMINA_MULTIPLIER.get(quality, 1.0))))

func _total_food_count() -> int:
	var total := 0
	for food_id in COOKED_ITEM_IDS:
		for quality in CROP_QUALITIES:
			total += _get_inventory_item_count(_food_item_id_for_quality(food_id, quality))
	return total

# 使用对应工具清理资源点，工具不匹配时只给提示。
func _on_player_clear_resource_requested(world_position: Vector2, facing_direction: Vector2, tool_id: String) -> void:
	var target_cell := _get_target_cell(world_position, facing_direction)
	if _is_in_mine():
		if _try_break_mine_breakable(target_cell, tool_id):
			return
		if _try_hit_mine_enemy(target_cell, tool_id):
			return
		if tool_id != "pickaxe":
			status_message = _text("需要镐子采矿或打碎矿洞杂物", "Needs pickaxe to mine or break debris")
			_play_mine_cell_feedback("error", target_cell, status_message)
			_update_hud()
			return
		_try_clear_mine_ore(target_cell, tool_id)
		return

	if not _is_on_farm():
		return

	if farm_ground.is_withered_crop(target_cell):
		_try_clear_withered_crop(target_cell, tool_id)
		return

	if farm_ground.has_method("has_pasture_grass") and farm_ground.has_pasture_grass(target_cell):
		_try_clear_pasture_grass(target_cell, tool_id)
		return

	if farm_ground.has_placed_item(target_cell):
		_try_remove_placed_item(target_cell, tool_id)
		return

	if not farm_ground.has_resource_point(target_cell):
		return

	var resource_type := farm_ground.get_resource_type(target_cell)
	var required_tool := _required_tool_for_resource(resource_type)
	if tool_id != required_tool:
		_show_wrong_resource_tool_feedback(target_cell, resource_type)
		return

	_try_clear_resource_point(target_cell, tool_id)

func _try_clear_withered_crop(target_cell: Vector2i, tool_id: String) -> void:
	if tool_id != "scythe":
		status_message = _text("需要镰刀清理枯萎作物", "Needs scythe to clear withered crop")
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return

	var clear_cost := _tool_stamina_cost(tool_id, CLEAR_RESOURCE_STAMINA_COST)
	if not _has_stamina(clear_cost):
		return

	if not farm_ground.clear_withered_crop(target_cell):
		return

	player.play_tool_action("scythe")
	_play_cell_feedback("action", target_cell, _text("清理枯萎作物", "Cleared withered crop"))
	_spend_stamina(clear_cost)

func _try_clear_pasture_grass(target_cell: Vector2i, tool_id: String) -> void:
	if tool_id != "scythe":
		status_message = _text("需要镰刀割牧草", "Needs scythe to cut grass")
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return
	var clear_cost := _tool_stamina_cost(tool_id, CLEAR_RESOURCE_STAMINA_COST)
	if not _has_stamina(clear_cost):
		return
	var grass_density := farm_ground.get_pasture_grass_density(target_cell) if farm_ground.has_method("get_pasture_grass_density") else 1
	if not farm_ground.clear_pasture_grass(target_cell):
		return
	var harvest_amount := maxi(grass_density, 1)
	var stocked_amount := 0
	if _pasture_grass_should_stock_feed(target_cell, grass_density):
		stocked_amount = _stock_feed_from_cut_grass(harvest_amount)
	var fiber_amount := harvest_amount - stocked_amount
	if fiber_amount > 0:
		if _can_add_inventory_item("fiber", fiber_amount):
			_add_inventory_item("fiber", fiber_amount)
		else:
			_drop_item_at_cell(target_cell, "fiber", fiber_amount)
	player.play_tool_action("scythe")
	var feedback_text := _cut_pasture_grass_feedback_text(stocked_amount, fiber_amount)
	_play_cell_feedback("action", target_cell, feedback_text)
	status_message = feedback_text
	_spend_stamina(clear_cost)

func _pasture_grass_should_stock_feed(cell: Vector2i, density: int) -> bool:
	var seed_value := current_day * 73471 + cell.x * 193 + cell.y * 389 + density * 97 + active_save_slot * 53
	return absi(int((seed_value * 1103515245 + 12345) % 100)) < PASTURE_GRASS_FEED_STOCK_CHANCE

func _stock_feed_from_cut_grass(amount: int) -> int:
	var remaining := maxi(amount, 0)
	var stocked := 0
	while remaining > 0:
		var target := _preferred_feed_stock_target()
		if target.is_empty():
			break
		if target == "coop":
			coop_feed_stock += 1
		else:
			barn_feed_stock += 1
		stocked += 1
		remaining -= 1
	return stocked

func _preferred_feed_stock_target() -> String:
	var coop_space := maxi(_coop_feed_capacity() - coop_feed_stock, 0) if coop_built else 0
	var barn_space := maxi(_barn_feed_capacity() - barn_feed_stock, 0) if barn_built else 0
	if coop_space <= 0 and barn_space <= 0:
		return ""
	if barn_space > coop_space:
		return "barn"
	return "coop" if coop_space > 0 else "barn"

func _cut_pasture_grass_feedback_text(stocked_amount: int, fiber_amount: int) -> String:
	if stocked_amount > 0 and fiber_amount > 0:
		return _text("割牧草：草料 +%d，纤维 x%d" % [stocked_amount, fiber_amount], "Cut grass: Feed +%d, Fiber x%d" % [stocked_amount, fiber_amount])
	if stocked_amount > 0:
		return _text("割牧草：草料 +%d" % stocked_amount, "Cut grass: Feed +%d" % stocked_amount)
	return _text("割牧草：纤维 x%d" % fiber_amount, "Cut grass: Fiber x%d" % fiber_amount)

func _try_remove_placed_item(target_cell: Vector2i, tool_id: String) -> void:
	var item_id := farm_ground.get_placed_item_id(target_cell)
	if item_id.is_empty():
		return

	var required_tool := _required_tool_for_placed_item(item_id)
	if tool_id != required_tool:
		var text := _placed_item_required_tool_text(item_id)
		status_message = text
		_play_cell_feedback("error", target_cell, text)
		_update_hud()
		return

	var remove_cost := _tool_stamina_cost(tool_id, CLEAR_RESOURCE_STAMINA_COST)
	if not _has_stamina(remove_cost):
		return

	if item_id == "simple_chest" and not farm_ground.is_chest_empty(target_cell):
		status_message = _text("箱子不为空，先取出里面的物品", "Chest is not empty")
		_play_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return
	if CRAB_POT_ITEM_IDS.has(item_id):
		var crab_state: Dictionary = farm_ground.get_crab_pot_state(target_cell)
		if bool(crab_state.get("baited", false)) or not str(crab_state.get("ready_item", "")).is_empty():
			status_message = _text("蟹笼里还有鱼饵或收获，先处理后再拆除", "Clear the crab pot before removing it")
			_play_cell_feedback("error", target_cell, status_message)
			_update_hud()
			return
	var removed_item := farm_ground.remove_placed_item(target_cell)
	if removed_item.is_empty():
		return

	if _can_add_inventory_item(removed_item, 1):
		_add_inventory_item(removed_item, 1)
		_play_cell_feedback("action", target_cell, _text("回收：%s" % _craft_item_name(removed_item), "Recovered: %s" % _craft_item_name(removed_item)))
	else:
		_drop_item_at_cell(target_cell, removed_item, 1)
		_play_cell_feedback("error", target_cell, _text("背包满，%s 掉在地上" % _craft_item_name(removed_item), "Bag full, %s dropped" % _craft_item_name(removed_item)))
	player.play_tool_action(tool_id)
	_spend_stamina(remove_cost)

func _required_tool_for_placed_item(item_id: String) -> String:
	return str(PLACED_ITEM_REQUIRED_TOOLS.get(item_id, ""))

func _placed_item_required_tool_text(item_id: String) -> String:
	match _required_tool_for_placed_item(item_id):
		"axe":
			return _text("需要斧头拆除%s" % _craft_item_name(item_id), "Needs axe to remove %s" % _craft_item_name(item_id))
		"pickaxe":
			return _text("需要镐子拆除%s" % _craft_item_name(item_id), "Needs pickaxe to remove %s" % _craft_item_name(item_id))
		"scythe":
			return _text("需要镰刀拆除%s" % _craft_item_name(item_id), "Needs scythe to remove %s" % _craft_item_name(item_id))
		_:
			return _text("工具不匹配", "Wrong tool")

func _try_clear_resource_point(target_cell: Vector2i, tool_id: String) -> void:
	var clear_cost := _tool_stamina_cost(tool_id, CLEAR_RESOURCE_STAMINA_COST)
	if not _has_stamina(clear_cost):
		return

	var cleared_count := 0
	var last_reward_text := ""
	for cell in _resource_tool_target_cells(target_cell, tool_id):
		var resource_type := farm_ground.get_resource_type(cell)
		if resource_type.is_empty() or _required_tool_for_resource(resource_type) != tool_id:
			continue
		var reward: Dictionary = RESOURCE_REWARDS.get(resource_type, {})
		var reward_item := str(reward.get("item", ""))
		var reward_amount := int(reward.get("amount", 0))
		if not farm_ground.clear_resource_point(cell):
			continue
		cleared_count += 1
		last_reward_text = _resource_reward_text(resource_type)
		if _can_add_inventory_item(reward_item, reward_amount):
			_add_inventory_item(reward_item, reward_amount)
		else:
			_drop_item_at_cell(cell, reward_item, reward_amount)
			last_reward_text = _text("背包满，资源掉在地上", "Bag full, resource dropped")
	if cleared_count <= 0:
		return
	_refresh_resource_point_nodes()
	player.play_tool_action(tool_id)
	_play_cell_feedback("action", target_cell, "%s x%d" % [last_reward_text, cleared_count] if cleared_count > 1 else last_reward_text)
	_spend_stamina(clear_cost)

func _try_clear_mine_ore(target_cell: Vector2i, tool_id: String) -> void:
	var clear_cost := _mine_pickaxe_stamina_cost(tool_id)
	if not _has_stamina(clear_cost):
		return

	var cleared_count := 0
	var hit_count := 0
	var last_reward_text := ""
	var feedback_kind := "action"
	var ladder_revealed := false
	for cell in _resource_tool_target_cells(target_cell, tool_id):
		if not mine_map.has_ore_point(cell):
			continue
		var ore_type: String = mine_map.get_ore_type(cell)
		var ore_hp_before: int = mine_map.get_ore_hp(cell) if mine_map.has_method("get_ore_hp") else 1
		var ore_max_hp: int = mine_map.get_ore_max_hp(cell) if mine_map.has_method("get_ore_max_hp") else 1
		var mine_damage := _mine_pickaxe_damage(tool_id)
		hit_count += 1
		var reward: Dictionary = MINE_ORE_REWARDS.get(ore_type, MINE_ORE_REWARDS.get("stone", {}))
		var reward_item := str(reward.get("item", "stone"))
		var reward_amount := _mine_ore_reward_amount(ore_type)
		var extra_reward := 0
		if mine_damage >= ore_hp_before and not _can_add_inventory_item(reward_item, reward_amount):
			status_message = _inventory_full_text()
			_play_mine_cell_feedback("error", cell, status_message)
			_update_hud()
			continue
		if mine_map.has_method("damage_ore_point") and not mine_map.damage_ore_point(cell, mine_damage):
			var remaining_hp: int = mine_map.get_ore_hp(cell)
			var hits_left := _mine_ore_hits_remaining(cell, tool_id)
			last_reward_text = _mine_ore_hit_result_text(ore_type, remaining_hp, ore_max_hp, hits_left, tool_id)
			continue
		if not mine_map.has_method("damage_ore_point") and not mine_map.clear_ore_point(cell):
			continue
		extra_reward = _mine_pickaxe_extra_drop_amount(cell, ore_type, tool_id)
		reward_amount += extra_reward
		_add_inventory_item(reward_item, reward_amount)
		_record_mine_run_loot(reward_item, reward_amount)
		cleared_count += 1
		last_reward_text = _mine_ore_break_result_text(ore_type, tool_id, ore_hp_before, extra_reward)
		feedback_kind = _mine_ore_break_feedback_kind(ore_type)
		_play_rare_mine_drop_feedback(cell, ore_type, reward_item, extra_reward)
		if _try_reveal_mine_ladder_from_action(cell, "ore"):
			ladder_revealed = true
	if hit_count <= 0:
		return
	_refresh_mine_ore_nodes()
	player.play_tool_action(tool_id)
	if ladder_revealed:
		last_reward_text = _text("%s，发现下层梯子" % last_reward_text, "%s, ladder found" % last_reward_text)
		feedback_kind = "mine_ladder"
	status_message = "%s x%d" % [last_reward_text, cleared_count] if cleared_count > 1 else last_reward_text
	_spend_stamina(clear_cost)
	status_message = "%s x%d" % [last_reward_text, cleared_count] if cleared_count > 1 else last_reward_text
	_play_mine_cell_feedback(feedback_kind, target_cell, status_message)
	_update_hud()

func _try_break_mine_breakable(target_cell: Vector2i, tool_id: String) -> bool:
	if mine_map == null or not mine_map.has_method("has_breakable_point") or not mine_map.has_breakable_point(target_cell):
		return false
	if tool_id != "pickaxe":
		status_message = _text("需要镐子打碎矿洞杂物", "Needs pickaxe to break mine debris")
		_play_mine_cell_feedback("error", target_cell, status_message)
		_update_hud()
		return true
	var break_cost := _mine_breakable_stamina_cost(tool_id)
	if not _has_stamina(break_cost):
		return true
	var breakable_type: String = mine_map.get_breakable_type(target_cell)
	if not mine_map.clear_breakable_point(target_cell):
		return true
	var rewards := _mine_breakable_rewards(breakable_type)
	var reward_text := _apply_mine_breakable_rewards(target_cell, rewards)
	player.play_tool_action(tool_id)
	_spend_stamina(break_cost)
	status_message = _text("打碎%s：%s" % [_mine_breakable_name(breakable_type), reward_text], "Broke %s: %s" % [_mine_breakable_name(breakable_type), reward_text])
	_play_mine_cell_feedback("action", target_cell, status_message)
	_update_hud()
	return true

func _mine_breakable_stamina_cost(tool_id: String) -> int:
	return _tool_stamina_cost(tool_id, mini(CLEAR_RESOURCE_STAMINA_COST, 4))

func _mine_breakable_rewards(breakable_type: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(current_day * 92821 + mine_map.current_floor * 4111 + game_minutes * 17 + absi(breakable_type.hash()))
	var tier := _mine_depth_tier_for_floor(mine_map.current_floor)
	match breakable_type:
		"barrel":
			if rng.randf() < 0.35:
				return {"field_salad": 1}
			if tier >= MINE_DEPTH_TIER_MID and rng.randf() < 0.35:
				return {"copper_ore": rng.randi_range(1, 2)}
			if rng.randf() < 0.65:
				return {"stone": rng.randi_range(1, 3)}
			return {"gold": rng.randi_range(8, 18)}
		"cache":
			if rng.randf() < 0.25:
				return {"copper_ore": rng.randi_range(1, 2)}
			if tier >= MINE_DEPTH_TIER_DEEP and rng.randf() < 0.35:
				return {"gemstone": 1, "gold": rng.randi_range(24, 45)}
			if rng.randf() < 0.55:
				var ore_item := "iron_ore" if tier >= MINE_DEPTH_TIER_MID else "copper_ore"
				var rewards := {"gold": rng.randi_range(12, 28)}
				rewards[ore_item] = rng.randi_range(1, 2)
				return rewards
			return {"field_salad": 1}
		_:
			if tier >= MINE_DEPTH_TIER_DEEP and rng.randf() < 0.25:
				return {"iron_ore": 1}
			if rng.randf() < 0.3:
				return {"wood": rng.randi_range(1, 2)}
			if rng.randf() < 0.6:
				return {"stone": rng.randi_range(1, 2)}
			return {"gold": rng.randi_range(5, 15)}

func _apply_mine_breakable_rewards(origin_cell: Vector2i, rewards: Dictionary) -> String:
	var parts: Array[String] = []
	for item_id in rewards.keys():
		var reward_id := str(item_id)
		var amount := int(rewards[item_id])
		if amount <= 0:
			continue
		if reward_id == "gold":
			gold += amount
			_record_mine_run_loot("gold", amount)
			parts.append("%dG" % amount)
			continue
		if _can_add_inventory_item(reward_id, amount):
			_add_inventory_item(reward_id, amount)
		else:
			_drop_mine_item_at_cell(origin_cell, reward_id, amount)
		_record_mine_run_loot(reward_id, amount)
		parts.append("%s x%d" % [_storage_item_name(reward_id), amount])
	if parts.is_empty():
		return _text("没有掉落", "no loot")
	return "，".join(parts) if language == "zh" else ", ".join(parts)

func _mine_breakable_name(breakable_type: String) -> String:
	match breakable_type:
		"barrel":
			return _text("木桶", "Barrel")
		"cache":
			return _text("补给小箱", "Supply Cache")
		_:
			return _text("木箱", "Crate")

func _try_hit_mine_enemy(target_cell: Vector2i, tool_id: String) -> bool:
	if not mine_enemy_points.has(target_cell):
		return false
	var hit_cell := target_cell

	var combat_cost := _mine_combat_stamina_cost(tool_id)
	if not _has_stamina(combat_cost):
		return true

	var enemy_data := _mine_enemy_data(mine_enemy_points.get(hit_cell, "slime"))
	var enemy_type := str(enemy_data.get("type", "slime"))
	var max_hp := int(enemy_data.get("max_hp", _mine_enemy_max_hp(enemy_type)))
	var damage := _mine_combat_damage(tool_id)
	var remaining_hp := maxi(int(enemy_data.get("hp", max_hp)) - damage, 0)
	var reward := _mine_enemy_reward_for_floor(enemy_type, mine_map.current_floor)
	var reward_item := str(reward.get("item", "fiber"))
	var reward_amount := int(reward.get("amount", 1))

	player.play_tool_action(tool_id if not tool_id.is_empty() else "hoe")
	_spend_stamina(combat_cost)
	if remaining_hp > 0:
		enemy_data["hp"] = remaining_hp
		var pushed_cell := _try_knockback_mine_enemy(hit_cell, player.facing_direction)
		if pushed_cell != hit_cell:
			mine_enemy_points.erase(hit_cell)
			mine_enemy_points[pushed_cell] = enemy_data
			if mine_enemy_attack_warning_cell == hit_cell:
				_clear_mine_enemy_attack_warning()
		else:
			mine_enemy_points[hit_cell] = enemy_data
		_register_mine_enemy_hit_feedback(pushed_cell, damage)
		_refresh_mine_enemy_nodes()
		var attack := int(enemy_data.get("attack", _mine_enemy_attack(enemy_type)))
		status_message = _text("命中%s：-%d HP %d/%d" % [_mine_enemy_name(enemy_type), damage, remaining_hp, max_hp], "Hit %s: -%d HP %d/%d" % [_mine_enemy_name(enemy_type), damage, remaining_hp, max_hp])
		_play_mine_cell_feedback("action", pushed_cell, status_message)
		_try_damage_player_from_mine("enemy_counter", attack, _text("%s反击：生命 -%d" % [_mine_enemy_name(enemy_type), attack], "%s countered: Health -%d" % [_mine_enemy_name(enemy_type), attack]))
		_update_hud()
		return true

	mine_enemy_points.erase(hit_cell)
	_clear_mine_enemy_hit_feedback(hit_cell)
	_record_mine_enemy_defeated()
	var drop_cell := _drop_mine_item_at_cell(hit_cell, reward_item, reward_amount)
	var ladder_revealed := _try_reveal_mine_ladder_from_action(hit_cell, "enemy")
	_refresh_mine_enemy_nodes()
	status_message = _text("击退%s：掉落%s x%d" % [_mine_enemy_name(enemy_type), _storage_item_name(reward_item), reward_amount], "Defeated %s: dropped %s x%d" % [_mine_enemy_name(enemy_type), _storage_item_name(reward_item), reward_amount])
	if ladder_revealed:
		status_message += _text("，发现下层梯子", ", ladder found")
	_play_mine_cell_feedback("action", drop_cell, status_message)
	return true

func _mine_enemy_reward_for_floor(enemy_type: String, floor_number: int) -> Dictionary:
	var tier := _mine_depth_tier_for_floor(floor_number)
	match enemy_type:
		"bat":
			return {"item": "iron_ore", "amount": 2 if tier == MINE_DEPTH_TIER_DEEP else 1}
		_:
			if tier >= MINE_DEPTH_TIER_MID:
				return {"item": "copper_ore", "amount": 2 if tier == MINE_DEPTH_TIER_DEEP else 1}
			return MINE_ENEMY_REWARDS.get("slime", {"item": "fiber", "amount": 2})

func _try_reveal_mine_ladder_from_action(origin_cell: Vector2i, source: String) -> bool:
	if mine_map == null or not mine_map.has_method("has_discovered_ladder"):
		return false
	if mine_map.has_discovered_ladder():
		return false
	# 梯子发现权重随楼层、剩余矿点和料理增益变化，清空矿点继续保底。
	var chance := _mine_ladder_reveal_chance(source)
	var guaranteed: bool = source == "ore" and mine_map.get_ore_points().is_empty()
	if not guaranteed and randf() > chance:
		return false
	var ladder_cell: Vector2i = mine_map.reveal_ladder_near(origin_cell)
	status_message = _text("发现通往 B%d 的梯子（%.0f%%）" % [mine_map.current_floor + 1, chance * 100.0], "Found a ladder to B%d (%.0f%%)" % [mine_map.current_floor + 1, chance * 100.0])
	_play_mine_cell_feedback("mine_ladder", ladder_cell, status_message)
	_update_hud()
	return true

func _mine_ore_break_feedback_kind(ore_type: String) -> String:
	# 不同矿物破碎使用不同反馈，让浅层石头、金属矿和宝石的手感拉开差异。
	match ore_type:
		"stone":
			return "mine_stone_break"
		"gem":
			return "mine_gem_break"
		_:
			return "mine_ore_break"

func _mine_ladder_reveal_chance(source: String) -> float:
	var chance := MINE_LADDER_ENEMY_BASE_CHANCE if source == "enemy" else MINE_LADDER_ORE_BASE_CHANCE
	chance += _mine_ladder_floor_bonus()
	chance += _mine_ladder_remaining_ore_bonus()
	chance += _mine_ladder_depth_pressure_bonus()
	chance += _mine_ladder_luck_bonus()
	if source == "enemy":
		chance += 0.06 if mine_enemy_points.size() <= 1 else 0.0
	if source == "ore" and mine_map.get_ore_points().is_empty():
		return MINE_LADDER_EMPTY_FLOOR_CHANCE
	return clampf(chance, 0.02, MINE_LADDER_MAX_CHANCE)

func _mine_ladder_floor_bonus() -> float:
	if mine_map == null:
		return 0.0
	return clampf(float(mine_map.current_floor - 1) * 0.006, 0.0, 0.12)

func _mine_ladder_remaining_ore_bonus() -> float:
	if mine_map == null:
		return 0.0
	var remaining_ores: int = mine_map.get_ore_points().size()
	if remaining_ores <= 0:
		return 0.35
	if remaining_ores <= 2:
		return 0.28
	if remaining_ores <= 4:
		return 0.17
	if remaining_ores <= 6:
		return 0.08
	return 0.0

func _mine_ladder_depth_pressure_bonus() -> float:
	if mine_map == null:
		return 0.0
	match _mine_depth_tier_for_floor(mine_map.current_floor):
		MINE_DEPTH_TIER_DEEP:
			return 0.09
		MINE_DEPTH_TIER_MID:
			return 0.05
		_:
			return 0.0

func _mine_ladder_luck_bonus() -> float:
	var bonus := 0.0
	if mine_drop_bonus > 0 and mine_drop_bonus_minutes_remaining > 0:
		bonus += 0.06 * float(mine_drop_bonus)
	if daily_stamina_discount > 0:
		bonus += 0.01 * float(daily_stamina_discount)
	return clampf(bonus, 0.0, 0.16)

func _mine_ladder_chance_summary() -> String:
	if mine_map == null or not _is_in_mine():
		return ""
	return _text("梯子可能藏在石头后面", "A ladder may be hidden under the rocks")

func _mine_floor_hook_text(floor_number: int) -> String:
	match _mine_depth_tier_for_floor(floor_number):
		MINE_DEPTH_TIER_DEEP:
			return _text("空气更冷，岩壁里有更亮的矿光", "The air is colder, and richer ore glints in the walls")
		MINE_DEPTH_TIER_MID:
			return _text("岩层颜色变深了", "The stone is getting darker")
		_:
			if floor_number >= 2:
				return _text("石缝里偶尔露出铜色", "Copper glints between the rocks")
	return ""

func _nearby_mine_enemy_cell(target_cell: Vector2i) -> Vector2i:
	if mine_enemy_points.has(target_cell):
		return target_cell
	for cell: Vector2i in mine_enemy_points.keys():
		if cell.distance_squared_to(target_cell) <= 1:
			return cell
	return Vector2i(-9999, -9999)

func _try_knockback_mine_enemy(enemy_cell: Vector2i, attack_direction: Vector2) -> Vector2i:
	var direction := _cardinal_direction_to_cell_offset(attack_direction)
	if direction == Vector2i.ZERO:
		return enemy_cell
	var target_cell := enemy_cell + direction
	var occupied := {}
	for cell: Vector2i in mine_enemy_points.keys():
		if cell != enemy_cell:
			occupied[cell] = true
	if _can_mine_enemy_move_to(target_cell, occupied):
		return target_cell
	return enemy_cell

func _cardinal_direction_to_cell_offset(direction: Vector2) -> Vector2i:
	if absf(direction.x) > absf(direction.y):
		return Vector2i.RIGHT if direction.x > 0.0 else Vector2i.LEFT
	if absf(direction.y) > 0.0:
		return Vector2i.DOWN if direction.y > 0.0 else Vector2i.UP
	return Vector2i.ZERO

func _register_mine_enemy_hit_feedback(cell: Vector2i, damage: int) -> void:
	mine_enemy_hit_feedback[cell] = MINE_ENEMY_HIT_FLASH_SECONDS
	_play_mine_cell_feedback("error", cell, "-%d" % damage)

func _clear_mine_enemy_hit_feedback(cell: Vector2i) -> void:
	mine_enemy_hit_feedback.erase(cell)

func _update_mine_enemy_hit_feedback(delta: float) -> void:
	if mine_enemy_hit_feedback.is_empty():
		return
	var changed := false
	for cell: Vector2i in mine_enemy_hit_feedback.keys():
		var next_time := float(mine_enemy_hit_feedback[cell]) - delta
		if next_time <= 0.0 or not mine_enemy_points.has(cell):
			mine_enemy_hit_feedback.erase(cell)
			changed = true
		else:
			mine_enemy_hit_feedback[cell] = next_time
	if changed:
		_refresh_mine_enemy_nodes()

func _mine_combat_stamina_cost(tool_id: String) -> int:
	var base_cost := MINE_COMBAT_STAMINA_COST + _mine_depth_tier_for_floor(mine_map.current_floor)
	if TOOL_ORDER.has(tool_id):
		return _tool_stamina_cost(tool_id, base_cost)
	return base_cost

func _mine_combat_damage(tool_id: String) -> int:
	if TOOL_ORDER.has(tool_id) and _tool_level(tool_id) >= 3:
		return 2
	return 1

func _mine_pickaxe_damage(tool_id: String) -> int:
	if tool_id != "pickaxe":
		return 1
	var level := _tool_level(tool_id)
	if level >= 3:
		return 4
	return clampi(level, 1, TOOL_MAX_LEVEL)

func _mine_pickaxe_stamina_cost(tool_id: String) -> int:
	# 矿洞核心循环需要“再敲几块”的余裕，镐子升级主要降低每块矿的体力压力。
	var base_cost := maxi(CLEAR_RESOURCE_STAMINA_COST - 1, 1)
	return _tool_stamina_cost(tool_id, base_cost) + _mine_depth_tier_for_floor(mine_map.current_floor)

func _required_tool_for_resource(resource_type: String) -> String:
	return str(RESOURCE_REQUIRED_TOOLS.get(resource_type, ""))

func _show_wrong_resource_tool_feedback(target_cell: Vector2i, resource_type: String) -> void:
	var text := _required_tool_text(resource_type)
	status_message = text
	_play_cell_feedback("error", target_cell, text)
	_update_hud()

func _required_tool_text(resource_type: String) -> String:
	match _required_tool_for_resource(resource_type):
		"axe":
			return _text("需要斧头", "Needs axe")
		"pickaxe":
			return _text("需要镐子", "Needs pickaxe")
		"scythe":
			return _text("需要镰刀", "Needs scythe")
		_:
			return _text("工具不匹配", "Wrong tool")

func _resource_reward_text(resource_type: String) -> String:
	var reward: Dictionary = RESOURCE_REWARDS.get(resource_type, {})
	var amount := int(reward.get("amount", 0))
	return _text("+%d %s" % [amount, str(reward.get("zh", "资源"))], "+%d %s" % [amount, str(reward.get("en", "Resource"))])

func _mine_ore_reward_text(ore_type: String) -> String:
	var reward: Dictionary = MINE_ORE_REWARDS.get(ore_type, MINE_ORE_REWARDS.get("stone", {}))
	var amount := _mine_ore_reward_amount(ore_type)
	return _text("+%d %s" % [amount, str(reward.get("zh", "矿石"))], "+%d %s" % [amount, str(reward.get("en", "Ore"))])

func _mine_ore_hits_remaining(cell: Vector2i, tool_id: String) -> int:
	if mine_map == null or not mine_map.has_ore_point(cell):
		return 0
	var ore_hp: int = mine_map.get_ore_hp(cell) if mine_map.has_method("get_ore_hp") else 1
	var damage := maxi(_mine_pickaxe_damage(tool_id), 1)
	return maxi(int(ceil(float(ore_hp) / float(damage))), 1)

func _mine_ore_hit_preview_text(cell: Vector2i, tool_id: String) -> String:
	var hits := _mine_ore_hits_remaining(cell, tool_id)
	var ore_hp: int = mine_map.get_ore_hp(cell) if mine_map.has_method("get_ore_hp") else 1
	var ore_max_hp: int = mine_map.get_ore_max_hp(cell) if mine_map.has_method("get_ore_max_hp") else 1
	var damage := _mine_pickaxe_damage(tool_id)
	var cost := _stamina_cost(_mine_pickaxe_stamina_cost(tool_id))
	var extra_chance_text := _mine_pickaxe_extra_drop_preview_text(tool_id)
	if hits <= 1:
		return _text(
			"一击破碎，耐久 %d/%d，镐子 Lv.%d 伤害 %d，体力 -%d%s" % [ore_hp, ore_max_hp, _tool_level("pickaxe"), damage, cost, extra_chance_text],
			"One-hit break, HP %d/%d, pickaxe Lv.%d damage %d, stamina -%d%s" % [ore_hp, ore_max_hp, _tool_level("pickaxe"), damage, cost, extra_chance_text]
		)
	return _text(
		"预计还需 %d 下，耐久 %d/%d，镐子 Lv.%d 伤害 %d，体力 -%d/下%s" % [hits, ore_hp, ore_max_hp, _tool_level("pickaxe"), damage, cost, extra_chance_text],
		"%d hits left, HP %d/%d, pickaxe Lv.%d damage %d, stamina -%d/hit%s" % [hits, ore_hp, ore_max_hp, _tool_level("pickaxe"), damage, cost, extra_chance_text]
	)

func _mine_ore_hit_result_text(ore_type: String, remaining_hp: int, ore_max_hp: int, hits_left: int, tool_id: String) -> String:
	if hits_left <= 1:
		return _text(
			"敲击%s：%d/%d，再敲 1 下可碎" % [_mine_ore_name(ore_type), remaining_hp, ore_max_hp],
			"Hit %s: %d/%d, 1 hit left" % [_mine_ore_name(ore_type), remaining_hp, ore_max_hp]
		)
	return _text(
		"敲击%s：%d/%d，还需 %d 下" % [_mine_ore_name(ore_type), remaining_hp, ore_max_hp, hits_left],
		"Hit %s: %d/%d, %d hits left" % [_mine_ore_name(ore_type), remaining_hp, ore_max_hp, hits_left]
	)

func _mine_ore_break_result_text(ore_type: String, tool_id: String, ore_hp_before: int, extra_reward := 0) -> String:
	var reward_text := _mine_ore_reward_text(ore_type)
	if extra_reward > 0:
		reward_text = _text("%s（镐子加成 +%d）" % [reward_text, extra_reward], "%s (pickaxe bonus +%d)" % [reward_text, extra_reward])
	if _mine_pickaxe_damage(tool_id) >= ore_hp_before:
		return _text("一击破碎：%s" % reward_text, "One-hit break: %s" % reward_text)
	return reward_text

func _mine_pickaxe_extra_drop_preview_text(tool_id: String) -> String:
	var chance := _mine_pickaxe_extra_drop_chance(tool_id)
	if chance <= 0.0:
		return ""
	return _text("，额外掉落 %.0f%%" % (chance * 100.0), ", extra drop %.0f%%" % (chance * 100.0))

func _mine_pickaxe_extra_drop_chance(tool_id: String) -> float:
	if tool_id != "pickaxe":
		return 0.0
	return float(MINE_PICKAXE_EXTRA_DROP_CHANCE.get(_tool_level(tool_id), 0.0))

func _mine_pickaxe_extra_drop_amount(cell: Vector2i, ore_type: String, tool_id: String) -> int:
	# 镐子加成只作用于真正矿石，石头仍保持基础产出，避免浅层经济膨胀。
	if ore_type == "stone":
		return 0
	var chance := _mine_pickaxe_extra_drop_chance(tool_id)
	if chance <= 0.0:
		return 0
	var rng := RandomNumberGenerator.new()
	rng.seed = int(current_day * 19349663 + mine_map.current_floor * 83492791 + cell.x * 73856093 + cell.y * 19349669 + absi(ore_type.hash()))
	return 1 if rng.randf() < chance else 0

func _play_rare_mine_drop_feedback(cell: Vector2i, ore_type: String, reward_item: String, extra_reward: int) -> void:
	# 宝石和镐子额外掉落使用更亮的飘字与高音效，突出稀有收益。
	if ore_type == "gem":
		_play_mine_cell_feedback("rare", cell, _text("稀有：%s" % _storage_item_name(reward_item), "Rare: %s" % _storage_item_name(reward_item)))
	if extra_reward > 0:
		_play_mine_cell_feedback("rare", cell, _text("镐子加成 +%d" % extra_reward, "Pickaxe bonus +%d" % extra_reward))

func _mine_ore_reward_amount(ore_type: String) -> int:
	var reward: Dictionary = MINE_ORE_REWARDS.get(ore_type, MINE_ORE_REWARDS.get("stone", {}))
	var amount := int(reward.get("amount", 1))
	return amount

func _mine_ore_name(ore_type: String) -> String:
	var reward: Dictionary = MINE_ORE_REWARDS.get(ore_type, MINE_ORE_REWARDS.get("stone", {}))
	return _text(str(reward.get("zh", "矿石")), str(reward.get("en", "Ore")))

func _generate_mine_enemies_for_floor() -> void:
	mine_enemy_points.clear()
	if mine_map.current_floor < MINE_ENEMY_START_FLOOR:
		return

	var candidates := _mine_enemy_spawn_candidates(mine_map.current_floor)
	var enemy_count := mini(_mine_enemy_count_for_floor(mine_map.current_floor), candidates.size())
	for index in range(enemy_count):
		var cell := candidates[index]
		mine_enemy_points[cell] = _create_mine_enemy_data(_mine_enemy_type_for_floor(mine_map.current_floor, index), -1, -1, cell, 0)

func _mine_enemy_spawn_candidates(floor_number: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(1, mine_map.HEIGHT - 1):
		for x in range(1, mine_map.WIDTH - 1):
			var cell := Vector2i(x, y)
			if _can_spawn_mine_enemy_at(cell):
				cells.append(cell)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(floor_number * 37277 + current_day * 101)
	var shuffled: Array[Vector2i] = []
	while not cells.is_empty():
		var index := rng.randi_range(0, cells.size() - 1)
		shuffled.append(cells[index])
		cells.remove_at(index)
	return shuffled

func _can_spawn_mine_enemy_at(cell: Vector2i) -> bool:
	if not mine_map.is_walkable_cell(cell):
		return false
	if mine_map.has_ore_point(cell):
		return false
	if mine_map.has_method("has_breakable_point") and mine_map.has_breakable_point(cell):
		return false
	if mine_map.is_exit_cell(cell) or mine_map.is_elevator_cell(cell) or mine_map.is_ladder_cell(cell):
		return false
	if cell.distance_squared_to(mine_map.spawn_cell()) <= 9:
		return false
	return true

func _mine_enemy_count_for_floor(floor_number: int) -> int:
	match _mine_depth_tier_for_floor(floor_number):
		MINE_DEPTH_TIER_DEEP:
			return 4 if floor_number >= 24 else 3
		MINE_DEPTH_TIER_MID:
			return 3 if floor_number >= 14 else 2
		_:
			return 1

func _mine_enemy_type_for_floor(floor_number: int, index: int) -> String:
	if _mine_depth_tier_for_floor(floor_number) == MINE_DEPTH_TIER_DEEP:
		return "bat" if index != 1 else "slime"
	if _mine_depth_tier_for_floor(floor_number) == MINE_DEPTH_TIER_MID and floor_number >= 8 and index % 2 == 1:
		return "bat"
	return "slime"

func _mine_enemy_name(enemy_type: String) -> String:
	match enemy_type:
		"bat":
			return _text("蝙蝠", "Bat")
		_:
			return _text("史莱姆", "Slime")

func _create_mine_enemy_data(enemy_type: String, hp := -1, max_hp := -1, origin := Vector2i(-9999, -9999), patrol_step := 0) -> Dictionary:
	var normalized_type := enemy_type if ["slime", "bat"].has(enemy_type) else "slime"
	var resolved_max_hp := max_hp if max_hp > 0 else _mine_enemy_max_hp(normalized_type)
	var resolved_hp := hp if hp >= 0 else resolved_max_hp
	var resolved_origin := origin if origin != Vector2i(-9999, -9999) else Vector2i.ZERO
	return {
		"type": normalized_type,
		"hp": clampi(resolved_hp, 0, resolved_max_hp),
		"max_hp": resolved_max_hp,
		"attack": _mine_enemy_attack(normalized_type),
		"origin": {"x": resolved_origin.x, "y": resolved_origin.y},
		"patrol_step": maxi(patrol_step, 0),
	}

func _mine_enemy_data(raw_enemy: Variant) -> Dictionary:
	if typeof(raw_enemy) == TYPE_DICTIONARY:
		var raw_data: Dictionary = raw_enemy
		var enemy_type := str(raw_data.get("type", "slime"))
		var max_hp := int(raw_data.get("max_hp", _mine_enemy_max_hp(enemy_type)))
		var hp := int(raw_data.get("hp", max_hp))
		var origin := _mine_enemy_origin_cell(raw_data, Vector2i.ZERO)
		var patrol_step := int(raw_data.get("patrol_step", 0))
		return _create_mine_enemy_data(enemy_type, hp, max_hp, origin, patrol_step)
	return _create_mine_enemy_data(str(raw_enemy))

func _mine_enemy_max_hp(enemy_type: String) -> int:
	var tier := _mine_depth_tier_for_floor(mine_map.current_floor) if mine_map != null else MINE_DEPTH_TIER_SHALLOW
	match enemy_type:
		"bat":
			return 4 if tier == MINE_DEPTH_TIER_DEEP else 3
		_:
			return 4 if tier == MINE_DEPTH_TIER_DEEP else 3 if tier == MINE_DEPTH_TIER_MID else 2

func _mine_enemy_attack(enemy_type: String) -> int:
	var tier := _mine_depth_tier_for_floor(mine_map.current_floor) if mine_map != null else MINE_DEPTH_TIER_SHALLOW
	match enemy_type:
		"bat":
			return 8 if tier == MINE_DEPTH_TIER_DEEP else 7
		_:
			return 6 if tier == MINE_DEPTH_TIER_DEEP else 5

func _refresh_resource_point_nodes() -> void:
	for child in resource_points_root.get_children():
		child.queue_free()

	var points := farm_ground.get_resource_points()
	for cell: Vector2i in points.keys():
		var point := RESOURCE_POINT_SCRIPT.new()
		resource_points_root.add_child(point)
		point.global_position = farm_ground.cell_to_world_center(cell) + Vector2(0, farm_ground.TILE_SIZE * 0.5 - 2.0)
		point.setup(cell, str(points[cell]))
		if point.has_method("set_visual_context"):
			point.set_visual_context(_get_season_index())

func _refresh_chicken_nodes() -> void:
	if chickens_root == null:
		return
	var active_keys: Array[String] = []
	if not _is_on_farm():
		for child in chickens_root.get_children():
			child.free()
		return
	if coop_built:
		_ensure_chicken_state()
		for index in range(chicken_count):
			active_keys.append(_sync_animal_actor("chicken", index, _chicken_mood(index), _is_chicken_fed(index), _was_chicken_petted(index)))
		for index in range(duck_count):
			active_keys.append(_sync_animal_actor("duck", index, _duck_mood(index), _is_duck_fed(index), _was_duck_petted(index)))
	if barn_built:
		_ensure_barn_state()
		for index in range(cow_count):
			active_keys.append(_sync_animal_actor("cow", index, _cow_mood(index), _is_cow_fed(index), _was_cow_petted(index)))
		for index in range(goat_count):
			active_keys.append(_sync_animal_actor("goat", index, _goat_mood(index), _is_goat_fed(index), _was_goat_petted(index)))
		for index in range(sheep_count):
			active_keys.append(_sync_animal_actor("sheep", index, _sheep_mood(index), _is_sheep_fed(index), _was_sheep_petted(index)))
	for child in chickens_root.get_children():
		if not active_keys.has(child.name):
			child.free()

func _sync_animal_actor(animal_type: String, animal_index: int, mood: int, is_fed: bool, is_petted: bool) -> String:
	var actor_key := _animal_actor_key(animal_type, animal_index)
	var actor := chickens_root.get_node_or_null(actor_key) as ChickenActor
	var is_new_actor := actor == null
	if actor == null:
		actor = CHICKEN_ACTOR_SCRIPT.new()
		actor.name = actor_key
		chickens_root.add_child(actor)
	var display_cell := _animal_display_cell(animal_type, animal_index)
	var target_position := _animal_world_position(display_cell, animal_type, animal_index)
	actor.setup(animal_index, display_cell, mood, is_fed, is_petted, animal_type, _animal_activity_state(animal_type, animal_index))
	actor.name = actor_key
	actor.set_target_position(target_position, is_new_actor)
	return actor_key

func _animal_actor_key(animal_type: String, animal_index: int) -> String:
	return "%s_%d" % [animal_type, animal_index]

func _animal_world_position(cell: Vector2i, animal_type: String, animal_index: int) -> Vector2:
	# 给同格或相邻回棚的动物一点稳定偏移，避免完全叠在一起。
	var jitter_seed := animal_index * 17 + int({"chicken": 0, "duck": 5, "cow": 9, "goat": 13, "sheep": 21}.get(animal_type, 0))
	var offset := Vector2(float((jitter_seed % 3) - 1) * 5.0, float(((jitter_seed / 3) % 3) - 1) * 3.0)
	return farm_ground.cell_to_world_center(cell) + Vector2(0, farm_ground.TILE_SIZE * 0.5 - 2.0) + offset

func _refresh_mine_ore_nodes() -> void:
	for child in mine_ores_root.get_children():
		child.queue_free()

	var points: Dictionary = mine_map.get_ore_points()
	for cell: Vector2i in points.keys():
		var point := RESOURCE_POINT_SCRIPT.new()
		mine_ores_root.add_child(point)
		point.global_position = mine_map.cell_to_world_center(cell) + Vector2(0, mine_map.TILE_SIZE * 0.5 - 2.0)
		var ore_hp: int = mine_map.get_ore_hp(cell) if mine_map.has_method("get_ore_hp") else 1
		var ore_max_hp: int = mine_map.get_ore_max_hp(cell) if mine_map.has_method("get_ore_max_hp") else 1
		point.setup(cell, str(points[cell]), ore_hp, ore_max_hp)

func _refresh_mine_enemy_nodes() -> void:
	for child in mine_enemies_root.get_children():
		child.queue_free()

	for cell: Vector2i in mine_enemy_points.keys():
		var enemy := MINE_ENEMY_SCRIPT.new()
		mine_enemies_root.add_child(enemy)
		enemy.global_position = mine_map.cell_to_world_center(cell) + Vector2(0, mine_map.TILE_SIZE * 0.5 - 2.0)
		var enemy_data := _mine_enemy_data(mine_enemy_points[cell])
		enemy.setup(cell, str(enemy_data.get("type", "slime")), int(enemy_data.get("hp", 1)), int(enemy_data.get("max_hp", 1)), cell == mine_enemy_attack_warning_cell, mine_enemy_hit_feedback.has(cell))

func _mine_enemy_save_data() -> Array:
	var data: Array = []
	for cell: Vector2i in mine_enemy_points.keys():
		var enemy_data := _mine_enemy_data(mine_enemy_points[cell])
		if _mine_enemy_origin_cell(enemy_data, Vector2i.ZERO) == Vector2i.ZERO:
			enemy_data["origin"] = {"x": cell.x, "y": cell.y}
		data.append({
			"x": cell.x,
			"y": cell.y,
			"type": str(enemy_data.get("type", "slime")),
			"hp": int(enemy_data.get("hp", 1)),
			"max_hp": int(enemy_data.get("max_hp", 1)),
			"origin": enemy_data.get("origin", {"x": cell.x, "y": cell.y}),
			"patrol_step": int(enemy_data.get("patrol_step", 0)),
		})
	return data

func _mine_enemy_attack_warning_save_data() -> Dictionary:
	if mine_enemy_attack_warning_cell == Vector2i(-9999, -9999):
		return {}
	return {
		"x": mine_enemy_attack_warning_cell.x,
		"y": mine_enemy_attack_warning_cell.y,
		"time": mine_enemy_attack_warning_time,
	}

func _apply_mine_enemy_attack_warning_save_data(raw_warning: Variant) -> void:
	mine_enemy_attack_warning_cell = Vector2i(-9999, -9999)
	mine_enemy_attack_warning_time = 0.0
	if typeof(raw_warning) != TYPE_DICTIONARY:
		return
	var warning_data: Dictionary = raw_warning
	var cell := Vector2i(int(warning_data.get("x", -9999)), int(warning_data.get("y", -9999)))
	if not mine_enemy_points.has(cell):
		return
	mine_enemy_attack_warning_cell = cell
	mine_enemy_attack_warning_time = clampf(float(warning_data.get("time", 0.0)), 0.0, MINE_ENEMY_ATTACK_WARNING_SECONDS)

func _mine_dropped_item_save_data() -> Dictionary:
	var data := {}
	for floor_number in mine_dropped_items.keys():
		var floor_drops: Dictionary = mine_dropped_items[floor_number]
		var saved_floor_drops: Array = []
		for cell: Vector2i in floor_drops.keys():
			var drop: Dictionary = floor_drops[cell]
			saved_floor_drops.append({
				"x": cell.x,
				"y": cell.y,
				"item_id": str(drop.get("item_id", "")),
				"amount": int(drop.get("amount", 1)),
			})
		data[str(floor_number)] = saved_floor_drops
	return data

func _normalize_mine_enemy_points(raw_points: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_points) != TYPE_ARRAY:
		return normalized
	for raw_enemy in raw_points:
		if typeof(raw_enemy) != TYPE_DICTIONARY:
			continue
		var enemy_data: Dictionary = raw_enemy
		var cell := Vector2i(int(enemy_data.get("x", 0)), int(enemy_data.get("y", 0)))
		var enemy_type := str(enemy_data.get("type", "slime"))
		if ["slime", "bat"].has(enemy_type):
			var origin := _mine_enemy_origin_cell(enemy_data, cell)
			normalized[cell] = _create_mine_enemy_data(enemy_type, int(enemy_data.get("hp", _mine_enemy_max_hp(enemy_type))), int(enemy_data.get("max_hp", _mine_enemy_max_hp(enemy_type))), origin, int(enemy_data.get("patrol_step", 0)))
	return normalized

func _normalize_mine_dropped_items(raw_items: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_items) != TYPE_DICTIONARY:
		return normalized
	for floor_key in raw_items.keys():
		var floor_number := maxi(int(str(floor_key)), 1)
		var floor_data: Variant = raw_items[floor_key]
		if typeof(floor_data) != TYPE_ARRAY:
			continue
		var floor_drops := {}
		for raw_drop in floor_data:
			if typeof(raw_drop) != TYPE_DICTIONARY:
				continue
			var drop_data: Dictionary = raw_drop
			var cell := Vector2i(int(drop_data.get("x", 0)), int(drop_data.get("y", 0)))
			var item_id := str(drop_data.get("item_id", ""))
			var amount := int(drop_data.get("amount", 1))
			if item_id.is_empty() or amount <= 0:
				continue
			floor_drops[cell] = {"item_id": item_id, "amount": amount}
		if not floor_drops.is_empty():
			normalized[floor_number] = floor_drops
	return normalized

func _drop_item_at_cell(cell: Vector2i, item_id: String, amount: int) -> void:
	if item_id.is_empty() or amount <= 0:
		return

	var drop_cell := farm_ground.add_dropped_item(cell, item_id, amount)
	_refresh_dropped_item_nodes()
	status_message = _text("物品掉落在地上：%s x%d" % [_storage_item_name(item_id), amount], "Dropped: %s x%d" % [_storage_item_name(item_id), amount])
	_play_cell_feedback("save", drop_cell, _text("掉落：%s x%d" % [_storage_item_name(item_id), amount], "Drop: %s x%d" % [_storage_item_name(item_id), amount]))

func _drop_mine_item_at_cell(cell: Vector2i, item_id: String, amount: int) -> Vector2i:
	if item_id.is_empty() or amount <= 0:
		return cell

	var floor_number := int(mine_map.current_floor)
	var floor_drops: Dictionary = mine_dropped_items.get(floor_number, {})
	var drop_cell := _find_mine_drop_cell(cell, item_id, floor_drops)
	if floor_drops.has(drop_cell) and str(floor_drops[drop_cell].get("item_id", "")) == item_id:
		floor_drops[drop_cell]["amount"] = int(floor_drops[drop_cell].get("amount", 0)) + amount
	else:
		floor_drops[drop_cell] = {
			"item_id": item_id,
			"amount": amount,
		}
	mine_dropped_items[floor_number] = floor_drops
	_refresh_dropped_item_nodes()
	_play_mine_cell_feedback("save", drop_cell, _text("战利品：%s x%d" % [_storage_item_name(item_id), amount], "Loot: %s x%d" % [_storage_item_name(item_id), amount]))
	return drop_cell

func _try_pickup_dropped_item(world_position: Vector2, facing_direction: Vector2) -> bool:
	if _is_in_mine():
		return _try_pickup_mine_dropped_item(world_position, facing_direction)
	if not _is_on_farm():
		return false

	var foot_cell := farm_ground.world_to_cell(world_position)
	var target_cell := _get_target_cell(world_position, facing_direction)
	for cell in [foot_cell, target_cell]:
		if not farm_ground.has_dropped_item(cell):
			continue

		var drop := farm_ground.get_dropped_item(cell)
		var item_id := str(drop.get("item_id", ""))
		var amount := int(drop.get("amount", 0))
		if not _can_add_inventory_item(item_id, amount):
			_show_inventory_full_feedback(cell)
			return true

		_add_inventory_item(item_id, amount)
		farm_ground.remove_dropped_item(cell)
		_refresh_dropped_item_nodes()
		status_message = _text("拾取：%s x%d" % [_storage_item_name(item_id), amount], "Picked up: %s x%d" % [_storage_item_name(item_id), amount])
		_play_cell_feedback("coin", cell, status_message)
		_update_hud()
		return true
	return false

func _try_pickup_mine_dropped_item(world_position: Vector2, facing_direction: Vector2) -> bool:
	var foot_cell: Vector2i = mine_map.world_to_cell(world_position)
	var target_cell := _get_target_cell(world_position, facing_direction)
	for cell in [foot_cell, target_cell]:
		if not _has_mine_dropped_item(cell):
			continue

		var drop := _get_mine_dropped_item(cell)
		var item_id := str(drop.get("item_id", ""))
		var amount := int(drop.get("amount", 0))
		if not _can_add_inventory_item(item_id, amount):
			status_message = _inventory_full_text()
			_play_mine_cell_feedback("error", cell, status_message)
			_update_hud()
			return true

		_add_inventory_item(item_id, amount)
		_record_mine_run_loot(item_id, amount)
		_remove_mine_dropped_item(cell)
		_refresh_dropped_item_nodes()
		status_message = _text("拾取战利品：%s x%d" % [_storage_item_name(item_id), amount], "Picked loot: %s x%d" % [_storage_item_name(item_id), amount])
		_play_mine_cell_feedback("coin", cell, status_message)
		_update_hud()
		return true
	return false

func _refresh_dropped_item_nodes() -> void:
	for child in dropped_items_root.get_children():
		child.queue_free()

	if _is_on_farm():
		var drops := farm_ground.get_dropped_items()
		for cell: Vector2i in drops.keys():
			var drop: Dictionary = drops[cell]
			_add_dropped_item_node(farm_ground.cell_to_world_center(cell), str(drop.get("item_id", "")), int(drop.get("amount", 1)), farm_ground.TILE_SIZE)
	elif _is_in_mine():
		var mine_drops := _mine_drops_for_current_floor()
		for cell: Vector2i in mine_drops.keys():
			var drop: Dictionary = mine_drops[cell]
			_add_dropped_item_node(mine_map.cell_to_world_center(cell), str(drop.get("item_id", "")), int(drop.get("amount", 1)), mine_map.TILE_SIZE)

func _add_dropped_item_node(world_center: Vector2, item_id: String, amount: int, tile_size: int) -> void:
	var node := DROPPED_ITEM_SCRIPT.new()
	dropped_items_root.add_child(node)
	node.global_position = world_center + Vector2(0.0, tile_size * 0.45)
	node.setup(item_id, amount, _storage_item_name(item_id))

func _mine_drops_for_current_floor() -> Dictionary:
	return mine_dropped_items.get(int(mine_map.current_floor), {})

func _has_mine_dropped_item(cell: Vector2i) -> bool:
	return _mine_drops_for_current_floor().has(cell)

func _get_mine_dropped_item(cell: Vector2i) -> Dictionary:
	var floor_drops := _mine_drops_for_current_floor()
	if not floor_drops.has(cell):
		return {}
	return floor_drops[cell].duplicate()

func _remove_mine_dropped_item(cell: Vector2i) -> void:
	var floor_number := int(mine_map.current_floor)
	var floor_drops: Dictionary = mine_dropped_items.get(floor_number, {})
	floor_drops.erase(cell)
	if floor_drops.is_empty():
		mine_dropped_items.erase(floor_number)
	else:
		mine_dropped_items[floor_number] = floor_drops

func _find_mine_drop_cell(origin_cell: Vector2i, item_id: String, floor_drops: Dictionary) -> Vector2i:
	var offsets := [
		Vector2i.ZERO,
		Vector2i.RIGHT,
		Vector2i.LEFT,
		Vector2i.DOWN,
		Vector2i.UP,
		Vector2i(1, 1),
		Vector2i(-1, 1),
		Vector2i(1, -1),
		Vector2i(-1, -1),
	]
	for offset in offsets:
		var candidate: Vector2i = origin_cell + offset
		if floor_drops.has(candidate) and str(floor_drops[candidate].get("item_id", "")) == item_id:
			return candidate
	for offset in offsets:
		var candidate: Vector2i = origin_cell + offset
		if _can_place_mine_drop_at(candidate) and not floor_drops.has(candidate):
			return candidate
	return origin_cell

func _can_place_mine_drop_at(cell: Vector2i) -> bool:
	if mine_map.has_method("is_walkable_cell") and not mine_map.is_walkable_cell(cell):
		return false
	if not mine_map.has_method("is_walkable_cell") and (cell.x <= 0 or cell.x >= mine_map.WIDTH - 1 or cell.y <= 0 or cell.y >= mine_map.HEIGHT - 1):
		return false
	if mine_map.has_ore_point(cell) or mine_enemy_points.has(cell):
		return false
	if mine_map.has_method("has_breakable_point") and mine_map.has_breakable_point(cell):
		return false
	if mine_map.is_exit_cell(cell) or mine_map.is_ladder_cell(cell) or mine_map.is_elevator_cell(cell):
		return false
	return true

func _on_player_save_requested() -> void:
	_save_game()

func _on_player_load_requested() -> void:
	_load_game()

func _on_player_language_toggle_requested() -> void:
	language = "en" if language == "zh" else "zh"
	status_message = _text("语言：中文", "Language: English")
	_save_settings()
	_update_hotbar()
	_update_inventory_panel()
	_update_settings_panel()
	_update_pause_menu()
	_update_hud()

func _player_position_save_data() -> Dictionary:
	return {
		"x": player.global_position.x,
		"y": player.global_position.y,
	}

func _player_facing_save_data() -> Dictionary:
	return {
		"x": player.facing_direction.x,
		"y": player.facing_direction.y,
	}

func _apply_loaded_player_position(save_data: Dictionary) -> void:
	var raw_position: Variant = save_data.get("player_position", null)
	if typeof(raw_position) == TYPE_DICTIONARY:
		var position_data: Dictionary = raw_position
		player.global_position = Vector2(float(position_data.get("x", player.global_position.x)), float(position_data.get("y", player.global_position.y)))
	else:
		player.global_position = _fallback_spawn_position_for_current_location()

	var raw_facing: Variant = save_data.get("player_facing", null)
	if typeof(raw_facing) == TYPE_DICTIONARY:
		var facing_data: Dictionary = raw_facing
		var loaded_facing := Vector2(float(facing_data.get("x", 0.0)), float(facing_data.get("y", 1.0)))
		player.facing_direction = _cardinal_facing_or_default(loaded_facing)
	else:
		player.facing_direction = Vector2.DOWN
	_reset_player_damage_feedback()

func _fallback_spawn_position_for_current_location() -> Vector2:
	if _is_in_mine():
		return mine_map.cell_to_world_center(mine_map.spawn_cell())
	if _is_in_forest_cave():
		return forest_cave_map.cell_to_world_center(forest_cave_map.spawn_cell_for_side("bridge"))
	if _is_in_forest():
		return forest_map.cell_to_world_center(forest_map.spawn_cell())
	if _is_at_beach():
		return beach_map.cell_to_world_center(beach_map.spawn_cell())
	if _is_in_town():
		return town_map.cell_to_world_center(town_map.spawn_cell())
	if current_location == LOCATION_INTERIOR:
		return interior_map.cell_to_world_center(interior_map.spawn_cell_for_room(current_interior_room))
	return farm_ground.cell_to_world_center(Vector2i(16, 12))

func _cardinal_facing_or_default(direction: Vector2) -> Vector2:
	if direction == Vector2.UP or direction == Vector2.DOWN or direction == Vector2.LEFT or direction == Vector2.RIGHT:
		return direction
	if absf(direction.x) > absf(direction.y):
		return Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if direction.y >= 0.0 else Vector2.UP

# 睡觉时把出售箱里的物品结算为金币。
func _settle_sell_box() -> void:
	last_income = 0
	for crop_id in CROP_ORDER:
		for quality in CROP_QUALITIES:
			last_income += _sell_box_quality_count(crop_id, quality) * _crop_sell_price_for_quality(crop_id, quality)
	for quality in CROP_QUALITIES:
		last_income += _sell_box_egg_count(quality) * _egg_sell_price_for_quality(quality)
		last_income += _sell_box_duck_egg_count(quality) * _duck_egg_sell_price_for_quality(quality)
		last_income += _sell_box_milk_count(quality) * _milk_sell_price_for_quality(quality)
		last_income += _sell_box_goat_milk_count(quality) * _goat_milk_sell_price_for_quality(quality)
		last_income += _sell_box_wool_count(quality) * _wool_sell_price_for_quality(quality)
	for fish_id in sell_box_fish.keys():
		var item_id := str(fish_id)
		var price := _sell_box_fishing_item_price(item_id)
		last_income += int(sell_box_fish[fish_id]) * price
	if last_income > 0:
		gold += last_income
		_clear_sell_box_crops()

func _sell_box_fishing_item_price(item_id: String) -> int:
	var artisan_product := ArtisanStationService.product_definition(ARTISAN_STATION_DEFINITIONS, item_id)
	if not artisan_product.is_empty():
		return int(artisan_product.get("sell_price", 0))
	if _is_crab_pot_catch_item(item_id):
		return _crab_pot_catch_sell_price(item_id)
	if _is_forage_item(item_id):
		return _forage_sell_price(item_id)
	return _fish_sell_price(item_id)

func _apply_late_sleep_penalty(passed_out: bool) -> int:
	# 自动昏睡代表玩家没有主动规划回家，扣少量金币并降低次日体力。
	late_sleep_penalty_text = ""
	if not passed_out:
		return 0
	var gold_penalty := mini(gold, LATE_NIGHT_GOLD_PENALTY)
	gold -= gold_penalty
	var stamina_penalty := clampi(LATE_NIGHT_STAMINA_PENALTY, 0, MAX_STAMINA - 1)
	late_sleep_penalty_text = _text(
		"太晚昏睡：-%d 金币，体力 -%d" % [gold_penalty, stamina_penalty],
		"Passed out: -%dG, -%d stamina" % [gold_penalty, stamina_penalty]
	)
	return stamina_penalty

# 将当前经济、体力和农场状态保存到当前存档槽。
func _save_game(show_feedback := true) -> void:
	var save_data := {
		"version": 1,
		"save_slot": active_save_slot,
		"language": language,
		"current_location": current_location,
		"current_interior_room": current_interior_room,
		"player_position": _player_position_save_data(),
		"player_facing": _player_facing_save_data(),
		"current_day": current_day,
		"game_minutes": game_minutes,
		"mine_hazard_accumulator": mine_hazard_accumulator,
		"mine_enemy_move_accumulator": mine_enemy_move_accumulator,
		"mine_deepest_unlocked_floor": mine_deepest_unlocked_floor,
		"claimed_mine_event_chests": claimed_mine_event_chests,
		"mine_enemy_points": _mine_enemy_save_data(),
		"mine_enemy_attack_warning": _mine_enemy_attack_warning_save_data(),
		"mine_dropped_items": _mine_dropped_item_save_data(),
		"mine_explored_cells": _mine_exploration_save_data(),
		"mine_health": mine_health,
		"mine_run_history": mine_run_history,
		"crop_counts": crop_counts,
		"quality_crop_counts": quality_crop_counts,
		"inventory_turnips": _crop_count("turnip"),
		"wood": wood,
		"stone": stone,
		"fiber": fiber,
		"copper_ore": copper_ore,
		"iron_ore": iron_ore,
		"gemstone": gemstone,
		"crafted_items": crafted_items,
		"cooked_counts": cooked_counts,
		"unlocked_cooking_recipes": unlocked_cooking_recipes,
		"last_tv_recipe_day": last_tv_recipe_day,
		"home_cabinet_items": home_cabinet_items,
		"home_decor_item_id": home_decor_item_id,
		"home_decor_item_ids": home_decor_item_ids,
		"house_level": house_level,
		"seed_counts": seed_counts,
		"turnip_seeds": _seed_count("turnip"),
		"sell_box_crops": sell_box_crops,
		"sell_box_quality_crops": sell_box_quality_crops,
		"sell_box_eggs": sell_box_eggs,
		"sell_box_quality_eggs": sell_box_quality_eggs,
		"sell_box_duck_eggs": sell_box_duck_eggs,
		"sell_box_quality_duck_eggs": sell_box_quality_duck_eggs,
		"sell_box_milk": sell_box_milk,
		"sell_box_quality_milk": sell_box_quality_milk,
		"sell_box_goat_milk": sell_box_goat_milk,
		"sell_box_quality_goat_milk": sell_box_quality_goat_milk,
		"sell_box_wool": sell_box_wool,
		"sell_box_quality_wool": sell_box_quality_wool,
		"sell_box_fish": sell_box_fish,
		"forest_forage_items": forest_forage_items,
		"beach_forage_items": beach_forage_items,
		"forage_spawn_day": forage_spawn_day,
		"fish_records": fish_records,
		"forage_records": forage_records,
		"artisan_station_states": artisan_station_states,
		"outdoor_secret_events": outdoor_secret_events,
		"fishing_rod_level": _fishing_rod_level(),
		"fishing_bait_enabled": fishing_bait_enabled,
		"equipped_fishing_bait_id": equipped_fishing_bait_id,
		"equipped_fishing_tackle_id": equipped_fishing_tackle_id,
		"fishing_tackle_durability": fishing_tackle_durability,
		"sell_box_turnips": _sell_box_count("turnip"),
		"coop_built": coop_built,
		"coop_level": coop_level,
		"coop_feed_stock": coop_feed_stock,
		"coop_pasture_door_open": coop_pasture_door_open,
		"chicken_count": chicken_count,
		"chickens_fed_today": chickens_fed_today,
		"chicken_moods": chicken_moods,
		"chicken_names": chicken_names,
		"chickens_petted_today": chickens_petted_today,
		"chickens_grazed_today": chickens_grazed_today,
		"duck_count": duck_count,
		"ducks_fed_today": ducks_fed_today,
		"duck_moods": duck_moods,
		"duck_names": duck_names,
		"ducks_petted_today": ducks_petted_today,
		"ducks_grazed_today": ducks_grazed_today,
		"barn_built": barn_built,
		"barn_level": barn_level,
		"barn_feed_stock": barn_feed_stock,
		"barn_pasture_door_open": barn_pasture_door_open,
		"cow_count": cow_count,
		"cows_fed_today": cows_fed_today,
		"cow_moods": cow_moods,
		"cow_names": cow_names,
		"cows_petted_today": cows_petted_today,
		"cows_grazed_today": cows_grazed_today,
		"goat_count": goat_count,
		"goats_fed_today": goats_fed_today,
		"goat_moods": goat_moods,
		"goat_names": goat_names,
		"goats_petted_today": goats_petted_today,
		"goats_grazed_today": goats_grazed_today,
		"sheep_count": sheep_count,
		"sheep_fed_today": sheep_fed_today,
		"sheep_moods": sheep_moods,
		"sheep_names": sheep_names,
		"sheep_petted_today": sheep_petted_today,
		"sheep_grazed_today": sheep_grazed_today,
		"seed_shop_stock": seed_shop_stock,
		"fishing_shop_stock": fishing_shop_stock,
		"current_weather": current_weather,
		"tomorrow_weather": tomorrow_weather,
		"mira_friendship": mira_friendship,
		"mira_last_gift_day": mira_last_gift_day,
		"npc_friendships": npc_friendships,
		"npc_last_gift_days": npc_last_gift_days,
		"npc_seen_events": npc_seen_events,
		"npc_group_events_seen": npc_group_events_seen,
		"npc_discovered_gifts": npc_discovered_gifts,
		"festival_claimed_days": festival_claimed_days,
		"festival_minigame_scores": festival_minigame_scores,
		"claimed_collection_rewards": claimed_collection_rewards,
		"community_bundles_completed": community_bundles_completed,
		"community_unlocks": community_unlocks,
		"completed_quests": completed_quests,
		"quest_history": quest_history,
		"board_quest_options": board_quest_options,
		"board_selected_quest_id": board_selected_quest_id,
		"board_quest": board_quest,
		"board_quest_day": board_quest_day,
		"board_quest_completed": board_quest_completed,
		"board_reputation": board_reputation,
		"board_completion_streak": board_completion_streak,
		"board_total_completed": board_total_completed,
		"gold": gold,
		"last_income": last_income,
		"stamina": stamina,
		"farming_xp": farming_xp,
		"fishing_xp": fishing_xp,
		"tool_levels": tool_levels,
		"daily_stamina_discount": daily_stamina_discount,
		"food_buff_message": food_buff_message,
		"selected_hotbar_index": selected_hotbar_index,
		"selected_seed_crop_id": _selected_seed_crop_id(),
		"farm": farm_ground.get_save_data(),
		"town": town_map.get_save_data() if town_map != null and town_map.has_method("get_save_data") else {},
		"mine": mine_map.get_save_data(),
	}

	var file := FileAccess.open(_save_path_for_slot(active_save_slot), FileAccess.WRITE)
	if file == null:
		status_message = _text("保存失败", "Save failed")
		if show_feedback:
			_play_player_feedback("error", status_message)
		_update_hud()
		return

	file.store_string(JSON.stringify(save_data))
	status_message = _text("已保存到槽位 %d" % active_save_slot, "Saved to Slot %d" % active_save_slot)
	if show_feedback:
		_play_player_feedback("save", status_message)
	_update_hud()

# 如果存档存在，读取数据并刷新农场绘制和 HUD。
func _load_game() -> void:
	var save_path := _get_existing_save_path(active_save_slot)
	if save_path.is_empty():
		status_message = _text("没有存档", "No save file")
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	var file := FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		status_message = _text("读取失败", "Load failed")
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		status_message = _text("存档损坏", "Save is invalid")
		_play_player_feedback("error", status_message)
		_update_hud()
		return

	var save_data: Dictionary = parsed
	language = str(save_data.get("language", language))
	current_location = _normalize_location_id(str(save_data.get("current_location", current_location)))
	current_interior_room = _normalize_interior_room_id(str(save_data.get("current_interior_room", current_interior_room)))
	current_day = int(save_data.get("current_day", current_day))
	game_minutes = int(save_data.get("game_minutes", game_minutes))
	time_accumulator = 0.0
	mine_hazard_accumulator = maxi(int(save_data.get("mine_hazard_accumulator", mine_hazard_accumulator)), 0)
	mine_enemy_move_accumulator = maxi(int(save_data.get("mine_enemy_move_accumulator", mine_enemy_move_accumulator)), 0)
	mine_route_choice = "balanced"
	crop_counts = _normalize_crop_counts(save_data.get("crop_counts", null), int(save_data.get("inventory_turnips", _crop_count("turnip"))))
	quality_crop_counts = _normalize_quality_crop_counts(save_data.get("quality_crop_counts", quality_crop_counts))
	wood = int(save_data.get("wood", wood))
	stone = int(save_data.get("stone", stone))
	fiber = int(save_data.get("fiber", fiber))
	copper_ore = maxi(int(save_data.get("copper_ore", copper_ore)), 0)
	iron_ore = maxi(int(save_data.get("iron_ore", iron_ore)), 0)
	gemstone = maxi(int(save_data.get("gemstone", gemstone)), 0)
	mine_deepest_unlocked_floor = maxi(int(save_data.get("mine_deepest_unlocked_floor", mine_deepest_unlocked_floor)), 1)
	claimed_mine_event_chests = _normalize_bool_dictionary(save_data.get("claimed_mine_event_chests", claimed_mine_event_chests))
	mine_enemy_points = _normalize_mine_enemy_points(save_data.get("mine_enemy_points", mine_enemy_points))
	_apply_mine_enemy_attack_warning_save_data(save_data.get("mine_enemy_attack_warning", {}))
	mine_dropped_items = _normalize_mine_dropped_items(save_data.get("mine_dropped_items", mine_dropped_items))
	mine_health = clampi(int(save_data.get("mine_health", mine_health)), 1, MINE_MAX_HEALTH)
	mine_reputation = 0
	mine_run_history = _normalize_quest_history(save_data.get("mine_run_history", []))
	mine_resource_log = {}
	crafted_items = _normalize_crafted_items(save_data.get("crafted_items", crafted_items))
	cooked_counts = _normalize_cooked_counts(save_data.get("cooked_counts", cooked_counts))
	unlocked_cooking_recipes = _normalize_unlocked_cooking_recipes(save_data.get("unlocked_cooking_recipes", unlocked_cooking_recipes))
	_ensure_default_cooking_recipes()
	last_tv_recipe_day = maxi(int(save_data.get("last_tv_recipe_day", last_tv_recipe_day)), 0)
	home_cabinet_items = _normalize_home_cabinet_items(save_data.get("home_cabinet_items", home_cabinet_items))
	home_decor_item_id = _normalize_home_decor_item(str(save_data.get("home_decor_item_id", home_decor_item_id)))
	home_decor_item_ids = _normalize_home_decor_items(save_data.get("home_decor_item_ids", {"main": home_decor_item_id}))
	home_decor_item_id = str(home_decor_item_ids.get("main", ""))
	house_level = clampi(int(save_data.get("house_level", house_level)), 1, HOUSE_MAX_LEVEL)
	seed_counts = _normalize_seed_counts(save_data.get("seed_counts", null), int(save_data.get("turnip_seeds", _seed_count("turnip"))))
	sell_box_crops = _normalize_crop_counts(save_data.get("sell_box_crops", null), int(save_data.get("sell_box_turnips", _sell_box_count("turnip"))))
	sell_box_quality_crops = _normalize_quality_crop_counts(save_data.get("sell_box_quality_crops", sell_box_quality_crops))
	sell_box_eggs = maxi(int(save_data.get("sell_box_eggs", sell_box_eggs)), 0)
	sell_box_quality_eggs = _normalize_quality_egg_counts(save_data.get("sell_box_quality_eggs", sell_box_quality_eggs))
	sell_box_duck_eggs = maxi(int(save_data.get("sell_box_duck_eggs", sell_box_duck_eggs)), 0)
	sell_box_quality_duck_eggs = _normalize_quality_egg_counts(save_data.get("sell_box_quality_duck_eggs", sell_box_quality_duck_eggs))
	sell_box_milk = maxi(int(save_data.get("sell_box_milk", sell_box_milk)), 0)
	sell_box_quality_milk = _normalize_quality_egg_counts(save_data.get("sell_box_quality_milk", sell_box_quality_milk))
	sell_box_goat_milk = maxi(int(save_data.get("sell_box_goat_milk", sell_box_goat_milk)), 0)
	sell_box_quality_goat_milk = _normalize_quality_egg_counts(save_data.get("sell_box_quality_goat_milk", sell_box_quality_goat_milk))
	sell_box_wool = maxi(int(save_data.get("sell_box_wool", sell_box_wool)), 0)
	sell_box_quality_wool = _normalize_quality_egg_counts(save_data.get("sell_box_quality_wool", sell_box_quality_wool))
	sell_box_fish = _normalize_fish_counts(save_data.get("sell_box_fish", sell_box_fish))
	forage_spawn_day = maxi(int(save_data.get("forage_spawn_day", forage_spawn_day)), 0)
	forest_forage_items = _normalize_forage_items(save_data.get("forest_forage_items", forest_forage_items), LOCATION_FOREST)
	beach_forage_items = _normalize_forage_items(save_data.get("beach_forage_items", beach_forage_items), LOCATION_BEACH)
	_ensure_daily_forage_items()
	fish_records = _normalize_fish_records(save_data.get("fish_records", fish_records))
	forage_records = _normalize_forage_records(save_data.get("forage_records", forage_records))
	artisan_station_states = ArtisanStationService.normalize_states(save_data.get("artisan_station_states", artisan_station_states), ARTISAN_STATION_DEFINITIONS)
	outdoor_secret_events = _normalize_bool_dictionary(save_data.get("outdoor_secret_events", outdoor_secret_events))
	fishing_rod_level = clampi(int(save_data.get("fishing_rod_level", fishing_rod_level)), 1, FISHING_ROD_MAX_LEVEL)
	fishing_bait_enabled = bool(save_data.get("fishing_bait_enabled", fishing_bait_enabled))
	equipped_fishing_bait_id = str(save_data.get("equipped_fishing_bait_id", FISH_BAIT if fishing_bait_enabled else ""))
	if not FISHING_BAIT_IDS.has(equipped_fishing_bait_id):
		equipped_fishing_bait_id = FISH_BAIT if fishing_bait_enabled else ""
	equipped_fishing_tackle_id = str(save_data.get("equipped_fishing_tackle_id", equipped_fishing_tackle_id))
	if not FISHING_TACKLE_IDS.has(equipped_fishing_tackle_id):
		equipped_fishing_tackle_id = ""
	fishing_tackle_durability = _normalize_fishing_tackle_durability(save_data.get("fishing_tackle_durability", fishing_tackle_durability))
	coop_built = bool(save_data.get("coop_built", coop_built))
	coop_level = clampi(int(save_data.get("coop_level", coop_level)), 1, COOP_MAX_LEVEL)
	coop_feed_stock = clampi(int(save_data.get("coop_feed_stock", coop_feed_stock)), 0, _coop_feed_capacity())
	coop_pasture_door_open = bool(save_data.get("coop_pasture_door_open", coop_pasture_door_open))
	chicken_count = clampi(int(save_data.get("chicken_count", chicken_count)), 0, _coop_capacity())
	chickens_fed_today = clampi(int(save_data.get("chickens_fed_today", chickens_fed_today)), 0, chicken_count)
	chicken_moods = _normalize_chicken_moods(save_data.get("chicken_moods", chicken_moods), chicken_count)
	chicken_names = _normalize_chicken_names(save_data.get("chicken_names", chicken_names), chicken_count)
	chickens_petted_today = _normalize_chickens_petted_today(save_data.get("chickens_petted_today", chickens_petted_today), chicken_count)
	chickens_grazed_today = _normalize_chickens_petted_today(save_data.get("chickens_grazed_today", chickens_grazed_today), chicken_count)
	duck_count = clampi(int(save_data.get("duck_count", duck_count)), 0, maxi(_coop_capacity() - chicken_count, 0))
	ducks_fed_today = clampi(int(save_data.get("ducks_fed_today", ducks_fed_today)), 0, duck_count)
	duck_moods = _normalize_animal_moods(save_data.get("duck_moods", duck_moods), duck_count)
	duck_names = _normalize_animal_names(save_data.get("duck_names", duck_names), duck_count, "duck")
	ducks_petted_today = _normalize_chickens_petted_today(save_data.get("ducks_petted_today", ducks_petted_today), duck_count)
	ducks_grazed_today = _normalize_chickens_petted_today(save_data.get("ducks_grazed_today", ducks_grazed_today), duck_count)
	_ensure_chicken_state()
	barn_built = bool(save_data.get("barn_built", barn_built))
	barn_level = clampi(int(save_data.get("barn_level", barn_level)), 1, BARN_MAX_LEVEL)
	barn_feed_stock = clampi(int(save_data.get("barn_feed_stock", barn_feed_stock)), 0, _barn_feed_capacity())
	barn_pasture_door_open = bool(save_data.get("barn_pasture_door_open", barn_pasture_door_open))
	cow_count = clampi(int(save_data.get("cow_count", cow_count)), 0, _barn_capacity())
	cows_fed_today = clampi(int(save_data.get("cows_fed_today", cows_fed_today)), 0, cow_count)
	cow_moods = _normalize_animal_moods(save_data.get("cow_moods", cow_moods), cow_count)
	cow_names = _normalize_animal_names(save_data.get("cow_names", cow_names), cow_count, "cow")
	cows_petted_today = _normalize_chickens_petted_today(save_data.get("cows_petted_today", cows_petted_today), cow_count)
	cows_grazed_today = _normalize_chickens_petted_today(save_data.get("cows_grazed_today", cows_grazed_today), cow_count)
	goat_count = clampi(int(save_data.get("goat_count", goat_count)), 0, maxi(_barn_capacity() - cow_count, 0))
	goats_fed_today = clampi(int(save_data.get("goats_fed_today", goats_fed_today)), 0, goat_count)
	goat_moods = _normalize_animal_moods(save_data.get("goat_moods", goat_moods), goat_count)
	goat_names = _normalize_animal_names(save_data.get("goat_names", goat_names), goat_count, "goat")
	goats_petted_today = _normalize_chickens_petted_today(save_data.get("goats_petted_today", goats_petted_today), goat_count)
	goats_grazed_today = _normalize_chickens_petted_today(save_data.get("goats_grazed_today", goats_grazed_today), goat_count)
	sheep_count = clampi(int(save_data.get("sheep_count", sheep_count)), 0, maxi(_barn_capacity() - cow_count - goat_count, 0))
	sheep_fed_today = clampi(int(save_data.get("sheep_fed_today", sheep_fed_today)), 0, sheep_count)
	sheep_moods = _normalize_animal_moods(save_data.get("sheep_moods", sheep_moods), sheep_count)
	sheep_names = _normalize_animal_names(save_data.get("sheep_names", sheep_names), sheep_count, "sheep")
	sheep_petted_today = _normalize_chickens_petted_today(save_data.get("sheep_petted_today", sheep_petted_today), sheep_count)
	sheep_grazed_today = _normalize_chickens_petted_today(save_data.get("sheep_grazed_today", sheep_grazed_today), sheep_count)
	_ensure_barn_state()
	seed_shop_stock = _normalize_seed_stock(save_data.get("seed_shop_stock", null), int(save_data.get("seed_shop_stock", -1)) if typeof(save_data.get("seed_shop_stock", null)) != TYPE_DICTIONARY else -1)
	fishing_shop_stock = _normalize_fishing_shop_stock(save_data.get("fishing_shop_stock", null))
	mine_supply_stock = {}
	current_weather = _normalize_weather_id(save_data.get("current_weather", _generate_weather_for_day(current_day)), _generate_weather_for_day(current_day))
	tomorrow_weather = _normalize_weather_id(save_data.get("tomorrow_weather", _generate_weather_for_day(current_day + 1)), _generate_weather_for_day(current_day + 1))
	_apply_weather_to_pasture_doors()
	mira_friendship = max(0, int(save_data.get("mira_friendship", mira_friendship)))
	mira_last_gift_day = max(0, int(save_data.get("mira_last_gift_day", mira_last_gift_day)))
	npc_friendships = _normalize_npc_int_dictionary(save_data.get("npc_friendships", {"mira": mira_friendship}))
	npc_last_gift_days = _normalize_npc_int_dictionary(save_data.get("npc_last_gift_days", {"mira": mira_last_gift_day}))
	npc_seen_events = _normalize_bool_dictionary(save_data.get("npc_seen_events", npc_seen_events))
	npc_group_events_seen = _normalize_bool_dictionary(save_data.get("npc_group_events_seen", npc_group_events_seen))
	npc_discovered_gifts = _normalize_npc_discovered_gifts(save_data.get("npc_discovered_gifts", npc_discovered_gifts))
	festival_claimed_days = _normalize_bool_dictionary(save_data.get("festival_claimed_days", festival_claimed_days))
	festival_minigame_scores = _normalize_nonnegative_int_dictionary(save_data.get("festival_minigame_scores", festival_minigame_scores))
	claimed_collection_rewards = _normalize_bool_dictionary(save_data.get("claimed_collection_rewards", claimed_collection_rewards))
	community_bundles_completed = _normalize_bool_dictionary(save_data.get("community_bundles_completed", community_bundles_completed))
	community_unlocks = _normalize_bool_dictionary(save_data.get("community_unlocks", community_unlocks))
	mira_friendship = int(npc_friendships.get("mira", mira_friendship))
	mira_last_gift_day = int(npc_last_gift_days.get("mira", mira_last_gift_day))
	completed_quests = _normalize_completed_quests(save_data.get("completed_quests", {}), bool(save_data.get("mira_quest_completed", false)))
	quest_history = _normalize_quest_history(save_data.get("quest_history", []))
	board_quest_day = int(save_data.get("board_quest_day", 0))
	board_reputation = maxi(int(save_data.get("board_reputation", 0)), 0)
	board_completion_streak = maxi(int(save_data.get("board_completion_streak", 0)), 0)
	board_total_completed = maxi(int(save_data.get("board_total_completed", 0)), 0)
	board_quest_options = _normalize_board_quest_options(save_data.get("board_quest_options", []), board_quest_day)
	board_selected_quest_id = str(save_data.get("board_selected_quest_id", ""))
	board_quest = _normalize_board_quest(save_data.get("board_quest", {}), board_quest_day)
	if board_quest_options.is_empty() and not board_quest.is_empty():
		board_quest_options = [board_quest.duplicate(true)]
		board_selected_quest_id = str(board_quest.get("id", ""))
	board_quest_completed = bool(save_data.get("board_quest_completed", false)) and board_quest_day == current_day
	_ensure_daily_board_quest()
	if board_quest.is_empty() and not board_selected_quest_id.is_empty():
		board_quest = _find_board_quest_option(board_selected_quest_id).duplicate(true)
	farm_ground.set_bulletin_board_completed(board_quest_completed)
	gold = int(save_data.get("gold", gold))
	last_income = int(save_data.get("last_income", last_income))
	stamina = clampi(int(save_data.get("stamina", stamina)), 0, _max_stamina_for_house())
	farming_xp = maxi(int(save_data.get("farming_xp", farming_xp)), 0)
	fishing_xp = maxi(int(save_data.get("fishing_xp", fishing_xp)), 0)
	_normalize_equipped_fishing_bait()
	_normalize_equipped_fishing_tackle()
	tool_levels = _normalize_tool_levels(save_data.get("tool_levels", tool_levels))
	daily_stamina_discount = clampi(int(save_data.get("daily_stamina_discount", daily_stamina_discount)), 0, 4)
	food_buff_message = str(save_data.get("food_buff_message", food_buff_message))
	mine_time_slow_bonus = 0.0
	mine_drop_bonus = 0
	mine_time_slow_minutes_remaining = 0
	mine_drop_bonus_minutes_remaining = 0
	mine_ladder_uses_today = 0
	food_buff_message = _active_food_buff_message()
	mine_supply_strategy = "potion"
	mine_supply_bound_item_id = ""
	mine_supply_wheel_open = false
	selected_hotbar_index = clampi(int(save_data.get("selected_hotbar_index", selected_hotbar_index)), 0, HOTBAR_SLOT_COUNT - 1)
	selected_seed_crop_id = str(save_data.get("selected_seed_crop_id", selected_seed_crop_id))
	_selected_seed_crop_id()
	_ensure_selected_seed_for_current_season()
	farm_ground.apply_save_data(save_data.get("farm", {}))
	if town_map != null and town_map.has_method("apply_save_data"):
		town_map.apply_save_data(save_data.get("town", {}))
	_sync_mine_route_to_map()
	mine_map.apply_save_data(save_data.get("mine", {}))
	_sync_mine_route_to_map()
	_apply_location_state()
	_apply_loaded_player_position(save_data)
	_apply_mine_exploration_save_data(save_data.get("mine_explored_cells", []))
	_update_mine_exploration()
	_load_language_preference()
	_apply_daily_weather_effect(false)
	_refresh_resource_point_nodes()
	_refresh_chicken_nodes()
	_refresh_mine_ore_nodes()
	_refresh_mine_enemy_nodes()
	_refresh_dropped_item_nodes()
	_update_npc_schedules(true)
	status_message = _text("已读取存档 %d" % active_save_slot, "Loaded Slot %d" % active_save_slot)
	_play_player_feedback("save", status_message)
	_update_hotbar()
	_update_inventory_panel()
	_update_crafting_panel()
	_update_settings_panel()
	_update_hud()

func _normalize_crafted_items(raw_items: Variant) -> Dictionary:
	if typeof(raw_items) != TYPE_DICTIONARY:
		return {}

	var normalized := {}
	var item_data: Dictionary = raw_items
	for key in item_data.keys():
		normalized[str(key)] = maxi(int(item_data[key]), 0)
	return normalized

func _normalize_tool_levels(raw_levels: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_levels) == TYPE_DICTIONARY:
		var level_data: Dictionary = raw_levels
		for tool_id in TOOL_ORDER:
			normalized[tool_id] = clampi(int(level_data.get(tool_id, 1)), 1, TOOL_MAX_LEVEL)
	else:
		for tool_id in TOOL_ORDER:
			normalized[tool_id] = 1
	return normalized

func _normalize_cooked_counts(raw_items: Variant) -> Dictionary:
	if typeof(raw_items) != TYPE_DICTIONARY:
		return {}

	var normalized := {}
	var item_data: Dictionary = raw_items
	for key in item_data.keys():
		var recipe_id := str(key)
		var count := maxi(int(item_data[key]), 0)
		if COOKED_ITEM_IDS.has(recipe_id) and count > 0:
			normalized[recipe_id] = count
	return normalized

func _normalize_unlocked_cooking_recipes(raw_items: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_items) == TYPE_DICTIONARY:
		var item_data: Dictionary = raw_items
		for key in item_data.keys():
			var recipe_id := str(key)
			if COOKED_ITEM_IDS.has(recipe_id) and bool(item_data[key]):
				normalized[recipe_id] = true
	for recipe_id in DEFAULT_COOKING_RECIPES:
		normalized[str(recipe_id)] = true
	return normalized

func _normalize_home_cabinet_items(raw_items: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_items) != TYPE_DICTIONARY:
		return normalized

	var item_data: Dictionary = raw_items
	for key in item_data.keys():
		var item_id := str(key)
		var count := maxi(int(item_data[key]), 0)
		if CHEST_ITEM_IDS.has(item_id) and count > 0:
			normalized[item_id] = count
	return normalized

func _normalize_chicken_moods(raw_items: Variant, expected_count: int) -> Array[int]:
	return _normalize_animal_moods(raw_items, expected_count)

func _normalize_animal_moods(raw_items: Variant, expected_count: int) -> Array[int]:
	return AnimalService.normalize_moods(raw_items, expected_count, CHICKEN_DEFAULT_MOOD)

func _normalize_chicken_names(raw_items: Variant, expected_count: int) -> Array[String]:
	return _normalize_animal_names(raw_items, expected_count, "chicken")

func _normalize_animal_names(raw_items: Variant, expected_count: int, animal_type: String) -> Array[String]:
	return AnimalService.normalize_names(raw_items, expected_count, animal_type, Callable(self, "_default_animal_name"))

func _default_animal_name(animal_type: String, animal_index: int) -> String:
	if animal_type == "cow":
		return _default_cow_name(animal_index)
	if animal_type == "duck":
		return _default_duck_name(animal_index)
	if animal_type == "goat" or animal_type == "sheep":
		return _default_barn_animal_name(animal_type, animal_index)
	return _default_chicken_name(animal_index)

func _normalize_chickens_petted_today(raw_items: Variant, expected_count: int) -> Dictionary:
	return AnimalService.normalize_daily_flags(raw_items, expected_count)

func _normalize_home_decor_item(item_id: String) -> String:
	return "fiber_decor" if item_id == "fiber_decor" else ""

func _normalize_home_decor_items(raw_items: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_items) != TYPE_DICTIONARY:
		if not home_decor_item_id.is_empty():
			normalized["main"] = home_decor_item_id
		return normalized
	var item_data: Dictionary = raw_items
	for key in item_data.keys():
		var decor_key := str(key)
		if ["main", "extra"].has(decor_key):
			var item_id := _normalize_home_decor_item(str(item_data[key]))
			if not item_id.is_empty():
				normalized[decor_key] = item_id
	return normalized

func _refresh_home_decor_visual() -> void:
	if interior_map != null and interior_map.has_method("set_home_decor_item"):
		if interior_map.has_method("set_house_level"):
			interior_map.set_house_level(house_level)
		interior_map.set_home_decor_item(str(home_decor_item_ids.get("main", "")), str(home_decor_item_ids.get("extra", "")))
	_sync_aquatic_display_visual()
	_sync_artisan_station_visuals()

func _sync_artisan_station_visuals() -> void:
	if interior_map == null or not interior_map.has_method("set_artisan_station_data"):
		return
	var unlocks := {}
	for station_id in ARTISAN_STATION_DEFINITIONS.keys():
		unlocks[str(station_id)] = _is_artisan_station_unlocked(str(station_id))
	interior_map.set_artisan_station_data(ARTISAN_STATION_DEFINITIONS, artisan_station_states, unlocks)

func _is_artisan_station_unlocked(station_id: String) -> bool:
	var definition: Dictionary = ARTISAN_STATION_DEFINITIONS.get(station_id, {})
	match str(definition.get("unlock", "")):
		"house_level_2":
			return house_level >= 2
		"barn_built":
			return barn_built
		"barn_level_2":
			return barn_built and barn_level >= 2
		"fishing_level_2":
			return _fishing_level() >= 2
		_:
			return true

func _artisan_station_unlock_text(station_id: String) -> String:
	var definition: Dictionary = ARTISAN_STATION_DEFINITIONS.get(station_id, {})
	match str(definition.get("unlock", "")):
		"house_level_2":
			return _text("房屋升级到 Lv.2 后可用", "Available after House Lv.2")
		"barn_built":
			return _text("建成牛棚后可用", "Available after building the barn")
		"barn_level_2":
			return _text("牛棚升级到 Lv.2 后可用", "Available after Barn Lv.2")
		"fishing_level_2":
			return _text("钓鱼达到 Lv.2 后可用", "Available at Fishing Lv.2")
	return ""

func _artisan_station_name(station_id: String) -> String:
	var definition: Dictionary = ARTISAN_STATION_DEFINITIONS.get(station_id, {})
	return str(definition.get("name_zh" if language == "zh" else "name_en", station_id))

func _artisan_output_name(item_id: String) -> String:
	var product := ArtisanStationService.product_definition(ARTISAN_STATION_DEFINITIONS, item_id)
	return str(product.get("name_zh" if language == "zh" else "name_en", item_id))

func _artisan_station_status_text(station_id: String) -> String:
	var definition: Dictionary = ARTISAN_STATION_DEFINITIONS.get(station_id, {})
	var state: Dictionary = artisan_station_states.get(station_id, {})
	if not _is_artisan_station_unlocked(station_id):
		return _artisan_station_unlock_text(station_id)
	if bool(state.get("ready", false)):
		return _text("已完成：%s" % _artisan_output_name(str(state.get("output_item", ""))), "Ready: %s" % _artisan_output_name(str(state.get("output_item", ""))))
	var input_item := str(state.get("input_item", ""))
	if not input_item.is_empty():
		var days_remaining := maxi(int(state.get("days_remaining", 1)), 1)
		var recipe := ArtisanStationService.recipe_for_input(definition, input_item)
		var output_name := _artisan_output_name(str(recipe.get("output_item", definition.get("output_item", ""))))
		return _text("加工中：%s -> %s，剩余 %d 天" % [_storage_item_name(input_item), output_name, days_remaining], "Processing: %s -> %s, %d day(s) remaining" % [_storage_item_name(input_item), output_name, days_remaining])
	var available_input := ArtisanStationService.first_available_input(definition, Callable(self, "_get_inventory_item_count"))
	if available_input.is_empty():
		return _text("缺少可加工原料", "No suitable ingredient")
	var available_recipe := ArtisanStationService.recipe_for_input(definition, available_input)
	var output_name := _artisan_output_name(str(available_recipe.get("output_item", definition.get("output_item", ""))))
	var processing_days := maxi(int(available_recipe.get("days", 1)), 1)
	return _text("可放入：%s -> %s（%d 天）" % [_storage_item_name(available_input), output_name, processing_days], "Load: %s -> %s (%d day(s))" % [_storage_item_name(available_input), output_name, processing_days])

func _use_artisan_station(station_id: String) -> void:
	var definition: Dictionary = ARTISAN_STATION_DEFINITIONS.get(station_id, {})
	if definition.is_empty():
		return
	if not _is_artisan_station_unlocked(station_id):
		status_message = _artisan_station_unlock_text(station_id)
		_play_player_feedback("error", status_message)
		_update_hud()
		return
	var state: Dictionary = artisan_station_states.get(station_id, {}).duplicate(true)
	if bool(state.get("ready", false)):
		var output_item := str(state.get("output_item", ""))
		if not _can_add_inventory_item(output_item, 1):
			status_message = _inventory_full_text()
			_play_player_feedback("error", status_message)
			_update_hud()
			return
		_add_inventory_item(output_item, 1)
		artisan_station_states[station_id] = ArtisanStationService.EMPTY_STATE.duplicate(true)
		status_message = _text("收取：%s" % _artisan_output_name(output_item), "Collected: %s" % _artisan_output_name(output_item))
		_play_player_feedback("coin", status_message)
	elif not str(state.get("input_item", "")).is_empty():
		status_message = _artisan_station_status_text(station_id)
		_play_player_feedback("action", status_message)
	else:
		var input_item := ArtisanStationService.first_available_input(definition, Callable(self, "_get_inventory_item_count"))
		if input_item.is_empty() or not _remove_inventory_item(input_item, 1):
			status_message = _text("没有适合%s的原料" % _artisan_station_name(station_id), "No ingredient for %s" % _artisan_station_name(station_id))
			_play_player_feedback("error", status_message)
			_update_hud()
			return
		state["input_item"] = input_item
		state["output_item"] = ""
		state["ready"] = false
		var recipe := ArtisanStationService.recipe_for_input(definition, input_item)
		state["days_remaining"] = maxi(int(recipe.get("days", 1)), 1)
		artisan_station_states[station_id] = state
		status_message = _text("放入%s，预计 %d 天完成" % [_storage_item_name(input_item), int(state["days_remaining"])], "Loaded %s; ready in %d day(s)" % [_storage_item_name(input_item), int(state["days_remaining"])])
		_play_player_feedback("action", status_message)
	_sync_artisan_station_visuals()
	_update_inventory_panel()
	_update_hud()

func _sync_aquatic_display_visual() -> void:
	if interior_map != null and interior_map.has_method("set_aquatic_display_progress"):
		interior_map.set_aquatic_display_progress(_aquatic_display_lit_count(), _legendary_fish_count() + CRAB_POT_CATCH_ITEM_IDS.size(), _aquatic_display_level())

func _first_storable_inventory_item() -> String:
	for item_id in CHEST_ITEM_IDS:
		if _get_inventory_item_count(item_id) > 0:
			return item_id
	return ""

func _first_home_cabinet_item() -> String:
	for item_id in CHEST_ITEM_IDS:
		if int(home_cabinet_items.get(item_id, 0)) > 0:
			return item_id
	return ""

func _home_cabinet_summary_text() -> String:
	var total := 0
	for item_id in home_cabinet_items.keys():
		total += int(home_cabinet_items[item_id])
	return _text("储物柜物品：%d" % total, "Cabinet items: %d" % total)

func _non_empty_strings(lines: Array) -> Array[String]:
	var result: Array[String] = []
	for line in lines:
		var text := str(line)
		if not text.strip_edges().is_empty():
			result.append(text)
	return result

# 把角色位置和朝向换算成面前一格坐标。
func _get_target_cell(world_position: Vector2, facing_direction: Vector2) -> Vector2i:
	if _is_in_mine():
		return mine_map.world_to_cell(world_position + facing_direction * mine_map.TILE_SIZE)
	if _is_in_forest_cave():
		return forest_cave_map.world_to_cell(world_position + facing_direction * forest_cave_map.TILE_SIZE)
	if _is_in_forest():
		return forest_map.world_to_cell(world_position + facing_direction * forest_map.TILE_SIZE)
	if _is_at_beach():
		return beach_map.world_to_cell(world_position + facing_direction * beach_map.TILE_SIZE)
	if _is_in_town():
		return town_map.world_to_cell(world_position + facing_direction * town_map.TILE_SIZE)
	if not _is_on_farm():
		return _get_interior_target_cell(world_position, facing_direction)
	return farm_ground.world_to_cell(world_position + facing_direction * farm_ground.TILE_SIZE)

func _format_time() -> String:
	var display_minutes := game_minutes
	if display_minutes >= 24 * 60:
		display_minutes -= 24 * 60

	var hour := display_minutes / 60
	var minute := display_minutes % 60
	return "%02d:%02d" % [hour, minute]

func _format_minutes_as_time(minutes: int) -> String:
	var display_minutes := minutes
	if display_minutes >= 24 * 60:
		display_minutes -= 24 * 60
	return "%02d:%02d" % [display_minutes / 60, display_minutes % 60]

func _is_seed_shop_open() -> bool:
	return game_minutes >= SHOP_OPEN_MINUTES and game_minutes < SHOP_CLOSE_MINUTES and not _is_rainy_day()

func _seed_shop_hours_text() -> String:
	return _text(
		"种子商店 %s-%s" % [_format_minutes_as_time(SHOP_OPEN_MINUTES), _format_minutes_as_time(SHOP_CLOSE_MINUTES)],
		"Seed shop %s-%s" % [_format_minutes_as_time(SHOP_OPEN_MINUTES), _format_minutes_as_time(SHOP_CLOSE_MINUTES)]
	)

func _seed_shop_closed_text() -> String:
	if _is_rainy_day():
		return _text("雨天商店暂停营业", "Shop is closed on rainy days")
	if game_minutes < SHOP_OPEN_MINUTES:
		return _text("商店还没开门：%s" % _seed_shop_hours_text(), "Shop opens later: %s" % _seed_shop_hours_text())
	return _text("商店已经打烊：%s" % _seed_shop_hours_text(), "Shop is closed: %s" % _seed_shop_hours_text())

func _day_phase_text() -> String:
	if game_minutes < 9 * 60:
		return _text("清晨", "Early Morning")
	if game_minutes < 12 * 60:
		return _text("上午", "Morning")
	if game_minutes < 17 * 60:
		return _text("下午", "Afternoon")
	if game_minutes < 21 * 60:
		return _text("傍晚", "Evening")
	if game_minutes < LATE_NIGHT_MINUTES:
		return _text("夜晚", "Night")
	return _text("深夜", "Late Night")

func _schedule_pressure_text() -> String:
	var parts: Array[String] = [_seed_shop_hours_text()]
	if _is_in_mine():
		parts.append(_mine_hud_summary_text())
	elif _is_in_town():
		parts.append(_text("小镇广场", "Town Square"))
		var community_alert := _community_turn_in_alert_text()
		parts.append(community_alert if not community_alert.is_empty() else _community_restoration_summary_text())
		parts.append(_weekly_town_event_text())
	elif not _is_on_farm():
		parts.append(interior_map.room_name(language))
	if not _is_seed_shop_open():
		parts.append(_text("当前不可购物", "Shop unavailable"))
	if game_minutes >= 22 * 60 and game_minutes < DAY_END_MINUTES:
		parts.append(_text("尽快回家睡觉", "Get home soon"))
	elif _has_unfinished_board_quest():
		parts.append(_text("公告板今日截止", "Board due today"))
	return "  |  ".join(parts)

func _mine_hud_summary_text() -> String:
	var summary := _text(
		"矿洞 B%d  生命 %d/%d" % [mine_map.current_floor, mine_health, MINE_MAX_HEALTH],
		"Mine B%d  Health %d/%d" % [mine_map.current_floor, mine_health, MINE_MAX_HEALTH]
	)
	if _has_community_unlock("mine_shortcut"):
		summary += _text("  旧矿道已标记", "  old shaft marked")
	return summary

func _mine_danger_label() -> String:
	if _mine_floor_event_type() == "safe":
		return _text("安全房", "Safe Room")
	if mine_map.current_floor < MINE_DANGER_START_FLOOR:
		return _text("安全层", "Safe")
	if mine_map.current_floor < 5:
		return _text("落石风险", "Rockfall risk")
	return _text("高危深层", "High danger")

func _mine_leave_reminder_text() -> String:
	if not _is_in_mine():
		return ""
	if mine_health <= MINE_LOW_HEALTH_WARNING:
		return _text("生命不多了", "Health is low")
	if game_minutes >= 22 * 60:
		return _text("夜深了", "It is late")
	if stamina <= MINE_LOW_STAMINA_WARNING:
		return _text("体力不多了", "Stamina is low")
	return ""

func _get_season_index() -> int:
	return ((current_day - 1) / DAYS_PER_SEASON) % SEASONS_ZH.size()

func _is_winter_season() -> bool:
	return _get_season_index() == 3

func _get_next_season_index() -> int:
	return (_get_season_index() + 1) % SEASONS_ZH.size()

func _get_day_in_season() -> int:
	return ((current_day - 1) % DAYS_PER_SEASON) + 1

func _days_left_in_season_including_today() -> int:
	return DAYS_PER_SEASON - _get_day_in_season() + 1

func _remaining_current_season_growth_nights() -> int:
	return DAYS_PER_SEASON - _get_day_in_season()

func _get_weekday_index() -> int:
	return (current_day - 1) % WEEKDAYS_ZH.size()

func _format_calendar() -> String:
	if language == "zh":
		return "%s %d日 %s" % [
			DISPLAY_SEASONS_ZH[_get_season_index()],
			_get_day_in_season(),
			DISPLAY_WEEKDAYS_ZH[_get_weekday_index()],
		]

	return "%s %d %s" % [
		SEASONS_EN[_get_season_index()],
		_get_day_in_season(),
		WEEKDAYS_EN[_get_weekday_index()],
	]

func _season_days_left_text() -> String:
	var days_left := _days_left_in_season_including_today()
	return _text("本季剩余 %d 天" % days_left, "%d day(s) left" % days_left)

func _crop_can_mature_before_season_end(crop_info: Dictionary) -> bool:
	var cell: Vector2i = crop_info.get("cell", Vector2i(-9999, -9999))
	if _is_greenhouse_plot_cell(cell):
		return true
	var crop_id := str(crop_info.get("crop_id", "turnip"))
	if bool(crop_info.get("is_mature", false)):
		return true
	if _crop_can_grow_in_season(crop_id, _get_next_season_index()):
		return true
	if not _crop_can_grow_in_current_season(crop_id):
		return false
	var days_remaining := int(crop_info.get("days_remaining", 0))
	return days_remaining <= _remaining_current_season_growth_nights()

func _season_risk_crop_count() -> int:
	var count := 0
	for crop_info in farm_ground.get_planted_crop_infos():
		if bool(crop_info.get("is_withered", false)) or bool(crop_info.get("is_mature", false)):
			continue
		if not _crop_can_mature_before_season_end(crop_info):
			count += 1
	return count

func _season_warning_text() -> String:
	var risk_count := _season_risk_crop_count()
	if risk_count > 0:
		return _text("%d 株作物本季来不及成熟" % risk_count, "%d crop(s) will not mature this season" % risk_count)
	if _days_left_in_season_including_today() <= 3:
		return _text("季末临近，留意播种天数", "Season ends soon")
	return ""

func _has_stamina(cost: int) -> bool:
	var final_cost := _stamina_cost(cost)
	if stamina >= final_cost:
		return true

	status_message = _text("体力不足", "Not enough stamina")
	_play_player_feedback("error", status_message)
	_update_hud()
	return false

func _spend_stamina(cost: int) -> void:
	stamina = maxi(stamina - _stamina_cost(cost), 0)
	status_message = ""
	_update_hud()

func _stamina_cost(base_cost: int) -> int:
	if base_cost <= 0:
		return 0
	return maxi(base_cost - daily_stamina_discount, 1)

func _select_hotbar_slot(index: int) -> void:
	selected_hotbar_index = clampi(index, 0, HOTBAR_SLOT_COUNT - 1)
	_update_hotbar()
	status_message = _text("当前选择：%s" % hotbar.get_selected_label(), "Selected: %s" % hotbar.get_selected_label())
	_play_player_feedback("action", hotbar.get_selected_label())
	_update_hud()

func _update_hotbar() -> void:
	hotbar.set_language(language)
	hotbar.set_action_key_labels(_get_action_key_labels())
	hotbar.set_seed_selection(_crop_seed_name(_selected_seed_crop_id()), _seed_count(_selected_seed_crop_id()))
	hotbar.set_selected_index(selected_hotbar_index)

func _update_inventory_panel() -> void:
	inventory_panel.set_language(language)
	inventory_panel.set_inventory_data({
		"gold": gold,
		"save_slot": active_save_slot,
		"stamina": stamina,
		"max_stamina": _max_stamina_for_house(),
		"inventory_used_slots": _get_inventory_used_slots(),
		"inventory_slot_limit": INVENTORY_SLOT_LIMIT,
		"item_stack_limit": ITEM_STACK_LIMIT,
		"seed_counts": seed_counts,
		"crop_counts": crop_counts,
		"turnip_seeds": _seed_count("turnip"),
		"potato_seeds": _seed_count("potato"),
		"strawberry_seeds": _seed_count("strawberry"),
		"tomato_seeds": _seed_count("tomato"),
		"pumpkin_seeds": _seed_count("pumpkin"),
		"snow_yam_seeds": _seed_count("snow_yam"),
		"starfruit_seeds": _seed_count(GREENHOUSE_RARE_CROP_ID),
		"pasture_grass_seeds": _seed_count(PASTURE_GRASS_ID),
		"inventory_turnips": _crop_count("turnip"),
		"inventory_potatoes": _crop_count("potato"),
		"inventory_strawberries": _crop_count("strawberry"),
		"inventory_tomatoes": _crop_count("tomato"),
		"inventory_pumpkins": _crop_count("pumpkin"),
		"inventory_snow_yams": _crop_count("snow_yam"),
		"inventory_starfruit": _crop_count(GREENHOUSE_RARE_CROP_ID),
		"wood": wood,
		"stone": stone,
		"fiber": fiber,
		"copper_ore": copper_ore,
		"iron_ore": iron_ore,
		"gemstone": gemstone,
		"eggs": _total_egg_count(),
		"coop_built": coop_built,
		"chicken_count": chicken_count,
		"chickens_fed_today": chickens_fed_today,
		"chicken_mood": _average_chicken_mood(),
		"chickens_petted_today": _petted_chicken_count(),
		"crafted_items": _inventory_extra_item_counts(),
		"sell_box_crops": sell_box_crops,
		"sell_box_turnips": _sell_box_count("turnip"),
		"sell_box_eggs": _total_sell_box_egg_count(),
		"sell_box_total": _total_sell_box_count(),
		"last_income": last_income,
	})

func _update_crafting_panel() -> void:
	crafting_panel.set_language(language)
	if recipe_panel_mode == "kitchen":
		crafting_panel.set_panel_mode(
			"厨房",
			"Kitchen",
			"料理图鉴：未解锁配方会显示条件；按 %s 选择食用。" % _get_action_key_label("eat_food"),
			"Recipe book: locked recipes show conditions; press %s to choose food." % _get_action_key_label("eat_food"),
			false
		)
		crafting_panel.set_recipes(_cooking_recipes_for_panel())
	else:
		crafting_panel.set_panel_mode(
			"制作台",
			"Crafting Table",
			"点击配方制作 1 个物品；工具升级会提高农场与矿洞效率。",
			"Click a recipe to craft 1 item; tool upgrades improve farm and mine efficiency.",
			true
		)
		var recipes := _crafting_recipes_for_panel()
		recipes.append_array(_tool_upgrade_recipes())
		recipes.append_array(_fishing_rod_upgrade_recipes())
		crafting_panel.set_recipes(recipes)
	crafting_panel.set_inventory_data({
		"gold": gold,
		"wood": wood,
		"stone": stone,
		"fiber": fiber,
		"copper_ore": copper_ore,
		"iron_ore": iron_ore,
		"gemstone": gemstone,
		"crafted_items": crafted_items,
		"cooked_counts": cooked_counts,
		"inventory_turnips": _total_crop_quality_count("turnip"),
		"inventory_potatoes": _total_crop_quality_count("potato"),
		"inventory_strawberries": _total_crop_quality_count("strawberry"),
		"inventory_tomatoes": _total_crop_quality_count("tomato"),
		"inventory_pumpkins": _total_crop_quality_count("pumpkin"),
		"inventory_snow_yams": _total_crop_quality_count("snow_yam"),
		"inventory_starfruit": _total_crop_quality_count(GREENHOUSE_RARE_CROP_ID),
		"fish_carp": _total_fish_quality_count(FISH_CARP),
		"fish_rain_trout": _total_fish_quality_count(FISH_RAIN_TROUT),
		CRAB_POT_RIVER_CRAB: _get_inventory_item_count(CRAB_POT_RIVER_CRAB),
		CRAB_POT_SHRIMP: _get_inventory_item_count(CRAB_POT_SHRIMP),
		CRAB_POT_CLAM: _get_inventory_item_count(CRAB_POT_CLAM),
		CRAB_POT_CRAYFISH: _get_inventory_item_count(CRAB_POT_CRAYFISH),
		"item_names": _storage_item_names(),
		"tool_levels": tool_levels,
		"fishing_rod_level": _fishing_rod_level(),
	})

func _crafting_recipes_for_panel() -> Array:
	var recipes: Array = []
	for recipe: Dictionary in CRAFTING_RECIPES:
		var panel_recipe := recipe.duplicate(true)
		panel_recipe["unlocked"] = _is_crafting_recipe_unlocked(panel_recipe)
		panel_recipe["unlock_zh"] = _crafting_recipe_unlock_text(panel_recipe, "zh")
		panel_recipe["unlock_en"] = _crafting_recipe_unlock_text(panel_recipe, "en")
		recipes.append(panel_recipe)
	return recipes

func _is_crafting_recipe_unlocked(recipe: Dictionary) -> bool:
	if recipe.has("mine_reputation_level"):
		return _is_mine_supply_unlocked(recipe)
	if recipe.has("fishing_level") and _fishing_level() < int(recipe.get("fishing_level", 0)):
		return false
	if recipe.has("rod_level") and _fishing_rod_level() < int(recipe.get("rod_level", 1)):
		return false
	return true

func _crafting_recipe_unlock_text(recipe: Dictionary, target_language: String) -> String:
	if recipe.has("mine_reputation_level"):
		return _mine_reputation_unlock_text(int(recipe.get("mine_reputation_level", 1)), target_language)
	var requirements: Array[String] = []
	if recipe.has("fishing_level") and _fishing_level() < int(recipe.get("fishing_level", 0)):
		requirements.append("钓鱼 Lv.%d" % int(recipe.get("fishing_level", 0)) if target_language == "zh" else "Fishing Lv.%d" % int(recipe.get("fishing_level", 0)))
	if recipe.has("rod_level") and _fishing_rod_level() < int(recipe.get("rod_level", 1)):
		requirements.append("鱼竿 Lv.%d" % int(recipe.get("rod_level", 1)) if target_language == "zh" else "Rod Lv.%d" % int(recipe.get("rod_level", 1)))
	if not requirements.is_empty():
		return ("需要 " if target_language == "zh" else "Needs ") + " / ".join(requirements)
	return "已解锁" if target_language == "zh" else "Unlocked"

func _update_food_select_panel() -> void:
	food_select_panel.set_language(language)
	food_select_panel.set_foods(_available_foods())

func _update_fishing_gear_panel() -> void:
	_normalize_equipped_fishing_tackle()
	fishing_gear_panel.set_language(language)
	fishing_gear_panel.set_gear_data(_fishing_gear_panel_data())

func _fishing_gear_panel_data() -> Dictionary:
	_normalize_equipped_fishing_bait()
	var bait_options: Array[Dictionary] = [
		{
			"id": "",
			"name": _text("不使用鱼饵", "No Bait"),
			"detail": _text("不消耗鱼饵，按普通等待时间钓鱼。", "Consume no bait and fish with normal wait time."),
			"count": 0,
			"selected": equipped_fishing_bait_id.is_empty(),
			"unlocked": true,
		}
	]
	for bait_id in FISHING_BAIT_IDS:
		var owned_count := _get_inventory_item_count(bait_id)
		var can_select := _can_select_fishing_bait(bait_id)
		var requirement_text := _fishing_bait_requirement_text(bait_id)
		bait_options.append({
			"id": bait_id,
			"name": _storage_item_name(bait_id),
			"detail": _fishing_bait_effect_text(bait_id, language),
			"count": owned_count,
			"selected": equipped_fishing_bait_id == bait_id,
			"unlocked": can_select or equipped_fishing_bait_id == bait_id,
			"status": requirement_text if owned_count > 0 and not requirement_text.is_empty() else _text("未拥有", "Missing") if owned_count <= 0 else "",
		})
	var tackle_options: Array[Dictionary] = [
		{
			"id": "",
			"name": _text("不装备浮标", "No Bobber"),
			"detail": _text("保留基础手感，不获得额外钓具效果。", "Use the base fishing feel with no tackle bonus."),
			"count": 0,
			"selected": equipped_fishing_tackle_id.is_empty(),
			"unlocked": true,
		}
	]
	for tackle_id in FISHING_TACKLE_IDS:
		var owned_count := _get_inventory_item_count(tackle_id)
		var can_equip := _can_equip_fishing_tackle(tackle_id)
		var requirement_text := _fishing_tackle_requirement_text(tackle_id)
		tackle_options.append({
			"id": tackle_id,
			"name": _storage_item_name(tackle_id),
			"detail": "%s  %s" % [_fishing_tackle_effect_text(tackle_id, language), _fishing_tackle_durability_text(tackle_id, language)],
			"count": owned_count,
			"durability": _fishing_tackle_remaining_durability(tackle_id) if owned_count > 0 else 0,
			"max_durability": _fishing_tackle_max_durability(tackle_id),
			"selected": equipped_fishing_tackle_id == tackle_id and can_equip,
			"unlocked": can_equip,
			"status": requirement_text if owned_count > 0 and not requirement_text.is_empty() else _text("未拥有", "Missing") if owned_count <= 0 else "",
		})
	return {
		"bait_enabled": fishing_bait_enabled,
		"bait_options": bait_options,
		"tackle_options": tackle_options,
	}

func _update_coop_panel() -> void:
	coop_panel.set_language(language)
	coop_panel.set_coop_data(_coop_panel_data())

func _update_barn_panel() -> void:
	coop_panel.set_language(language)
	coop_panel.set_coop_data(_barn_panel_data())

func _coop_panel_data() -> Dictionary:
	_ensure_chicken_state()
	var animal_rows: Array[Dictionary] = []
	for index in range(chicken_count):
		var is_fed := _is_chicken_fed(index)
		var is_petted := _was_chicken_petted(index)
		var mood := _chicken_mood(index)
		animal_rows.append({
			"animal_type": "chicken",
			"index": index,
			"row_index": animal_rows.size(),
			"name": _chicken_name(index),
			"mood": mood,
			"mood_label": _chicken_mood_name(index),
			"fed": is_fed,
			"petted": is_petted,
			"pasture_label": _animal_pasture_badge_text("chicken", index),
			"tomorrow_label": _text("明日产蛋", "Egg tomorrow") if is_fed and mood >= CHICKEN_EGG_MOOD_THRESHOLD else _text("可能停产", "May skip egg"),
		})
	for index in range(duck_count):
		var is_fed := _is_duck_fed(index)
		var is_petted := _was_duck_petted(index)
		var mood := _duck_mood(index)
		animal_rows.append({
			"animal_type": "duck",
			"index": index,
			"row_index": animal_rows.size(),
			"name": _duck_name(index),
			"mood": mood,
			"mood_label": _duck_mood_name(index),
			"fed": is_fed,
			"petted": is_petted,
			"pasture_label": _animal_pasture_badge_text("duck", index),
			"tomorrow_label": _text("明日产鸭蛋", "Duck egg tomorrow") if is_fed and mood >= CHICKEN_EGG_MOOD_THRESHOLD else _text("可能停产", "May skip egg"),
		})
	var next_level := coop_level + 1
	var upgrade_cost := _coop_upgrade_cost(next_level)
	var remaining_slots := maxi(_coop_capacity() - _coop_animal_count(), 0)
	return {
		"level": coop_level,
		"count": _coop_animal_count(),
		"chicken_count": chicken_count,
		"duck_count": duck_count,
		"max_count": _coop_capacity(),
		"remaining_slots": remaining_slots,
		"feed_stock": coop_feed_stock,
		"feed_capacity": _coop_feed_capacity(),
		"feed_count": _get_inventory_item_count(CHICKEN_FEED_ITEM_ID),
		"pasture_door_open": coop_pasture_door_open,
		"can_toggle_door": not _is_rainy_day(),
		"is_rainy": _is_rainy_day(),
		"buy_cost": CHICKEN_BUY_COST,
		"duck_buy_cost": DUCK_BUY_COST,
		"can_feed": _coop_animal_count() > 0 and _coop_fed_today_count() < _coop_animal_count() and coop_feed_stock > 0,
		"can_stock_feed": coop_feed_stock < _coop_feed_capacity() and _get_inventory_item_count(CHICKEN_FEED_ITEM_ID) > 0,
		"can_buy": _coop_animal_count() < _coop_capacity() and gold >= CHICKEN_BUY_COST,
		"can_buy_duck": _coop_animal_count() < _coop_capacity() and gold >= DUCK_BUY_COST,
		"can_upgrade": next_level <= COOP_MAX_LEVEL and _can_afford_coop_upgrade(upgrade_cost),
		"is_max_level": coop_level >= COOP_MAX_LEVEL,
		"upgrade_label": _coop_upgrade_label(next_level, upgrade_cost),
		"capacity_hint": _combine_hint_lines(_coop_capacity_hint(remaining_slots), _animal_house_hall_bonus_hint("coop")),
		"buy_confirm_text": _coop_buy_confirm_text(remaining_slots),
		"buy_duck_confirm_text": _coop_duck_buy_confirm_text(remaining_slots),
		"animals": animal_rows,
		"chickens": animal_rows,
	}

func _barn_panel_data() -> Dictionary:
	_ensure_barn_state()
	var animal_rows: Array[Dictionary] = []
	for index in range(cow_count):
		var is_fed := _is_cow_fed(index)
		var is_petted := _was_cow_petted(index)
		var mood := _cow_mood(index)
		animal_rows.append({
			"animal_type": "cow",
			"index": index,
			"row_index": animal_rows.size(),
			"name": _cow_name(index),
			"mood": mood,
			"mood_label": _cow_mood_name(index),
			"fed": is_fed,
			"petted": is_petted,
			"pasture_label": _animal_pasture_badge_text("cow", index),
			"tomorrow_label": _text("明日产奶", "Milk tomorrow") if is_fed and mood >= CHICKEN_EGG_MOOD_THRESHOLD else _text("可能停产", "May skip milk"),
		})
	# 牛棚面板按实际动物类型追加行，方便同一个 UI 同时显示牛、山羊和绵羊。
	for index in range(goat_count):
		var is_fed := _is_goat_fed(index)
		var is_petted := _was_goat_petted(index)
		var mood := _goat_mood(index)
		animal_rows.append({
			"animal_type": "goat",
			"index": index,
			"row_index": animal_rows.size(),
			"name": _barn_small_animal_name("goat", index),
			"mood": mood,
			"mood_label": _animal_mood_name(mood),
			"fed": is_fed,
			"petted": is_petted,
			"pasture_label": _animal_pasture_badge_text("goat", index),
			"tomorrow_label": _text("明日产羊奶", "Goat milk tomorrow") if is_fed and mood >= CHICKEN_EGG_MOOD_THRESHOLD else _text("可能停产", "May skip produce"),
		})
	for index in range(sheep_count):
		var is_fed := _is_sheep_fed(index)
		var is_petted := _was_sheep_petted(index)
		var mood := _sheep_mood(index)
		animal_rows.append({
			"animal_type": "sheep",
			"index": index,
			"row_index": animal_rows.size(),
			"name": _barn_small_animal_name("sheep", index),
			"mood": mood,
			"mood_label": _animal_mood_name(mood),
			"fed": is_fed,
			"petted": is_petted,
			"pasture_label": _animal_pasture_badge_text("sheep", index),
			"tomorrow_label": _text("明日产羊毛", "Wool tomorrow") if is_fed and mood >= CHICKEN_EGG_MOOD_THRESHOLD else _text("可能停产", "May skip produce"),
		})
	var next_level := barn_level + 1
	var upgrade_cost := _barn_upgrade_cost(next_level)
	var animal_count := _barn_animal_count()
	var remaining_slots := maxi(_barn_capacity() - animal_count, 0)
	var can_buy_small_animal := barn_level >= BARN_SMALL_ANIMAL_UNLOCK_LEVEL and animal_count < _barn_capacity()
	return {
		"building_type": "barn",
		"title": _text("牛棚状态", "Barn Status"),
		"primary_buy_type": "cow",
		"level": barn_level,
		"count": animal_count,
		"cow_count": cow_count,
		"goat_count": goat_count,
		"sheep_count": sheep_count,
		"max_count": _barn_capacity(),
		"remaining_slots": remaining_slots,
		"feed_stock": barn_feed_stock,
		"feed_capacity": _barn_feed_capacity(),
		"feed_count": _get_inventory_item_count(CHICKEN_FEED_ITEM_ID),
		"pasture_door_open": barn_pasture_door_open,
		"can_toggle_door": not _is_rainy_day(),
		"is_rainy": _is_rainy_day(),
		"buy_cost": COW_BUY_COST,
		"can_feed": animal_count > 0 and _barn_fed_today_count() < animal_count and barn_feed_stock > 0,
		"can_stock_feed": barn_feed_stock < _barn_feed_capacity() and _get_inventory_item_count(CHICKEN_FEED_ITEM_ID) > 0,
		"can_buy": animal_count < _barn_capacity() and gold >= COW_BUY_COST,
		"can_buy_duck": false,
		"can_buy_cow": animal_count < _barn_capacity() and gold >= COW_BUY_COST,
		"can_buy_goat": can_buy_small_animal and gold >= (GOAT_BUY_COST if _next_small_barn_animal_type() == "goat" else SHEEP_BUY_COST),
		"can_upgrade": next_level <= BARN_MAX_LEVEL and _can_afford_barn_upgrade(upgrade_cost),
		"is_max_level": barn_level >= BARN_MAX_LEVEL,
		"upgrade_label": _barn_upgrade_label(next_level, upgrade_cost),
		"capacity_hint": _combine_hint_lines(_barn_capacity_hint(remaining_slots), _animal_house_hall_bonus_hint("barn")),
		"buy_confirm_text": _barn_buy_confirm_text(remaining_slots),
		"buy_cow_confirm_text": _barn_buy_confirm_text(remaining_slots),
		"buy_goat_confirm_text": _barn_small_animal_buy_confirm_text(remaining_slots),
		"animals": animal_rows,
		"chickens": animal_rows,
	}

func _coop_animal_from_row_index(row_index: int) -> Dictionary:
	var rows: Array = _coop_panel_data().get("animals", [])
	if row_index < 0 or row_index >= rows.size():
		return {}
	return rows[row_index]

func _barn_animal_from_row_index(row_index: int) -> Dictionary:
	var rows: Array = _barn_panel_data().get("animals", [])
	if row_index < 0 or row_index >= rows.size():
		return {}
	return rows[row_index]

func _coop_upgrade_label(next_level: int, cost: Dictionary) -> String:
	if next_level > COOP_MAX_LEVEL:
		return _text("鸡舍已满级。", "Coop is max level.")
	var effect := _text("容量 %d，心情衰减降低" % int(COOP_LEVEL_CAPACITY.get(next_level, _coop_capacity())), "capacity %d, lower mood loss" % int(COOP_LEVEL_CAPACITY.get(next_level, _coop_capacity())))
	if next_level >= COOP_AUTO_FEED_LEVEL:
		effect += _text("，解锁自动喂食槽", ", unlock auto-feeder")
	return _text("升级到 Lv.%d：%s；需要 %s" % [next_level, effect, _format_resource_cost(cost)], "Upgrade to Lv.%d: %s; needs %s" % [next_level, effect, _format_resource_cost(cost)])

func _coop_capacity_hint(remaining_slots: int) -> String:
	if remaining_slots <= 0:
		if coop_level < COOP_MAX_LEVEL:
			return _text("鸡舍已满：需要升级鸡舍后才能购买更多动物。", "Coop full: upgrade before buying more animals.")
		return _text("鸡舍已满且已满级。", "Coop is full and max level.")
	return _text("剩余栏位：%d；购买动物前会二次确认。" % remaining_slots, "Open spaces: %d; buying asks for confirmation." % remaining_slots)

func _coop_buy_confirm_text(remaining_slots: int) -> String:
	return _text(
		"花费 %d 金币购买 1 只小鸡。购买后剩余栏位 %d。" % [CHICKEN_BUY_COST, maxi(remaining_slots - 1, 0)],
		"Spend %dG for 1 chick. Open spaces after purchase: %d." % [CHICKEN_BUY_COST, maxi(remaining_slots - 1, 0)]
	)

func _coop_duck_buy_confirm_text(remaining_slots: int) -> String:
	return _text(
		"花费 %d 金币购买 1 只鸭子。鸭蛋售价更高，购买后剩余栏位 %d。" % [DUCK_BUY_COST, maxi(remaining_slots - 1, 0)],
		"Spend %dG for 1 duck. Duck eggs sell for more. Open spaces after purchase: %d." % [DUCK_BUY_COST, maxi(remaining_slots - 1, 0)]
	)

func _barn_upgrade_label(next_level: int, cost: Dictionary) -> String:
	if next_level > BARN_MAX_LEVEL:
		return _text("牛棚已满级。", "Barn is max level.")
	var effect := _text("容量 %d，心情衰减降低" % int(BARN_LEVEL_CAPACITY.get(next_level, _barn_capacity())), "capacity %d, lower mood loss" % int(BARN_LEVEL_CAPACITY.get(next_level, _barn_capacity())))
	if next_level >= BARN_AUTO_FEED_LEVEL:
		effect += _text("，解锁自动喂食槽", ", unlock auto-feeder")
	return _text("升级到 Lv.%d：%s；需要 %s" % [next_level, effect, _format_resource_cost(cost)], "Upgrade to Lv.%d: %s; needs %s" % [next_level, effect, _format_resource_cost(cost)])

func _barn_capacity_hint(remaining_slots: int) -> String:
	if remaining_slots <= 0:
		if barn_level < BARN_MAX_LEVEL:
			return _text("牛棚已满：需要升级牛棚后才能购买更多动物。", "Barn full: upgrade before buying more animals.")
		return _text("牛棚已满且已满级。", "Barn is full and max level.")
	return _text("剩余栏位：%d；购买牛棚动物前会二次确认。" % remaining_slots, "Open spaces: %d; buying asks for confirmation." % remaining_slots)

func _animal_house_hall_bonus_hint(building_type: String) -> String:
	if not _has_community_unlock("auto_feed_boost"):
		return ""
	var is_full_auto := coop_level >= COOP_AUTO_FEED_LEVEL if building_type == "coop" else barn_level >= BARN_AUTO_FEED_LEVEL
	if is_full_auto:
		return _text("会馆改造已接入自动喂食槽。", "Old Hall retrofit is linked to the auto-feeder.")
	var feed_limit := 2 if _has_community_unlock("phase2_premium_animals") else 1
	return _text("会馆改造：每天早晨会从草料槽自动喂 %d 只动物。" % feed_limit, "Old Hall retrofit: each morning, the feed bin covers %d animal(s)." % feed_limit)

func _combine_hint_lines(primary: String, extra: String) -> String:
	if primary.is_empty():
		return extra
	if extra.is_empty():
		return primary
	return "%s  %s" % [primary, extra]

func _barn_buy_confirm_text(remaining_slots: int) -> String:
	return _text(
		"花费 %d 金币购买 1 头奶牛。牛奶售价更高，购买后剩余栏位 %d。" % [COW_BUY_COST, maxi(remaining_slots - 1, 0)],
		"Spend %dG for 1 cow. Milk sells for more. Open spaces after purchase: %d." % [COW_BUY_COST, maxi(remaining_slots - 1, 0)]
	)

func _barn_small_animal_buy_confirm_text(remaining_slots: int) -> String:
	var buy_type := _next_small_barn_animal_type()
	var cost := GOAT_BUY_COST if buy_type == "goat" else SHEEP_BUY_COST
	var produce_text := _text("羊奶", "goat milk") if buy_type == "goat" else _text("羊毛", "wool")
	return _text(
		"花费 %d 金币购买 1 只%s。照料后会产出%s，购买后剩余栏位 %d。" % [cost, _barn_animal_type_name(buy_type), produce_text, maxi(remaining_slots - 1, 0)],
		"Spend %dG for 1 %s. It produces %s when cared for. Open spaces after purchase: %d." % [cost, _barn_animal_type_name(buy_type), produce_text, maxi(remaining_slots - 1, 0)]
	)

func _update_chest_panel() -> void:
	chest_panel.set_language(language)
	chest_panel.set_items(CHEST_ITEM_IDS, _storage_item_names())
	if _is_home_cabinet_panel_open():
		chest_panel.set_features(false, false)
		chest_panel.set_panel_texts(
			"%s  |  %s/%s" % [_text("家用储物柜", "Home Cabinet"), _home_cabinet_used_slots(), _home_cabinet_capacity()],
			_text("背包", "Inventory"),
			_text("储物柜", "Cabinet")
		)
		chest_panel.set_storage_data(_get_inventory_storage_counts(), home_cabinet_items)
		chest_panel.set_chest_metadata(_text("家用储物柜", "Home Cabinet"), Vector2i.ZERO, [])
	else:
		chest_panel.set_features(true, true)
		chest_panel.set_panel_texts("", "", "", "", "")
		chest_panel.set_storage_data(_get_inventory_storage_counts(), farm_ground.get_chest_items(opened_chest_cell))
		chest_panel.set_chest_metadata(farm_ground.get_chest_name(opened_chest_cell), opened_chest_cell, farm_ground.get_chest_summaries())
	chest_panel.set_inventory_limits(_get_inventory_used_slots(), INVENTORY_SLOT_LIMIT, ITEM_STACK_LIMIT)

func _update_seed_shop_panel() -> void:
	seed_shop_panel.set_language(language)
	var products: Array[Dictionary] = []
	for crop_id in SEED_SELECTION_ORDER:
		if not _is_seed_sold_today(crop_id):
			continue
		var seed_item_id := _seed_item_id(crop_id)
		products.append({
			"crop_id": crop_id,
			"name": _crop_seed_name(crop_id),
			"price": _seed_price(crop_id),
			"stock": _seed_stock(crop_id),
			"inventory_count": _seed_count(crop_id),
			"inventory_space": _get_inventory_space_for_item(seed_item_id),
			"growth_days": _crop_growth_days(crop_id),
			"sell_price": _crop_sell_price(crop_id),
			"seasons": _crop_season_names(crop_id),
			"detail_zh": _seed_shop_detail_text(crop_id, "zh"),
			"detail_en": _seed_shop_detail_text(crop_id, "en"),
		})
	seed_shop_panel.set_shop_data({
		"products": products,
		"title": _text("种子商店", "Seed Shop"),
		"subtitle": _seed_shop_subtitle(),
		"amount_unit": _text("粒", ""),
		"season": _season_name(_get_season_index()),
		"gold": gold,
		"inventory_used_slots": _get_inventory_used_slots(),
		"inventory_slot_limit": INVENTORY_SLOT_LIMIT,
		"item_stack_limit": ITEM_STACK_LIMIT,
	})

func _seed_shop_subtitle() -> String:
	if _has_community_unlock("phase2_greenhouse_exports"):
		return _text("%s季商品 / 星果出口进货 +2" % _season_name(_get_season_index()), "%s stock / starfruit export stock +2" % _season_name(_get_season_index()))
	if _greenhouse_advanced_unlocked():
		return _text("%s季商品 / 温室稀有种子" % _season_name(_get_season_index()), "%s stock / greenhouse rare seeds" % _season_name(_get_season_index()))
	return _text("%s季商品" % _season_name(_get_season_index()), "%s stock" % _season_name(_get_season_index()))

func _seed_shop_detail_text(crop_id: String, target_language: String) -> String:
	if crop_id == PASTURE_GRASS_ID:
		return "种在空草地，动物放牧时会吃" if target_language == "zh" else "Plant on open grass; animals eat it"
	if _is_greenhouse_only_crop(crop_id):
		if _has_community_unlock("phase2_greenhouse_exports"):
			return "高级温室专属；旧会馆出口记录让每日进货更多" if target_language == "zh" else "Advanced greenhouse only; Old Hall export notes improve daily stock"
		return "高级温室专属，全年成长，高价值" if target_language == "zh" else "Advanced greenhouse only; grows year-round; high value"
	return ""

func _update_fishing_shop_panel() -> void:
	fishing_shop_panel.set_language(language)
	var products: Array[Dictionary] = []
	for bait_id in FISHING_BAIT_IDS:
		products.append(_fishing_bait_product_for_shop(bait_id))
	for tackle_id in FISHING_TACKLE_IDS:
		products.append(_fishing_tackle_product_for_shop(tackle_id))
	products.append(_crab_pot_maintenance_kit_product_for_shop())
	var rod_product := _fishing_rod_upgrade_product_for_shop()
	if not rod_product.is_empty():
		products.append(rod_product)
	fishing_shop_panel.set_shop_data({
		"products": products,
		"title": _text("钓具店", "Tackle Shop"),
		"subtitle": _fishing_shop_subtitle(),
		"amount_unit": _text("个", ""),
		"season": _season_name(_get_season_index()),
		"gold": gold,
		"inventory_used_slots": _get_inventory_used_slots(),
		"inventory_slot_limit": INVENTORY_SLOT_LIMIT,
		"item_stack_limit": ITEM_STACK_LIMIT,
	})

func _fishing_bait_product_for_shop(bait_id := FISH_BAIT) -> Dictionary:
	var product: Dictionary = FISHING_BAIT_PRODUCTS.get(bait_id, {})
	var price := _apply_water_research_shop_discount(int(product.get("price", FISHING_SHOP_BAIT_PRICE)))
	var unlock_level := int(product.get("unlock_level", 0))
	var rod_level := int(product.get("rod_level", 1))
	var unlocked := _is_fishing_bait_unlocked(bait_id) and _is_fishing_bait_supported(bait_id)
	return {
		"crop_id": bait_id,
		"name": _storage_item_name(bait_id),
		"price": price,
		"stock": _fishing_shop_bait_stock(bait_id),
		"inventory_count": _get_inventory_item_count(bait_id),
		"inventory_space": _get_inventory_space_for_item(bait_id),
		"max_purchase_amount": mini(mini(_fishing_shop_bait_stock(bait_id), gold / maxi(price, 1)), _get_inventory_space_for_item(bait_id)) if unlocked else 0,
		"seasons": _text("钓鱼 Lv.%d / 鱼竿 Lv.%d" % [unlock_level, rod_level], "Fishing Lv.%d / Rod Lv.%d" % [unlock_level, rod_level]) if unlock_level > 0 or rod_level > 1 else _text("全年", "All year"),
		"detail_zh": _fishing_bait_effect_text(bait_id, "zh"),
		"detail_en": _fishing_bait_effect_text(bait_id, "en"),
		"status_zh": "" if unlocked else _fishing_bait_requirement_text(bait_id, "zh"),
		"status_en": "" if unlocked else _fishing_bait_requirement_text(bait_id, "en"),
	}

func _fishing_tackle_product_for_shop(tackle_id: String) -> Dictionary:
	var product: Dictionary = FISHING_TACKLE_PRODUCTS.get(tackle_id, {})
	var price := _apply_water_research_shop_discount(int(product.get("price", 0)))
	var unlock_level := int(product.get("unlock_level", 0))
	var rod_level := int(product.get("rod_level", 1))
	var unlocked := _is_fishing_tackle_skill_unlocked(tackle_id) and _is_fishing_tackle_supported(tackle_id)
	var stock := _fishing_tackle_stock(tackle_id)
	return {
		"crop_id": tackle_id,
		"name": _storage_item_name(tackle_id),
		"price": price,
		"stock": stock,
		"inventory_count": _get_inventory_item_count(tackle_id),
		"inventory_space": _get_inventory_space_for_item(tackle_id),
		"max_purchase_amount": mini(mini(stock, gold / maxi(price, 1)), _get_inventory_space_for_item(tackle_id)) if unlocked else 0,
		"seasons": _text("钓鱼 Lv.%d / 鱼竿 Lv.%d" % [unlock_level, rod_level], "Fishing Lv.%d / Rod Lv.%d" % [unlock_level, rod_level]),
		"detail_zh": "%s；%s" % [_fishing_tackle_effect_text(tackle_id, "zh"), _fishing_tackle_durability_text(tackle_id, "zh")],
		"detail_en": "%s; %s" % [_fishing_tackle_effect_text(tackle_id, "en"), _fishing_tackle_durability_text(tackle_id, "en")],
		"status_zh": "" if unlocked else _fishing_tackle_requirement_text(tackle_id, "zh"),
		"status_en": "" if unlocked else _fishing_tackle_requirement_text(tackle_id, "en"),
	}

func _crab_pot_maintenance_kit_product_for_shop() -> Dictionary:
	var price := _apply_water_research_shop_discount(int(CRAB_POT_MAINTENANCE_KIT_PRODUCT.get("price", 0)))
	var stock := _crab_pot_maintenance_kit_stock()
	return {
		"crop_id": CRAB_POT_MAINTENANCE_KIT,
		"name": _storage_item_name(CRAB_POT_MAINTENANCE_KIT),
		"price": price,
		"stock": stock,
		"inventory_count": _get_inventory_item_count(CRAB_POT_MAINTENANCE_KIT),
		"inventory_space": _get_inventory_space_for_item(CRAB_POT_MAINTENANCE_KIT),
		"max_purchase_amount": mini(mini(stock, gold / maxi(price, 1)), _get_inventory_space_for_item(CRAB_POT_MAINTENANCE_KIT)),
		"seasons": _text("蟹笼服务", "Crab pot service"),
		"detail_zh": "靠近空蟹笼时，一次给附近最多 %d 个蟹笼补入普通鱼饵。" % CRAB_POT_MAINTENANCE_MAX_POTS,
		"detail_en": "Near empty crab pots, bait up to %d nearby pots with basic bait." % CRAB_POT_MAINTENANCE_MAX_POTS,
		"status_zh": "",
		"status_en": "",
	}

func _fishing_tackle_effect_text(tackle_id: String, target_language: String) -> String:
	match tackle_id:
		TACKLE_CORK_BOBBER:
			return "扩大捕获条，适合挑战暴躁鱼" if target_language == "zh" else "Larger catch bar for jumpy fish"
		TACKLE_TREASURE_BOBBER:
			return "提高宝箱出现率，并更快锁定宝箱" if target_language == "zh" else "More treasure and faster treasure lock"
		TACKLE_STEADY_BOBBER:
			return "鱼脱离捕获条时进度下降更慢" if target_language == "zh" else "Catch progress falls slower while escaping"
		_:
			return ""

func _fishing_tackle_durability_text(tackle_id: String, target_language: String) -> String:
	var max_durability := _fishing_tackle_max_durability(tackle_id)
	if _owns_fishing_tackle(tackle_id):
		var remaining := _fishing_tackle_remaining_durability(tackle_id)
		return "耐久 %d/%d" % [remaining, max_durability] if target_language == "zh" else "Durability %d/%d" % [remaining, max_durability]
	return "最大耐久 %d" % max_durability if target_language == "zh" else "Max durability %d" % max_durability

func _fishing_bait_effect_text(bait_id: String, target_language: String) -> String:
	match bait_id:
		FISH_BAIT:
			return "缩短咬钩等待，适合日常练手" if target_language == "zh" else "Shorter bite wait for everyday fishing"
		FISH_BAIT_ADVANCED:
			return "提高稀有鱼和高价值鱼出现权重" if target_language == "zh" else "Better odds for rare and high-value fish"
		FISH_BAIT_MAGNET:
			return "明显提高宝箱出现率，但等待缩短较少" if target_language == "zh" else "Greatly improves treasure odds, with less wait reduction"
		_:
			return ""

func _fishing_rod_upgrade_product_for_shop() -> Dictionary:
	var next_level := _fishing_rod_level() + 1
	if next_level > FISHING_ROD_MAX_LEVEL:
		return {
			"crop_id": _fishing_rod_upgrade_recipe_id(_fishing_rod_level()),
			"name": _text("鱼竿 Lv.%d" % _fishing_rod_level(), "Fishing Rod Lv.%d" % _fishing_rod_level()),
			"price": 0,
			"stock": 0,
			"inventory_count": _fishing_rod_level(),
			"inventory_space": 0,
			"max_purchase_amount": 0,
			"seasons": _text("服务", "Service"),
			"detail_zh": "已满级",
			"detail_en": "Max level",
			"status_zh": "鱼竿已经满级。",
			"status_en": "Fishing rod is max level.",
		}
	var cost := _fishing_rod_upgrade_cost(next_level)
	var can_upgrade := _can_afford_fishing_rod_upgrade(cost)
	return {
		"crop_id": _fishing_rod_upgrade_recipe_id(next_level),
		"name": _text("升级鱼竿到 Lv.%d" % next_level, "Upgrade Rod to Lv.%d" % next_level),
		"price": int(cost.get("gold", 0)),
		"stock": 1,
		"inventory_count": _fishing_rod_level(),
		"inventory_space": 1,
		"max_purchase_amount": 1 if can_upgrade else 0,
		"seasons": _text("服务", "Service"),
		"detail_zh": "材料：%s；%s" % [_format_resource_cost(cost), _fishing_rod_upgrade_effect_text(next_level, "zh")],
		"detail_en": "Needs: %s; %s" % [_format_resource_cost(cost), _fishing_rod_upgrade_effect_text(next_level, "en")],
		"status_zh": _fishing_rod_upgrade_requirement_text(next_level, cost) if not can_upgrade else "",
		"status_en": _fishing_rod_upgrade_requirement_text(next_level, cost) if not can_upgrade else "",
	}

func _fishing_shop_subtitle() -> String:
	var discount_text := _text(
		"折扣 %d%%（研究 %d%% / 会馆 %d%%）" % [_water_research_shop_discount_percent(), _water_research_discount_percent(), _community_tackle_discount_percent()],
		"Discount %d%% (research %d%% / hall %d%%)" % [_water_research_shop_discount_percent(), _water_research_discount_percent(), _community_tackle_discount_percent()]
	)
	if _has_community_unlock("phase2_rare_fish"):
		discount_text = "%s  %s" % [discount_text, _text("稀有鱼记录已生效", "rare-fish records active")]
	return _text(
		"鱼竿 Lv.%d  %s  %s  %s  %s  %s  %s  %s" % [_fishing_rod_level(), _fishing_bait_summary_text(), _fishing_tackle_summary_text(), _fishing_tackle_progression_text(), _water_research_summary_text(), discount_text, _finn_rare_fish_intel_text(), _crab_pot_collection_reward_text()],
		"Rod Lv.%d  %s  %s  %s  %s  %s  %s  %s" % [_fishing_rod_level(), _fishing_bait_summary_text(), _fishing_tackle_summary_text(), _fishing_tackle_progression_text(), _water_research_summary_text(), discount_text, _finn_rare_fish_intel_text(), _crab_pot_collection_reward_text()]
	)
	return _text(
		"鱼竿 Lv.%d  %s  %s  %s  %s  %s" % [_fishing_rod_level(), _fishing_bait_summary_text(), _fishing_tackle_summary_text(), _fishing_tackle_progression_text(), _finn_rare_fish_intel_text(), _crab_pot_collection_reward_text()],
		"Rod Lv.%d  %s  %s  %s  %s  %s" % [_fishing_rod_level(), _fishing_bait_summary_text(), _fishing_tackle_summary_text(), _fishing_tackle_progression_text(), _finn_rare_fish_intel_text(), _crab_pot_collection_reward_text()]
	)

func _update_bulletin_board_panel() -> void:
	bulletin_board_panel.set_language(language)
	bulletin_board_panel.set_board_data(_bulletin_board_data())

func _update_settings_panel() -> void:
	settings_panel.set_language(language)
	settings_panel.set_action_definitions(ACTION_DEFINITIONS)
	settings_panel.set_bindings(_get_action_key_labels())
	settings_panel.set_preferences({
		"language": language,
		"show_board_tracker": show_board_tracker,
		"master_volume": master_volume,
		"sfx_volume": sfx_volume,
		"rain_volume": rain_volume,
		"rain_darkness": rain_darkness,
		"rain_density": rain_density,
		"hud_scale": hud_scale,
		"fullscreen_enabled": fullscreen_enabled,
		"vsync_enabled": vsync_enabled,
		"window_resolution_index": window_resolution_index,
		"font_scale": font_scale,
		"prompt_font_scale": prompt_font_scale,
		"ui_contrast": ui_contrast,
		"reduce_rain_motion": reduce_rain_motion,
		"disable_rain_darkening": disable_rain_darkening,
		"prompt_mode": prompt_mode,
		"colorblind_mode": colorblind_mode,
	})

func _update_pause_menu() -> void:
	pause_menu.set_language(language)

func _update_hud() -> void:
	_update_hotbar()
	_update_weather_visuals()
	_update_inventory_panel()
	_update_crafting_panel()
	_update_food_select_panel()
	_update_chest_panel()
	_update_seed_shop_panel()
	_update_bulletin_board_panel()
	_update_coop_panel()
	_update_fishing_gear_panel()
	if npc_dialog_panel.visible:
		_update_npc_dialog_panel()
	if quest_log_panel.visible:
		_update_quest_log_panel()
	if fish_trophy_panel.visible:
		_update_fish_trophy_panel()
	_update_settings_panel()
	_update_pause_menu()
	reward_summary_panel.set_language(language)
	food_select_panel.set_language(language)
	fish_trophy_panel.set_language(language)
	item_tooltip.set_language(language)
	item_tooltip.set_item_names(_storage_item_names())
	status_hud.set_language(language)
	status_hud.set_status_data({
		"current_day": current_day,
		"save_slot": active_save_slot,
		"calendar": _format_calendar(),
		"season_days_left": _season_days_left_text(),
		"season_warning": _season_warning_text(),
		"weather": _weather_summary_text(),
		"is_rainy": _is_rainy_day(),
		"mine_floor": mine_map.current_floor if _is_in_mine() else 0,
		"mine_health": mine_health,
		"mine_max_health": MINE_MAX_HEALTH,
		"mine_warning": _mine_leave_reminder_text(),
		"mine_elevator": _mine_elevator_status_text(),
		"mine_minimap": _mine_minimap_data(),
		"crab_pot_alert": _crab_pot_alert_text(),
		"ready_crab_pot_total": _ready_crab_pot_total_count(),
		"time": _format_time(),
		"day_phase": _day_phase_text(),
		"schedule": _schedule_pressure_text(),
		"gold": gold,
		"stamina": stamina,
		"max_stamina": _max_stamina_for_house(),
		"inventory_used_slots": _get_inventory_used_slots(),
		"inventory_slot_limit": INVENTORY_SLOT_LIMIT,
		"item_stack_limit": ITEM_STACK_LIMIT,
		"seed_total": _total_seed_count(),
		"crop_total": _total_crop_count(),
		"selected_seed_name": _crop_seed_name(_selected_seed_crop_id()),
		"selected_seed_count": _seed_count(_selected_seed_crop_id()),
		"cycle_seed_key": _get_action_key_label("cycle_seed"),
		"turnip_seeds": _seed_count("turnip"),
		"inventory_turnips": _crop_count("turnip"),
		"wood": wood,
		"stone": stone,
		"fiber": fiber,
		"eggs": _total_egg_count(),
		"chicken_count": chicken_count,
		"chickens_fed_today": chickens_fed_today,
		"chicken_mood": _average_chicken_mood(),
		"chickens_petted_today": _petted_chicken_count(),
		"farming_level": _farming_level(),
		"farming_xp": farming_xp,
		"farming_xp_next": FARMING_XP_PER_LEVEL,
		"tool_summary": _selected_tool_summary_text(),
		"sell_box_turnips": _sell_box_count("turnip"),
		"sell_box_eggs": _total_sell_box_egg_count(),
		"sell_box_total": _total_sell_box_count(),
		"last_income": last_income,
		"status_message": _hud_status_message(),
		"placing_item": _craft_item_name(selected_place_item_id) if not selected_place_item_id.is_empty() else "",
		"placing_direction": _place_direction_name(selected_place_direction),
		"use_key": _get_action_key_label("use_tool"),
		"rotate_place_key": _get_action_key_label("rotate_place_item"),
		"cancel_place_key": _get_action_key_label("cancel_place_item"),
		"inventory_key": _get_action_key_label("toggle_inventory"),
		"settings_key": _get_action_key_label("toggle_pause"),
		"board_tracker": _board_tracker_data() if show_board_tracker else {},
	})

func _hud_status_message() -> String:
	if food_buff_message.is_empty():
		return status_message
	if status_message.is_empty():
		return food_buff_message
	return "%s  路  %s" % [status_message, food_buff_message]

func _crab_pot_alert_text() -> String:
	var counts := _ready_crab_pot_counts_by_location()
	if counts.is_empty():
		return ""
	var parts: Array[String] = []
	for location_id in _sorted_crab_pot_summary_locations(counts):
		var amount := int(counts.get(location_id, 0))
		if amount > 0:
			parts.append("%s x%d" % [_fishing_location_name(location_id), amount])
	if parts.is_empty():
		return ""
	return _text("成熟蟹笼：%s，靠近水域会闪光" % " / ".join(parts), "Ready crab pots: %s; nearby pots flash" % " / ".join(parts))

func _ready_crab_pot_total_count() -> int:
	var total := 0
	for amount in _ready_crab_pot_counts_by_location().values():
		total += int(amount)
	return total

func _ready_crab_pot_location_marker_text(location_id: String) -> String:
	var amount := int(_ready_crab_pot_counts_by_location().get(location_id, 0))
	if amount <= 0:
		return ""
	return _text("蟹笼可收取：%d 个，靠近会闪光" % amount, "Crab pots ready: %d; nearby pots flash" % amount)

func _ready_crab_pot_counts_by_location() -> Dictionary:
	var counts := {}
	for cell: Vector2i in farm_ground.get_crab_pot_cells():
		var state: Dictionary = farm_ground.get_crab_pot_state(cell)
		if not str(state.get("ready_item", "")).is_empty() and int(state.get("ready_amount", 0)) > 0:
			counts[FISH_LOCATION_FARM_POND] = int(counts.get(FISH_LOCATION_FARM_POND, 0)) + 1
	if town_map != null and town_map.has_method("get_crab_pot_cells"):
		for cell: Vector2i in town_map.get_crab_pot_cells():
			var state: Dictionary = town_map.get_crab_pot_state(cell)
			if not str(state.get("ready_item", "")).is_empty() and int(state.get("ready_amount", 0)) > 0:
				var location_id := _town_crab_pot_location_id(cell)
				counts[location_id] = int(counts.get(location_id, 0)) + 1
	return counts

func _board_tracker_data() -> Dictionary:
	if board_quest.is_empty() or board_selected_quest_id.is_empty() or board_quest_day != current_day:
		return {}
	return {
		"title": _board_quest_title(),
		"progress": _board_quest_progress_text(),
		"reward": _board_quest_reward_text(),
		"deadline": _board_quest_deadline_text(),
		"completed": board_quest_completed,
	}

func _show_item_tooltip(item_id: String, amount: int, screen_position: Vector2) -> void:
	item_tooltip.show_item(item_id, amount, screen_position)

func _hide_item_tooltip() -> void:
	item_tooltip.hide_tooltip()

func _update_dropped_item_tooltip() -> void:
	if inventory_panel.visible or chest_panel.visible or seed_shop_panel.visible or fishing_shop_panel.visible or bulletin_board_panel.visible or npc_dialog_panel.visible or quest_log_panel.visible or settings_panel.visible or crafting_panel.visible or food_select_panel.visible or fishing_gear_panel.visible or coop_panel.visible or pause_menu.visible:
		return

	var mouse_world_position := get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_mouse_position()
	var drop := {}
	if _is_in_mine():
		var mouse_mine_cell: Vector2i = mine_map.world_to_cell(mouse_world_position)
		drop = _get_mine_dropped_item(mouse_mine_cell)
	elif _is_on_farm():
		var mouse_cell := farm_ground.world_to_cell(mouse_world_position)
		drop = farm_ground.get_dropped_item(mouse_cell)
	if drop.is_empty():
		_hide_item_tooltip()
		return

	_show_item_tooltip(str(drop.get("item_id", "")), int(drop.get("amount", 0)), get_viewport().get_mouse_position())

func _update_interaction_prompt() -> void:
	if settings_panel.visible or is_paused:
		interaction_prompt.hide_prompt()
		return

	var player_foot_position := _get_player_foot_position()
	if fishing_cast_charging:
		var charge_lines := _get_fishing_cast_charge_prompt_lines()
		var charge_world_position := player_foot_position + Vector2(0.0, -66.0)
		var charge_screen_position := get_viewport().get_canvas_transform() * charge_world_position
		interaction_prompt.show_prompt(charge_screen_position, charge_lines)
		return
	var target_cell := _get_target_cell(player_foot_position, player.facing_direction)
	if not selected_place_item_id.is_empty():
		if _is_in_mine() and _is_mine_supply_item(selected_place_item_id):
			var supply_lines := _get_mine_supply_prompt_lines(target_cell)
			var supply_world_position := player_foot_position + Vector2(0.0, -66.0)
			var supply_screen_position := get_viewport().get_canvas_transform() * supply_world_position
			interaction_prompt.show_prompt(supply_screen_position, supply_lines)
			return
		if _is_in_town() and CRAB_POT_ITEM_IDS.has(selected_place_item_id):
			var town_crab_pot_lines := _get_town_crab_pot_place_prompt_lines(target_cell)
			var town_place_world_position := player_foot_position + Vector2(0.0, -66.0)
			var town_place_screen_position := get_viewport().get_canvas_transform() * town_place_world_position
			interaction_prompt.show_prompt(town_place_screen_position, town_crab_pot_lines)
			return
		if not _is_on_farm():
			interaction_prompt.hide_prompt()
			return
		var place_lines := _get_place_prompt_lines(target_cell)
		var place_world_position := player_foot_position + Vector2(0.0, -66.0)
		var place_screen_position := get_viewport().get_canvas_transform() * place_world_position
		interaction_prompt.show_prompt(place_screen_position, place_lines)
		return

	var lines: Array[String] = []
	if _is_on_farm():
		lines = _get_interaction_prompt_lines(target_cell)
	elif _is_in_mine():
		lines = _get_mine_prompt_lines(target_cell)
	else:
		lines = _get_interior_prompt_lines(_get_interior_target_cell(player_foot_position, player.facing_direction))
	if lines.is_empty():
		if prompt_mode == 2:
			var idle_position := player_foot_position + Vector2(0.0, -66.0)
			var idle_screen_position := get_viewport().get_canvas_transform() * idle_position
			interaction_prompt.show_prompt(idle_screen_position, _get_idle_prompt_lines())
			return
		interaction_prompt.hide_prompt()
		return

	var world_position := player_foot_position + Vector2(0.0, -66.0)
	var screen_position := get_viewport().get_canvas_transform() * world_position
	interaction_prompt.show_prompt(screen_position, lines)

func _get_idle_prompt_lines() -> Array[String]:
	var lines := [
		"%s  %s" % [_get_action_key_label("use_tool"), _text("使用当前工具", "Use selected tool")],
		"%s  %s" % [_get_action_key_label("toggle_inventory"), _text("打开背包", "Open bag")],
	]
	if _total_food_count() > 0:
		lines.append("%s  %s" % [_get_action_key_label("eat_food"), _text("食用料理", "Eat food")])
	return lines

func _get_fishing_cast_charge_prompt_lines() -> Array[String]:
	var power_ratio := _fishing_cast_power_ratio()
	var distance := _fishing_cast_distance_for_power(power_ratio)
	var target_cell := _fishing_cast_target_cell(fishing_cast_origin, fishing_cast_direction, power_ratio)
	var location_id := _fishing_location_id_for_cell(target_cell)
	return [
		_text("抛竿蓄力 %d%%" % roundi(power_ratio * 100.0), "Casting power %d%%" % roundi(power_ratio * 100.0)),
		_text("目标：%s  距离 %d" % [_fishing_location_name(location_id), distance], "Target: %s  Distance %d" % [_fishing_location_name(location_id), distance]),
		_text("远抛：垃圾更少，高价值鱼权重更高", "Farther cast: less junk, better high-value odds"),
		_text("松开 %s 抛竿" % _get_action_key_label("use_tool"), "Release %s to cast" % _get_action_key_label("use_tool")),
	]

func _get_place_prompt_lines(target_cell: Vector2i) -> Array[String]:
	var item_name := _craft_item_name(selected_place_item_id)
	var lines: Array[String] = []
	var can_place := farm_ground.can_place_crafted_item(selected_place_item_id, target_cell)
	if CRAB_POT_ITEM_IDS.has(selected_place_item_id) and can_place:
		can_place = _can_place_crab_pot_in_capacity(target_cell)
	if can_place:
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("放置%s（%s）" % [item_name, _place_direction_name(selected_place_direction)], "Place %s (%s)" % [item_name, _place_direction_name(selected_place_direction)])])
	else:
		lines.append(_text("这里不能放置%s" % item_name, "Cannot place %s here" % item_name))
	if CRAB_POT_ITEM_IDS.has(selected_place_item_id) and farm_ground.can_place_crafted_item(selected_place_item_id, target_cell):
		var location_id := _crab_pot_location_id_for_current_location(target_cell)
		lines.append(_crab_pot_capacity_text(location_id))
		if not _can_place_crab_pot_in_capacity(target_cell):
			lines.append(_crab_pot_capacity_block_text(location_id))
	lines.append("%s  %s" % [_get_action_key_label("rotate_place_item"), _text("旋转朝向", "Rotate")])
	lines.append("%s  %s" % [_get_action_key_label("cancel_place_item"), _text("取消放置", "Cancel placement")])
	return lines

func _get_town_crab_pot_place_prompt_lines(target_cell: Vector2i) -> Array[String]:
	var item_id := selected_place_item_id if CRAB_POT_ITEM_IDS.has(selected_place_item_id) else CRAB_POT_ITEM_ID
	var item_name := _craft_item_name(item_id)
	var lines: Array[String] = []
	var can_place_water: bool = town_map != null and town_map.has_method("can_place_crab_pot") and town_map.can_place_crab_pot(target_cell)
	var location_id: String = _crab_pot_location_id_for_current_location(target_cell)
	if can_place_water and _can_place_crab_pot_in_capacity(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("放置%s" % item_name, "Place %s" % item_name)])
	elif can_place_water:
		lines.append(_crab_pot_capacity_block_text(location_id))
	else:
		lines.append(_text("蟹笼需要放在小镇池塘、河流或海边水格", "Crab pots need town pond, river, or beach water"))
	if can_place_water:
		lines.append(_crab_pot_capacity_text(location_id))
	lines.append("%s  %s" % [_get_action_key_label("cancel_place_item"), _text("取消放置", "Cancel placement")])
	return lines

func _get_mine_supply_prompt_lines(target_cell: Vector2i) -> Array[String]:
	var item_name := _craft_item_name(selected_place_item_id)
	var lines: Array[String] = []
	match selected_place_item_id:
		"mine_ladder_kit":
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("使用%s：下到 B%d" % [item_name, mine_map.current_floor + 1], "Use %s: descend to B%d" % [item_name, mine_map.current_floor + 1])])
		"mine_bomb":
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("使用%s：炸开目标周围矿石" % item_name, "Use %s: blast nearby ore" % item_name)])
		_:
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("使用%s" % item_name, "Use %s" % item_name)])
	lines.append("%s  %s" % [_get_action_key_label("cancel_place_item"), _text("取消选择", "Cancel selection")])
	return lines

func _get_interior_prompt_lines(target_cell: Vector2i) -> Array[String]:
	var lines: Array[String] = []
	var interior_animal := _interior_animal_at_cell(target_cell)
	if not interior_animal.is_empty():
		return _interior_animal_prompt_lines(interior_animal)
	if interior_map.is_exit_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("出门", "Exit")])
		return lines
	if interior_map.is_sleep_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("睡觉到明天", "Sleep until tomorrow")])
		lines.append(_text("睡醒体力：%d" % _max_stamina_for_house(), "Wake stamina: %d" % _max_stamina_for_house()))
		if game_minutes >= 22 * 60:
			lines.append(_text("现在睡觉可避免 02:00 昏睡惩罚", "Sleep now to avoid the 02:00 pass-out penalty"))
		if _has_unfinished_board_quest():
			lines.append(_text("提醒：公告板委托睡后会过期", "Reminder: board commission expires after sleep"))
		return lines
	if interior_map.is_calendar_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看日历与季末提醒", "Check calendar and season reminders")])
		lines.append(_season_days_left_text())
		return lines
	if interior_map.is_tv_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看天气预报", "Check weather forecast")])
		lines.append(_weather_summary_text())
		lines.append(_house_upgrade_preview_text())
		return lines
	if interior_map.is_cabinet_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("打开家用储物柜", "Open home cabinet")])
		lines.append("%s  |  %s/%s" % [_home_cabinet_summary_text(), _home_cabinet_used_slots(), _home_cabinet_capacity()])
		return lines
	if interior_map.is_fish_trophy_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看水产展示架", "View aquatic display shelf")])
		lines.append(_text("传说鱼 %d/%d  水产 %d/%d" % [_caught_legendary_fish_count(), _legendary_fish_count(), _aquatic_display_caught_count(), CRAB_POT_CATCH_ITEM_IDS.size()], "Legends %d/%d  Aquatics %d/%d" % [_caught_legendary_fish_count(), _legendary_fish_count(), _aquatic_display_caught_count(), CRAB_POT_CATCH_ITEM_IDS.size()]))
		return lines
	if interior_map.has_method("artisan_station_id_for_cell"):
		var artisan_station_id := str(interior_map.artisan_station_id_for_cell(target_cell))
		if not artisan_station_id.is_empty():
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _artisan_station_name(artisan_station_id)])
			lines.append(_artisan_station_status_text(artisan_station_id))
			return lines
	if interior_map.is_decor_cell(target_cell):
		var decor_key := _decor_key_for_cell(target_cell)
		var current_decor := str(home_decor_item_ids.get(decor_key, ""))
		if current_decor.is_empty():
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("布置纤维装饰", "Place Fiber Decor")])
			lines.append(_text("拥有：%d" % int(crafted_items.get("fiber_decor", 0)), "Owned: %d" % int(crafted_items.get("fiber_decor", 0))))
		else:
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("收回纤维装饰", "Recover Fiber Decor")])
		return lines
	if interior_map.is_kitchen_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("打开厨房", "Open kitchen")])
		lines.append(_kitchen_status_text())
		return lines
	if interior_map.is_shop_counter_cell(target_cell):
		if _is_seed_shop_open():
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("打开种子商店柜台", "Open seed shop counter")])
		else:
			lines.append(_seed_shop_closed_text())
		lines.append(_seed_shop_hours_text())
		return lines
	if interior_map.is_community_hall_display_cell(target_cell):
		var bundle_id := ""
		if interior_map.has_method("community_hall_bundle_id_for_cell"):
			bundle_id = str(interior_map.community_hall_bundle_id_for_cell(target_cell))
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _community_hall_display_name(bundle_id)])
		lines.append(_community_hall_display_status_text(bundle_id))
		return lines
	if interior_map.has_method("is_animal_management_cell") and interior_map.is_animal_management_cell(target_cell):
		if current_interior_room == INTERIOR_BARN_ID:
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("打开牛棚管理", "Open barn management")])
			lines.append_array(_barn_prompt_lines().slice(0, 3))
		else:
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("打开鸡舍管理", "Open coop management")])
			lines.append_array(_coop_prompt_lines().slice(0, 3))
		return lines
	if prompt_mode == 2:
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), interior_map.room_name(language)])
	return lines

func _get_mine_prompt_lines(target_cell: Vector2i) -> Array[String]:
	var lines: Array[String] = []
	if mine_map.is_exit_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("安全撤离矿洞", "Evacuate safely")])
		lines.append(_text("当前生命 %d/%d" % [mine_health, MINE_MAX_HEALTH], "Health %d/%d" % [mine_health, MINE_MAX_HEALTH]))
		return lines
	if mine_map.is_elevator_cell(target_cell):
		var elevator_target := 1 if mine_map.current_floor > 1 else mine_deepest_unlocked_floor
		if mine_deepest_unlocked_floor <= 1:
			lines.append(_mine_elevator_status_text())
		else:
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("乘电梯到 B%d" % elevator_target, "Ride elevator to B%d" % elevator_target)])
			lines.append(_mine_elevator_status_text())
		return lines
	if mine_map.has_method("is_event_chest_cell") and mine_map.is_event_chest_cell(target_cell):
		if _is_mine_event_chest_claimed():
			lines.append(_text("宝箱已经打开", "Chest already opened"))
		else:
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("打开宝箱", "Open treasure chest")])
			lines.append(_mine_reward_compact_text(_mine_event_chest_rewards()))
		return lines
	if mine_map.has_method("is_event_sign_cell") and mine_map.is_event_sign_cell(target_cell):
		var event_summary := _mine_floor_event_summary()
		if not event_summary.is_empty():
			lines.append(event_summary)
			return lines
	if mine_map.is_ladder_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("下到下一层", "Descend")])
		lines.append(_text("体力 -%d，生命 %d/%d" % [_mine_descend_stamina_cost(), mine_health, MINE_MAX_HEALTH], "Stamina -%d, Health %d/%d" % [_mine_descend_stamina_cost(), mine_health, MINE_MAX_HEALTH]))
		return lines
	if _is_fishable_water_cell(target_cell):
		var fishing_location_id := _fishing_location_id_for_cell(target_cell)
		lines.append(_fishing_spot_text(fishing_location_id))
		var ecology_hint := _water_research_ecology_hint(fishing_location_id)
		if not ecology_hint.is_empty():
			lines.append(ecology_hint)
		lines.append(_text("鱼竿 Lv.%d" % _fishing_rod_level(), "Rod Lv.%d" % _fishing_rod_level()))
		lines.append(_fishing_bait_precast_text())
		lines.append(_fishing_tackle_precast_text())
		lines.append(_fishing_level_progress_text())
		var fishing_cost := _stamina_cost(_fishing_stamina_cost())
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("按住蓄力，松开抛竿，体力 -%d" % fishing_cost, "Hold to charge, release to cast, stamina -%d" % fishing_cost)])
		return lines
	if mine_enemy_points.has(target_cell):
		var enemy_data := _mine_enemy_data(mine_enemy_points.get(target_cell, "slime"))
		var enemy_type := str(enemy_data.get("type", "slime"))
		var enemy_hp := int(enemy_data.get("hp", 1))
		var enemy_max_hp := int(enemy_data.get("max_hp", 1))
		var tool_id := _selected_tool_id()
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("攻击%s HP %d/%d" % [_mine_enemy_name(enemy_type), enemy_hp, enemy_max_hp], "Attack %s HP %d/%d" % [_mine_enemy_name(enemy_type), enemy_hp, enemy_max_hp])])
		lines.append(_text("体力 -%d，反击会扣生命" % _stamina_cost(_mine_combat_stamina_cost(tool_id)), "Stamina -%d, counter hurts health" % _stamina_cost(_mine_combat_stamina_cost(tool_id))))
		return lines
	var foot_cell: Vector2i = mine_map.world_to_cell(_get_player_foot_position())
	var mine_drop_cell := _get_nearby_mine_dropped_item_cell(foot_cell, target_cell)
	if mine_drop_cell != Vector2i(-9999, -9999):
		var drop := _get_mine_dropped_item(mine_drop_cell)
		var item_id := str(drop.get("item_id", ""))
		var amount := int(drop.get("amount", 0))
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("拾取战利品：%s x%d" % [_storage_item_name(item_id), amount], "Pick loot: %s x%d" % [_storage_item_name(item_id), amount])])
		return lines
	if mine_map.has_method("has_breakable_point") and mine_map.has_breakable_point(target_cell):
		var breakable_type: String = mine_map.get_breakable_type(target_cell)
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("打碎%s" % _mine_breakable_name(breakable_type), "Break %s" % _mine_breakable_name(breakable_type))])
		lines.append(_text("可能掉落金币、食物、矿石或炸弹，体力 -%d" % _stamina_cost(_mine_breakable_stamina_cost("pickaxe")), "May drop gold, food, ore, or bombs; stamina -%d" % _stamina_cost(_mine_breakable_stamina_cost("pickaxe"))))
		return lines
	if mine_map.has_ore_point(target_cell):
		var ore_type: String = mine_map.get_ore_type(target_cell)
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("采矿：%s" % _mine_ore_name(ore_type), "Mine: %s" % _mine_ore_name(ore_type))])
		lines.append(_mine_ore_hit_preview_text(target_cell, "pickaxe"))
		if mine_map.has_method("has_discovered_ladder") and not mine_map.has_discovered_ladder():
			lines.append(_mine_ladder_chance_summary())
		return lines
	if mine_map.has_method("has_discovered_ladder") and not mine_map.has_discovered_ladder():
		lines.append(_text("敲碎矿石寻找下层梯子", "Break rocks to find a ladder"))
	if prompt_mode == 2:
		lines.append(_text("矿洞 B%d  生命 %d/%d" % [mine_map.current_floor, mine_health, MINE_MAX_HEALTH], "Mine B%d  Health %d/%d" % [mine_map.current_floor, mine_health, MINE_MAX_HEALTH]))
	return lines
func _get_interaction_prompt_lines(target_cell: Vector2i) -> Array[String]:
	var lines: Array[String] = []
	if _is_in_forest_cave():
		return _get_forest_cave_prompt_lines(target_cell)
	if _is_in_town():
		return _get_town_prompt_lines(target_cell)
	if _is_in_forest():
		return _get_forest_prompt_lines(target_cell)
	if _is_at_beach():
		return _get_beach_prompt_lines(target_cell)
	var foot_cell := farm_ground.world_to_cell(_get_player_foot_position())
	if _is_town_gate_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("前往小镇广场", "Go to town square")])
		lines.append(_weekly_town_event_text())
		return lines
	if _is_player_house_door_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("进入玩家小屋", "Enter farmhouse")])
		return lines
	if farm_ground.is_mine_entrance_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("进入矿洞 B%d" % _mine_entry_floor(), "Enter mine B%d" % _mine_entry_floor())])
		lines.append(_mine_elevator_status_text())
		if _has_community_unlock("mine_shortcut"):
			lines.append(_text("旧会馆矿物角标出了旧矿道：入口直达 B%d" % _mine_shortcut_entry_floor(), "Old Hall mineral notes mark a shaft: entry starts at B%d" % _mine_shortcut_entry_floor()))
			if _has_community_unlock("phase2_deep_mine"):
				lines.append(_text("二阶段深层样本已更新矿道标记：额外下探 5 层", "Phase two deep samples updated the shaft marker: +5 floors"))
		lines.append(_text("敲矿找梯子，每 5 层解锁电梯", "Break rocks for ladders; elevators unlock every 5 floors"))
		return lines
	if farm_ground.has_method("is_greenhouse_marker_cell") and farm_ground.is_greenhouse_marker_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看温室标记牌", "Inspect greenhouse marker")])
		lines.append(_text("温室地块：%s，全年可种" % _greenhouse_plot_size_text(), "Greenhouse plot: %s, grows all year" % _greenhouse_plot_size_text()))
		if _greenhouse_advanced_unlocked():
			lines.append(_text("会馆全修复：高级温室与星果种子已开放", "Hall restored: advanced greenhouse and starfruit seeds unlocked"))
			if _has_community_unlock("phase2_greenhouse_exports"):
				lines.append(_text("二阶段：星果出口记录让种子每日进货额外 +2", "Phase two: starfruit export notes add +2 daily seed stock"))
		else:
			lines.append(_text("会馆全修复后可扩建温室并解锁稀有种子", "Restore all hall bundles to expand it and unlock rare seeds"))
		var greenhouse_auto_water_text := _greenhouse_auto_water_status_text()
		if not greenhouse_auto_water_text.is_empty():
			lines.append(greenhouse_auto_water_text)
		return lines
	if farm_ground.is_mine_supply_cell(target_cell):
		lines.append(_text("旧补给箱：现在只是矿洞入口装饰", "Old supply crate: decorative for now"))
		return lines
	if farm_ground.is_mine_worker_cell(target_cell):
		lines.append(_text("矿工：先靠镐子和电梯稳稳下矿吧。", "Miner: pickaxe and elevator first."))
		return lines
	if farm_ground.is_coop_cell(target_cell):
		lines.append_array(_coop_prompt_lines())
		return lines
	if farm_ground.is_barn_cell(target_cell):
		lines.append_array(_barn_prompt_lines())
		return lines
	if _is_seed_shop_door_cell(target_cell):
		if _is_seed_shop_open():
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("进入种子商店", "Enter seed shop")])
		else:
			lines.append(_seed_shop_closed_text())
		lines.append(_seed_shop_hours_text())
		return lines
	var chicken_index := _chicken_index_at_prompt(_get_player_foot_position(), player.facing_direction)
	if chicken_index >= 0:
		return _chicken_prompt_lines(chicken_index)
	var duck_index := _duck_index_at_prompt(_get_player_foot_position(), player.facing_direction)
	if duck_index >= 0:
		return _duck_prompt_lines(duck_index)
	var cow_index := _cow_index_at_prompt(_get_player_foot_position(), player.facing_direction)
	if cow_index >= 0:
		return _cow_prompt_lines(cow_index)
	var barn_small_animal := _barn_small_animal_at_prompt(_get_player_foot_position(), player.facing_direction)
	if not barn_small_animal.is_empty():
		return _barn_small_animal_prompt_lines(str(barn_small_animal.get("animal_type", "goat")), int(barn_small_animal.get("index", -1)))
	var npc_id := _npc_id_at_prompt(_get_player_foot_position(), player.facing_direction)
	if not npc_id.is_empty():
		lines.append(_npc_schedule_label(npc_id))
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("和%s交谈" % _npc_name(npc_id), "Talk to %s" % _npc_name(npc_id))])
		lines.append("%s  %s" % [_get_action_key_label("toggle_quest_log"), _text("查看任务日志", "Quest log")])
		return lines

	var drop_cell := _get_nearby_dropped_item_cell(foot_cell, target_cell)
	if drop_cell != Vector2i(-9999, -9999):
		var drop := farm_ground.get_dropped_item(drop_cell)
		var item_id := str(drop.get("item_id", ""))
		var amount := int(drop.get("amount", 0))
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("拾取%s x%d" % [_storage_item_name(item_id), amount], "Pick up %s x%d" % [_storage_item_name(item_id), amount])])
		return lines

	if farm_ground.get_placed_item_id(target_cell) == "simple_chest":
		lines.append("%s  %s" % [_get_action_key_label("open_chest"), _text("打开箱子", "Open chest")])
		var tool_prompt := _get_selected_tool_prompt(target_cell)
		if not tool_prompt.is_empty():
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), tool_prompt])
		return lines

	if CRAB_POT_ITEM_IDS.has(farm_ground.get_placed_item_id(target_cell)):
		lines.append_array(_crab_pot_prompt_lines(target_cell))
		var tool_prompt := _get_selected_tool_prompt(target_cell)
		if not tool_prompt.is_empty():
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), tool_prompt])
		return lines

	if farm_ground.is_sell_box_cell(target_cell):
		var sell_item := _get_next_sellable_crop_item()
		var crop_id := str(sell_item.get("crop_id", ""))
		var quality := str(sell_item.get("quality", QUALITY_NORMAL))
		if not crop_id.is_empty():
			lines.append("%s  %s" % [_get_action_key_label("deposit_sell_box"), _text("放入%s" % _crop_quality_item_name(crop_id, quality), "Deposit %s" % _crop_quality_item_name(crop_id, quality))])
		else:
			var egg_item_id := _next_sellable_animal_product_item_id()
			if not egg_item_id.is_empty():
				lines.append("%s  %s" % [_get_action_key_label("deposit_sell_box"), _text("放入%s" % _storage_item_name(egg_item_id), "Deposit %s" % _storage_item_name(egg_item_id))])
			else:
				lines.append(_text("出售箱：背包没有可出售作物或动物产物", "Sell box: no crops or animal produce"))
		return lines

	if farm_ground.has_method("is_fishing_sign_cell") and farm_ground.is_fishing_sign_cell(target_cell):
		lines.append(_text("钓点标识：农场水塘", "Fishing sign: farm pond"))
		lines.append(_fishing_spot_text(FISH_LOCATION_FARM_POND))
		lines.append(_crab_pot_capacity_text(FISH_LOCATION_FARM_POND))
		var farm_ready_marker := _ready_crab_pot_location_marker_text(FISH_LOCATION_FARM_POND)
		if not farm_ready_marker.is_empty():
			lines.append(farm_ready_marker)
		lines.append(_fishing_tip_text())
		lines.append_array(_fishing_intel_lines(FISH_LOCATION_FARM_POND))
		var farm_ecology_hint := _water_research_ecology_hint(FISH_LOCATION_FARM_POND)
		if not farm_ecology_hint.is_empty():
			lines.append(farm_ecology_hint)
		return lines

	if _is_fishable_water_cell(target_cell):
		var fishing_location_id := _fishing_location_id_for_cell(target_cell)
		lines.append(_fishing_spot_text(fishing_location_id))
		var farm_water_ecology_hint := _water_research_ecology_hint(fishing_location_id)
		if not farm_water_ecology_hint.is_empty():
			lines.append(farm_water_ecology_hint)
		lines.append(_text("鱼竿 Lv.%d" % _fishing_rod_level(), "Rod Lv.%d" % _fishing_rod_level()))
		lines.append(_fishing_bait_precast_text())
		lines.append(_fishing_tackle_precast_text())
		lines.append("%s  %s" % [_get_action_key_label("toggle_fishing_gear"), _text("调整鱼饵/浮标", "Adjust bait/tackle")])
		lines.append(_fishing_level_progress_text())
		var fishing_cost := _stamina_cost(_fishing_stamina_cost())
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("按住蓄力，松开抛竿，体力 -%d" % fishing_cost, "Hold to charge, release to cast, stamina -%d" % fishing_cost)])
		return lines

	if farm_ground.is_seed_shop_cell(target_cell):
		if _is_seed_shop_open():
			lines.append("%s  %s" % [_get_action_key_label("buy_seed"), _text("打开种子商店", "Open seed shop")])
		else:
			lines.append(_seed_shop_closed_text())
		lines.append(_seed_shop_hours_text())
		return lines

	if farm_ground.is_bulletin_board_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("打开公告板", "Open bulletin board")])
		lines.append(_board_reputation_summary_text())
		if not board_quest.is_empty():
			lines.append(_board_quest_progress_text())
		elif not board_quest_options.is_empty():
			lines.append(_text("今日可选委托：%d 个" % board_quest_options.size(), "%d commissions available" % board_quest_options.size()))
		return lines

	if farm_ground.is_crafting_table_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("open_crafting"), _text("打开制作台", "Open crafting table")])
		return lines

	if farm_ground.is_sleep_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("sleep_next_day"), _text("睡觉到明天", "Sleep until tomorrow")])
		if game_minutes >= 22 * 60:
			lines.append(_text("太晚会在 02:00 昏睡并受惩罚", "At 02:00 you pass out with a penalty"))
		if _has_unfinished_board_quest():
			lines.append(_text("提醒：公告板委托睡后会过期", "Reminder: board commission expires after sleep"))
		return lines

	if farm_ground.has_crop(target_cell):
		lines.append_array(_get_crop_inspection_lines(target_cell))
	elif farm_ground.is_tilled_cell(target_cell):
		lines.append(_text("土壤：%s" % _soil_quality_name(farm_ground.get_soil_quality(target_cell)), "Soil: %s" % _soil_quality_name(farm_ground.get_soil_quality(target_cell))))
		if farm_ground.can_fertilize_cell(target_cell):
			var fertilizer_id := _best_available_fertilizer_id()
			lines.append(
				_text("可施肥：%s x%d" % [_storage_item_name(fertilizer_id), _get_inventory_item_count(fertilizer_id)], "Can fertilize: %s x%d" % [_storage_item_name(fertilizer_id), _get_inventory_item_count(fertilizer_id)])
				if not fertilizer_id.is_empty()
				else _text("需要肥料提高品质概率", "Needs fertilizer to boost quality")
			)

	var tool_prompt := _get_selected_tool_prompt(target_cell)
	if not tool_prompt.is_empty():
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), tool_prompt])
	return lines

func _get_town_prompt_lines(target_cell: Vector2i) -> Array[String]:
	var lines: Array[String] = []
	var npc_id := _npc_id_at_prompt(_get_player_foot_position(), player.facing_direction)
	if not npc_id.is_empty():
		lines.append(_npc_schedule_label(npc_id))
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("和%s交谈" % _npc_name(npc_id), "Talk to %s" % _npc_name(npc_id))])
		return lines
	if town_map.is_farm_exit_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("返回农场", "Return to farm")])
		return lines
	if target_cell == Vector2i(30, 10):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("前往山路森林", "Go to mountain forest")])
		lines.append(_text("森林有溪流、湖水和季节采集点。", "The forest has a stream, a lake, and seasonal forage spots."))
		var forest_route_suggestion := _outdoor_route_suggestion_text(LOCATION_FOREST)
		if not forest_route_suggestion.is_empty():
			lines.append(forest_route_suggestion)
		return lines
	if target_cell == Vector2i(10, 16):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("前往海滩", "Go to beach")])
		lines.append(_text("海边鱼、贝壳和漂流木会在这里出现。", "Ocean fish, shells, and driftwood appear here."))
		var beach_route_suggestion := _outdoor_route_suggestion_text(LOCATION_BEACH)
		if not beach_route_suggestion.is_empty():
			lines.append(beach_route_suggestion)
		return lines
	if town_map.has_method("is_community_hall_door_cell") and town_map.is_community_hall_door_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("进入旧会馆", "Enter old community hall")])
		var community_alert := _community_turn_in_alert_text()
		lines.append(community_alert if not community_alert.is_empty() else _community_restoration_summary_text())
		return lines
	if town_map.has_method("is_festival_main_stall_cell") and town_map.is_festival_main_stall_cell(target_cell):
		lines.append(_text("节日主摊位", "Festival main stall"))
		if _festival_world_phase() == "open":
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看展示与提交项目", "View showcase and submit an entry")])
		elif _festival_world_phase() == "setup":
			lines.append(_text("正在布置，10:00 开始", "Setting up; opens at 10:00"))
		else:
			lines.append(_text("摊位正在收拾", "The stall is closing"))
		return lines
	if town_map.has_method("is_festival_activity_table_cell") and town_map.is_festival_activity_table_cell(target_cell):
		var activity_id := _festival_world_activity_id()
		var activity_completed := false
		if activity_id == "spring_petals":
			lines.append(_text("春芽接花活动桌", "Spring Petal Catch table"))
		elif activity_id == "summer_ring_toss":
			lines.append(_text("夏夜投环活动桌", "Summer Ring Toss table"))
		elif activity_id == "autumn_sorting":
			lines.append(_text("秋收分拣活动桌", "Harvest Sorting table"))
		elif activity_id == "winter_lantern_order":
			lines.append(_text("冬灯点灯活动桌", "Winter Lantern table"))
		else:
			lines.append(_text("节日活动桌", "Festival activity table"))
		if activity_id == "spring_petals" and _has_completed_today_festival_minigame():
			lines.append(_text("今日成绩：%d 分" % _spring_petals_minigame_score(), "Today's score: %d" % _spring_petals_minigame_score()))
			activity_completed = true
		elif activity_id == "summer_ring_toss" and _has_completed_today_summer_ring_toss():
			lines.append(_text("今日成绩：%d 分" % _summer_ring_toss_score(), "Today's score: %d" % _summer_ring_toss_score()))
			activity_completed = true
		elif activity_id == "autumn_sorting" and _has_completed_today_autumn_sorting():
			lines.append(_text("今日成绩：%d 分" % _autumn_sorting_score(), "Today's score: %d" % _autumn_sorting_score()))
			activity_completed = true
		elif activity_id == "winter_lantern_order" and _has_completed_today_winter_lantern():
			lines.append(_text("今日成绩：%d 分" % _winter_lantern_score(), "Today's score: %d" % _winter_lantern_score()))
			activity_completed = true
		if activity_completed and OS.is_debug_build():
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("开发重试玩（无奖励）", "Developer replay (no reward)")])
		elif not activity_completed and _festival_world_phase() == "open":
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("参加场地活动", "Join the field activity")])
		elif not activity_completed:
			lines.append(_text("10:00-20:00 开放", "Open 10:00-20:00"))
		return lines
	if town_map.has_method("has_crab_pot") and town_map.has_crab_pot(target_cell):
		lines.append_array(_crab_pot_prompt_lines(target_cell))
		return lines
	if _is_fishable_water_cell(target_cell):
		var fishing_location_id := _fishing_location_id_for_cell(target_cell)
		lines.append(_fishing_spot_text(fishing_location_id))
		var town_water_ecology_hint := _water_research_ecology_hint(fishing_location_id)
		if not town_water_ecology_hint.is_empty():
			lines.append(town_water_ecology_hint)
		lines.append(_text("鱼竿 Lv.%d" % _fishing_rod_level(), "Rod Lv.%d" % _fishing_rod_level()))
		lines.append(_fishing_bait_precast_text())
		lines.append(_fishing_tackle_precast_text())
		lines.append("%s  %s" % [_get_action_key_label("toggle_fishing_gear"), _text("调整鱼饵/浮标", "Adjust bait/tackle")])
		lines.append(_fishing_level_progress_text())
		var fishing_cost := _stamina_cost(_fishing_stamina_cost())
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("按住蓄力，松开抛竿，体力 -%d" % fishing_cost, "Hold to charge, release to cast, stamina -%d" % fishing_cost)])
		return lines
	if town_map.has_method("is_fishing_sign_cell") and town_map.is_fishing_sign_cell(target_cell):
		var signed_location_id := _town_fishing_sign_location_id(target_cell)
		lines.append(_text("钓点标识：%s" % _fishing_location_name(signed_location_id), "Fishing sign: %s" % _fishing_location_name(signed_location_id)))
		lines.append(_fishing_spot_text(signed_location_id))
		lines.append(_crab_pot_capacity_text(signed_location_id))
		var town_ready_marker := _ready_crab_pot_location_marker_text(signed_location_id)
		if not town_ready_marker.is_empty():
			lines.append(town_ready_marker)
		lines.append(_fishing_tip_text())
		lines.append_array(_fishing_intel_lines(signed_location_id))
		var town_ecology_hint := _water_research_ecology_hint(signed_location_id)
		if not town_ecology_hint.is_empty():
			lines.append(town_ecology_hint)
		return lines
	if town_map.has_method("is_tackle_stall_cell") and town_map.is_tackle_stall_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("打开钓具店", "Open tackle shop")])
		lines.append(_text("鱼饵库存 %d，鱼竿 Lv.%d" % [_fishing_shop_bait_stock(), _fishing_rod_level()], "Bait stock %d, Rod Lv.%d" % [_fishing_shop_bait_stock(), _fishing_rod_level()]))
		if _water_research_shop_discount_percent() > 0:
			lines.append(_text("当前钓具折扣 %d%%（会馆 %d%%）" % [_water_research_shop_discount_percent(), _community_tackle_discount_percent()], "Current tackle discount %d%% (hall %d%%)" % [_water_research_shop_discount_percent(), _community_tackle_discount_percent()]))
			if _has_community_unlock("phase2_rare_fish"):
				lines.append(_text("二阶段稀有鱼记录：会馆折扣额外 +5%", "Phase two rare-fish records: extra +5% hall discount"))
		lines.append_array(_crab_pot_capacity_overview_lines())
		lines.append("%s  %s" % [_get_action_key_label("toggle_fishing_gear"), _text("打开鱼饵/浮标装备", "Open bait/tackle gear")])
		lines.append(_fishing_tip_text())
		return lines
	if town_map.is_notice_board_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _town_notice_prompt_action_text()])
		lines.append_array(_town_notice_intel_lines())
		return lines
	return lines

func _get_forest_prompt_lines(target_cell: Vector2i) -> Array[String]:
	var lines: Array[String] = []
	if forest_map.is_exit_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("返回小镇", "Return to town")])
		return lines
	if forest_map.has_method("is_trail_exit_cell") and forest_map.is_trail_exit_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("沿旧桥和山路前往海滩", "Follow the old bridge and mountain trail to the beach")])
		return lines
	if forest_map.has_method("is_fishing_sign_cell") and forest_map.is_fishing_sign_cell(target_cell):
		lines.append(_text("钓点标识：山路溪流 / 林中湖", "Fishing sign: mountain stream / forest lake"))
		lines.append(_fishing_spot_text(FISH_LOCATION_RIVER))
		lines.append(_fishing_spot_text(FISH_LOCATION_TOWN_POND))
		lines.append_array(_fishing_intel_lines(FISH_LOCATION_RIVER))
		return lines
	var discovery_lines := _outdoor_discovery_prompt_lines(LOCATION_FOREST, target_cell)
	if not discovery_lines.is_empty():
		return discovery_lines
	var cave_side := str(forest_map.cave_entrance_side(target_cell))
	if not cave_side.is_empty():
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("进入林间旧洞穴", "Enter the old forest cave")])
		lines.append(_text("洞道连接旧桥西岸与隐蔽林地。", "The passage links the old bridge's west bank to the hidden grove."))
		return lines
	if forest_map.has_method("is_forage_cell") and forest_map.is_forage_cell(target_cell):
		var forest_item_id := str(forest_forage_items.get(_forage_cell_key(target_cell), ""))
		if not forest_item_id.is_empty():
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("拾取：%s" % _storage_item_name(forest_item_id), "Pick up: %s" % _storage_item_name(forest_item_id))])
			var forest_event_hint := _forage_event_hint_text(LOCATION_FOREST, target_cell, forest_item_id)
			if not forest_event_hint.is_empty():
				lines.append(forest_event_hint)
			var forest_landmark_hint := _outdoor_landmark_hint_text(LOCATION_FOREST, target_cell)
			if not forest_landmark_hint.is_empty():
				lines.append(forest_landmark_hint)
			if _is_today_board_forage_target(forest_item_id):
				lines.append(_text("公告板点名需要；拾取后可提交。", "Named on the board; pick it up to turn in."))
			lines.append(_text("森林采集物可出售、送礼或提交公告板。", "Forest forage can be sold, gifted, or used for board commissions."))
		else:
			lines.append(_text("今天这里已经采过了。", "Picked clean today."))
			var empty_forest_landmark_hint := _outdoor_landmark_hint_text(LOCATION_FOREST, target_cell)
			if not empty_forest_landmark_hint.is_empty():
				lines.append(empty_forest_landmark_hint)
				lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看场景", "Inspect scene")])
		return lines
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看森林采集点", "Inspect forest forage spot")])
		lines.append(_text("第一版占位：后续会刷新野莓、蘑菇或草药。", "First pass: later this will refresh berries, mushrooms, or herbs."))
		return lines
	if _is_fishable_water_cell(target_cell):
		var fishing_location_id := _fishing_location_id_for_cell(target_cell)
		lines.append(_fishing_spot_text(fishing_location_id))
		lines.append(_text("鱼竿 Lv.%d" % _fishing_rod_level(), "Rod Lv.%d" % _fishing_rod_level()))
		lines.append(_fishing_bait_precast_text())
		lines.append(_fishing_tackle_precast_text())
		var fishing_cost := _stamina_cost(_fishing_stamina_cost())
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("按住蓄力，松开抛竿，体力 -%d" % fishing_cost, "Hold to charge, release to cast, stamina -%d" % fishing_cost)])
		return lines
	if prompt_mode == 2:
		lines.append(_text("山路森林：通往海滩和后续野外区域", "Mountain forest: path to beach and later wild areas"))
	var forest_landmark_text := _outdoor_landmark_hint_text(LOCATION_FOREST, target_cell)
	if not forest_landmark_text.is_empty():
		lines.append(forest_landmark_text)
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看场景", "Inspect scene")])
	return lines

func _get_beach_prompt_lines(target_cell: Vector2i) -> Array[String]:
	var lines: Array[String] = []
	if beach_map.is_exit_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("返回小镇", "Return to town")])
		return lines
	if beach_map.has_method("is_forest_trail_return_cell") and beach_map.is_forest_trail_return_cell(target_cell):
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("沿山路返回森林旧路", "Follow mountain trail back to forest")])
		var trail_hint := _outdoor_landmark_hint_text(LOCATION_BEACH, target_cell)
		if not trail_hint.is_empty():
			lines.append(trail_hint)
		return lines
	if beach_map.has_method("is_fishing_sign_cell") and beach_map.is_fishing_sign_cell(target_cell):
		lines.append(_text("钓点标识：海边浅滩", "Fishing sign: beach shallows"))
		lines.append(_fishing_spot_text(FISH_LOCATION_BEACH))
		lines.append_array(_fishing_intel_lines(FISH_LOCATION_BEACH))
		return lines
	var discovery_lines := _outdoor_discovery_prompt_lines(LOCATION_BEACH, target_cell)
	if not discovery_lines.is_empty():
		return discovery_lines
	if beach_map.has_method("is_forage_cell") and beach_map.is_forage_cell(target_cell):
		var beach_item_id := str(beach_forage_items.get(_forage_cell_key(target_cell), ""))
		if not beach_item_id.is_empty():
			lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("拾取：%s" % _storage_item_name(beach_item_id), "Pick up: %s" % _storage_item_name(beach_item_id))])
			var beach_event_hint := _forage_event_hint_text(LOCATION_BEACH, target_cell, beach_item_id)
			if not beach_event_hint.is_empty():
				lines.append(beach_event_hint)
			var beach_landmark_hint := _outdoor_landmark_hint_text(LOCATION_BEACH, target_cell)
			if not beach_landmark_hint.is_empty():
				lines.append(beach_landmark_hint)
			if _is_today_board_forage_target(beach_item_id):
				lines.append(_text("公告板点名需要；拾取后可提交。", "Named on the board; pick it up to turn in."))
			lines.append(_text("海滩采集物可出售、送礼或提交公告板。", "Beach forage can be sold, gifted, or used for board commissions."))
		else:
			lines.append(_text("今天这里已经采过了。", "Picked clean today."))
			var empty_beach_landmark_hint := _outdoor_landmark_hint_text(LOCATION_BEACH, target_cell)
			if not empty_beach_landmark_hint.is_empty():
				lines.append(empty_beach_landmark_hint)
				lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看场景", "Inspect scene")])
		return lines
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看海滩采集点", "Inspect beach forage spot")])
		lines.append(_text("第一版占位：后续会刷新贝壳、珊瑚或漂流木。", "First pass: later this will refresh shells, coral, or driftwood."))
		return lines
	if _is_fishable_water_cell(target_cell):
		lines.append(_fishing_spot_text(FISH_LOCATION_BEACH))
		lines.append(_text("鱼竿 Lv.%d" % _fishing_rod_level(), "Rod Lv.%d" % _fishing_rod_level()))
		lines.append(_fishing_bait_precast_text())
		lines.append(_fishing_tackle_precast_text())
		var fishing_cost := _stamina_cost(_fishing_stamina_cost())
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("按住蓄力，松开抛竿，体力 -%d" % fishing_cost, "Hold to charge, release to cast, stamina -%d" % fishing_cost)])
		return lines
	if prompt_mode == 2:
		lines.append(_text("海滩：海鱼、贝壳和后续潮汐内容入口", "Beach: ocean fish, shells, and later tide content"))
	var beach_landmark_text := _outdoor_landmark_hint_text(LOCATION_BEACH, target_cell)
	if not beach_landmark_text.is_empty():
		lines.append(beach_landmark_text)
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("查看场景", "Inspect scene")])
	return lines

func _coop_prompt_lines() -> Array[String]:
	var lines: Array[String] = []
	if not coop_built:
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("建造鸡舍", "Build coop")])
		lines.append(_text(
			"需要 %d 金币、木材 x%d、石头 x%d" % [int(COOP_BUILD_COST["gold"]), int(COOP_BUILD_COST["wood"]), int(COOP_BUILD_COST["stone"])],
			"Needs %dG, Wood x%d, Stone x%d" % [int(COOP_BUILD_COST["gold"]), int(COOP_BUILD_COST["wood"]), int(COOP_BUILD_COST["stone"])]
		))
		return lines
	lines.append(_text("鸡舍 Lv.%d：鸡 %d / 鸭 %d / 容量 %d" % [coop_level, chicken_count, duck_count, _coop_capacity()], "Coop Lv.%d: %d chickens / %d ducks / %d slots" % [coop_level, chicken_count, duck_count, _coop_capacity()]))
	lines.append(_text("草料槽：%d/%d，背包纤维 x%d" % [coop_feed_stock, _coop_feed_capacity(), _get_inventory_item_count(CHICKEN_FEED_ITEM_ID)], "Feed bin: %d/%d, Fiber x%d" % [coop_feed_stock, _coop_feed_capacity(), _get_inventory_item_count(CHICKEN_FEED_ITEM_ID)]))
	lines.append(_pasture_door_status_text("coop"))
	if _coop_animal_count() > 0:
		lines.append(_text("平均心情 %d/100，今日抚摸 %d/%d" % [_average_chicken_mood(), _petted_chicken_count(), _coop_animal_count()], "Avg mood %d/100, petted %d/%d today" % [_average_chicken_mood(), _petted_chicken_count(), _coop_animal_count()]))
		lines.append(_pasture_summary_text())
	if coop_level >= COOP_AUTO_FEED_LEVEL:
		lines.append(_text("自动喂食槽：每天早晨会消耗草料槽库存", "Auto-feeder: uses feed bin stock each morning"))
	elif _has_community_unlock("auto_feed_boost"):
		lines.append(_animal_house_hall_bonus_hint("coop"))
	lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("打开鸡舍状态", "Open coop status")])
	if _coop_animal_count() > 0:
		lines.append(_text("今日已喂 %d 只，心情会影响产蛋品质" % _coop_fed_today_count(), "Fed %d today; mood affects egg quality" % _coop_fed_today_count()))
	if _total_egg_count() > 0:
		lines.append(_text("背包动物产物：%d，可放入出售箱" % _total_egg_count(), "Animal produce: %d, sell at the box" % _total_egg_count()))
	return lines

func _barn_prompt_lines() -> Array[String]:
	var lines: Array[String] = []
	if not barn_built:
		lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("建造牛棚", "Build barn")])
		lines.append(_text(
			"需要 %d 金币、木材 x%d、石头 x%d" % [int(BARN_BUILD_COST["gold"]), int(BARN_BUILD_COST["wood"]), int(BARN_BUILD_COST["stone"])],
			"Needs %dG, Wood x%d, Stone x%d" % [int(BARN_BUILD_COST["gold"]), int(BARN_BUILD_COST["wood"]), int(BARN_BUILD_COST["stone"])]
		))
		return lines
	lines.append(_text("牛棚 Lv.%d：牛 %d / 山羊 %d / 绵羊 %d / 容量 %d" % [barn_level, cow_count, goat_count, sheep_count, _barn_capacity()], "Barn Lv.%d: cows %d / goats %d / sheep %d / %d slots" % [barn_level, cow_count, goat_count, sheep_count, _barn_capacity()]))
	lines.append(_text("草料槽：%d/%d，背包纤维 x%d" % [barn_feed_stock, _barn_feed_capacity(), _get_inventory_item_count(CHICKEN_FEED_ITEM_ID)], "Feed bin: %d/%d, Fiber x%d" % [barn_feed_stock, _barn_feed_capacity(), _get_inventory_item_count(CHICKEN_FEED_ITEM_ID)]))
	lines.append(_pasture_door_status_text("barn"))
	if _barn_animal_count() > 0:
		lines.append(_text("平均心情 %d/100，今日抚摸 %d/%d" % [_average_barn_mood(), _petted_barn_count(), _barn_animal_count()], "Avg mood %d/100, petted %d/%d today" % [_average_barn_mood(), _petted_barn_count(), _barn_animal_count()]))
		lines.append(_pasture_summary_text())
	if barn_level >= BARN_AUTO_FEED_LEVEL:
		lines.append(_text("自动喂食槽：每天早晨会消耗草料槽库存", "Auto-feeder: uses feed bin stock each morning"))
	elif _has_community_unlock("auto_feed_boost"):
		lines.append(_animal_house_hall_bonus_hint("barn"))
	lines.append("%s  %s" % [_get_action_key_label("use_tool"), _text("打开牛棚状态", "Open barn status")])
	if _barn_animal_count() > 0:
		lines.append(_text("今日已喂 %d 只，心情会影响牛奶、羊奶和羊毛品质" % _barn_fed_today_count(), "Fed %d today; mood affects milk, goat milk, and wool quality" % _barn_fed_today_count()))
	return lines

func _is_mira_at_prompt_cell(foot_cell: Vector2i, target_cell: Vector2i) -> bool:
	if mira_npc == null or mira_npc.is_indoors or not mira_npc.visible:
		return false
	var npc_cell := farm_ground.world_to_cell(mira_npc.global_position)
	return npc_cell == target_cell or npc_cell == foot_cell

func _get_crop_inspection_lines(target_cell: Vector2i) -> Array[String]:
	var crop_info := farm_ground.get_crop_info(target_cell)
	if crop_info.is_empty():
		return []

	var crop_id := str(crop_info.get("crop_id", "turnip"))
	var growth_stage := int(crop_info.get("growth_stage", 0))
	var growth_days := maxi(int(crop_info.get("growth_days", 1)), 1)
	var care_days := maxi(int(crop_info.get("care_days", 0)), 0)
	var days_remaining := int(crop_info.get("days_remaining", 0))
	var lines: Array[String] = []
	if bool(crop_info.get("is_withered", false)):
		lines.append(_text("%s  枯萎作物" % _crop_name(crop_id), "%s  Withered crop" % _crop_name(crop_id)))
		lines.append(_text("需要镰刀清理", "Needs scythe to clear"))
		return lines

	lines.append(_text("%s  阶段 %d/%d" % [_crop_name(crop_id), growth_stage, growth_days], "%s  Stage %d/%d" % [_crop_name(crop_id), growth_stage, growth_days]))
	lines.append(_text("状态：%s" % _crop_water_state_text(bool(crop_info.get("is_watered", false))), "State: %s" % _crop_water_state_text(bool(crop_info.get("is_watered", false)))))
	lines.append(_text("土壤：%s" % _soil_quality_name(str(crop_info.get("soil_quality", SOIL_QUALITY_NORMAL))), "Soil: %s" % _soil_quality_name(str(crop_info.get("soil_quality", SOIL_QUALITY_NORMAL)))))
	lines.append(_text("照料：%d/%d 天，农业 Lv.%d 影响品质" % [care_days, growth_days, _farming_level()], "Care: %d/%d days, Farming Lv.%d affects quality" % [care_days, growth_days, _farming_level()]))
	if _is_rainy_day() and bool(crop_info.get("is_watered", false)):
		lines.append(_text("天气：雨天已自动浇水", "Weather: rain watered it"))
	if not bool(crop_info.get("is_mature", false)):
		if _is_greenhouse_plot_cell(target_cell):
			lines.append(_text("温室：全年成长，不受季节限制", "Greenhouse: grows all year"))
			if _greenhouse_advanced_unlocked():
				lines.append(_text("高级温室：%s 地块，支持稀有全年作物" % _greenhouse_plot_size_text(), "Advanced greenhouse: %s plot, supports rare year-round crops" % _greenhouse_plot_size_text()))
			if _greenhouse_auto_water_unlocked():
				lines.append(_text("温室水管：早晨会自动浇水", "Greenhouse pipes: waters each morning"))
		else:
			lines.append(_text("季节：%s" % (_text("本季可成长", "Growing") if _crop_can_grow_in_current_season(crop_id) else _text("本季暂停成长", "Dormant")), "Season: %s" % ("Growing" if _crop_can_grow_in_current_season(crop_id) else "Dormant")))
		lines.append(_crop_season_deadline_text(crop_info))
	lines.append(_crop_maturity_text(bool(crop_info.get("is_mature", false)), days_remaining))
	return lines

func _crop_water_state_text(is_watered: bool) -> String:
	return _text("今日已浇水", "Watered today") if is_watered else _text("今日未浇水", "Dry today")

func _crop_maturity_text(is_mature: bool, days_remaining: int) -> String:
	if is_mature:
		return _text("已经成熟，可收获", "Mature, ready to harvest")
	return _text("预计还需 %d 天成熟" % days_remaining, "%d day(s) until mature" % days_remaining)

func _crop_season_deadline_text(crop_info: Dictionary) -> String:
	var cell: Vector2i = crop_info.get("cell", Vector2i(-9999, -9999))
	if _is_greenhouse_plot_cell(cell):
		return _text("温室保护：不会因换季枯萎", "Greenhouse protected: will not wither at season change")
	var crop_id := str(crop_info.get("crop_id", "turnip"))
	if _crop_can_grow_in_season(crop_id, _get_next_season_index()):
		return _text("跨季：下季仍可继续成长", "Carries on: grows next season")
	if _crop_can_mature_before_season_end(crop_info):
		return _text("季末前可成熟", "Can mature before season end")
	return _text("警告：本季来不及成熟", "Warning: will not mature this season")

func _get_nearby_dropped_item_cell(foot_cell: Vector2i, target_cell: Vector2i) -> Vector2i:
	for cell in [foot_cell, target_cell]:
		if farm_ground.has_dropped_item(cell):
			return cell
	return Vector2i(-9999, -9999)

func _get_nearby_mine_dropped_item_cell(foot_cell: Vector2i, target_cell: Vector2i) -> Vector2i:
	for cell in [foot_cell, target_cell]:
		if _has_mine_dropped_item(cell):
			return cell
	return Vector2i(-9999, -9999)

func _get_selected_tool_prompt(target_cell: Vector2i) -> String:
	if farm_ground.is_withered_crop(target_cell):
		return _text("清理枯萎作物", "Clear withered crop") if selected_hotbar_index == 6 else _text("需要镰刀清理", "Needs scythe")

	if farm_ground.has_method("has_pasture_grass") and farm_ground.has_pasture_grass(target_cell):
		return _text("割牧草", "Cut grass") if selected_hotbar_index == 6 else _text("牧草：动物放牧时可吃", "Grass: animals can graze here")

	if farm_ground.has_placed_item(target_cell):
		var placed_item_id := farm_ground.get_placed_item_id(target_cell)
		match selected_hotbar_index:
			4:
				return _placed_item_tool_prompt(placed_item_id, "axe")
			5:
				return _placed_item_tool_prompt(placed_item_id, "pickaxe")
			6:
				return _placed_item_tool_prompt(placed_item_id, "scythe")
			_:
				return _placed_item_required_tool_text(placed_item_id)

	match selected_hotbar_index:
		0:
			if farm_ground.has_resource_point(target_cell):
				return _resource_wrong_tool_prompt(farm_ground.get_resource_type(target_cell))
			if farm_ground.is_tillable_cell(target_cell) and not farm_ground.is_tilled_cell(target_cell):
				return _tool_action_prompt("hoe", _text("锄地", "Till soil"))
		1:
			if _selected_seed_crop_id() == PASTURE_GRASS_ID:
				if farm_ground.has_method("can_plant_pasture_grass") and farm_ground.can_plant_pasture_grass(target_cell):
					return _text("种牧草：%s x%d" % [_crop_seed_name(PASTURE_GRASS_ID), _seed_count(PASTURE_GRASS_ID)], "Plant grass: %s x%d" % [_crop_seed_name(PASTURE_GRASS_ID), _seed_count(PASTURE_GRASS_ID)])
				return _text("牧草需要空草地", "Grass starter needs open grass")
			if farm_ground.can_plant_seed(target_cell):
				var crop_id := _selected_seed_crop_id()
				if not _can_crop_grow_at_cell(crop_id, target_cell):
					return _text("%s不适合%s" % [_crop_seed_name(crop_id), _season_name(_get_season_index())], "%s not for %s" % [_crop_seed_name(crop_id), _season_name(_get_season_index())])
				var plant_text := _text("播种：%s x%d" % [_crop_seed_name(crop_id), _seed_count(crop_id)] if _seed_count(crop_id) > 0 else "%s不足" % _crop_seed_name(crop_id), "Plant: %s x%d" % [_crop_seed_name(crop_id), _seed_count(crop_id)] if _seed_count(crop_id) > 0 else "Not enough %s" % _crop_seed_name(crop_id))
				return "%s / %s" % [plant_text, _text("温室全年", "greenhouse all-year")] if _is_greenhouse_plot_cell(target_cell) else plant_text
		2:
			if farm_ground.has_crop(target_cell):
				if _is_rainy_day() and farm_ground.is_watered_cell(target_cell):
					return _text("雨天已自动浇水", "Rain already watered")
				return _tool_action_prompt("watering_can", _text("浇水" if not farm_ground.is_watered_cell(target_cell) else "已浇水", "Water" if not farm_ground.is_watered_cell(target_cell) else "Already watered"))
		3:
			if farm_ground.can_harvest_cell(target_cell):
				var crop_id := farm_ground.get_crop_id(target_cell)
				return _text("收获%s" % _crop_name(crop_id), "Harvest %s" % _crop_name(crop_id))
		4:
			return _resource_tool_prompt(target_cell, "axe")
		5:
			return _resource_tool_prompt(target_cell, "pickaxe")
		6:
			return _resource_tool_prompt(target_cell, "scythe")
	return ""

func _resource_tool_prompt(target_cell: Vector2i, tool_id: String) -> String:
	if not farm_ground.has_resource_point(target_cell):
		return ""

	var resource_type := farm_ground.get_resource_type(target_cell)
	if _required_tool_for_resource(resource_type) != tool_id:
		return _resource_wrong_tool_prompt(resource_type)
	return _tool_action_prompt(tool_id, _resource_clear_prompt(resource_type))

func _tool_action_prompt(tool_id: String, base_text: String) -> String:
	if tool_id.is_empty():
		return base_text
	var suffix := _text("Lv.%d" % _tool_level(tool_id), "Lv.%d" % _tool_level(tool_id))
	if _tool_level(tool_id) >= 3 and ["hoe", "watering_can"].has(tool_id):
		suffix = "%s %s" % [suffix, _text("前方3格", "3 tiles")]
	elif _tool_level(tool_id) >= 3:
		suffix = "%s %s" % [suffix, _text("十字范围", "cross")]
	return "%s（%s）" % [base_text, suffix]
func _resource_wrong_tool_prompt(resource_type: String) -> String:
	if resource_type.is_empty():
		return ""
	return _required_tool_text(resource_type)

func _resource_clear_prompt(resource_type: String) -> String:
	match resource_type:
		"tree":
			return _text("清理树木", "Clear tree")
		"stone":
			return _text("清理石头", "Clear stone")
		"weed":
			return _text("清理杂草", "Clear weed")
		_:
			return ""

func _placed_item_tool_prompt(item_id: String, tool_id: String) -> String:
	if item_id.is_empty():
		return ""
	if _required_tool_for_placed_item(item_id) != tool_id:
		return _placed_item_required_tool_text(item_id)
	return _text("拆除%s" % _craft_item_name(item_id), "Remove %s" % _craft_item_name(item_id))

func _toggle_pause_menu() -> void:
	if crafting_panel.visible:
		_close_crafting_panel()
		return

	if seed_shop_panel.visible:
		_close_seed_shop_panel()
		return

	if fishing_shop_panel.visible:
		_close_fishing_shop_panel()
		return

	if bulletin_board_panel.visible:
		_close_bulletin_board_panel()
		return

	if npc_dialog_panel.visible:
		_close_npc_dialog_panel()
		return

	if quest_log_panel.visible:
		_close_quest_log_panel()
		return

	if reward_summary_panel.visible:
		_close_reward_summary_panel()
		return

	if food_select_panel.visible:
		_close_food_select_panel()
		return

	if fishing_gear_panel.visible:
		_close_fishing_gear_panel()
		return

	if fish_trophy_panel.visible:
		_close_fish_trophy_panel()
		return

	if settings_panel.visible:
		_request_close_settings_panel()
		return

	if is_paused:
		_resume_game()
	else:
		_pause_game()

func _pause_game() -> void:
	is_paused = true
	settings_opened_from_pause = false
	_cancel_fishing_minigame()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	food_select_panel.close_panel()
	fishing_gear_panel.close_panel()
	fish_trophy_panel.close_panel()
	fishing_debug_stats_panel.close_panel()
	coop_panel.close_panel()
	opened_chest_cell = Vector2i(-9999, -9999)
	pause_menu.open_menu()
	inventory_panel.visible = false
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_hud()

func _resume_game() -> void:
	is_paused = false
	settings_opened_from_pause = false
	_cancel_fishing_minigame()
	pause_menu.close_menu()
	settings_panel.close_panel()
	crafting_panel.close_panel()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	food_select_panel.close_panel()
	fishing_gear_panel.close_panel()
	fishing_debug_stats_panel.close_panel()
	coop_panel.close_panel()
	opened_chest_cell = Vector2i(-9999, -9999)
	player.set_input_enabled(true)
	_update_placement_preview()
	_update_hud()

func _try_open_crafting_panel() -> void:
	if not _is_on_farm():
		return

	var target_cell := _get_target_cell(_get_player_foot_position(), player.facing_direction)
	if not farm_ground.is_crafting_table_cell(target_cell):
		return

	_open_crafting_panel()

func _open_crafting_panel() -> void:
	recipe_panel_mode = "crafting"
	_open_recipe_panel()

func _open_kitchen_panel() -> void:
	recipe_panel_mode = "kitchen"
	_open_recipe_panel()

func _open_recipe_panel() -> void:
	is_paused = true
	inventory_panel.visible = false
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	food_select_panel.close_panel()
	fishing_gear_panel.close_panel()
	fish_trophy_panel.close_panel()
	fishing_debug_stats_panel.close_panel()
	coop_panel.close_panel()
	opened_chest_cell = Vector2i(-9999, -9999)
	pause_menu.close_menu()
	settings_panel.close_panel()
	farm_ground.clear_placement_preview()
	player.set_input_enabled(false)
	_update_crafting_panel()
	crafting_panel.open_panel()
	_update_hud()

func _close_crafting_panel() -> void:
	crafting_panel.close_panel()
	recipe_panel_mode = "crafting"
	is_paused = false
	player.set_input_enabled(true)
	_update_hud()

func _toggle_settings_panel(opened_from_pause := false) -> void:
	if settings_panel.visible:
		_request_close_settings_panel()
		return

	settings_opened_from_pause = opened_from_pause
	crafting_panel.close_panel()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	food_select_panel.close_panel()
	fish_trophy_panel.close_panel()
	coop_panel.close_panel()
	opened_chest_cell = Vector2i(-9999, -9999)
	farm_ground.clear_placement_preview()
	if not settings_opened_from_pause:
		pause_menu.close_menu()
		is_paused = true
	else:
		pause_menu.close_menu()
	settings_snapshot = _settings_state_snapshot()
	settings_panel.toggle_panel()
	player.set_input_enabled(false)
	_update_hud()

func _close_settings_panel(revert_changes := true) -> void:
	if revert_changes and not settings_snapshot.is_empty():
		_restore_settings_state(settings_snapshot)
	settings_panel.close_panel()
	if settings_opened_from_pause:
		is_paused = true
		pause_menu.open_menu()
		player.set_input_enabled(false)
	else:
		is_paused = false
		player.set_input_enabled(true)
	settings_opened_from_pause = false
	settings_snapshot = {}
	_update_hud()

func _request_close_settings_panel() -> void:
	if _settings_have_unsaved_changes():
		if settings_panel.has_method("show_unsaved_dialog"):
			settings_panel.show_unsaved_dialog()
		return
	_close_settings_panel(false)

func _open_settings_from_pause() -> void:
	_toggle_settings_panel(true)

func _on_settings_preference_toggled(preference_id: String) -> void:
	match preference_id:
		"language":
			language = "en" if language == "zh" else "zh"
			status_message = _text("界面语言：中文", "Interface language: English")
			_update_hud()
		"show_board_tracker":
			show_board_tracker = not show_board_tracker
			status_message = _text("公告板追踪：开", "Board tracker: on") if show_board_tracker else _text("公告板追踪：关", "Board tracker: off")
			_update_settings_panel()
			_update_hud()
		"fullscreen_enabled":
			fullscreen_enabled = not fullscreen_enabled
			status_message = _text("全屏显示：开", "Fullscreen: on") if fullscreen_enabled else _text("全屏显示：关", "Fullscreen: off")
			_apply_visual_preferences()
			_update_settings_panel()
		"vsync_enabled":
			vsync_enabled = not vsync_enabled
			status_message = _text("垂直同步：开", "VSync: on") if vsync_enabled else _text("垂直同步：关", "VSync: off")
			_apply_visual_preferences()
			_update_settings_panel()

func _on_settings_volume_changed(volume_id: String, value: int) -> void:
	var clamped_value := clampi(value, 0, 100)
	match volume_id:
		"master_volume":
			master_volume = clamped_value
		"sfx_volume":
			sfx_volume = clamped_value
		"rain_volume":
			rain_volume = clamped_value
		_:
			return
	_apply_audio_preferences()
	_update_settings_panel()

func _on_settings_visual_changed(visual_id: String, value: int) -> void:
	match visual_id:
		"rain_darkness":
			rain_darkness = clampi(value, 0, 150)
		"rain_density":
			rain_density = clampi(value, 25, 150)
		"hud_scale":
			hud_scale = clampi(value, 80, 120)
		"window_resolution_index":
			window_resolution_index = clampi(value, 0, _window_resolution_sizes().size() - 1)
		_:
			return
	_apply_visual_preferences()
	_update_settings_panel()

func _on_settings_accessibility_changed(accessibility_id: String, value: int) -> void:
	match accessibility_id:
		"font_scale":
			font_scale = clampi(value, 85, 125)
		"prompt_font_scale":
			prompt_font_scale = clampi(value, 85, 135)
		"ui_contrast":
			ui_contrast = clampi(value, 90, 140)
		"reduce_rain_motion":
			reduce_rain_motion = value > 0
		"disable_rain_darkening":
			disable_rain_darkening = value > 0
			_apply_visual_preferences()
		"prompt_mode":
			prompt_mode = clampi(value, 0, 2)
		"colorblind_mode":
			colorblind_mode = clampi(value, 0, 2)
		_:
			return
	_apply_accessibility_preferences()
	_update_settings_panel()
	_update_hud()

func _apply_settings_panel_changes() -> void:
	_save_settings()
	_save_game(false)
	status_message = _text("设置已应用", "Settings applied")
	_play_player_feedback("save", _text("设置已应用", "Settings applied"))
	_close_settings_panel(false)

func _discard_settings_panel_changes() -> void:
	_close_settings_panel(true)

func _reset_settings_panel_to_defaults() -> void:
	_restore_settings_state(_settings_default_state())
	status_message = _text("已恢复默认，点应用保存", "Defaults restored, apply to save")
	_play_player_feedback("save", _text("已恢复默认", "Defaults restored"))
	_update_hud()

func _settings_state_snapshot() -> Dictionary:
	return {
		"keycodes": _current_keycode_snapshot(),
		"preferences": _current_preference_snapshot(),
	}

func _settings_have_unsaved_changes() -> bool:
	if settings_snapshot.is_empty():
		return false
	return _settings_state_snapshot() != settings_snapshot

func _settings_default_state() -> Dictionary:
	if settings_defaults.is_empty():
		settings_defaults = {
			"keycodes": _default_keycode_snapshot(),
			"preferences": _default_preference_snapshot(),
		}
	return settings_defaults.duplicate(true)

func _default_preference_snapshot() -> Dictionary:
	return {
		"language": "zh",
		"show_board_tracker": true,
		"master_volume": 100,
		"sfx_volume": 100,
		"rain_volume": 100,
		"rain_darkness": 100,
		"rain_density": 100,
		"hud_scale": 100,
		"fullscreen_enabled": false,
		"vsync_enabled": true,
		"window_resolution_index": 1,
		"font_scale": 100,
		"prompt_font_scale": 100,
		"ui_contrast": 100,
		"reduce_rain_motion": false,
		"disable_rain_darkening": false,
		"prompt_mode": 0,
		"colorblind_mode": 0,
		"fishing_debug_overlay_enabled": false,
	}

func _current_preference_snapshot() -> Dictionary:
	return {
		"language": language,
		"show_board_tracker": show_board_tracker,
		"master_volume": master_volume,
		"sfx_volume": sfx_volume,
		"rain_volume": rain_volume,
		"rain_darkness": rain_darkness,
		"rain_density": rain_density,
		"hud_scale": hud_scale,
		"fullscreen_enabled": fullscreen_enabled,
		"vsync_enabled": vsync_enabled,
		"window_resolution_index": window_resolution_index,
		"font_scale": font_scale,
		"prompt_font_scale": prompt_font_scale,
		"ui_contrast": ui_contrast,
		"reduce_rain_motion": reduce_rain_motion,
		"disable_rain_darkening": disable_rain_darkening,
		"prompt_mode": prompt_mode,
		"colorblind_mode": colorblind_mode,
		"fishing_debug_overlay_enabled": fishing_debug_overlay_enabled,
	}

func _current_keycode_snapshot() -> Dictionary:
	var keycodes := {}
	for definition in ACTION_DEFINITIONS:
		var action := str(definition.get("action", ""))
		var first_key := _get_first_keyboard_event(action)
		if first_key == null:
			continue
		keycodes[action] = first_key.keycode
	return keycodes

func _default_keycode_snapshot() -> Dictionary:
	var current_events := {}
	for definition in ACTION_DEFINITIONS:
		var action := str(definition.get("action", ""))
		if not InputMap.has_action(action):
			continue
		current_events[action] = InputMap.action_get_events(action)

	InputMap.load_from_project_settings()

	var defaults := {}
	for definition in ACTION_DEFINITIONS:
		var action := str(definition.get("action", ""))
		if not InputMap.has_action(action):
			continue
		var first_key := _get_first_keyboard_event(action)
		if first_key != null:
			defaults[action] = first_key.keycode

	for action in current_events.keys():
		InputMap.action_erase_events(action)
		for event in current_events[action]:
			InputMap.action_add_event(action, event)
	return defaults

func _restore_settings_state(state: Dictionary) -> void:
	_apply_preference_snapshot(state.get("preferences", {}))
	_apply_keycode_snapshot(state.get("keycodes", {}))
	_apply_audio_preferences()
	_apply_visual_preferences()
	_apply_accessibility_preferences()
	_update_hotbar()
	_update_settings_panel()
	_update_hud()

func _apply_preference_snapshot(preferences: Dictionary) -> void:
	language = str(preferences.get("language", "zh"))
	show_board_tracker = bool(preferences.get("show_board_tracker", true))
	master_volume = clampi(int(preferences.get("master_volume", 100)), 0, 100)
	sfx_volume = clampi(int(preferences.get("sfx_volume", 100)), 0, 100)
	rain_volume = clampi(int(preferences.get("rain_volume", 100)), 0, 100)
	rain_darkness = clampi(int(preferences.get("rain_darkness", 100)), 0, 150)
	rain_density = clampi(int(preferences.get("rain_density", 100)), 25, 150)
	hud_scale = clampi(int(preferences.get("hud_scale", 100)), 80, 120)
	fullscreen_enabled = bool(preferences.get("fullscreen_enabled", false))
	vsync_enabled = bool(preferences.get("vsync_enabled", true))
	window_resolution_index = clampi(int(preferences.get("window_resolution_index", 1)), 0, _window_resolution_sizes().size() - 1)
	font_scale = clampi(int(preferences.get("font_scale", 100)), 85, 125)
	prompt_font_scale = clampi(int(preferences.get("prompt_font_scale", 100)), 85, 135)
	ui_contrast = clampi(int(preferences.get("ui_contrast", 100)), 90, 140)
	reduce_rain_motion = bool(preferences.get("reduce_rain_motion", false))
	disable_rain_darkening = bool(preferences.get("disable_rain_darkening", false))
	prompt_mode = clampi(int(preferences.get("prompt_mode", 0)), 0, 2)
	colorblind_mode = clampi(int(preferences.get("colorblind_mode", 0)), 0, 2)
	fishing_debug_overlay_enabled = bool(preferences.get("fishing_debug_overlay_enabled", false)) and OS.is_debug_build()
	if fishing_minigame != null and fishing_minigame.has_method("set_debug_overlay_enabled"):
		fishing_minigame.set_debug_overlay_enabled(fishing_debug_overlay_enabled)

func _apply_keycode_snapshot(keycodes: Dictionary) -> void:
	for definition in ACTION_DEFINITIONS:
		var action := str(definition.get("action", ""))
		if not InputMap.has_action(action) or not keycodes.has(action):
			continue
		var event := InputEventKey.new()
		event.keycode = int(keycodes[action])
		_replace_keyboard_events(action, event)

func _apply_audio_preferences() -> void:
	var master_scale := float(master_volume) / 100.0
	if feedback_layer != null and feedback_layer.has_method("set_volume_scale"):
		feedback_layer.set_volume_scale(master_scale * float(sfx_volume) / 100.0)
	if weather_effects != null and weather_effects.has_method("set_volume_scale"):
		weather_effects.set_volume_scale(master_scale * float(rain_volume) / 100.0)
	if outdoor_ambient_audio != null and outdoor_ambient_audio.has_method("set_volume_scale"):
		outdoor_ambient_audio.set_volume_scale(master_scale * float(rain_volume) / 100.0)

func _apply_visual_preferences() -> void:
	# 画面偏好即时应用，应用按钮会和其他设置一起写入 settings.cfg。
	if weather_effects != null and weather_effects.has_method("set_visual_preferences"):
		var darkness_scale := 0.0 if disable_rain_darkening else float(rain_darkness) / 100.0
		weather_effects.set_visual_preferences(darkness_scale, float(rain_density) / 100.0)
	if hud_layer != null:
		hud_layer.scale = Vector2.ONE * (float(hud_scale) / 100.0)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED)
		if not fullscreen_enabled:
			DisplayServer.window_set_size(_window_resolution_sizes()[window_resolution_index])
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen_enabled else DisplayServer.WINDOW_MODE_WINDOWED)

func _apply_accessibility_preferences() -> void:
	var hud_font_scale := float(font_scale) / 100.0
	var prompt_scale := float(prompt_font_scale) / 100.0
	var contrast_scale := float(ui_contrast) / 100.0
	for panel in [status_hud, inventory_panel, seed_shop_panel, fishing_shop_panel, chest_panel, bulletin_board_panel, quest_log_panel, reward_summary_panel, festival_activity_panel, festival_dev_panel, spring_petals_minigame, summer_ring_toss_minigame, autumn_sorting_minigame, winter_lantern_minigame, food_select_panel, artisan_input_panel, fishing_gear_panel, fish_trophy_panel, fishing_debug_stats_panel, coop_panel, fishing_minigame, settings_panel]:
		if panel != null and panel.has_method("set_accessibility_preferences"):
			panel.set_accessibility_preferences(hud_font_scale, contrast_scale, colorblind_mode)
	if interaction_prompt != null and interaction_prompt.has_method("set_accessibility_preferences"):
		interaction_prompt.set_accessibility_preferences(prompt_scale, prompt_mode == 1, contrast_scale, colorblind_mode)
	if weather_effects != null and weather_effects.has_method("set_accessibility_preferences"):
		weather_effects.set_accessibility_preferences(reduce_rain_motion)

func _window_resolution_sizes() -> Array[Vector2i]:
	return [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]

func _on_pause_save_requested() -> void:
	_save_game()

func _on_pause_load_requested() -> void:
	_load_game()

func _return_to_title_screen() -> void:
	_cancel_fishing_minigame()
	_save_game(false)
	farm_ground.clear_placement_preview()
	crafting_panel.close_panel()
	chest_panel.close_panel()
	seed_shop_panel.close_panel()
	fishing_shop_panel.close_panel()
	bulletin_board_panel.close_panel()
	npc_dialog_panel.close_panel()
	quest_log_panel.close_panel()
	reward_summary_panel.close_panel()
	food_select_panel.close_panel()
	coop_panel.close_panel()
	settings_panel.close_panel()
	pause_menu.close_menu()
	get_tree().change_scene_to_file(TITLE_SCENE)

func _should_auto_load_from_title() -> bool:
	var should_load := bool(get_tree().get_meta("load_save_on_start", false))
	if should_load:
		get_tree().set_meta("load_save_on_start", false)
	return should_load

func _get_active_save_slot() -> int:
	return clampi(int(get_tree().get_meta("active_save_slot", 1)), 1, SAVE_SLOT_COUNT)

func _save_path_for_slot(slot: int) -> String:
	return SAVE_PATH_TEMPLATE % clampi(slot, 1, SAVE_SLOT_COUNT)

func _get_existing_save_path(slot: int) -> String:
	var path := _save_path_for_slot(slot)
	if FileAccess.file_exists(path):
		return path
	if slot == 1 and FileAccess.file_exists(LEGACY_SAVE_PATH):
		return LEGACY_SAVE_PATH
	return ""

# 改键只替换键盘事件，鼠标备用操作会保留。
func _apply_keybind(action: String, source_event: InputEventKey) -> void:
	if action.is_empty() or not InputMap.has_action(action):
		return

	var keycode := source_event.keycode
	if keycode == KEY_NONE:
		keycode = source_event.physical_keycode
	if keycode == KEY_NONE:
		return

	var new_event := InputEventKey.new()
	new_event.keycode = keycode
	_replace_keyboard_events(action, new_event)
	_update_hotbar()
	_update_settings_panel()

func _replace_keyboard_events(action: String, new_event: InputEventKey) -> void:
	var old_events := InputMap.action_get_events(action)
	InputMap.action_erase_events(action)
	for old_event in old_events:
		if old_event is InputEventKey:
			continue
		InputMap.action_add_event(action, old_event)
	InputMap.action_add_event(action, new_event)

func _load_settings() -> void:
	var loaded := false
	if FileAccess.file_exists(SETTINGS_PATH):
		var config := ConfigFile.new()
		var load_error := config.load(SETTINGS_PATH)
		if load_error == OK:
			_apply_preference_snapshot(_read_preferences_from_config(config))
			_apply_keycode_snapshot(_read_keycodes_from_config(config))
			if _settings_config_needs_migration(config):
				_save_settings()
				settings_load_notice = _text("设置文件已补齐缺失项", "Settings file repaired")
			loaded = true
		else:
			var default_state := _settings_default_state()
			_apply_preference_snapshot(default_state.get("preferences", {}))
			_apply_keycode_snapshot(default_state.get("keycodes", {}))
			_save_settings()
			settings_load_notice = _text("设置文件无效，已恢复默认值", "Settings file was invalid; defaults restored")
			loaded = true

	if loaded:
		return

	var legacy_settings := _load_legacy_settings()
	if legacy_settings.is_empty():
		return

	# 首次升级时读取旧 JSON，并立即写入新的 settings.cfg。
	_apply_preference_snapshot(legacy_settings.get("preferences", {}))
	_apply_keycode_snapshot(legacy_settings.get("keycodes", {}))
	_save_settings()
	settings_load_notice = _text("旧设置已迁移到 settings.cfg", "Old settings migrated to settings.cfg")

func _show_settings_load_notice() -> void:
	if settings_load_notice.is_empty():
		return
	status_message = settings_load_notice
	_play_player_feedback("save", settings_load_notice)
	settings_load_notice = ""
	_update_hud()

# 读取语言偏好，设置独立保存在用户目录。
func _load_language_preference() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return

	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return

	language = str(config.get_value("preferences", "language", language))

func _save_settings() -> void:
	var config := ConfigFile.new()
	var keycodes := _current_keycode_snapshot()
	var preferences := _current_preference_snapshot()
	config.set_value("meta", "settings_version", SETTINGS_VERSION)
	for action in keycodes.keys():
		config.set_value("keybinds", str(action), int(keycodes[action]))
	for preference_id in preferences.keys():
		config.set_value("preferences", str(preference_id), preferences[preference_id])
	config.save(SETTINGS_PATH)

func _read_preferences_from_config(config: ConfigFile) -> Dictionary:
	var preferences := _default_preference_snapshot()
	for preference_id in preferences.keys():
		preferences[preference_id] = config.get_value("preferences", str(preference_id), preferences[preference_id])
	return preferences

func _read_keycodes_from_config(config: ConfigFile) -> Dictionary:
	var keycodes: Dictionary = _settings_default_state().get("keycodes", {})
	for definition in ACTION_DEFINITIONS:
		var action := str(definition.get("action", ""))
		var keycode := int(config.get_value("keybinds", action, keycodes.get(action, KEY_NONE)))
		if keycode != KEY_NONE:
			keycodes[action] = keycode
	return keycodes

func _settings_config_needs_migration(config: ConfigFile) -> bool:
	var saved_version := int(config.get_value("meta", "settings_version", 0))
	if saved_version < SETTINGS_VERSION:
		return true
	for preference_id in _default_preference_snapshot().keys():
		if not config.has_section_key("preferences", str(preference_id)):
			return true
	for definition in ACTION_DEFINITIONS:
		var action := str(definition.get("action", ""))
		if not config.has_section_key("keybinds", action):
			return true
	return false

func _load_legacy_settings() -> Dictionary:
	if not FileAccess.file_exists(LEGACY_KEYBIND_PATH):
		return {}

	var file := FileAccess.open(LEGACY_KEYBIND_PATH, FileAccess.READ)
	if file == null:
		return {}

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}

	return parsed as Dictionary

func _get_action_key_labels() -> Dictionary:
	var result := {}
	for definition in ACTION_DEFINITIONS:
		var action := str(definition.get("action", ""))
		result[action] = _get_action_key_label(action)
	return result

func _get_action_key_label(action: String) -> String:
	if not InputMap.has_action(action):
		return ""

	var labels: Array[String] = []
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var key_event := event as InputEventKey
			var keycode := key_event.keycode if key_event.keycode != KEY_NONE else key_event.physical_keycode
			labels.append(OS.get_keycode_string(keycode))
		elif event is InputEventMouseButton:
			labels.append(_mouse_button_label((event as InputEventMouseButton).button_index))
	return " / ".join(labels)

func _get_first_keyboard_event(action: String) -> InputEventKey:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return event as InputEventKey
	return null

func _mouse_button_label(button_index: int) -> String:
	match button_index:
		MOUSE_BUTTON_LEFT:
			return _text("鼠标左键", "Left Mouse")
		MOUSE_BUTTON_RIGHT:
			return _text("鼠标右键", "Right Mouse")
		MOUSE_BUTTON_MIDDLE:
			return _text("鼠标中键", "Middle Mouse")
		_:
			return _text("鼠标 %d" % button_index, "Mouse %d" % button_index)

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en

func _text_for_language(zh: String, en: String, target_language: String) -> String:
	return zh if target_language == "zh" else en

func _play_cell_feedback(kind: String, cell: Vector2i, text: String) -> void:
	var world_position: Vector2 = town_map.cell_to_world_center(cell) + Vector2(0.0, -12.0) if _is_in_town() else farm_ground.cell_to_world_center(cell) + Vector2(0.0, -12.0)
	feedback_layer.play_feedback(kind, _world_to_screen_position(world_position), text)

func _play_mine_cell_feedback(kind: String, cell: Vector2i, text: String) -> void:
	var world_position: Vector2 = mine_map.cell_to_world_center(cell) + Vector2(0.0, -12.0)
	feedback_layer.play_feedback(kind, _world_to_screen_position(world_position), text)

func _play_player_feedback(kind: String, text: String) -> void:
	feedback_layer.play_feedback(kind, _world_to_screen_position(_get_player_foot_position() + Vector2(0.0, -60.0)), text)

func _play_location_transition(title: String, subtitle: String = "") -> void:
	if feedback_layer != null and feedback_layer.has_method("play_location_transition"):
		feedback_layer.play_location_transition(title, subtitle)

func _world_to_screen_position(world_position: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform() * world_position

func _get_player_foot_position() -> Vector2:
	if player.has_method("get_foot_world_position"):
		return player.get_foot_world_position()
	return player.global_position
