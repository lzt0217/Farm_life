extends SceneTree

# 数据回归测试会临时改写 user:// 文件，结束后恢复用户文件。
# 数据回归覆盖的是“存档和系统契约”，不是单帧画面。
# 改每日结算、经济数值、任务、设置迁移、收藏或工具写回逻辑时，应先补这里的断言再调数值。
const FARM_SCENE := preload("res://scenes/world/farm_scene.tscn")
const FishingMinigameSimulator := preload("res://scripts/tools/fishing_minigame_simulator.gd")
const PIXEL_ART_SPEC := preload("res://scripts/art/pixel_art_spec.gd")
const UI_THEME := preload("res://scripts/ui/ui_theme.gd")
const ContentCatalogService := preload("res://scripts/systems/content_catalog.gd")
const NpcScheduleEventService := preload("res://scripts/systems/npc_schedule_event_service.gd")
const ArtisanStationService := preload("res://scripts/systems/artisan_station_service.gd")
const NpcStoryEventService := preload("res://scripts/systems/npc_story_event_service.gd")
const FestivalPlaytestService := preload("res://scripts/systems/festival_playtest_service.gd")

const SAVE_SLOT_COUNT := 3
const SAVE_PATH_TEMPLATE := "user://save_slot_%d.json"
const LEGACY_SAVE_PATH := "user://savegame.json"
const SETTINGS_PATH := "user://settings.cfg"
const LEGACY_KEYBIND_PATH := "user://keybinds.json"
const FESTIVAL_MINIGAME_PLAYTEST_LOG_PATH := "user://festival_minigame_playtest_log.csv"
const BACKUP_PREFIX := "user://regression_backup_"
const FISHING_TUNING_OVERRIDE_PATH := "res://data/fishing_tuning_overrides.json"
const FISHING_TUNING_OVERRIDE_BACKUP_PATH := "res://data/fishing_tuning_overrides.regression_backup.json"
const FISHING_TUNING_HISTORY_PATH := "res://reports/economy/fishing_tuning_history.md"
const FISHING_TUNING_HISTORY_BACKUP_PATH := "res://reports/economy/fishing_tuning_history.regression_backup.md"
const FISHING_TUNING_HISTORY_DATA_PATH := "res://reports/economy/fishing_tuning_history.json"
const FISHING_TUNING_HISTORY_DATA_BACKUP_PATH := "res://reports/economy/fishing_tuning_history.regression_backup.json"

var failures: Array[String] = []
var managed_paths: Array[String] = []

func _initialize() -> void:
	for slot in range(1, SAVE_SLOT_COUNT + 1):
		managed_paths.append(SAVE_PATH_TEMPLATE % slot)
	managed_paths.append(LEGACY_SAVE_PATH)
	managed_paths.append(SETTINGS_PATH)
	managed_paths.append(LEGACY_KEYBIND_PATH)
	managed_paths.append(FESTIVAL_MINIGAME_PLAYTEST_LOG_PATH)
	call_deferred("_run")

func _run() -> void:
	_backup_user_files()
	_clear_managed_files()

	_test_content_catalog()
	_test_npc_schedule_event_service()
	await _test_settings_repair_and_migration()
	_test_pixel_art_spec()
	await _test_save_and_load_roundtrip()
	await _test_legacy_location_load_positions()
	await _test_mira_quest_completion()
	await _test_bulletin_board_lifecycle()
	await _test_schedule_pressure_rules()
	await _test_interior_location_rules()
	await _test_town_and_multi_npc_rules()
	await _test_seasonal_content()
	await _test_first_year_content_depth()
	await _test_kitchen_cooking_and_food_buff()
	await _test_quality_crops_and_food()
	await _test_farming_skill_quality()
	await _test_fishing_system()
	await _test_fishing_tuning_writeback()
	await _test_tool_upgrades()
	await _test_animal_system()
	await _test_mine_flow()

	_restore_user_files()
	if failures.is_empty():
		print("Data regression test passed.")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)

func _test_pixel_art_spec() -> void:
	_assert(PIXEL_ART_SPEC.TILE_SIZE == 32, "Regression assertion art1 failed.")
	_assert(PIXEL_ART_SPEC.PLAYER_FRAME_SIZE == Vector2i(32, 48) and PIXEL_ART_SPEC.TOOL_FRAME_SIZE == Vector2i(48, 48), "Regression assertion art2 failed.")
	_assert(PIXEL_ART_SPEC.PALETTE.has("outline") and PIXEL_ART_SPEC.PALETTE.has("grass") and PIXEL_ART_SPEC.PALETTE.has("water") and PIXEL_ART_SPEC.PALETTE.has("wood"), "Regression assertion art3 failed.")
	_assert(PIXEL_ART_SPEC.color("accent_gold") == Color("f1d86a"), "Regression assertion art4 failed.")
	_assert(PIXEL_ART_SPEC.OUTLINE_PX == 1 and PIXEL_ART_SPEC.LARGE_OBJECT_OUTLINE_PX == 2 and PIXEL_ART_SPEC.SHADOW_OFFSET == Vector2i(2, 3), "Regression assertion art5 failed.")
	_assert(PIXEL_ART_SPEC.scale_rule("building_medium") == Vector2i(5, 4) and PIXEL_ART_SPEC.proportion_rule("door_width_px") == Vector2i(26, 36), "Regression assertion art6 failed.")
	_assert(PIXEL_ART_SPEC.SATURATION_BACKGROUND.x < PIXEL_ART_SPEC.SATURATION_INTERACTIVE.x and PIXEL_ART_SPEC.HIGHLIGHT_AREA_MAX_RATIO <= 0.25, "Regression assertion art7 failed.")
	_assert(Vector2i(PIXEL_ART_SPEC.atlas_rule("farm_tiles").get("tile_size", Vector2i.ZERO)) == Vector2i(32, 32) and Vector2i(PIXEL_ART_SPEC.atlas_rule("outdoor_tiles").get("atlas_size", Vector2i.ZERO)) == Vector2i(80, 1), "Regression assertion art8 failed.")
	_assert(PIXEL_ART_SPEC.animation_fps("player_walk_fps") == 6.0 and PIXEL_ART_SPEC.animation_fps("crop_sway_fps") == 4.0, "Regression assertion art9 failed.")
	var player_atlas := Image.load_from_file(ProjectSettings.globalize_path(str(PIXEL_ART_SPEC.atlas_rule("player").get("path", ""))))
	_assert(player_atlas != null and player_atlas.get_size() == Vector2i(96, 192), "Regression assertion art10 failed.")
	var animal_atlas := Image.load_from_file(ProjectSettings.globalize_path(str(PIXEL_ART_SPEC.atlas_rule("animals").get("path", ""))))
	var crop_atlas := Image.load_from_file(ProjectSettings.globalize_path(str(PIXEL_ART_SPEC.atlas_rule("crops").get("path", ""))))
	_assert(animal_atlas != null and animal_atlas.get_size() == Vector2i(192, 240) and crop_atlas != null and crop_atlas.get_size() == Vector2i(128, 928), "Regression assertion art11 failed.")

func _test_content_catalog() -> void:
	var catalog := ContentCatalogService.load_catalog()
	_assert(bool(catalog.get("ok", false)), "Regression assertion content1 failed: %s" % str(catalog.get("errors", [])))
	_assert((catalog.get("crops", {}) as Dictionary).size() == 7, "Regression assertion content2 failed.")
	_assert((catalog.get("fish", {}) as Dictionary).size() == 33, "Regression assertion content3 failed.")
	_assert((catalog.get("npcs", {}) as Dictionary).size() == 5 and (catalog.get("npc_relation_events", {}) as Dictionary).size() == 25, "Regression assertion content4 failed.")
	_assert((catalog.get("festivals", []) as Array).size() == 4 and (catalog.get("cooking_recipes", []) as Array).size() == 10, "Regression assertion content5 failed.")
	_assert((catalog.get("quests", []) as Array).size() == 6 and (catalog.get("board_quest_templates", []) as Array).size() == 30 and (catalog.get("crafting_recipes", []) as Array).size() == 11, "Regression assertion content5a failed.")
	_assert((catalog.get("artisan_stations", {}) as Dictionary).size() == 4, "Regression assertion content5b failed.")
	_assert((catalog.get("npc_group_events", []) as Array).size() == 5, "Regression assertion content5c failed.")
	var crops: Dictionary = catalog.get("crops", {})
	var fish: Dictionary = catalog.get("fish", {})
	var events: Dictionary = catalog.get("npc_relation_events", {})
	_assert(int((crops.get("starfruit", {}) as Dictionary).get("sell_price", 0)) == 260, "Regression assertion content6 failed.")
	_assert(bool((fish.get("fish_thunder_king", {}) as Dictionary).get("legendary", false)), "Regression assertion content7 failed.")
	_assert(str((events.get("finn_10", {}) as Dictionary).get("portrait_event", "")) == "tide_notes", "Regression assertion content8 failed.")

func _test_npc_schedule_event_service() -> void:
	var context := {
		"minutes": 12 * 60,
		"rainy": false,
		"season_index": 0,
		"day_in_season": 3,
		"has_festival": false,
		"birthday": false,
		"hall_milestone": 0,
		"locations": {"farm": "farm", "town": "town", "forest": "forest", "beach": "beach"},
		"cells": {"forest_stump": Vector2i(20, 10), "forest_old_trail": Vector2i(30, 8), "beach_tidepool": Vector2i(12, 14)},
	}
	_assert(NpcScheduleEventService.is_outdoor_visit_day("lina", context), "Regression assertion npc_service1 failed.")
	var outdoor_schedule := NpcScheduleEventService.schedule_for_now("lina", context)
	_assert(str(outdoor_schedule.get("location", "")) == "forest" and Vector2i(outdoor_schedule.get("cell", Vector2i.ZERO)) == Vector2i(20, 10), "Regression assertion npc_service2 failed.")
	context["rainy"] = true
	var rainy_schedule := NpcScheduleEventService.schedule_for_now("lina", context)
	_assert(str(rainy_schedule.get("location", "")) == "town" and bool(rainy_schedule.get("indoors", false)), "Regression assertion npc_service3 failed.")
	context["rainy"] = false
	context["hall_milestone"] = 4
	var hall_schedule := NpcScheduleEventService.schedule_for_now("lina", context)
	_assert(Vector2i(hall_schedule.get("cell", Vector2i.ZERO)) == Vector2i(15, 10) and str(hall_schedule.get("label_en", "")).contains("old hall"), "Regression assertion npc_service4 failed.")
	context["has_festival"] = true
	context["festival"] = {"title_zh": "春芽集市", "title_en": "Spring Bud Market"}
	context["minutes"] = 18 * 60
	var festival_schedule := NpcScheduleEventService.schedule_for_now("mira", context)
	_assert(str(festival_schedule.get("label_en", "")).contains("Spring Bud Market"), "Regression assertion npc_service4a failed.")
	var catalog := ContentCatalogService.load_catalog()
	var definitions: Dictionary = catalog.get("npc_relation_events", {})
	var event := NpcScheduleEventService.available_relation_event(definitions, "finn", 50, {}, {"day": 43, "season_index": 1})
	_assert(str(event.get("id", "")) == "finn_10", "Regression assertion npc_service5 failed.")
	event = NpcScheduleEventService.available_relation_event(definitions, "finn", 50, {"finn_10": true}, {"day": 15, "season_index": 0})
	_assert(str(event.get("id", "")) == "finn_25", "Regression assertion npc_service6 failed.")
	event = NpcScheduleEventService.available_relation_event(definitions, "finn", 50, {"finn_10": true, "finn_25": true}, {"day": 43, "season_index": 1})
	_assert(str(event.get("id", "")) == "finn_50", "Regression assertion npc_service7 failed.")
	_assert(NpcScheduleEventService.available_relation_event(definitions, "finn", 50, {"finn_10": true, "finn_25": true}, {"day": 42, "season_index": 1}).is_empty(), "Regression assertion npc_service8 failed.")
	event = NpcScheduleEventService.available_relation_event(definitions, "finn", 90, {"finn_10": true, "finn_25": true, "finn_50": true}, {"day": 95, "season_index": 3})
	_assert(str(event.get("id", "")) == "finn_70", "Regression assertion npc_service9 failed.")
	event = NpcScheduleEventService.available_relation_event(definitions, "finn", 90, {"finn_10": true, "finn_25": true, "finn_50": true, "finn_70": true}, {"day": 95, "season_index": 3})
	_assert(str(event.get("id", "")) == "finn_90", "Regression assertion npc_service10 failed.")
	var artisan_definitions: Dictionary = catalog.get("artisan_stations", {})
	var artisan_states := ArtisanStationService.default_states(artisan_definitions)
	artisan_states["preserves"]["input_item"] = "inventory_turnips"
	artisan_states["preserves"]["days_remaining"] = 1
	_assert(ArtisanStationService.advance_day(artisan_states, artisan_definitions) == 1 and bool(artisan_states["preserves"].get("ready", false)), "Regression assertion artisan1 failed.")
	_assert(str(artisan_states["preserves"].get("output_item", "")) == "artisan_pickled_turnip", "Regression assertion artisan2 failed.")
	artisan_states["preserves"] = ArtisanStationService.EMPTY_STATE.duplicate(true)
	artisan_states["preserves"]["input_item"] = "inventory_strawberries"
	artisan_states["preserves"]["days_remaining"] = 2
	_assert(ArtisanStationService.advance_day(artisan_states, artisan_definitions) == 0 and int(artisan_states["preserves"].get("days_remaining", 0)) == 1, "Regression assertion artisan3 failed.")
	_assert(ArtisanStationService.advance_day(artisan_states, artisan_definitions) == 1 and str(artisan_states["preserves"].get("output_item", "")) == "artisan_strawberry_jam", "Regression assertion artisan4 failed.")
	var legacy_artisan_states := ArtisanStationService.normalize_states({"preserves": {"input_item": "", "output_item": "artisan_preserves", "ready": true}}, artisan_definitions)
	_assert(bool(legacy_artisan_states["preserves"].get("ready", false)) and ArtisanStationService.product_ids(artisan_definitions).has("artisan_goat_cheese_gold"), "Regression assertion artisan5 failed.")
	var migrated_artisan_states := ArtisanStationService.normalize_states({"preserves": {"input_item": "inventory_strawberries", "output_item": "", "ready": false}}, artisan_definitions)
	_assert(int(migrated_artisan_states["preserves"].get("days_remaining", 0)) == 2, "Regression assertion artisan5a failed.")
	var reserve_goat_recipe := ArtisanStationService.recipe_for_input(artisan_definitions["cheese_press"], "goat_milk_gold")
	_assert(str(reserve_goat_recipe.get("output_item", "")) == "artisan_goat_cheese_gold" and int(reserve_goat_recipe.get("days", 0)) == 2, "Regression assertion artisan6 failed.")
	var group_events: Array = catalog.get("npc_group_events", [])
	var group_event := NpcStoryEventService.available_group_event(group_events, {}, {"day": 20, "season_index": 0, "location": "town", "hall_bundles": 0, "relation_events": {"mira_10": true, "toma_10": true}})
	_assert(str(group_event.get("id", "")) == "square_crate_argument", "Regression assertion npc_story1 failed.")
	_assert(NpcStoryEventService.available_group_event(group_events, {"square_crate_argument": true}, {"day": 20, "season_index": 0, "location": "town", "hall_bundles": 0, "relation_events": {"mira_10": true, "toma_10": true}}).is_empty(), "Regression assertion npc_story2 failed.")

func _test_first_year_content_depth() -> void:
	var scene := await _new_scene()
	scene.current_day = 20
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 10 * 60
	scene.current_location = scene.LOCATION_TOWN
	scene.npc_seen_events = {"mira_10": true, "toma_10": true}
	scene._apply_location_state()
	_assert(scene._try_start_npc_group_event_for_current_location() and scene.is_paused and bool(scene.npc_story_scene_player.get("active")), "Regression assertion year_depth0a failed.")
	_assert(scene.npc_actors["mira"].visible and scene.npc_actors["toma"].visible and bool(scene.npc_group_events_seen.get("square_crate_argument", false)), "Regression assertion year_depth0b failed.")
	for _index in range(3):
		scene.npc_story_scene_player.advance_line()
	_assert(not scene.is_paused and not bool(scene.npc_story_scene_player.get("active")), "Regression assertion year_depth0c failed.")
	scene.game_minutes = 15 * 60
	scene.current_day = 23
	scene.current_weather = scene.WEATHER_SUNNY
	var changed_schedule: Dictionary = scene._npc_schedule_for_now("toma")
	_assert(str(changed_schedule.get("label_en", "")).contains("bridge timber") or str(changed_schedule.get("label", "")).contains("修桥木料"), "Regression assertion year_depth0d failed.")
	scene.house_level = 2
	scene.crop_counts["turnip"] = 1
	scene._sync_artisan_station_visuals()
	_assert(scene.interior_map.artisan_station_overlay != null and scene.ARTISAN_STATION_DEFINITIONS.size() == 4, "Regression assertion year_depth1 failed.")
	scene._use_artisan_station("preserves")
	_assert(scene._crop_count("turnip") == 0 and str(scene.artisan_station_states["preserves"].get("input_item", "")) == "inventory_turnips", "Regression assertion year_depth2 failed.")
	ArtisanStationService.advance_day(scene.artisan_station_states, scene.ARTISAN_STATION_DEFINITIONS)
	scene._use_artisan_station("preserves")
	_assert(scene._get_inventory_item_count("artisan_pickled_turnip") == 1 and str(scene.artisan_station_states["preserves"].get("input_item", "")).is_empty(), "Regression assertion year_depth3 failed.")
	var pickled_turnip_product := ArtisanStationService.product_definition(scene.ARTISAN_STATION_DEFINITIONS, "artisan_pickled_turnip")
	_assert(scene._sell_box_fishing_item_price("artisan_pickled_turnip") == 80 and str(pickled_turnip_product.get("name_en", "")) == "Pickled Turnip", "Regression assertion year_depth3a failed.")
	scene.current_day = 20
	scene._sync_season_visuals()
	_assert(scene.town_map.festival_visual_overlay != null and scene.town_map.festival_visual_overlay.active and scene.town_map.festival_visual_overlay.season_index == 0, "Regression assertion year_depth4 failed.")
	scene.festival_claimed_days[scene._festival_claim_key()] = true
	scene._sync_season_visuals()
	_assert(scene.town_map.festival_visual_overlay.claimed, "Regression assertion year_depth4a failed.")
	scene.current_day = 1
	scene.current_weather = scene.WEATHER_SUNNY
	var seed_count_before: int = scene._seed_count(scene._first_current_season_crop_id())
	var forest_secret: String = scene._try_claim_outdoor_secret_event(scene.LOCATION_FOREST, scene.forest_map.FOREST_BRIDGE_CELL)
	_assert(not forest_secret.is_empty() and bool(scene.outdoor_secret_events.get("forest_bridge_seed_tin", false)) and scene._seed_count(scene._first_current_season_crop_id()) == seed_count_before + 2, "Regression assertion year_depth5 failed.")
	scene.current_day = 29
	scene.game_minutes = 18 * 60
	var beach_secret: String = scene._try_claim_outdoor_secret_event(scene.LOCATION_BEACH, scene.beach_map.BEACH_TIDEPOOL_CELL)
	_assert(not beach_secret.is_empty() and bool(scene.outdoor_secret_events.get("beach_tide_marker", false)) and scene._get_inventory_item_count(scene.FISH_BAIT) == 3, "Regression assertion year_depth6 failed.")
	scene.gold = int(scene.OLD_BRIDGE_REPAIR_COST["gold"]) - 1
	scene.wood = int(scene.OLD_BRIDGE_REPAIR_COST["wood"])
	scene.stone = int(scene.OLD_BRIDGE_REPAIR_COST["stone"])
	scene._try_use_outdoor_discovery(scene.LOCATION_FOREST, scene.forest_map.FOREST_BRIDGE_REPAIR_CELL)
	_assert(not bool(scene.outdoor_secret_events.get(scene.OutdoorDiscoveryService.OLD_BRIDGE_REPAIRED, false)), "Regression assertion cave1 failed.")
	scene.gold = int(scene.OLD_BRIDGE_REPAIR_COST["gold"])
	scene._try_use_outdoor_discovery(scene.LOCATION_FOREST, scene.forest_map.FOREST_BRIDGE_REPAIR_CELL)
	_assert(scene.gold == 0 and scene.wood == 0 and scene.stone == 0 and scene.forest_map.is_old_bridge_repaired(), "Regression assertion cave2 failed.")
	_assert(scene.forest_map.cave_entrance_side(scene.forest_map.FOREST_BRIDGE_CAVE_ENTRANCE_CELL) == "bridge", "Regression assertion cave3 failed.")
	scene._enter_forest_cave("bridge")
	_assert(scene.current_location == scene.LOCATION_FOREST_CAVE and scene.forest_cave_map.visible, "Regression assertion cave4 failed.")
	var cave_sample_template: Dictionary = scene._board_quest_template_by_id("cave_rain_mushroom_sample")
	_assert(not scene._is_board_quest_template_available(cave_sample_template), "Regression assertion cave4link1 failed.")
	var orin_friendship_before: int = scene._npc_friendship("orin")
	scene._handle_forest_cave_npc_discovery("orin")
	_assert(scene._npc_friendship("orin") == orin_friendship_before, "Regression assertion cave4link2 failed.")
	scene._try_use_forest_cave_cell(scene.forest_cave_map.MURAL_CELL)
	scene._handle_forest_cave_npc_discovery("orin")
	scene._handle_forest_cave_npc_discovery("orin")
	_assert(bool(scene.outdoor_secret_events.get(scene.OutdoorDiscoveryService.FOREST_CAVE_ORIN_BRIEFED, false)) and scene._npc_friendship("orin") == orin_friendship_before + 4, "Regression assertion cave4link3 failed.")
	var orin_mural_dialogue: String = scene._forest_cave_npc_dialogue_text("orin")
	_assert(not orin_mural_dialogue.is_empty() and scene._forest_cave_npc_dialogue_text("orin").is_empty(), "Regression assertion cave4link3a failed.")
	scene.tool_levels["pickaxe"] = 1
	scene._try_use_forest_cave_cell(scene.forest_cave_map.CRACKED_WALL_CELL)
	_assert(not scene.forest_cave_map.is_alcove_unlocked(), "Regression assertion cave4a failed.")
	scene.tool_levels["pickaxe"] = 2
	scene.stamina = scene.MAX_STAMINA
	var crack_stamina_before: int = int(scene.stamina)
	scene._try_use_forest_cave_cell(scene.forest_cave_map.CRACKED_WALL_CELL)
	_assert(scene.forest_cave_map.is_alcove_unlocked() and scene.stamina < crack_stamina_before, "Regression assertion cave4b failed.")
	var cave_commission_days := 0
	var cave_commission_templates := {}
	for commission_day in range(1, 29):
		scene.current_day = commission_day
		var commission_template: Dictionary = scene._cave_board_template_for_today(commission_day)
		if commission_template.is_empty():
			continue
		cave_commission_days += 1
		cave_commission_templates[str(commission_template.get("id", ""))] = true
	_assert(cave_commission_days == 4 and not cave_commission_templates.is_empty(), "Regression assertion cave4link4 failed.")
	scene.current_day = 4
	scene.current_weather = scene.WEATHER_SUNNY
	_assert(scene._is_board_quest_template_available(cave_sample_template) and not cave_sample_template.has("weather"), "Regression assertion cave4link5 failed.")
	scene._refresh_daily_board_quest()
	_assert(_board_options_have_cave_commission(scene.board_quest_options) and _board_cave_commission_count(scene.board_quest_options) == 1, "Regression assertion cave4link6 failed.")
	var cave_sample_quest: Dictionary = scene._generate_board_quest_from_template(scene.current_day, cave_sample_template, 0)
	_assert(str(cave_sample_quest.get("giver", "")) == "lina", "Regression assertion cave4link7 failed.")
	var cave_sample_options: Array[Dictionary] = [cave_sample_quest]
	scene.board_quest_options = cave_sample_options
	scene.board_selected_quest_id = ""
	scene.board_quest_completed = false
	scene.board_quest = {}
	scene._add_inventory_item("rain_mushroom", 1)
	var lina_friendship_before: int = scene._npc_friendship("lina")
	scene._on_bulletin_board_quest_selected(str(cave_sample_quest.get("id", "")))
	scene._on_bulletin_board_submit_requested()
	_assert(scene._npc_friendship("lina") == lina_friendship_before + 5 and bool(scene.outdoor_secret_events.get(scene.OutdoorDiscoveryService.FOREST_CAVE_LINA_SAMPLE_COMPLETED, false)), "Regression assertion cave4link8 failed.")
	_assert(not scene.quest_history.is_empty() and str(scene.quest_history[0].get("reward_en", "")).contains("Lina friendship"), "Regression assertion cave4link8a failed.")
	scene._save_game(false)
	scene.outdoor_secret_events.erase(scene.OutdoorDiscoveryService.FOREST_CAVE_ORIN_BRIEFED)
	scene.outdoor_secret_events.erase(scene.OutdoorDiscoveryService.FOREST_CAVE_LINA_SAMPLE_COMPLETED)
	scene._load_game()
	_assert(bool(scene.outdoor_secret_events.get(scene.OutdoorDiscoveryService.FOREST_CAVE_ORIN_BRIEFED, false)) and bool(scene.outdoor_secret_events.get(scene.OutdoorDiscoveryService.FOREST_CAVE_LINA_SAMPLE_COMPLETED, false)), "Regression assertion cave4link9 failed.")
	var cave_forage_days := 0
	var cave_forage_day := 0
	var cave_forage_item := ""
	for sample_day in range(1, 29):
		var sample_item: String = scene.OutdoorDiscoveryService.cave_forage_item(scene.outdoor_secret_events, sample_day, 0, false)
		if sample_item.is_empty():
			continue
		cave_forage_days += 1
		if cave_forage_day == 0:
			cave_forage_day = sample_day
			cave_forage_item = sample_item
	_assert(cave_forage_days > 0 and cave_forage_days < 15, "Regression assertion cave4c failed.")
	scene.current_day = cave_forage_day
	scene.forest_cave_map.set_discovery_state({"hidden_grove_unlocked": false, "cave_alcove_unlocked": true, "cave_flooded": false, "cave_forage_item": cave_forage_item})
	var cave_forage_before: int = scene._get_inventory_item_count(cave_forage_item)
	scene._try_use_forest_cave_cell(scene.forest_cave_map.SECRET_FORAGE_CELL)
	_assert(scene._get_inventory_item_count(cave_forage_item) == cave_forage_before + 1 and bool(scene.outdoor_secret_events.get(scene.OutdoorDiscoveryService.cave_forage_claim_key(cave_forage_day), false)), "Regression assertion cave4d failed.")
	scene.forest_cave_map.set_discovery_state({"hidden_grove_unlocked": false, "cave_alcove_unlocked": true, "cave_flooded": true, "cave_forage_item": ""})
	_assert(scene.forest_cave_map.is_flooded() and scene.forest_cave_map.water_cells().has(Vector2i(9, 7)) and not scene.forest_cave_map.is_walkable_cell(Vector2i(9, 7)), "Regression assertion cave4e failed.")
	scene._sync_outdoor_discovery_visuals()
	var cave_copper_before: int = scene.copper_ore
	var cave_iron_before: int = scene.iron_ore
	var cave_gold_before: int = scene.gold
	scene._try_use_forest_cave_cell(scene.forest_cave_map.CACHE_CELL)
	_assert(scene.copper_ore == cave_copper_before + 2 and scene.iron_ore == cave_iron_before + 1 and scene.gold == cave_gold_before + 90 and scene.forest_cave_map.is_cache_claimed(), "Regression assertion cave5 failed.")
	scene._try_use_forest_cave_cell(scene.forest_cave_map.CACHE_CELL)
	_assert(scene.copper_ore == cave_copper_before + 2 and scene.iron_ore == cave_iron_before + 1, "Regression assertion cave6 failed.")
	scene.tool_levels["axe"] = 1
	scene._try_use_forest_cave_cell(scene.forest_cave_map.GROVE_EXIT_CELL)
	_assert(not scene.forest_cave_map.is_grove_exit_unlocked() and scene.current_location == scene.LOCATION_FOREST_CAVE, "Regression assertion cave7 failed.")
	scene.tool_levels["axe"] = 2
	scene._try_use_forest_cave_cell(scene.forest_cave_map.GROVE_EXIT_CELL)
	_assert(scene.forest_cave_map.is_grove_exit_unlocked(), "Regression assertion cave8 failed.")
	scene._try_use_forest_cave_cell(scene.forest_cave_map.GROVE_EXIT_CELL)
	_assert(scene.current_location == scene.LOCATION_FOREST, "Regression assertion cave9 failed.")
	scene._enter_forest_cave("grove")
	scene._try_use_forest_cave_cell(scene.forest_cave_map.BRIDGE_EXIT_CELL)
	_assert(scene.current_location == scene.LOCATION_FOREST, "Regression assertion cave10 failed.")
	scene.outdoor_secret_events.erase(scene.OutdoorDiscoveryService.HIDDEN_GROVE_UNLOCKED)
	scene._sync_outdoor_discovery_visuals()
	scene.tool_levels["axe"] = 1
	scene._sync_outdoor_discovery_visuals()
	_assert(not scene.forest_map.is_hidden_grove_unlocked(), "Regression assertion discovery1 failed.")
	scene._try_use_outdoor_discovery(scene.LOCATION_FOREST, scene.forest_map.FOREST_HIDDEN_GROVE_GATE_CELL)
	_assert(not bool(scene.outdoor_secret_events.get(scene.OutdoorDiscoveryService.HIDDEN_GROVE_UNLOCKED, false)), "Regression assertion discovery2 failed.")
	scene.tool_levels["axe"] = 2
	scene._try_use_outdoor_discovery(scene.LOCATION_FOREST, scene.forest_map.FOREST_HIDDEN_GROVE_GATE_CELL)
	_assert(scene.forest_map.is_hidden_grove_unlocked(), "Regression assertion discovery3 failed.")
	var grove_gem_before: int = scene.gemstone
	var grove_gold_before: int = scene.gold
	scene._try_use_outdoor_discovery(scene.LOCATION_FOREST, scene.forest_map.FOREST_HIDDEN_GROVE_CHEST_CELL)
	_assert(scene.gemstone == grove_gem_before + 1 and scene.gold == grove_gold_before + 60 and scene.forest_map.is_hidden_grove_chest_claimed(), "Regression assertion discovery4 failed.")
	scene._try_use_outdoor_discovery(scene.LOCATION_FOREST, scene.forest_map.FOREST_HIDDEN_GROVE_CHEST_CELL)
	_assert(scene.gemstone == grove_gem_before + 1 and scene.gold == grove_gold_before + 60, "Regression assertion discovery5 failed.")
	scene.current_day = 5
	scene.current_weather = scene.WEATHER_RAIN
	scene._sync_outdoor_discovery_visuals()
	_assert(scene.forest_map.is_weather_discovery_active(), "Regression assertion discovery6 failed.")
	var storm_wood_before: int = scene.wood
	scene._try_use_outdoor_discovery(scene.LOCATION_FOREST, scene.forest_map.FOREST_WEATHER_EVENT_CELL)
	_assert(scene.wood == storm_wood_before + 4 and not scene.forest_map.is_weather_discovery_active(), "Regression assertion discovery7 failed.")
	scene.current_day = 7
	scene.current_weather = scene.WEATHER_RAIN
	scene._sync_outdoor_discovery_visuals()
	var storm_stone_before: int = scene.stone
	var storm_gold_before: int = scene.gold
	_assert(scene.beach_map.is_weather_discovery_active(), "Regression assertion discovery7b failed.")
	scene._try_use_outdoor_discovery(scene.LOCATION_BEACH, scene.beach_map.BEACH_WEATHER_EVENT_CELL)
	_assert(scene.stone == storm_stone_before + 2 and scene.gold == storm_gold_before + 35 and not scene.beach_map.is_weather_discovery_active(), "Regression assertion discovery7c failed.")
	scene.current_weather = scene.WEATHER_SUNNY
	scene._sync_outdoor_discovery_visuals()
	_assert(scene.forest_map.is_rare_visitor_active(), "Regression assertion discovery8 failed.")
	scene._try_use_outdoor_discovery(scene.LOCATION_FOREST, scene.forest_map.FOREST_RARE_VISITOR_CELL)
	_assert(bool(scene.outdoor_secret_events.get(scene.OutdoorDiscoveryService.TRAVELING_CARTOGRAPHER_MET, false)), "Regression assertion discovery9 failed.")
	scene.artisan_station_states["cheese_press"] = {"input_item": "milk", "output_item": "", "ready": false}
	scene._enter_forest_cave("bridge")
	scene._save_game(false)
	scene.artisan_station_states.clear()
	scene.outdoor_secret_events.clear()
	scene._load_game()
	_assert(scene.current_location == scene.LOCATION_FOREST_CAVE and scene.forest_cave_map.visible and str(scene.artisan_station_states["cheese_press"].get("input_item", "")) == "milk" and bool(scene.outdoor_secret_events.get(scene.OutdoorDiscoveryService.HIDDEN_GROVE_CHEST_CLAIMED, false)) and bool(scene.outdoor_secret_events.get(scene.OutdoorDiscoveryService.OLD_BRIDGE_REPAIRED, false)) and bool(scene.outdoor_secret_events.get(scene.OutdoorDiscoveryService.FOREST_CAVE_CACHE_CLAIMED, false)) and bool(scene.outdoor_secret_events.get(scene.OutdoorDiscoveryService.FOREST_CAVE_ALCOVE_UNLOCKED, false)) and bool(scene.outdoor_secret_events.get(scene.OutdoorDiscoveryService.cave_forage_claim_key(cave_forage_day), false)), "Regression assertion year_depth7 failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _backup_user_files() -> void:
	for path in managed_paths:
		var backup_path := _backup_path(path)
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
		if FileAccess.file_exists(path):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(backup_path))

func _restore_user_files() -> void:
	for path in managed_paths:
		var backup_path := _backup_path(path)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		if FileAccess.file_exists(backup_path):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(backup_path), ProjectSettings.globalize_path(path))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))

func _clear_managed_files() -> void:
	for path in managed_paths:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _backup_path(path: String) -> String:
	return "%s%s" % [BACKUP_PREFIX, path.replace("user://", "").replace("/", "_")]

func _new_scene() -> Node:
	get_root().set_meta("active_save_slot", 1)
	get_root().set_meta("load_save_on_start", false)
	var scene := FARM_SCENE.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	return scene

func _free_scene(scene: Node) -> void:
	scene.queue_free()
	await process_frame

func _assert(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _loot_weight_for_item(table: Array[Dictionary], item_id: String) -> int:
	for entry in table:
		if str(entry.get("item", "")) == item_id:
			return int(entry.get("weight", 0))
	return 0

func _test_settings_repair_and_migration() -> void:
	_clear_managed_files()
	_write_text(SETTINGS_PATH, "[preferences\nlanguage=en")
	var damaged_scene := await _new_scene()
	_assert(FileAccess.file_exists(SETTINGS_PATH), "Regression assertion 1 failed.")
	var repaired_config := ConfigFile.new()
	_assert(repaired_config.load(SETTINGS_PATH) == OK, "Regression assertion 2 failed.")
	_assert(int(repaired_config.get_value("meta", "settings_version", 0)) == damaged_scene.SETTINGS_VERSION, "Regression assertion 3 failed.")
	await _free_scene(damaged_scene)

	_clear_managed_files()
	var partial_config := ConfigFile.new()
	partial_config.set_value("meta", "settings_version", 0)
	partial_config.set_value("preferences", "language", "en")
	partial_config.set_value("keybinds", "move_up", KEY_W)
	partial_config.save(SETTINGS_PATH)
	var migrated_scene := await _new_scene()
	_assert(str(migrated_scene.status_message).contains("补齐") or str(migrated_scene.status_message).contains("repaired"), "Regression assertion 4 failed.")
	var migrated_config := ConfigFile.new()
	_assert(migrated_config.load(SETTINGS_PATH) == OK, "Regression assertion 5 failed.")
	_assert(migrated_config.has_section_key("preferences", "ui_contrast"), "Regression assertion 6 failed.")
	_assert(migrated_config.has_section_key("keybinds", "eat_food"), "Regression assertion 7 failed.")
	_assert(migrated_config.has_section_key("keybinds", "toggle_settings"), "Regression assertion 8 failed.")
	await _free_scene(migrated_scene)
	_clear_managed_files()

func _test_save_and_load_roundtrip() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.active_save_slot = 2
	scene.language = "en"
	scene.current_day = 17
	scene.game_minutes = 13 * 60 + 40
	scene.gold = 1234
	scene.stamina = 42
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 2
	scene.wood = 21
	scene.stone = 9
	scene.fiber = 7
	scene.seed_counts = {"turnip": 3, "potato": 4, "strawberry": 5}
	scene.crop_counts = {"turnip": 6, "potato": 2, "strawberry": 1}
	scene.sell_box_crops = {"turnip": 1, "potato": 2, "strawberry": 3}
	scene.crafted_items = {"wood_fence": 4, "simple_chest": 1, scene.FISH_BAIT: 2, scene.FISH_BAIT_ADVANCED: 2, scene.CRAB_POT_ITEM_ID: 2, scene.REINFORCED_CRAB_POT_ITEM_ID: 1}
	var crab_pot_cell := Vector2i(32, 15)
	var reinforced_crab_pot_cell := Vector2i(32, 16)
	_assert(scene.farm_ground.place_crafted_item(scene.CRAB_POT_ITEM_ID, crab_pot_cell), "Regression assertion 8a failed.")
	scene.farm_ground.set_crab_pot_state(crab_pot_cell, {"baited": true, "bait_id": scene.FISH_BAIT_ADVANCED, "ready_item": "", "ready_amount": 0})
	_assert(scene.farm_ground.place_crafted_item(scene.REINFORCED_CRAB_POT_ITEM_ID, reinforced_crab_pot_cell), "Regression assertion 8a1 failed.")
	scene.farm_ground.set_crab_pot_state(reinforced_crab_pot_cell, {"baited": true, "bait_id": scene.FISH_BAIT, "ready_item": "", "ready_amount": 0})
	scene.current_location = scene.LOCATION_TOWN
	var town_river_crab_pot_cell: Vector2i = scene.town_map.RIVER_RECT.position
	var town_beach_crab_pot_cell: Vector2i = scene.town_map.BEACH_RECT.position
	var town_reinforced_crab_pot_cell: Vector2i = scene.town_map.RIVER_RECT.position + Vector2i(0, 1)
	_assert(scene.town_map.place_crab_pot(town_river_crab_pot_cell), "Regression assertion 8b failed.")
	scene.town_map.set_crab_pot_state(town_river_crab_pot_cell, {"baited": true, "bait_id": scene.FISH_BAIT_ADVANCED, "ready_item": "", "ready_amount": 0})
	_assert(scene.town_map.place_crab_pot(town_beach_crab_pot_cell), "Regression assertion 8c failed.")
	scene.town_map.set_crab_pot_state(town_beach_crab_pot_cell, {"baited": true, "bait_id": scene.FISH_BAIT, "ready_item": "", "ready_amount": 0})
	_assert(scene.town_map.place_crab_pot(town_reinforced_crab_pot_cell, scene.REINFORCED_CRAB_POT_ITEM_ID), "Regression assertion 8c1 failed.")
	scene.town_map.set_crab_pot_state(town_reinforced_crab_pot_cell, {"baited": true, "bait_id": scene.FISH_BAIT, "ready_item": "", "ready_amount": 0})
	scene.current_location = scene.LOCATION_FARM
	scene.daily_stamina_discount = 2
	scene.food_buff_message = "Today stamina costs -2"
	scene.completed_quests = {"mira_turnip_delivery": true}
	scene.quest_history.clear()
	scene.quest_history.append({"id": "history_demo", "type": "mira", "title_zh": "测试", "title_en": "Test", "giver_zh": "米拉", "giver_en": "Mira", "day": 16, "reward_zh": "奖励", "reward_en": "Reward", "status_zh": "已完成", "status_en": "Completed"})
	scene._refresh_daily_board_quest()
	var selected_id := str(scene.board_quest_options[0].get("id", ""))
	scene._on_bulletin_board_quest_selected(selected_id)
	scene._save_game(false)

	scene.language = "zh"
	scene.current_day = 1
	scene.game_minutes = 0
	scene.gold = 0
	scene.stamina = 0
	scene.wood = 0
	scene.stone = 0
	scene.fiber = 0
	scene.seed_counts = {}
	scene.crop_counts = {}
	scene.sell_box_crops = {}
	scene.crafted_items = {}
	scene.daily_stamina_discount = 0
	scene.food_buff_message = ""
	scene.completed_quests = {}
	scene.quest_history.clear()
	scene.board_quest_options.clear()
	scene.board_selected_quest_id = ""
	scene.board_quest = {}
	scene.board_quest_day = 0
	scene._load_game()

	_assert(scene.language == "en", "Regression assertion 9 failed.")
	_assert(scene.current_day == 17, "Regression assertion 10 failed.")
	_assert(scene.game_minutes == 13 * 60 + 40, "Regression assertion 11 failed.")
	_assert(scene.gold == 1234 and scene.stamina == 42, "Regression assertion 12 failed.")
	_assert(scene.wood == 21 and scene.stone == 9 and scene.fiber == 7, "Regression assertion 13 failed.")
	_assert(scene._seed_count("strawberry") == 5 and scene._crop_count("turnip") == 6, "Regression assertion 14 failed.")
	_assert(int(scene.crafted_items.get("wood_fence", 0)) == 4, "Regression assertion 15 failed.")
	_assert(scene.farm_ground.get_placed_item_id(crab_pot_cell) == scene.CRAB_POT_ITEM_ID and bool(scene.farm_ground.get_crab_pot_state(crab_pot_cell).get("baited", false)) and str(scene.farm_ground.get_crab_pot_state(crab_pot_cell).get("bait_id", "")) == scene.FISH_BAIT_ADVANCED, "Regression assertion 15a failed.")
	_assert(scene.farm_ground.get_placed_item_id(reinforced_crab_pot_cell) == scene.REINFORCED_CRAB_POT_ITEM_ID and str(scene.farm_ground.get_crab_pot_state(reinforced_crab_pot_cell).get("pot_type", "")) == scene.CRAB_POT_TYPE_REINFORCED, "Regression assertion 15a0 failed.")
	_assert(scene.town_map.has_crab_pot(town_river_crab_pot_cell) and scene.town_map.has_crab_pot(town_beach_crab_pot_cell) and str(scene.town_map.get_crab_pot_state(town_reinforced_crab_pot_cell).get("pot_type", "")) == scene.CRAB_POT_TYPE_REINFORCED, "Regression assertion 15a1 failed.")
	scene.town_map.crab_pots.erase(town_reinforced_crab_pot_cell)
	scene.town_map._refresh_crab_pot_layer()
	_assert(scene._advance_crab_pots_day() == 4 and not str(scene.farm_ground.get_crab_pot_state(crab_pot_cell).get("ready_item", "")).is_empty(), "Regression assertion 15b failed.")
	var ready_item := str(scene.farm_ground.get_crab_pot_state(crab_pot_cell).get("ready_item", ""))
	_assert(not scene._crab_pot_morning_summary_text(1).is_empty() and scene._crab_pot_prompt_lines(crab_pot_cell).size() >= 2, "Regression assertion 15b1 failed.")
	scene.current_location = scene.LOCATION_TOWN
	_assert(not str(scene.town_map.get_crab_pot_state(town_river_crab_pot_cell).get("ready_item", "")).is_empty() and scene._crab_pot_prompt_lines(town_river_crab_pot_cell).size() >= 2, "Regression assertion 15b2 failed.")
	scene.current_location = scene.LOCATION_FARM
	var advanced_bait_before_collect: int = scene._get_inventory_item_count(scene.FISH_BAIT_ADVANCED)
	var ready_before_collect: int = scene._get_inventory_item_count(ready_item)
	scene._collect_crab_pot(crab_pot_cell, ready_item, 1, scene.FISH_BAIT_ADVANCED)
	var crab_pot_drop_found := false
	for raw_drop in scene.farm_ground.get_dropped_items().values():
		var drop_data: Dictionary = raw_drop
		if str(drop_data.get("item_id", "")) == ready_item:
			crab_pot_drop_found = true
	_assert((scene._get_inventory_item_count(ready_item) > ready_before_collect or crab_pot_drop_found) and scene._get_inventory_item_count(scene.FISH_BAIT_ADVANCED) == advanced_bait_before_collect - 1, "Regression assertion 15c failed.")
	_assert(bool(scene.farm_ground.get_crab_pot_state(crab_pot_cell).get("baited", false)), "Regression assertion 15d failed.")
	var crab_pot_valid_loot_ids: Array = scene.CRAB_POT_CATCH_ITEM_IDS.duplicate()
	crab_pot_valid_loot_ids.append(scene.FISHING_TRASH_ITEM)
	_assert(crab_pot_valid_loot_ids.has(scene._roll_crab_pot_loot(Vector2i(31, 13), scene.FISH_LOCATION_RIVER, scene.FISH_BAIT_ADVANCED)) and crab_pot_valid_loot_ids.has(scene._roll_crab_pot_loot(Vector2i(4, 17), scene.FISH_LOCATION_BEACH, scene.FISH_BAIT)), "Regression assertion 15e failed.")
	var basic_table: Array[Dictionary] = scene._crab_pot_loot_table_for(scene.FISH_LOCATION_RIVER, scene.FISH_BAIT, scene.CRAB_POT_TYPE_BASIC)
	var reinforced_table: Array[Dictionary] = scene._crab_pot_loot_table_for(scene.FISH_LOCATION_RIVER, scene.FISH_BAIT, scene.CRAB_POT_TYPE_REINFORCED)
	_assert(_loot_weight_for_item(reinforced_table, scene.FISHING_TRASH_ITEM) < _loot_weight_for_item(basic_table, scene.FISHING_TRASH_ITEM) and _loot_weight_for_item(reinforced_table, scene.CRAB_POT_RIVER_CRAB) > _loot_weight_for_item(basic_table, scene.CRAB_POT_RIVER_CRAB), "Regression assertion 15e1 failed.")
	var reset_result: Dictionary = scene._reset_collected_crab_pot(reinforced_crab_pot_cell, scene.FISH_BAIT)
	_assert(reset_result.has("retained_bait") and str(scene.farm_ground.get_crab_pot_state(reinforced_crab_pot_cell).get("pot_type", "")) == scene.CRAB_POT_TYPE_REINFORCED, "Regression assertion 15e2 failed.")
	scene.farm_ground.remove_placed_item(reinforced_crab_pot_cell)
	var batch_cell_a := Vector2i(33, 15)
	var batch_cell_b := Vector2i(34, 15)
	var batch_cell_far := Vector2i(36, 15)
	_assert(scene.farm_ground.place_crafted_item(scene.CRAB_POT_ITEM_ID, batch_cell_a), "Regression assertion 15f failed.")
	_assert(scene.farm_ground.place_crafted_item(scene.CRAB_POT_ITEM_ID, batch_cell_b), "Regression assertion 15g failed.")
	_assert(scene.farm_ground.place_crafted_item(scene.CRAB_POT_ITEM_ID, batch_cell_far), "Regression assertion 15h failed.")
	scene.farm_ground.set_crab_pot_state(batch_cell_a, {"baited": false, "bait_id": scene.FISH_BAIT, "ready_item": scene.CRAB_POT_SHRIMP, "ready_amount": 1})
	scene.farm_ground.set_crab_pot_state(batch_cell_b, {"baited": false, "bait_id": scene.FISH_BAIT, "ready_item": scene.FISHING_TRASH_ITEM, "ready_amount": 1})
	scene.farm_ground.set_crab_pot_state(batch_cell_far, {"baited": false, "bait_id": scene.FISH_BAIT, "ready_item": scene.CRAB_POT_CLAM, "ready_amount": 1})
	scene.crafted_items[scene.FISH_BAIT] = int(scene.crafted_items.get(scene.FISH_BAIT, 0)) + 3
	var shrimp_before_batch: int = scene._get_inventory_item_count(scene.CRAB_POT_SHRIMP)
	scene._collect_nearby_crab_pots(batch_cell_a)
	var batch_lines := " ".join(scene.reward_summary_panel.rewards)
	_assert(scene.reward_summary_panel.visible and str(scene.reward_summary_panel.title).contains("Crab") and batch_lines.contains("Shrimp") and batch_lines.contains("Trash"), "Regression assertion 15i failed.")
	var batch_shrimp_dropped := false
	for raw_drop in scene.farm_ground.get_dropped_items().values():
		var drop_data: Dictionary = raw_drop
		if str(drop_data.get("item_id", "")) == scene.CRAB_POT_SHRIMP:
			batch_shrimp_dropped = true
	_assert((scene._get_inventory_item_count(scene.CRAB_POT_SHRIMP) == shrimp_before_batch + 1 or batch_shrimp_dropped) and str(scene.farm_ground.get_crab_pot_state(batch_cell_a).get("ready_item", "")).is_empty() and str(scene.farm_ground.get_crab_pot_state(batch_cell_b).get("ready_item", "")).is_empty(), "Regression assertion 15j failed.")
	_assert(not str(scene.farm_ground.get_crab_pot_state(batch_cell_far).get("ready_item", "")).is_empty(), "Regression assertion 15k failed.")
	scene._close_reward_summary_panel()
	var maintenance_cell_a := Vector2i(32, 16)
	var maintenance_cell_b := Vector2i(33, 16)
	var maintenance_cell_far := Vector2i(36, 17)
	_assert(scene.farm_ground.place_crafted_item(scene.CRAB_POT_ITEM_ID, maintenance_cell_a), "Regression assertion 15l failed.")
	_assert(scene.farm_ground.place_crafted_item(scene.CRAB_POT_ITEM_ID, maintenance_cell_b), "Regression assertion 15m failed.")
	_assert(scene.farm_ground.place_crafted_item(scene.CRAB_POT_ITEM_ID, maintenance_cell_far), "Regression assertion 15n failed.")
	scene.farm_ground.set_crab_pot_state(maintenance_cell_a, {"baited": false, "bait_id": scene.FISH_BAIT, "ready_item": "", "ready_amount": 0})
	scene.farm_ground.set_crab_pot_state(maintenance_cell_b, {"baited": false, "bait_id": scene.FISH_BAIT, "ready_item": "", "ready_amount": 0})
	scene.farm_ground.set_crab_pot_state(maintenance_cell_far, {"baited": false, "bait_id": scene.FISH_BAIT, "ready_item": "", "ready_amount": 0})
	scene._add_inventory_item(scene.CRAB_POT_MAINTENANCE_KIT, 1)
	_assert(scene._use_crab_pot_maintenance_kit(maintenance_cell_a) == 2 and scene._get_inventory_item_count(scene.CRAB_POT_MAINTENANCE_KIT) == 0, "Regression assertion 15o failed.")
	_assert(bool(scene.farm_ground.get_crab_pot_state(maintenance_cell_a).get("baited", false)) and bool(scene.farm_ground.get_crab_pot_state(maintenance_cell_b).get("baited", false)) and not bool(scene.farm_ground.get_crab_pot_state(maintenance_cell_far).get("baited", false)), "Regression assertion 15p failed.")
	scene.farm_ground.set_crab_pot_state(maintenance_cell_a, {"baited": false, "bait_id": scene.FISH_BAIT, "ready_item": scene.CRAB_POT_SHRIMP, "ready_amount": 1})
	_assert((scene._crab_pot_alert_text().contains("Ready crab pots") or scene._crab_pot_alert_text().contains("成熟蟹笼")) and (scene._crab_pot_alert_text().contains("flash") or scene._crab_pot_alert_text().contains("闪光")), "Regression assertion 15q failed.")
	var ready_crab_pot_total: int = scene._ready_crab_pot_total_count()
	_assert(ready_crab_pot_total > 0 and not scene._ready_crab_pot_location_marker_text(scene.FISH_LOCATION_FARM_POND).is_empty(), "Regression assertion 15q2 failed.")
	scene.farm_ground.set_crab_pot_navigation_focus(maintenance_cell_a, scene.CRAB_POT_READY_NAV_RADIUS)
	scene.farm_ground.clear_crab_pot_navigation_focus()
	_assert(scene._crab_pot_capacity_for_location(scene.FISH_LOCATION_FARM_POND) == 8 and scene._crab_pot_count_for_location(scene.FISH_LOCATION_FARM_POND) == 7, "Regression assertion 15r failed.")
	var capacity_cell: Vector2i = Vector2i(30, 13)
	_assert(scene.farm_ground.place_crafted_item(scene.CRAB_POT_ITEM_ID, capacity_cell), "Regression assertion 15s failed.")
	_assert(scene._crab_pot_count_for_location(scene.FISH_LOCATION_FARM_POND) == 8 and not scene._can_place_crab_pot_in_capacity(Vector2i(31, 13)), "Regression assertion 15t failed.")
	var capacity_text: String = scene._crab_pot_capacity_text(scene.FISH_LOCATION_FARM_POND)
	_assert(capacity_text.contains("8/8") and scene._crab_pot_capacity_block_text(scene.FISH_LOCATION_FARM_POND).contains("8/8"), "Regression assertion 15u failed.")
	var capacity_overview: String = " ".join(scene._crab_pot_capacity_overview_lines())
	_assert(capacity_overview.contains("8/8") and capacity_overview.contains("1/10"), "Regression assertion 15u2 failed.")
	var farm_sign_lines: String = " ".join(scene._get_interaction_prompt_lines(Vector2i(29, 14)))
	_assert(farm_sign_lines.contains("8/8") and (farm_sign_lines.contains("Crab pots ready") or farm_sign_lines.contains("可收取")), "Regression assertion 15u3 failed.")
	scene._update_hud()
	_assert(int(scene.status_hud.status_data.get("ready_crab_pot_total", 0)) == scene._ready_crab_pot_total_count(), "Regression assertion 15u4 failed.")
	scene.current_location = scene.LOCATION_TOWN
	var town_capacity_extra_cell: Vector2i = scene.town_map.RIVER_RECT.position + Vector2i(0, 1)
	_assert(scene._crab_pot_count_for_location(scene.FISH_LOCATION_RIVER) == 1 and scene._can_place_crab_pot_in_capacity(town_capacity_extra_cell), "Regression assertion 15v failed.")
	scene.town_map.set_crab_pot_navigation_focus(town_capacity_extra_cell, scene.CRAB_POT_READY_NAV_RADIUS)
	scene.town_map.clear_crab_pot_navigation_focus()
	var town_sign_lines: String = " ".join(scene._get_town_prompt_lines(scene.town_map.RIVER_SIGN_CELL))
	_assert(town_sign_lines.contains("1/10"), "Regression assertion 15w failed.")
	scene.current_location = scene.LOCATION_FARM
	_assert(scene.daily_stamina_discount == 2 and str(scene.food_buff_message).contains("-2"), "Regression assertion 16 failed.")
	_assert(scene._is_quest_completed("mira_turnip_delivery"), "Regression assertion 17 failed.")
	_assert(scene.board_selected_quest_id == selected_id and not scene.board_quest.is_empty(), "Regression assertion 18 failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _test_legacy_location_load_positions() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.active_save_slot = 1
	var legacy_save := {
		"version": 1,
		"language": "zh",
		"current_location": scene.LOCATION_INTERIOR,
		"current_interior_room": scene.INTERIOR_HOME_ID,
		"current_day": 2,
		"game_minutes": scene.DAY_START_MINUTES,
		"farm": scene.farm_ground.get_save_data(),
		"mine": scene.mine_map.get_save_data(),
	}
	var file := FileAccess.open(scene._save_path_for_slot(1), FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy_save))
	file.flush()
	file = null
	scene.player.global_position = scene.farm_ground.cell_to_world_center(Vector2i(16, 12))
	scene._load_game()
	var expected_position: Vector2 = scene.interior_map.cell_to_world_center(scene.interior_map.spawn_cell_for_room(scene.INTERIOR_HOME_ID))
	_assert(scene.current_location == scene.LOCATION_INTERIOR, "Regression assertion 19 failed.")
	_assert(scene.player.global_position.distance_to(expected_position) < 1.0, "Regression assertion 20 failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _test_mira_quest_completion() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.language = "en"
	scene.crop_counts = {"turnip": 3, "potato": 0, "strawberry": 0}
	scene.seed_counts = {"turnip": 0, "potato": 0, "strawberry": 0}
	scene.gold = 100
	scene.mira_friendship = 0
	var quest: Dictionary = scene._current_mira_quest()
	_assert(str(quest.get("id", "")) == "mira_turnip_delivery", "Regression assertion 21 failed.")
	_assert(scene._can_complete_quest(quest), "Regression assertion 22 failed.")
	scene._complete_quest(quest)
	_assert(scene._is_quest_completed("mira_turnip_delivery"), "Regression assertion 23 failed.")
	_assert(scene._crop_count("turnip") == 0, "Regression assertion 24 failed.")
	_assert(scene.gold == 160, "Regression assertion 25 failed.")
	_assert(scene._seed_count("turnip") == 4, "Regression assertion 26 failed.")
	_assert(scene.mira_friendship == 8, "Regression assertion 27 failed.")
	_assert(not scene.quest_history.is_empty() and str(scene.quest_history[0].get("type", "")) == "mira", "Regression assertion 28 failed.")
	var next_quest: Dictionary = scene._current_mira_quest()
	_assert(str(next_quest.get("id", "")) == "mira_wood_delivery", "Regression assertion 29 failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _test_bulletin_board_lifecycle() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.language = "en"
	scene.current_day = 8
	scene.board_reputation = 0
	scene.board_completion_streak = 0
	scene.board_total_completed = 0
	var artisan_board_template: Dictionary = scene._board_quest_template_by_id("artisan_preserves_order")
	_assert(not scene._is_board_quest_template_available(artisan_board_template), "Regression assertion artisan_board1 failed.")
	scene.house_level = 2
	_assert(scene._is_board_quest_template_available(artisan_board_template), "Regression assertion artisan_board2 failed.")
	scene.house_level = 1
	scene._refresh_daily_board_quest()
	var first_day_ids := _quest_ids(scene.board_quest_options)
	_assert(scene.board_quest_options.size() == 3, "Regression assertion 30 failed.")
	scene._ensure_daily_board_quest()
	_assert(_quest_ids(scene.board_quest_options) == first_day_ids, "Regression assertion 31 failed.")

	scene.board_reputation = 30
	scene._refresh_daily_board_quest()
	_assert(scene.board_quest_options.size() == 4, "Regression assertion 32 failed.")
	scene.board_reputation = 90
	scene.unlocked_cooking_recipes = {"field_salad": true}
	var recipe_reward_quest: Dictionary = scene._generate_board_quest_from_template(scene.current_day, {"id": "recipe_crop_test", "title_zh": "配方测试", "title_en": "Recipe Test", "description_zh": "交付草莓。", "description_en": "Deliver strawberries.", "requires": {"inventory_strawberries": 1}, "rewards": {"gold": 1, "friendship": 1}, "amount_growth": 0, "gold_growth": 0, "friendship_growth_every": 0}, 0)
	_assert(recipe_reward_quest.get("rewards", {}).has("recipe:berry_tart"), "Regression assertion 33 failed.")
	scene.crop_counts = {"turnip": 0, "potato": 0, "strawberry": 1}
	var recipe_reward_options: Array[Dictionary] = [recipe_reward_quest]
	scene.board_quest_options = recipe_reward_options
	scene.board_selected_quest_id = ""
	scene.board_quest_completed = false
	scene._on_bulletin_board_quest_selected(str(recipe_reward_quest.get("id", "")))
	scene._on_bulletin_board_submit_requested()
	_assert(scene._is_cooking_recipe_unlocked("berry_tart"), "Regression assertion 34 failed.")

	scene.board_reputation = 0
	scene.board_completion_streak = 0
	scene.board_quest_completed = false
	scene.board_selected_quest_id = ""
	scene.board_quest = {}
	var fish_reward_quest: Dictionary = scene._generate_board_quest_from_template(scene.current_day, {"id": "fish_board_test", "title_zh": "鲤鱼测试", "title_en": "Fish Test", "description_zh": "交付鲤鱼。", "description_en": "Deliver carp.", "requires": {"fish_carp": 1}, "rewards": {"gold": 1, "friendship": 1}, "amount_growth": 0, "gold_growth": 0, "friendship_growth_every": 0}, 0)
	_assert(scene._board_quest_type_key_for(fish_reward_quest) == "fish", "Regression assertion 34a failed.")
	var fish_reward_options: Array[Dictionary] = [fish_reward_quest]
	scene.board_quest_options = fish_reward_options
	scene._add_inventory_item(scene._fish_item_id_for_quality(scene.FISH_CARP, scene.QUALITY_SILVER), 1)
	scene._on_bulletin_board_quest_selected(str(fish_reward_quest.get("id", "")))
	_assert(scene._can_complete_board_quest(), "Regression assertion 34b failed.")
	scene._on_bulletin_board_submit_requested()
	_assert(scene.board_quest_completed and scene._get_inventory_item_count(scene._fish_item_id_for_quality(scene.FISH_CARP, scene.QUALITY_SILVER)) == 0, "Regression assertion 34c failed.")
	scene.board_reputation = 0
	scene.board_completion_streak = 0
	scene.board_quest_completed = false
	scene.board_selected_quest_id = ""
	scene.board_quest = {}
	var aquatic_reward_quest: Dictionary = scene._generate_board_quest_from_template(scene.current_day, {"id": "aquatic_board_test", "title_zh": "水产测试", "title_en": "Aquatic Test", "description_zh": "交付小虾。", "description_en": "Deliver shrimp.", "requires": {"crab_pot_shrimp": 2}, "rewards": {"gold": 1, "friendship": 1}, "amount_growth": 0, "gold_growth": 0, "friendship_growth_every": 0}, 0)
	_assert(scene._board_quest_type_key_for(aquatic_reward_quest) == "aquatic", "Regression assertion 34d failed.")
	var aquatic_reward_options: Array[Dictionary] = [aquatic_reward_quest]
	scene.board_quest_options = aquatic_reward_options
	scene._add_inventory_item(scene.CRAB_POT_SHRIMP, 2)
	scene._on_bulletin_board_quest_selected(str(aquatic_reward_quest.get("id", "")))
	_assert(scene._can_complete_board_quest(), "Regression assertion 34e failed.")
	scene._on_bulletin_board_submit_requested()
	_assert(scene.board_quest_completed and scene._get_inventory_item_count(scene.CRAB_POT_SHRIMP) == 0, "Regression assertion 34f failed.")
	var starfruit_template := {"id": "starfruit_board_test", "title_zh": "星果测试", "title_en": "Starfruit Test", "description_zh": "交付星果。", "description_en": "Deliver starfruit.", "requires": {"inventory_starfruit": 1}, "rewards": {"gold": 1, "friendship": 1}, "amount_growth": 0, "gold_growth": 0, "friendship_growth_every": 0, "requires_advanced_greenhouse": true}
	_assert(not scene._is_board_quest_template_available(starfruit_template), "Regression assertion 34g failed.")
	scene.community_unlocks["greenhouse_marker"] = true
	for bundle in scene.COMMUNITY_BUNDLE_DEFINITIONS:
		var bundle_data: Dictionary = bundle
		scene.community_bundles_completed[str(bundle_data.get("id", ""))] = true
	var starfruit_reward_quest: Dictionary = scene._generate_board_quest_from_template(scene.current_day, starfruit_template, 1)
	_assert(scene._is_board_quest_template_available(starfruit_template) and starfruit_reward_quest.get("rewards", {}).has("recipe:starfruit_pie") and starfruit_reward_quest.get("rewards", {}).has("starfruit_seeds"), "Regression assertion 34h failed.")
	scene.crop_counts = {"turnip": 0, "potato": 0, "strawberry": 0, scene.GREENHOUSE_RARE_CROP_ID: 1}
	var starfruit_reward_options: Array[Dictionary] = [starfruit_reward_quest]
	scene.board_quest_options = starfruit_reward_options
	scene.board_selected_quest_id = ""
	scene.board_quest_completed = false
	scene.board_quest = {}
	scene._on_bulletin_board_quest_selected(str(starfruit_reward_quest.get("id", "")))
	scene._on_bulletin_board_submit_requested()
	_assert(scene._is_cooking_recipe_unlocked("starfruit_pie") and scene._seed_count(scene.GREENHOUSE_RARE_CROP_ID) > 0, "Regression assertion 34i failed.")
	_assert(scene._npc_gift_preference("mira", "inventory_starfruit_gold") == "loved", "Regression assertion 34j failed.")
	scene.board_reputation = 30
	scene.board_completion_streak = 0
	scene.board_quest_completed = false
	scene.board_selected_quest_id = ""
	scene.board_quest = {}
	scene._refresh_daily_board_quest()

	var completable := _make_first_board_quest_completable(scene)
	_assert(not completable.is_empty(), "Regression assertion 35 failed.")
	var selected_id := str(completable.get("id", ""))
	scene._on_bulletin_board_quest_selected(selected_id)
	var previous_gold: int = int(scene.gold)
	var previous_reputation: int = int(scene.board_reputation)
	scene._on_bulletin_board_submit_requested()
	_assert(scene.board_quest_completed, "Regression assertion 36 failed.")
	_assert(scene.gold > previous_gold, "Regression assertion 37 failed.")
	_assert(scene.board_reputation == previous_reputation + scene.BOARD_REPUTATION_PER_COMPLETION, "Regression assertion 38 failed.")
	_assert(scene.board_completion_streak == 1, "Regression assertion 39 failed.")
	_assert(not scene.quest_history.is_empty() and str(scene.quest_history[0].get("type", "")) == "board", "Regression assertion 40 failed.")

	scene.current_day = 9
	scene._refresh_daily_board_quest()
	var expiring: Dictionary = scene.board_quest_options[0]
	scene._on_bulletin_board_quest_selected(str(expiring.get("id", "")))
	var expired_title: String = scene._expire_unfinished_board_quest()
	_assert(not expired_title.is_empty(), "Regression assertion 41 failed.")
	_assert(scene.board_completion_streak == 0, "Regression assertion 42 failed.")
	_assert(str(scene.quest_history[0].get("type", "")) == "board_expired", "Regression assertion 43 failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _test_schedule_pressure_rules() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.language = "en"
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 8 * 60
	_assert(not scene._is_seed_shop_open(), "Regression assertion 44 failed.")
	scene.game_minutes = 10 * 60
	_assert(scene._is_seed_shop_open(), "Regression assertion 45 failed.")
	scene.game_minutes = 18 * 60
	_assert(not scene._is_seed_shop_open(), "Regression assertion 46 failed.")
	scene.current_weather = scene.WEATHER_RAIN
	scene.game_minutes = 10 * 60
	_assert(not scene._is_seed_shop_open(), "Regression assertion 47 failed.")

	scene.current_weather = scene.WEATHER_SUNNY
	scene.gold = 80
	scene.stamina = scene.MAX_STAMINA
	scene.game_minutes = scene.DAY_END_MINUTES
	scene._sleep_and_advance_day(true)
	_assert(scene.gold == 30, "Regression assertion 48 failed.")
	_assert(scene.stamina == scene.MAX_STAMINA - scene.LATE_NIGHT_STAMINA_PENALTY, "Regression assertion 49 failed.")
	_assert(str(scene.status_message).contains("Passed out"), "Regression assertion 50 failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _test_interior_location_rules() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.language = "en"
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 10 * 60
	scene._enter_interior("home")
	_assert(scene.current_location == "interior" and scene.current_interior_room == "home", "Regression assertion 51 failed.")
	_assert(not scene.farm_ground.visible and scene.interior_map.visible, "Regression assertion 52 failed.")
	_assert(_has_collision_shape_at(scene.interior_map.collision_root, scene.interior_map.HOME_EXIT_CELL, scene.interior_map.TILE_SIZE), "Regression assertion 53 failed.")
	_assert(scene.interior_map.TILE_ATLAS_SIZE.x >= 8 and scene.interior_map.object_layer.get_cell_atlas_coords(Vector2i(4, 2)) == scene.interior_map.TILE_BEDSIDE_TABLE and scene.interior_map.object_layer.get_cell_atlas_coords(Vector2i(1, 5)) == scene.interior_map.TILE_AQUARIUM_SHELF, "Regression assertion 53a failed.")
	scene.seed_counts = {"turnip": 2, "potato": 0, "strawberry": 0}
	scene._open_home_cabinet_panel()
	scene._on_chest_transfer_requested("turnip_seeds", "to_chest", 1)
	_assert(scene._seed_count("turnip") == 1 and int(scene.home_cabinet_items.get("turnip_seeds", 0)) == 1, "Regression assertion 54 failed.")
	scene.seed_counts = {"turnip": 0, "potato": 0, "strawberry": 0}
	scene._on_chest_transfer_requested("turnip_seeds", "to_inventory", 1)
	scene._close_chest_panel()
	_assert(scene._seed_count("turnip") == 1 and int(scene.home_cabinet_items.get("turnip_seeds", 0)) == 0, "Regression assertion 55 failed.")
	scene.crafted_items = {"fiber_decor": 1}
	scene._use_home_decor_spot()
	_assert(scene.home_decor_item_id == "fiber_decor" and int(scene.crafted_items.get("fiber_decor", 0)) == 0, "Regression assertion 56 failed.")
	scene.gold = 500
	scene.wood = 30
	scene.stone = 15
	scene._try_upgrade_house()
	_assert(scene.house_level == 2 and scene._home_cabinet_capacity() == 18, "Regression assertion 57 failed.")
	scene.gold = 1200
	scene.wood = 70
	scene.stone = 40
	scene._try_upgrade_house()
	_assert(scene.house_level == 3 and scene._max_stamina_for_house() == 120, "Regression assertion 58 failed.")
	scene._save_game(false)
	scene.home_decor_item_id = ""
	scene.home_decor_item_ids = {}
	scene.house_level = 1
	scene.home_cabinet_items = {"stone": 9}
	scene._load_game()
	_assert(scene.home_decor_item_id == "fiber_decor", "Regression assertion 59 failed.")
	_assert(scene.house_level == 3, "Regression assertion 60 failed.")
	scene._sleep_and_advance_day(false)
	_assert(scene.current_location == "interior" and scene.current_interior_room == "home", "Regression assertion 61 failed.")
	_assert(scene.interior_map.TILE_ATLAS_SIZE.x >= 8 and scene.interior_map.TILE_ATLAS_SIZE.y >= 6 and scene.interior_map.object_layer.get_cell_atlas_coords(Vector2i(1, 2)) == scene.interior_map.TILE_BOOK_STACK and scene.interior_map.object_layer.get_cell_atlas_coords(Vector2i(3, 5)) == scene.interior_map.TILE_WATER_PAIL, "Regression assertion 61a failed.")
	scene._exit_interior()
	_assert(scene.current_location == "farm" and scene.farm_ground.visible and not scene.interior_map.visible, "Regression assertion 62 failed.")
	_assert(not _has_collision_shape_at(scene.farm_ground.collision_root, scene.PLAYER_HOUSE_OUTDOOR_SPAWN_CELL, scene.farm_ground.TILE_SIZE), "Regression assertion 62a failed.")
	scene._enter_interior("shop")
	_assert(scene.current_interior_room == "shop", "Regression assertion 63 failed.")
	_assert(scene.interior_map.object_layer.get_cell_atlas_coords(scene.interior_map.SHOP_COUNTER_CELL) == scene.interior_map.TILE_SHOP_REGISTER and scene.interior_map.object_layer.get_cell_atlas_coords(Vector2i(4, 4)) == scene.interior_map.TILE_SEED_BAG, "Regression assertion 63a failed.")
	_assert(scene.interior_map.object_layer.get_cell_atlas_coords(Vector2i(5, 1)) == scene.interior_map.TILE_SEED_SACK_STACK and scene.interior_map.floor_layer.get_cell_atlas_coords(Vector2i(4, 3)) == scene.interior_map.TILE_DIRTY_FLOOR, "Regression assertion 63a2 failed.")
	scene._exit_interior()
	scene.outdoor_secret_events[scene.OutdoorDiscoveryService.FOREST_CAVE_ORIN_BRIEFED] = true
	scene._sync_community_hall_visuals()
	scene._enter_interior("community_hall")
	_assert(scene.current_interior_room == "community_hall" and scene.interior_map.object_layer.get_cell_atlas_coords(Vector2i(3, 1)) == scene.interior_map.TILE_HALL_LAMP and scene.interior_map.object_layer.get_cell_atlas_coords(Vector2i(6, 1)) == scene.interior_map.TILE_COMMUNITY_BANNER, "Regression assertion 63b failed.")
	_assert(scene.interior_map.object_layer.get_cell_atlas_coords(Vector2i(5, 1)) == scene.interior_map.TILE_WALL_HOOKS and scene.interior_map.floor_layer.get_cell_atlas_coords(Vector2i(2, 6)) == scene.interior_map.TILE_REPAIRED_FLOOR, "Regression assertion 63c failed.")
	_assert(scene.interior_map.community_hall_cave_research_feedback and scene._community_hall_display_description("minerals").contains("mural rubbing"), "Regression assertion 63c1 failed.")
	scene._exit_interior()
	scene._exit_town()
	scene.coop_built = true
	scene._use_coop()
	_assert(scene.current_location == scene.LOCATION_INTERIOR and scene.current_interior_room == scene.INTERIOR_COOP_ID and scene.interior_map.is_animal_management_cell(Vector2i(2, 2)), "Regression assertion 63d failed.")
	scene._exit_interior()
	_assert(scene.current_location == scene.LOCATION_FARM and scene.farm_ground.world_to_cell(scene.player.global_position) == FarmGround.COOP_CELL + Vector2i(0, 1), "Regression assertion 63e failed.")
	scene.barn_built = true
	scene._use_barn()
	_assert(scene.current_location == scene.LOCATION_INTERIOR and scene.current_interior_room == scene.INTERIOR_BARN_ID and scene.interior_map.is_animal_management_cell(Vector2i(8, 2)), "Regression assertion 63f failed.")
	scene._exit_interior()
	_assert(scene.current_location == scene.LOCATION_FARM and scene.farm_ground.world_to_cell(scene.player.global_position) == FarmGround.BARN_CELL + Vector2i(0, 1), "Regression assertion 63g failed.")
	scene.current_weather = scene.WEATHER_RAIN
	scene.game_minutes = 10 * 60
	scene.player.global_position = scene.farm_ground.cell_to_world_center(Vector2i(26, 10))
	scene.player.facing_direction = Vector2.UP
	scene._try_use_location_interaction(scene._get_player_foot_position(), scene.player.facing_direction)
	_assert(scene.current_location == "farm", "Regression assertion 64 failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _test_seasonal_content() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.language = "en"
	scene.current_day = 20
	scene._append_festival_minigame_playtest_log("spring_petals", {
		"score": 6,
		"duration_seconds": 18.0,
		"input_method": "mouse",
		"attempts": 30,
		"correct_actions": 5,
		"mistakes": 25,
		"objective_completed": true,
		"end_reason": "timer_complete",
	})
	_assert(FileAccess.file_exists(FESTIVAL_MINIGAME_PLAYTEST_LOG_PATH), "Regression assertion 50log1 failed.")
	var festival_log_text := FileAccess.get_file_as_string(FESTIVAL_MINIGAME_PLAYTEST_LOG_PATH)
	_assert(festival_log_text.contains("failure_reason") and festival_log_text.contains("too_many_missed_petals") and festival_log_text.contains(",mouse,"), "Regression assertion 50log2 failed.")
	var festival_log_size_before_debug := festival_log_text.length()
	scene._append_festival_minigame_playtest_log("spring_petals", {"score": 99, "end_reason": "debug"})
	_assert(FileAccess.get_file_as_string(FESTIVAL_MINIGAME_PLAYTEST_LOG_PATH).length() == festival_log_size_before_debug, "Regression assertion 50log3 failed.")
	if OS.is_debug_build():
		var festival_dev_key_event := InputEventKey.new()
		festival_dev_key_event.keycode = KEY_F6
		festival_dev_key_event.pressed = true
		_assert(scene._is_debug_festival_dev_panel_toggle_event(festival_dev_key_event), "Regression assertion 50dev0 failed.")
		var dev_entries: Array[Dictionary] = scene._festival_dev_panel_entries()
		_assert(dev_entries.size() == 4 and int(dev_entries[0].get("samples", 0)) == 1, "Regression assertion 50dev1 failed.")
		_assert(str(dev_entries[0].get("metrics_en", "")).contains("Avg 6.0") and not str(dev_entries[0].get("profile_en", "")).is_empty(), "Regression assertion 50dev1a failed.")
		var export_result := FestivalPlaytestService.export_backup()
		var backup_path := str(export_result.get("path", ""))
		_assert(bool(export_result.get("ok", false)) and FileAccess.file_exists(backup_path), "Regression assertion 50dev1b failed.")
		_assert(FileAccess.get_file_as_string(backup_path).contains("spring_petals"), "Regression assertion 50dev1c failed.")
		scene._on_festival_dev_clear_requested()
		_assert(not FileAccess.file_exists(FESTIVAL_MINIGAME_PLAYTEST_LOG_PATH), "Regression assertion 50dev1d failed.")
		var cleared_entries: Array[Dictionary] = scene._festival_dev_panel_entries()
		_assert(int(cleared_entries[0].get("samples", -1)) == 0 and str(cleared_entries[0].get("metrics_en", "")) == "No playtests", "Regression assertion 50dev1e failed.")
		if not backup_path.is_empty() and FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
		var dev_gold_before: int = int(scene.gold)
		scene._open_festival_dev_panel()
		_assert(scene.festival_dev_panel.visible and scene.is_paused, "Regression assertion 50dev2 failed.")
		scene._on_festival_dev_game_requested("winter_lantern_order")
		_assert(not scene.festival_dev_panel.visible and scene.winter_lantern_minigame.visible and scene.festival_minigame_dev_replay and scene.current_day == 20, "Regression assertion 50dev3 failed.")
		scene.winter_lantern_minigame.debug_finish(18)
		_assert(scene.gold == dev_gold_before and not scene.festival_minigame_scores.has("winter_lantern_order:20") and str(scene.status_message).contains("no reward"), "Regression assertion 50dev4 failed.")

	scene.current_day = 29
	scene._reset_seed_shop_stock()
	_assert(scene._get_season_index() == 1 and scene._is_seed_sold_today("tomato") and not scene._is_seed_sold_today("pumpkin"), "Regression assertion 50a failed.")
	scene.current_day = 57
	scene._reset_seed_shop_stock()
	_assert(scene._get_season_index() == 2 and scene._is_seed_sold_today("pumpkin") and not scene._is_seed_sold_today("tomato"), "Regression assertion 50b failed.")
	scene.current_day = 85
	scene._reset_seed_shop_stock()
	_assert(scene._get_season_index() == 3 and scene._is_seed_sold_today("snow_yam") and scene._crop_can_grow_in_current_season("snow_yam"), "Regression assertion 50c failed.")
	_assert(int(scene._summer_ring_toss_reward(16).get(scene.FISH_BAIT_ADVANCED, 0)) == 2, "Regression assertion 50c1 failed.")
	_assert(not scene._autumn_sorting_reward(24).has("pumpkin_seeds") and int(scene._autumn_sorting_reward(25).get("pumpkin_seeds", 0)) == 1, "Regression assertion 50c2 failed.")
	_assert(not scene._winter_lantern_reward(16).has("snow_yam_seeds") and int(scene._winter_lantern_reward(17).get("snow_yam_seeds", 0)) == 1, "Regression assertion 50c3 failed.")

	var summer_template := _board_template_by_id(scene, "summer_tomato_delivery")
	var fall_template := _board_template_by_id(scene, "fall_pumpkin_delivery")
	var winter_template := _board_template_by_id(scene, "winter_snow_yam_delivery")
	scene.current_day = 1
	_assert(not scene._is_board_quest_template_available(summer_template), "Regression assertion 50d failed.")
	scene.current_day = 29
	_assert(scene._is_board_quest_template_available(summer_template) and not scene._is_board_quest_template_available(fall_template), "Regression assertion 50e failed.")
	var summer_quest: Dictionary = scene._generate_board_quest_from_template(scene.current_day, summer_template, 0)
	_assert(str(summer_quest.get("id", "")).contains("summer_tomato_delivery") and (summer_quest.get("rewards", {}) as Dictionary).has("recipe:summer_salad"), "Regression assertion 50f failed.")
	scene.current_day = 57
	_assert(scene._is_board_quest_template_available(fall_template), "Regression assertion 50g failed.")
	scene.current_day = 85
	_assert(scene._is_board_quest_template_available(winter_template), "Regression assertion 50h failed.")

	scene.current_day = 42
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 18 * 60
	scene.crop_counts = {"tomato": 2}
	var festival: Dictionary = scene._today_town_festival()
	_assert(str(festival.get("title_en", "")) == "Summer Night Gathering" and scene._festival_world_activity_id() == "summer_ring_toss" and scene._can_submit_festival_sample(festival), "Regression assertion 50i failed.")
	scene._sync_season_visuals()
	scene._use_festival_activity_table()
	_assert(scene.summer_ring_toss_minigame.visible, "Regression assertion 50i1 failed.")
	var ring_toss_gold_before: int = int(scene.gold)
	var ring_toss_bait_before: int = scene._get_inventory_item_count(scene.FISH_BAIT)
	scene.summer_ring_toss_minigame.debug_finish(10)
	_assert(scene._summer_ring_toss_score() == 10 and scene.gold == ring_toss_gold_before + 30 and scene._get_inventory_item_count(scene.FISH_BAIT) == ring_toss_bait_before + 1 and str(scene._festival_dialogue_text("toma")).contains("10 points"), "Regression assertion 50i2 failed.")
	scene._close_reward_summary_panel()
	var tomatoes_before: int = scene._crop_count("tomato")
	var bait_before: int = scene._get_inventory_item_count(scene.FISH_BAIT)
	var gold_before: int = int(scene.gold)
	scene._use_town_notice_board()
	_assert(scene.festival_activity_panel.visible, "Regression assertion 50j panel failed.")
	scene._on_festival_activity_option_selected("join")
	_assert(scene._crop_count("tomato") == tomatoes_before - 2 and scene._get_inventory_item_count(scene.FISH_BAIT) == bait_before + 2 and scene.gold > gold_before and scene._has_claimed_today_festival(), "Regression assertion 50j failed.")

	scene.festival_claimed_days.clear()
	scene.current_day = 42
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 18 * 60
	var gold_rain_trout_item: String = scene._fish_item_id_for_quality(scene.FISH_RAIN_TROUT, scene.QUALITY_GOLD)
	scene._add_inventory_item(gold_rain_trout_item, 1)
	var entry_options: Array = scene._festival_activity_options(scene._today_town_festival())
	_assert(entry_options.size() >= 2 and str(entry_options[1].get("id", "")) == gold_rain_trout_item, "Regression assertion 50j1 failed.")
	var scored_gold_before: int = int(scene.gold)
	var scored_bait_before: int = scene._get_inventory_item_count(scene.FISH_BAIT)
	scene._use_town_notice_board()
	_assert(scene.festival_activity_panel.visible, "Regression assertion 50j2 panel failed.")
	scene._on_festival_activity_option_selected(gold_rain_trout_item)
	_assert(scene._get_inventory_item_count(gold_rain_trout_item) == 0 and scene.gold > scored_gold_before and scene._get_inventory_item_count(scene.FISH_BAIT) > scored_bait_before and scene._has_claimed_today_festival(), "Regression assertion 50j2 failed.")

	scene.current_day = 78
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 14 * 60
	scene._sync_season_visuals()
	_assert(scene._festival_world_activity_id() == "autumn_sorting", "Regression assertion 50j4 failed.")
	scene._use_festival_activity_table()
	_assert(scene.autumn_sorting_minigame.visible, "Regression assertion 50j5 failed.")
	var sorting_gold_before: int = int(scene.gold)
	var sorting_fertilizer_before: int = scene._get_inventory_item_count(scene.FERTILIZER_QUALITY)
	scene.autumn_sorting_minigame.debug_finish(14)
	_assert(scene._autumn_sorting_score() == 14 and scene.gold == sorting_gold_before + 42 and scene._get_inventory_item_count(scene.FERTILIZER_QUALITY) == sorting_fertilizer_before + 1 and str(scene._festival_dialogue_text("lina")).contains("14 points"), "Regression assertion 50j6 failed.")
	scene._close_reward_summary_panel()
	if OS.is_debug_build():
		var replay_gold_before: int = int(scene.gold)
		var replay_fertilizer_before: int = scene._get_inventory_item_count(scene.FERTILIZER_QUALITY)
		var replay_pumpkin_seed_before: int = scene._get_inventory_item_count("pumpkin_seeds")
		_assert(str(scene._get_town_prompt_lines(Vector2i(18, 10))).contains("Developer replay"), "Regression assertion 50j6a failed.")
		scene._use_festival_activity_table()
		_assert(scene.autumn_sorting_minigame.visible and scene.festival_minigame_dev_replay, "Regression assertion 50j6b failed.")
		scene.autumn_sorting_minigame.debug_finish(27)
		_assert(scene._autumn_sorting_score() == 14 and scene.gold == replay_gold_before and scene._get_inventory_item_count(scene.FERTILIZER_QUALITY) == replay_fertilizer_before and scene._get_inventory_item_count("pumpkin_seeds") == replay_pumpkin_seed_before and not scene.reward_summary_panel.visible and not scene.festival_minigame_dev_replay and str(scene.status_message).contains("no reward"), "Regression assertion 50j6c failed.")

	scene.current_day = 94
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 16 * 60
	scene._sync_season_visuals()
	_assert(scene._festival_world_activity_id() == "winter_lantern_order", "Regression assertion 50j8 failed.")
	scene._use_festival_activity_table()
	_assert(scene.winter_lantern_minigame.visible, "Regression assertion 50j9 failed.")
	var lantern_gold_before: int = int(scene.gold)
	var lantern_fiber_before: int = scene._get_inventory_item_count("fiber")
	scene.winter_lantern_minigame.debug_finish(12)
	_assert(scene._winter_lantern_score() == 12 and scene.gold == lantern_gold_before + 36 and scene._get_inventory_item_count("fiber") == lantern_fiber_before + 2 and str(scene._festival_dialogue_text("orin")).contains("12 points"), "Regression assertion 50j10 failed.")
	scene._close_reward_summary_panel()
	scene._save_game(false)
	scene.festival_minigame_scores.clear()
	scene._load_game()
	_assert(int(scene.festival_minigame_scores.get("summer_ring_toss:42", 0)) == 10, "Regression assertion 50j3 failed.")
	_assert(int(scene.festival_minigame_scores.get("autumn_sorting:78", 0)) == 14, "Regression assertion 50j7 failed.")
	_assert(int(scene.festival_minigame_scores.get("winter_lantern_order:94", 0)) == 12, "Regression assertion 50j11 failed.")

	scene.current_day = 29
	scene._sync_season_visuals()
	_assert(scene.farm_ground.season_visual_overlay != null and scene.farm_ground.season_visual_overlay.season_index == 1 and scene.town_map.season_visual_overlay != null and scene.town_map.season_visual_overlay.season_index == 1 and scene.forest_map.season_index == 1 and scene.beach_map.season_index == 1, "Regression assertion 50k failed.")
	_assert(scene._npc_gift_preference("mira", "summer_salad") == "loved" and scene._npc_gift_preference("orin", "winter_stew") == "loved", "Regression assertion 50l failed.")
	_assert(str(scene._seasonal_npc_dialogue_text("mira")).to_lower().contains("tomato"), "Regression assertion 50m failed.")

	await _free_scene(scene)
	_clear_managed_files()

func _test_town_and_multi_npc_rules() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.language = "en"
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 12 * 60
	scene._enter_town()
	_assert(scene.current_location == scene.LOCATION_TOWN and scene.town_map.visible, "Regression assertion 56a failed.")
	_assert(not scene.farm_ground.visible and scene.npcs_root.visible, "Regression assertion 56b failed.")
	_assert(scene.farm_ground.building_facade_overlay != null and scene.town_map.building_facade_overlay != null, "Regression assertion 56b1 failed.")
	_assert(scene.npc_actors.has("toma") and scene.npc_actors.has("lina") and scene.npc_actors.has("orin") and scene.npc_actors.has("finn"), "Regression assertion 56c failed.")
	_assert(scene.npc_actors["lina"]._npc_style_id() == "lina" and scene.npc_actors["orin"]._npc_style_id() == "orin" and scene.npc_actors["finn"]._npc_style_id() == "finn", "Regression assertion 56c0a failed.")
	scene.npc_actors["lina"].set_visual_context(3, true)
	_assert(scene.npc_actors["lina"].season_index == 3 and scene.npc_actors["lina"].festival_outfit, "Regression assertion 56c0b failed.")
	scene.active_npc_id = "finn"
	scene.npc_friendships["finn"] = 25
	scene._update_npc_dialog_panel()
	_assert(scene.npc_dialog_panel.npc_id == "finn" and scene.npc_dialog_panel.portrait_emotion == "excited" and scene.npc_dialog_panel.portrait_event == "tide_notes", "Regression assertion 56c0c failed.")
	_assert(scene.town_map.is_fishing_sign_cell(scene.town_map.FISHING_SIGN_CELL) and scene.town_map.is_tackle_stall_cell(scene.town_map.TACKLE_STALL_CELL), "Regression assertion 56c1 failed.")
	_assert(scene.farm_ground.is_fishing_sign_cell(scene.farm_ground.FARM_FISHING_SIGN_CELL), "Regression assertion 56c2 failed.")
	_assert(str(scene._get_town_prompt_lines(scene.town_map.TACKLE_STALL_CELL)).to_lower().contains("tackle") and str(scene._get_town_prompt_lines(scene.town_map.FISHING_SIGN_CELL)).contains("Fishing"), "Regression assertion 56c3 failed.")
	_assert(scene._fishing_location_id_for_cell(scene.town_map.RIVER_RECT.position) == scene.FISH_LOCATION_RIVER and scene._fishing_location_id_for_cell(scene.town_map.BEACH_RECT.position) == scene.FISH_LOCATION_BEACH, "Regression assertion 56c4 failed.")
	_assert(scene._available_fish_ids(scene.FISH_LOCATION_RIVER).has(scene.FISH_RIVER_DACE), "Regression assertion 56c5 failed.")
	_assert(str(scene._get_town_prompt_lines(Vector2i(30, 10))).contains("forest") and str(scene._get_town_prompt_lines(Vector2i(10, 16))).contains("beach"), "Regression assertion 56c6 failed.")
	scene._enter_forest()
	_assert(scene.current_location == scene.LOCATION_FOREST and scene.forest_map.visible and scene._fishing_location_id_for_cell(scene.forest_map.FOREST_STREAM_RECT.position) == scene.FISH_LOCATION_RIVER, "Regression assertion 56c7 failed.")
	_assert(scene.outdoor_ambient_audio != null and str(scene.outdoor_ambient_audio.mode) == "forest", "Regression assertion 56c7a failed.")
	_assert(str(scene._get_forest_prompt_lines(scene.forest_map.FOREST_SIGN_CELL)).contains("stream") and scene._fishing_location_id_for_cell(scene.forest_map.FOREST_LAKE_RECT.position) == scene.FISH_LOCATION_TOWN_POND, "Regression assertion 56c8 failed.")
	_assert(scene.forest_map.landmark_key(scene.forest_map.FOREST_BRIDGE_CELL) == "old_bridge" and scene.forest_map.landmark_key(scene.forest_map.FOREST_FORK_CELL) == "forest_fork" and scene.forest_map.landmark_key(scene.forest_map.FOREST_LOOKOUT_CELL) == "mountain_lookout", "Regression assertion 56c8route1 failed.")
	_assert(not scene._outdoor_landmark_hint_text(scene.LOCATION_FOREST, scene.forest_map.FOREST_BRIDGE_CELL).is_empty() and not scene._outdoor_landmark_hint_text(scene.LOCATION_FOREST, scene.forest_map.FOREST_FORK_CELL).is_empty() and scene._get_forest_prompt_lines(scene.forest_map.FOREST_TRAIL_EXIT_CELL).size() > 0, "Regression assertion 56c8route2 failed.")
	_assert(scene._use_outdoor_landmark_scene(scene.LOCATION_FOREST, scene.forest_map.FOREST_LOOKOUT_CELL) and str(scene.status_message).contains("Lookout note"), "Regression assertion 56c8route3 failed.")
	scene.current_day = 15
	scene.current_weather = scene.WEATHER_SUNNY
	scene._refresh_daily_forage_items()
	var bridge_reward_cell: Vector2i = scene.forest_map.FOREST_BRIDGE_CELL + Vector2i(3, 0)
	_assert(str(scene.forest_forage_items.get(scene._forage_cell_key(bridge_reward_cell), "")) == scene.FORAGE_HERB and str(scene._get_forest_prompt_lines(bridge_reward_cell)).contains("Old-bridge herb spot"), "Regression assertion 56c8route4 failed.")
	_assert(str(scene.forest_forage_items.get(scene._forage_cell_key(scene.forest_map.FOREST_LOOKOUT_CELL), "")) == scene.FORAGE_SPRING_FLOWER and scene._use_outdoor_landmark_scene(scene.LOCATION_FOREST, scene.forest_map.FOREST_LOOKOUT_CELL) and str(scene.status_message).contains("far-end forage"), "Regression assertion 56c8route5 failed.")
	_assert(scene.forest_map.route_reward_overlay != null and scene.forest_map.route_reward_overlay.has_method("_has_route_rewards") and scene.forest_map.route_reward_overlay._has_route_rewards(), "Regression assertion 56c8route6 failed.")
	_assert(str(scene._outdoor_route_suggestion_text(scene.LOCATION_FOREST)).contains("old bridge") and str(scene._get_town_prompt_lines(Vector2i(30, 10))).contains("mountain lookout"), "Regression assertion 56c8route7 failed.")
	var bridge_route_template := _board_template_by_id(scene, "route_bridge_herb_request")
	var lookout_route_template := _board_template_by_id(scene, "route_lookout_flower_request")
	scene._refresh_daily_board_quest()
	_assert(scene._is_board_quest_template_available(bridge_route_template) and scene._is_board_quest_template_available(lookout_route_template) and _board_options_have_template(scene.board_quest_options, "route_lookout_flower_request"), "Regression assertion 56c8route8 failed.")
	scene.current_day = 3
	scene.current_weather = scene.WEATHER_SUNNY
	scene._refresh_daily_forage_items()
	scene._refresh_daily_board_quest()
	_assert(scene._is_board_quest_template_available(bridge_route_template) and _board_options_have_template(scene.board_quest_options, "route_bridge_herb_request"), "Regression assertion 56c8route9 failed.")
	scene._refresh_daily_forage_items()
	var forest_forage_key := str(scene.forest_forage_items.keys()[0])
	var forest_forage_cell_parts := forest_forage_key.split(",")
	var forest_forage_cell := Vector2i(int(forest_forage_cell_parts[0]), int(forest_forage_cell_parts[1]))
	var forest_forage_item := str(scene.forest_forage_items.get(forest_forage_key, ""))
	var forest_forage_before: int = scene._get_inventory_item_count(forest_forage_item)
	_assert(str(scene._get_forest_prompt_lines(forest_forage_cell)).contains("Pick up") and scene.forest_map.has_forage_item(forest_forage_cell), "Regression assertion 56c8a failed.")
	scene._pickup_outdoor_forage(scene.LOCATION_FOREST, forest_forage_cell)
	_assert(scene._get_inventory_item_count(forest_forage_item) == forest_forage_before + 1 and not scene.forest_forage_items.has(forest_forage_key) and not scene.forest_map.has_forage_item(forest_forage_cell), "Regression assertion 56c8b failed.")
	_assert(bool(scene.forage_records.get(forest_forage_item, {}).get("discovered", false)) and int(scene.forage_records.get(forest_forage_item, {}).get("first_found_day", 0)) == scene.current_day and str(scene.status_message).contains("First"), "Regression assertion 56c8b1 failed.")
	_assert(scene._npc_gift_preference("lina", scene.FORAGE_HERB) == "liked" and scene._forage_sell_price(scene.FORAGE_MUSHROOM) > 0, "Regression assertion 56c8c failed.")
	scene.current_day = 3
	scene.current_weather = scene.WEATHER_SUNNY
	_assert(scene._roll_forage_item_for_cell(scene.LOCATION_FOREST, scene.forest_map.FOREST_CLEARING_CELL, 2) == scene.FORAGE_SPRING_FLOWER, "Regression assertion 56c8d failed.")
	scene.current_day = 58
	scene.current_weather = scene.WEATHER_SUNNY
	_assert(scene._roll_forage_item_for_cell(scene.LOCATION_FOREST, Vector2i(32, 14), 1) == scene.FORAGE_CHESTNUT, "Regression assertion 56c8e failed.")
	scene.current_day = 2
	scene.current_weather = scene.WEATHER_RAIN
	scene._refresh_daily_forage_items()
	_assert(scene._roll_forage_item_for_cell(scene.LOCATION_FOREST, Vector2i(20, 10), 1) == scene.FORAGE_RAIN_MUSHROOM, "Regression assertion 56c8f failed.")
	scene._enter_forest()
	_assert(str(scene.forest_forage_items.get(scene._forage_cell_key(Vector2i(20, 10)), "")) == scene.FORAGE_RAIN_MUSHROOM and str(scene._get_forest_prompt_lines(Vector2i(20, 10))).contains("Rain mushroom spot"), "Regression assertion 56c8g failed.")
	scene.current_day = 3
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 12 * 60
	scene._sync_season_visuals()
	scene._refresh_daily_forage_items()
	var lina_forest_schedule: Dictionary = scene._npc_schedule_for_now("lina")
	_assert(scene.forest_map.is_landmark_cell(scene.forest_map.FOREST_STUMP_CELL) and str(scene._get_forest_prompt_lines(scene.forest_map.FOREST_STUMP_CELL)).contains("old stump") and str(lina_forest_schedule.get("location", "")).contains(scene.LOCATION_FOREST), "Regression assertion 56c8h failed.")
	_assert(str(scene._outdoor_route_suggestion_text(scene.LOCATION_FOREST)).contains("Lina") and str(scene._get_town_prompt_lines(Vector2i(30, 10))).contains("Lina") and str(scene._town_notice_text()).contains("Route tip"), "Regression assertion 56c8h1 failed.")
	scene._enter_forest()
	_assert(scene.npc_actors.has("lina") and scene.npc_actors["lina"].visible and str(scene._outdoor_area_visit_dialogue_text("lina")).contains("old stump"), "Regression assertion 56c8i failed.")
	_assert(scene.forest_map.visit_marker_count() == 1 and str(scene.forest_map.visit_markers.get(scene._forage_cell_key(scene.forest_map.FOREST_STUMP_CELL), "")) == "note", "Regression assertion 56c8i1 failed.")
	scene.current_day = 59
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 11 * 60
	scene._sync_season_visuals()
	scene._refresh_daily_forage_items()
	scene._sync_outdoor_visit_marker_visuals()
	var orin_forest_schedule: Dictionary = scene._npc_schedule_for_now("orin")
	_assert(scene.forest_map.is_landmark_cell(scene.forest_map.FOREST_OLD_TRAIL_CELL) and str(orin_forest_schedule.get("label", "")).contains("old trail") and str(scene.forest_forage_items.get(scene._forage_cell_key(scene.forest_map.FOREST_OLD_TRAIL_CELL), "")) == scene.FORAGE_CHESTNUT and str(scene._get_forest_prompt_lines(scene.forest_map.FOREST_OLD_TRAIL_CELL)).contains("Old trail hideaway"), "Regression assertion 56c8j failed.")
	_assert(str(scene.forest_map.visit_markers.get(scene._forage_cell_key(scene.forest_map.FOREST_OLD_TRAIL_CELL), "")) == "footprints", "Regression assertion 56c8j1 failed.")
	var trail_chestnut_before: int = scene._get_inventory_item_count(scene.FORAGE_CHESTNUT)
	scene._pickup_outdoor_forage(scene.LOCATION_FOREST, scene.forest_map.FOREST_OLD_TRAIL_CELL)
	_assert(scene._get_inventory_item_count(scene.FORAGE_CHESTNUT) == trail_chestnut_before + 1 and not scene.forest_map.has_forage_item(scene.forest_map.FOREST_OLD_TRAIL_CELL), "Regression assertion 56c8k failed.")
	_assert(scene._use_outdoor_landmark_scene(scene.LOCATION_FOREST, scene.forest_map.FOREST_OLD_TRAIL_CELL) and str(scene.status_message).contains("Orin's old trail note") and str(scene.status_message).contains("fresh note"), "Regression assertion 56c8l failed.")
	scene.current_day = 31
	scene.current_weather = scene.WEATHER_SUNNY
	scene._sync_season_visuals()
	scene.forest_forage_items.erase(scene._forage_cell_key(scene.forest_map.FOREST_CLEARING_CELL))
	scene._sync_outdoor_forage_visuals()
	var clearing_prompt: String = str(scene._outdoor_landmark_hint_text(scene.LOCATION_FOREST, scene.forest_map.FOREST_CLEARING_CELL))
	var clearing_used: bool = scene._use_outdoor_landmark_scene(scene.LOCATION_FOREST, scene.forest_map.FOREST_CLEARING_CELL)
	var clearing_status: String = str(scene.status_message)
	_assert(clearing_prompt.contains("forest clearing") and clearing_used and (clearing_status.contains("Forest clearing bloom") or clearing_status.contains("林中空地花况")), "Regression assertion 56c8m failed.")
	scene.current_day = 3
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 12 * 60
	scene._sync_season_visuals()
	_assert(str(scene._old_stump_note_text()).contains("Lina seems") and str(scene._forest_clearing_bloom_text()).contains("Lina tucked"), "Regression assertion 56c8n failed.")
	scene.current_day = 6
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 12 * 60
	scene._sync_outdoor_visit_marker_visuals()
	var lina_visit_detail := str(scene._outdoor_area_visit_dialogue_text("lina"))
	_assert(str(scene.forest_map.visit_markers.get(scene._forage_cell_key(scene.forest_map.FOREST_STUMP_CELL), "")) == "note" and lina_visit_detail.contains("soil") and lina_visit_detail.contains("herb scent"), "Regression assertion 56c8n1 failed.")
	scene.community_bundles_completed["agriculture"] = true
	scene.community_bundles_completed["minerals"] = true
	scene._sync_outdoor_visit_marker_visuals()
	_assert(str(scene.forest_map.visit_markers.get(scene._forage_cell_key(scene.forest_map.FOREST_STUMP_CELL), "")) == "glint" and str(scene._old_stump_note_text()).contains("plant corner"), "Regression assertion 56c8n2 failed.")
	scene.community_bundles_completed.erase("agriculture")
	scene.community_bundles_completed.erase("minerals")
	scene._enter_beach()
	_assert(scene.current_location == scene.LOCATION_BEACH and scene.beach_map.visible and scene._fishing_location_id_for_cell(scene.beach_map.BEACH_WATER_RECT.position) == scene.FISH_LOCATION_BEACH, "Regression assertion 56c9 failed.")
	_assert(scene.outdoor_ambient_audio != null and str(scene.outdoor_ambient_audio.mode) == "beach", "Regression assertion 56c9a failed.")
	_assert(scene.beach_map.landmark_key(scene.beach_map.BEACH_MOUNTAIN_STELE_CELL) == "mountain_trail" and scene.beach_map.landmark_key(scene.beach_map.BEACH_TIDE_END_CELL) == "tide_end", "Regression assertion 56c9route1 failed.")
	_assert(scene._get_beach_prompt_lines(scene.beach_map.BEACH_MOUNTAIN_STELE_CELL).size() >= 2 and scene._use_outdoor_landmark_scene(scene.LOCATION_BEACH, scene.beach_map.BEACH_TIDE_END_CELL) and not str(scene.status_message).is_empty(), "Regression assertion 56c9route2 failed.")
	scene.current_day = 32
	scene.current_weather = scene.WEATHER_SUNNY
	scene._refresh_daily_forage_items()
	_assert(str(scene.beach_forage_items.get(scene._forage_cell_key(scene.beach_map.BEACH_TIDE_END_CELL), "")) == scene.FORAGE_SHELL and str(scene._get_beach_prompt_lines(scene.beach_map.BEACH_TIDE_END_CELL)).contains("Tide-end shell"), "Regression assertion 56c9route2a failed.")
	_assert(scene.beach_map.route_reward_overlay != null and scene.beach_map.route_reward_overlay.has_method("_has_route_rewards") and scene.beach_map.route_reward_overlay._has_route_rewards(), "Regression assertion 56c9route2a1 failed.")
	_assert(str(scene._get_town_prompt_lines(Vector2i(10, 16))).contains("tide-line end"), "Regression assertion 56c9route2a2 failed.")
	scene.current_day = 85
	scene.current_weather = scene.WEATHER_SUNNY
	scene._refresh_daily_forage_items()
	_assert(str(scene.beach_forage_items.get(scene._forage_cell_key(scene.beach_map.BEACH_TIDE_END_CELL), "")) == scene.FORAGE_SEA_GLASS and scene._use_outdoor_landmark_scene(scene.LOCATION_BEACH, scene.beach_map.BEACH_TIDE_END_CELL) and str(scene.status_message).to_lower().contains("sea glass"), "Regression assertion 56c9route2b failed.")
	var tide_route_template := _board_template_by_id(scene, "route_tide_sea_glass_request")
	scene._refresh_daily_board_quest()
	_assert(scene._is_board_quest_template_available(tide_route_template) and _board_options_have_template(scene.board_quest_options, "route_tide_sea_glass_request"), "Regression assertion 56c9route2c failed.")
	scene._exit_beach(true)
	_assert(scene.current_location == scene.LOCATION_FOREST and scene.forest_map.visible and str(scene.status_message).contains("forest trail"), "Regression assertion 56c9route3 failed.")
	scene._enter_beach()
	var beach_forage_key := str(scene.beach_forage_items.keys()[0])
	var beach_forage_cell_parts := beach_forage_key.split(",")
	var beach_forage_cell := Vector2i(int(beach_forage_cell_parts[0]), int(beach_forage_cell_parts[1]))
	var beach_forage_item := str(scene.beach_forage_items.get(beach_forage_key, ""))
	var beach_forage_before: int = scene._get_inventory_item_count(beach_forage_item)
	_assert(str(scene._get_beach_prompt_lines(scene.beach_map.BEACH_SIGN_CELL)).contains("beach") and str(scene._get_beach_prompt_lines(beach_forage_cell)).contains("Pick up"), "Regression assertion 56c10 failed.")
	scene._pickup_outdoor_forage(scene.LOCATION_BEACH, beach_forage_cell)
	_assert(scene._get_inventory_item_count(beach_forage_item) == beach_forage_before + 1 and not scene.beach_forage_items.has(beach_forage_key) and not scene.beach_map.has_forage_item(beach_forage_cell), "Regression assertion 56c10a failed.")
	var forage_log_entries: Array = scene._quest_log_data().get("forage", [])
	_assert(forage_log_entries.size() == scene.FORAGE_ITEM_IDS.size() and _forage_log_entry_by_id(forage_log_entries, forest_forage_item).get("discovered", false), "Regression assertion 56c10a1 failed.")
	scene.quest_log_panel.set_quest_data(scene._quest_log_data())
	scene.quest_log_panel.active_tab = "forage"
	_assert(scene.quest_log_panel.forage_entries.size() == scene.FORAGE_ITEM_IDS.size() and scene.quest_log_panel._tab_ids().has("forage"), "Regression assertion 56c10a2 failed.")
	scene.current_day = 85
	scene.current_weather = scene.WEATHER_SUNNY
	scene._refresh_daily_forage_items()
	_assert(scene._roll_forage_item_for_cell(scene.LOCATION_BEACH, scene.beach_map.BEACH_TIDEPOOL_CELL, 1) == scene.FORAGE_SEA_GLASS, "Regression assertion 56c10d failed.")
	_assert(str(scene.beach_forage_items.get(scene._forage_cell_key(scene.beach_map.BEACH_TIDEPOOL_CELL), "")) == scene.FORAGE_SEA_GLASS and str(scene._get_beach_prompt_lines(scene.beach_map.BEACH_TIDEPOOL_CELL)).contains("Winter sea-glass"), "Regression assertion 56c10d1 failed.")
	scene.current_day = 31
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 15 * 60
	scene._sync_season_visuals()
	scene._refresh_daily_forage_items()
	var finn_beach_schedule: Dictionary = scene._npc_schedule_for_now("finn")
	_assert(scene.beach_map.is_landmark_cell(scene.beach_map.BEACH_TIDEPOOL_CELL) and str(scene._get_beach_prompt_lines(scene.beach_map.BEACH_TIDEPOOL_CELL)).contains("tidepool") and str(finn_beach_schedule.get("location", "")).contains(scene.LOCATION_BEACH), "Regression assertion 56c10d2 failed.")
	_assert(str(scene._outdoor_route_suggestion_text(scene.LOCATION_BEACH)).contains("Finn") and str(scene._get_town_prompt_lines(Vector2i(10, 16))).contains("Finn"), "Regression assertion 56c10d2a failed.")
	scene._enter_beach()
	_assert(scene.npc_actors.has("finn") and scene.npc_actors["finn"].visible and str(scene._outdoor_area_visit_dialogue_text("finn")).contains("tidepool"), "Regression assertion 56c10d3 failed.")
	_assert(scene.beach_map.visit_marker_count() == 1 and str(scene.beach_map.visit_markers.get(scene._forage_cell_key(scene.beach_map.BEACH_TIDEPOOL_CELL), "")) == "pebble", "Regression assertion 56c10d3a failed.")
	_assert(str(scene._tidepool_scene_text()).contains("Finn left"), "Regression assertion 56c10d3b failed.")
	scene.current_day = 35
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 15 * 60
	scene._sync_outdoor_visit_marker_visuals()
	_assert(str(scene.beach_map.visit_markers.get(scene._forage_cell_key(scene.beach_map.BEACH_TIDEPOOL_CELL), "")) == "pebble" and str(scene._outdoor_area_visit_dialogue_text("finn")).contains("small stone"), "Regression assertion 56c10d3d failed.")
	scene.current_day = 30
	scene.current_weather = scene.WEATHER_SUNNY
	scene._sync_season_visuals()
	scene._refresh_daily_forage_items()
	scene._sync_outdoor_visit_marker_visuals()
	_assert(scene.beach_map.visit_marker_count() == 0, "Regression assertion 56c10d3c failed.")
	_assert(str(scene.beach_forage_items.get(scene._forage_cell_key(scene.beach_map.BEACH_TIDEPOOL_CELL), "")) == scene.FORAGE_CORAL and str(scene._get_beach_prompt_lines(scene.beach_map.BEACH_TIDEPOOL_CELL)).contains("Tidepool hideaway"), "Regression assertion 56c10d4 failed.")
	scene.beach_forage_items.erase(scene._forage_cell_key(scene.beach_map.BEACH_TIDEPOOL_CELL))
	scene._sync_outdoor_forage_visuals()
	_assert(str(scene._get_beach_prompt_lines(scene.beach_map.BEACH_TIDEPOOL_CELL)).contains("Inspect scene") and scene._use_outdoor_landmark_scene(scene.LOCATION_BEACH, scene.beach_map.BEACH_TIDEPOOL_CELL) and str(scene.status_message).contains("Today's tide line"), "Regression assertion 56c10d5 failed.")
	scene._try_deposit_fish(FarmGround.SELL_BOX_CELL)
	_assert(scene._get_inventory_item_count(forest_forage_item) == forest_forage_before and int(scene.sell_box_fish.get(forest_forage_item, 0)) == 1, "Regression assertion 56c10b failed.")
	_assert(not _board_template_by_id(scene, "forest_forage_delivery").is_empty() and not _board_template_by_id(scene, "beach_forage_delivery").is_empty(), "Regression assertion 56c10c failed.")
	scene.forage_records.clear()
	scene.claimed_collection_rewards.erase("forage_collection_5")
	scene.claimed_collection_rewards.erase("forage_collection_10")
	for index in range(5):
		var forage_id := str(scene.FORAGE_ITEM_IDS[index])
		scene.forage_records[forage_id] = {"discovered": true, "count": 1, "first_found_day": scene.current_day, "first_season": scene._forage_hint_season(forage_id), "first_location": scene._forage_default_location(forage_id), "last_found_day": scene.current_day, "last_location": scene._forage_default_location(forage_id)}
	var forage_reward_gold_before: int = scene.gold
	var grass_seed_before: int = scene._get_inventory_item_count(scene.PASTURE_GRASS_SEED_ITEM_ID)
	_assert(scene._claim_available_forage_collection_reward() and bool(scene.claimed_collection_rewards.get("forage_collection_5", false)) and scene.gold == forage_reward_gold_before + 120 and scene._get_inventory_item_count(scene.PASTURE_GRASS_SEED_ITEM_ID) == grass_seed_before + 3, "Regression assertion 56c10e failed.")
	for index in range(5, scene.FORAGE_ITEM_IDS.size()):
		var forage_id := str(scene.FORAGE_ITEM_IDS[index])
		scene.forage_records[forage_id] = {"discovered": true, "count": 1, "first_found_day": scene.current_day, "first_season": scene._forage_hint_season(forage_id), "first_location": scene._forage_default_location(forage_id), "last_found_day": scene.current_day, "last_location": scene._forage_default_location(forage_id)}
	forage_reward_gold_before = scene.gold
	var fertilizer_before: int = scene._get_inventory_item_count(scene.FERTILIZER_QUALITY)
	var lina_friendship_before: int = scene._npc_friendship("lina")
	_assert(scene._claim_available_forage_collection_reward() and bool(scene.claimed_collection_rewards.get("forage_collection_10", false)) and scene.gold == forage_reward_gold_before + 260 and scene._get_inventory_item_count(scene.FERTILIZER_QUALITY) == fertilizer_before + 2 and scene._npc_friendship("lina") == lina_friendship_before + 4, "Regression assertion 56c10f failed.")
	var spring_flower_template := _board_template_by_id(scene, "spring_flower_request")
	var rain_mushroom_template := _board_template_by_id(scene, "rain_mushroom_request")
	var sea_glass_template := _board_template_by_id(scene, "winter_sea_glass_request")
	scene.current_day = 1
	scene.current_weather = scene.WEATHER_SUNNY
	_assert(scene._is_board_quest_template_available(spring_flower_template) and not scene._is_board_quest_template_available(sea_glass_template), "Regression assertion 56c10g failed.")
	scene.current_day = 2
	scene.current_weather = scene.WEATHER_RAIN
	_assert(scene._is_board_quest_template_available(rain_mushroom_template) and not scene._is_board_quest_template_available(sea_glass_template), "Regression assertion 56c10h failed.")
	scene.current_day = 85
	scene.current_weather = scene.WEATHER_SUNNY
	var sea_glass_quest: Dictionary = scene._generate_board_quest_from_template(scene.current_day, sea_glass_template, 0)
	_assert(scene._is_board_quest_template_available(sea_glass_template) and scene._board_quest_type_key_for(sea_glass_quest) == "forage" and str(scene._board_quest_type_label_for(sea_glass_quest)).contains("Forage"), "Regression assertion 56c10i failed.")
	scene.board_quest_options.clear()
	scene.board_quest_options.append(sea_glass_quest)
	scene.board_quest = {}
	scene.board_quest_completed = false
	scene._refresh_daily_forage_items()
	scene._sync_outdoor_forage_visuals()
	var forage_notice_lines: Array[String] = scene._town_notice_intel_lines()
	_assert(scene._today_rare_forage_board_item_id() == scene.FORAGE_SEA_GLASS and not scene._town_notice_forage_alert_text().is_empty() and str(forage_notice_lines[0]).contains("Forage commission"), "Regression assertion 56c10j failed.")
	var lina_forage_cards: Array[Dictionary] = scene._npc_intel_cards("lina")
	_assert(lina_forage_cards.size() >= 2 and str(lina_forage_cards[0].get("body", "")).contains(scene._forage_item_name(scene.FORAGE_SEA_GLASS)) and str(scene._forage_npc_dialogue_text("lina")).contains(scene._forage_item_name(scene.FORAGE_SEA_GLASS)), "Regression assertion 56c10k failed.")
	var sea_glass_before: int = scene._get_inventory_item_count(scene.FORAGE_SEA_GLASS)
	_assert(scene.beach_map.highlighted_forage_cell_count() > 0, "Regression assertion 56c10l failed.")
	scene._pickup_outdoor_forage(scene.LOCATION_BEACH, scene.beach_map.BEACH_TIDEPOOL_CELL)
	_assert(scene._get_inventory_item_count(scene.FORAGE_SEA_GLASS) == sea_glass_before + 1 and str(scene.status_message).contains("Ready for the bulletin board") and str(scene._town_notice_forage_alert_text()).contains("Ready"), "Regression assertion 56c10m failed.")
	scene.board_quest_options.clear()
	scene.board_quest = {}
	scene._exit_beach(false)
	_assert(scene.current_location == scene.LOCATION_TOWN and scene.town_map.visible, "Regression assertion 56c11 failed.")
	_assert(scene.outdoor_ambient_audio != null and str(scene.outdoor_ambient_audio.mode).is_empty(), "Regression assertion 56c11a failed.")
	_assert(str(scene._town_notice_text()).contains("town") or str(scene._town_notice_text()).contains("notice"), "Regression assertion 56d failed.")
	var toma: CharacterBody2D = scene.npc_actors["toma"]
	_assert(toma.visible and not toma.is_indoors, "Regression assertion 56e failed.")
	scene.wood = 3
	scene.active_npc_id = "orin"
	scene._on_npc_gift_selected("wood")
	_assert(scene.wood == 2 and int(scene.npc_friendships.get("orin", 0)) == 8 and str(scene.status_message).contains("Loved") and int(scene.npc_last_gift_days.get("orin", 0)) == scene.current_day, "Regression assertion 56f failed.")
	var social_entries: Array = scene._social_log_entries()
	var orin_social: Dictionary = _social_entry_by_id(social_entries, "orin")
	_assert(str(orin_social.get("known_gifts", "")).contains("Loved") and str(orin_social.get("last_gift", "")).contains("Day"), "Regression assertion 56x failed.")
	scene.active_npc_id = "toma"
	scene.current_day = 2
	scene.wood = 1
	scene.stone = 1
	var toma_options: Array = scene._npc_gift_options("toma")
	_assert(not toma_options.is_empty() and str(toma_options[0].get("preference", "")).contains("Unknown"), "Regression assertion 56z failed.")
	scene._on_npc_gift_selected("stone")
	_assert(scene.stone == 0 and str(scene.status_message).contains("Liked") and str(_social_entry_by_id(scene._social_log_entries(), "toma").get("known_gifts", "")).contains("Stone"), "Regression assertion 56aa failed.")
	scene.active_npc_id = "lina"
	scene.current_day = 3
	var gold_rain_trout_item_id: String = scene._fish_item_id_for_quality(scene.FISH_RAIN_TROUT, scene.QUALITY_GOLD)
	scene._add_inventory_item(gold_rain_trout_item_id, 1)
	var lina_friendship_before_fish: int = scene._npc_friendship("lina")
	scene._on_npc_gift_selected(gold_rain_trout_item_id)
	_assert(scene._get_inventory_item_count(gold_rain_trout_item_id) == 0 and scene._npc_friendship("lina") == lina_friendship_before_fish + 8 and str(scene.status_message).contains("Loved") and str(scene.status_message).contains("scales") and str(_social_entry_by_id(scene._social_log_entries(), "lina").get("known_gifts", "")).contains("Rain Trout"), "Regression assertion 56ab failed.")
	scene.board_quest = {"id": "fish_hint_test", "requires": {scene.FISH_RAIN_TROUT: 2}}
	scene.board_quest_completed = false
	var fish_hint: String = scene._fish_context_hint_text(scene.FISH_RAIN_TROUT)
	_assert(str(fish_hint).contains("Board needs") and str(fish_hint).contains("Lina") and str(fish_hint).contains("love"), "Regression assertion 56ad failed.")
	scene.active_npc_id = "toma"
	scene.current_day = 4
	scene._add_inventory_item("fish_skewer_silver", 1)
	var toma_friendship_before_food: int = scene._npc_friendship("toma")
	scene._on_npc_gift_selected("fish_skewer_silver")
	_assert(scene._get_inventory_item_count("fish_skewer_silver") == 0 and scene._npc_friendship("toma") == toma_friendship_before_food + 4 and str(scene.status_message).contains("Liked") and str(scene.status_message).contains("fish dish") and str(_social_entry_by_id(scene._social_log_entries(), "toma").get("known_gifts", "")).contains("Fish Skewer"), "Regression assertion 56ac failed.")
	_assert(str(scene._known_gift_hint_text("fish_skewer_gold")).contains("Toma") and str(scene._known_gift_hint_text("fish_skewer_gold")).contains("like"), "Regression assertion 56ae failed.")
	scene.current_day = 32
	scene.current_weather = scene.WEATHER_SUNNY
	scene.npc_seen_events["finn_25"] = true
	_assert(scene.npc_actors.has("finn") and str(scene._npc_dialogue_text("finn")).contains("Water"), "Regression assertion 56af failed.")
	scene.current_day = 32
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 18 * 60
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 7
	var finn_candidate: Dictionary = scene._finn_rare_fish_candidate_for_today()
	var finn_candidate_name: String = scene._fish_name(str(finn_candidate.get("fish_id", "")))
	var finn_intel: String = scene._finn_rare_fish_intel_text()
	_assert(not finn_candidate.is_empty() and str(finn_intel).contains(finn_candidate_name), "Regression assertion 56ai failed.")
	var fishing_shop_subtitle := str(scene._fishing_shop_subtitle())
	_assert(fishing_shop_subtitle.contains(finn_candidate_name), "Regression assertion 56aj failed.")
	scene.gold = 100
	scene.fishing_shop_stock = {scene.FISH_BAIT: 20}
	scene._on_fishing_shop_purchase_requested(scene.FISH_BAIT, 3)
	_assert(scene.gold == 76 and scene._get_inventory_item_count(scene.FISH_BAIT) == 3 and int(scene.fishing_shop_stock.get(scene.FISH_BAIT, 0)) == 17, "Regression assertion 56ag failed.")
	scene.fishing_shop_stock[scene.CRAB_POT_MAINTENANCE_KIT] = 4
	scene._on_fishing_shop_purchase_requested(scene.CRAB_POT_MAINTENANCE_KIT, 1)
	_assert(scene.gold == 16 and scene._get_inventory_item_count(scene.CRAB_POT_MAINTENANCE_KIT) == 1 and int(scene.fishing_shop_stock.get(scene.CRAB_POT_MAINTENANCE_KIT, 0)) == 3, "Regression assertion 56ag1 failed.")
	scene.gold = 999
	scene.wood = 8
	scene.copper_ore = 3
	scene.fishing_rod_level = 1
	scene._on_fishing_shop_purchase_requested(scene._fishing_rod_upgrade_recipe_id(2), 1)
	_assert(scene._fishing_rod_level() == 2 and scene.gold == 819 and scene.wood == 0 and scene.copper_ore == 0, "Regression assertion 56ah failed.")
	_assert(scene._npc_friendship_level_name("orin") == "Stranger", "Regression assertion 56u failed.")
	scene._set_npc_friendship("orin", 10)
	_assert(scene._npc_friendship_level_name("orin") == "Acquaintance" and str(scene.status_message).contains("Acquaintance"), "Regression assertion 56v failed.")
	scene.unlocked_cooking_recipes = {"field_salad": true}
	scene._set_npc_friendship("lina", 25)
	_assert(scene._npc_friendship_level_name("lina") == "Friend" and scene._is_cooking_recipe_unlocked("berry_tart") and str(scene.status_message).contains("Berry Tart"), "Regression assertion 56w failed.")
	scene._set_npc_friendship("orin", 10)
	_assert(str(scene._town_calendar_text()).contains("Relationship event"), "Regression assertion 56i failed.")
	var relation_text := str(scene._npc_dialogue_text("orin"))
	_assert(relation_text.contains("Old Town Story") and bool(scene.npc_seen_events.get("orin_10", false)), "Regression assertion 56j failed.")
	scene.current_day = 12
	scene.active_npc_id = "mira"
	scene.crop_counts = {"turnip": 1, "potato": 0, "strawberry": 0}
	var friendship_before_birthday_gift: int = scene._npc_friendship("mira")
	scene._on_npc_gift_requested()
	_assert(str(scene.status_message).contains("birthday bonus") and str(scene.status_message).contains("Liked") and scene._npc_friendship("mira") == friendship_before_birthday_gift + 16, "Regression assertion 56l failed.")
	scene.current_day = 13
	_assert(scene._npc_gift_preference("mira", "stone") == "disliked" and scene._npc_gift_friendship_gain("mira", "stone") == 1, "Regression assertion 56t failed.")
	scene.current_day = 20
	scene.game_minutes = 9 * 60
	_assert(str(scene._festival_dialogue_text("toma")).contains("last nail"), "Regression assertion 56l1 failed.")
	scene.game_minutes = 12 * 60
	scene._sync_season_visuals()
	_assert(scene._festival_world_activity_id() == "spring_petals" and scene.town_map.festival_world_active and scene.town_map.is_festival_main_stall_cell(Vector2i(14, 10)) and scene.town_map.is_festival_activity_table_cell(Vector2i(19, 10)), "Regression assertion 56l2 failed.")
	_assert(str(scene._town_notice_text()).contains("Spring Bud Market") and str(scene._town_calendar_text()).contains("Festival today"), "Regression assertion 56m failed.")
	var notice_cards: Array = UI_THEME.intel_cards_from_lines(scene._town_notice_intel_lines(), false)
	_assert(notice_cards.size() == 3 and str(notice_cards[0].get("kind", "")) == "focus" and str(notice_cards[1].get("kind", "")) == "condition" and str(notice_cards[2].get("kind", "")) == "known", "Regression assertion 56m1 failed.")
	var festival_toma_schedule: Dictionary = scene._npc_schedule_for_now("toma")
	var festival_lina_schedule: Dictionary = scene._npc_schedule_for_now("lina")
	var festival_orin_schedule: Dictionary = scene._npc_schedule_for_now("orin")
	_assert(str(festival_toma_schedule.get("label", "")).contains("Spring Bud Market") and str(festival_lina_schedule.get("label", "")).contains("Spring Bud Market") and str(festival_orin_schedule.get("label", "")).contains("Spring Bud Market"), "Regression assertion 56n failed.")
	scene.npc_seen_events["lina_10"] = true
	scene.npc_seen_events["lina_25"] = true
	_assert(str(scene._npc_dialogue_text("lina")).contains("Spring Bud Market"), "Regression assertion 56o failed.")
	scene.gold = 0
	scene.seed_counts = {"turnip": 0, "potato": 0, "strawberry": 0}
	scene._use_festival_activity_table()
	_assert(scene.spring_petals_minigame.visible, "Regression assertion 56o1 failed.")
	scene.spring_petals_minigame.debug_finish(12)
	_assert(scene._spring_petals_minigame_score() == 12 and scene.gold == 36 and scene._seed_count("turnip") == 1 and str(scene._festival_dialogue_text("lina")).contains("12-point"), "Regression assertion 56o2 failed.")
	scene._close_reward_summary_panel()
	var friendship_before_festival: int = scene._npc_friendship("toma")
	scene._use_festival_main_stall()
	_assert(scene.festival_activity_panel.visible, "Regression assertion 56q panel failed.")
	scene._on_festival_activity_option_selected("join")
	_assert(scene.gold > 0 and scene._seed_count("turnip") == 3 and scene._npc_friendship("toma") == friendship_before_festival + 2 and bool(scene.festival_claimed_days.get("day_20", false)), "Regression assertion 56q failed.")
	var gold_after_festival: int = scene.gold
	scene._use_festival_main_stall()
	_assert(scene.gold == gold_after_festival and str(scene.status_message).contains("already joined"), "Regression assertion 56r failed.")
	scene.current_day = 36
	var birthday_toma_schedule: Dictionary = scene._npc_schedule_for_now("toma")
	_assert(str(birthday_toma_schedule.get("label", "")).contains("birthday") and birthday_toma_schedule.get("cell", Vector2i.ZERO) == Vector2i(14, 9), "Regression assertion 56p failed.")
	scene._save_game(false)
	scene.npc_friendships.clear()
	scene.npc_last_gift_days.clear()
	scene.npc_seen_events.clear()
	scene.npc_discovered_gifts.clear()
	scene.festival_claimed_days.clear()
	scene.festival_minigame_scores.clear()
	scene.current_location = scene.LOCATION_FARM
	scene._load_game()
	_assert(scene.current_location == scene.LOCATION_TOWN and int(scene.npc_friendships.get("orin", 0)) > 0, "Regression assertion 56g failed.")
	_assert(bool(scene.npc_seen_events.get("orin_10", false)), "Regression assertion 56k failed.")
	_assert(bool(scene.festival_claimed_days.get("day_20", false)), "Regression assertion 56s failed.")
	_assert(int(scene.festival_minigame_scores.get("spring_petals:20", 0)) == 12, "Regression assertion 56s1 failed.")
	_assert(str(_social_entry_by_id(scene._social_log_entries(), "orin").get("known_gifts", "")).contains("Loved"), "Regression assertion 56y failed.")
	scene._exit_town()
	_assert(scene.current_location == scene.LOCATION_FARM and scene.farm_ground.visible, "Regression assertion 56h failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _test_kitchen_cooking_and_food_buff() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.language = "en"
	scene.house_level = 3
	scene.mira_friendship = 0
	scene.crop_counts = {"turnip": 2, "potato": 1, "strawberry": 0}
	scene.fiber = 1
	scene.stamina = 50
	scene.daily_stamina_discount = 0
	scene.unlocked_cooking_recipes = {"field_salad": true}
	scene._open_kitchen_panel()
	var kitchen_recipes: Array = scene._cooking_recipes_for_panel()
	_assert(bool(kitchen_recipes[0].get("unlocked", false)), "Regression assertion 65 failed.")
	_assert(not bool(kitchen_recipes[1].get("unlocked", true)), "Regression assertion 66 failed.")
	_assert(not bool(kitchen_recipes[2].get("unlocked", true)), "Regression assertion 67 failed.")
	scene.crop_counts["strawberry"] = 2
	scene.wood = 1
	scene._on_craft_requested("berry_tart")
	_assert(scene._get_inventory_item_count("berry_tart") == 0, "Regression assertion 68 failed.")
	scene._close_crafting_panel()
	scene._use_home_tv()
	_assert(scene._is_cooking_recipe_unlocked("root_stew") and scene.last_tv_recipe_day == scene.current_day, "Regression assertion 69 failed.")
	scene._open_kitchen_panel()
	scene._on_craft_requested("root_stew")
	_assert(scene._crop_count("turnip") == 1 and scene._crop_count("potato") == 0, "Regression assertion 70 failed.")
	_assert(scene._get_inventory_item_count("root_stew") == 1, "Regression assertion 71 failed.")
	_assert(int(scene.cooked_counts.get("root_stew", 0)) == 1, "Regression assertion 72 failed.")
	scene._learn_cooking_recipe("berry_tart", "test")
	scene._on_craft_requested("berry_tart")
	_assert(scene._get_inventory_item_count("berry_tart") == 1, "Regression assertion 73 failed.")
	scene._remove_inventory_item("berry_tart", 1)
	scene.unlocked_cooking_recipes["fish_skewer"] = true
	var silver_carp_item_id: String = scene._fish_item_id_for_quality(scene.FISH_CARP, scene.QUALITY_SILVER)
	scene._add_inventory_item(silver_carp_item_id, 1)
	scene.wood = 1
	scene._on_cook_requested("fish_skewer")
	_assert(scene._get_inventory_item_count("fish_skewer_silver") == 1 and scene._get_inventory_item_count(silver_carp_item_id) == 0 and scene.wood == 0, "Regression assertion 73a failed.")
	scene._remove_inventory_item("fish_skewer_silver", 1)
	scene.unlocked_cooking_recipes["seafood_skewer"] = true
	scene._add_inventory_item(scene.CRAB_POT_SHRIMP, 1)
	scene.wood = 1
	scene._on_cook_requested("seafood_skewer")
	_assert(scene._get_inventory_item_count("seafood_skewer") == 1 and scene._get_inventory_item_count(scene.CRAB_POT_SHRIMP) == 0 and scene.wood == 0, "Regression assertion 73b failed.")
	scene._remove_inventory_item("seafood_skewer", 1)
	scene.unlocked_cooking_recipes["starfruit_pie"] = true
	scene._add_inventory_item("inventory_starfruit_gold", 1)
	scene.wood = 1
	scene._on_cook_requested("starfruit_pie")
	_assert(scene._get_inventory_item_count("starfruit_pie_gold") == 1 and scene._get_inventory_item_count("inventory_starfruit_gold") == 0 and scene.wood == 0, "Regression assertion 73c failed.")
	scene._remove_inventory_item("starfruit_pie_gold", 1)
	scene._close_crafting_panel()
	scene._open_food_select_panel()
	_assert(scene.food_select_panel.visible and scene.is_paused, "Regression assertion 74 failed.")
	var available_foods: Array = scene._available_foods()
	_assert(available_foods.size() == 1 and str(available_foods[0].get("id", "")) == "root_stew", "Regression assertion 75 failed.")
	scene._on_food_selected("root_stew")
	_assert(scene._get_inventory_item_count("root_stew") == 0, "Regression assertion 76 failed.")
	_assert(not scene.food_select_panel.visible, "Regression assertion 77 failed.")
	_assert(scene.stamina == 90, "Regression assertion 78 failed.")
	_assert(scene.daily_stamina_discount == 2, "Regression assertion 79 failed.")
	var before_spend: int = int(scene.stamina)
	scene._spend_stamina(10)
	_assert(scene.stamina == before_spend - 8, "Regression assertion 80 failed.")
	scene._sleep_and_advance_day(false)
	_assert(scene.daily_stamina_discount == 0 and str(scene.food_buff_message).is_empty(), "Regression assertion 81 failed.")
	scene._save_game(false)
	scene.cooked_counts = {}
	scene.unlocked_cooking_recipes = {}
	scene._load_game()
	_assert(int(scene.cooked_counts.get("root_stew", 0)) == 1, "Regression assertion 82 failed.")
	_assert(scene._is_cooking_recipe_unlocked("root_stew") and scene._is_cooking_recipe_unlocked("berry_tart"), "Regression assertion 83 failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _test_quality_crops_and_food() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.language = "en"
	scene.house_level = 3
	scene.unlocked_cooking_recipes = {"field_salad": true, "root_stew": true}
	scene.crop_counts = {"turnip": 0, "potato": 0, "strawberry": 0}
	scene.quality_crop_counts = {"turnip": {"gold": 1}, "potato": {"silver": 1}}
	_assert(scene._get_inventory_item_count("inventory_turnips_gold") == 1, "Regression assertion 84 failed.")
	var quality_item: Dictionary = scene._get_next_sellable_crop_item()
	_assert(str(quality_item.get("crop_id", "")) == "turnip" and str(quality_item.get("quality", "")) == scene.QUALITY_GOLD, "Regression assertion 85 failed.")
	scene._add_sell_box_crop("turnip", scene.QUALITY_GOLD, 1)
	scene._settle_sell_box()
	_assert(scene.last_income == 53 and scene.gold == 53, "Regression assertion 86 failed.")

	scene.gold = 0
	scene.last_income = 0
	scene.crop_counts = {"turnip": 0, "potato": 0, "strawberry": 0}
	scene.quality_crop_counts = {"turnip": {"gold": 1}, "potato": {"gold": 1}}
	scene._on_cook_requested("root_stew")
	_assert(scene._get_inventory_item_count("root_stew_gold") == 1, "Regression assertion 87 failed.")
	scene.stamina = 10
	scene._eat_food("root_stew_gold")
	_assert(scene.stamina == 70, "Regression assertion 88 failed.")
	scene._save_game(false)
	scene.quality_crop_counts = {}
	scene.crafted_items = {}
	scene._add_inventory_item("inventory_turnips_silver", 2)
	scene._save_game(false)
	scene.quality_crop_counts = {}
	scene._load_game()
	_assert(scene._get_inventory_item_count("inventory_turnips_silver") == 2, "Regression assertion 89 failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _test_farming_skill_quality() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.language = "en"
	scene.current_day = 2
	scene.farming_xp = 0
	var low_care_quality: String = scene._roll_harvest_quality("turnip", Vector2i(12, 8), {"care_days": 0, "growth_days": 3})
	var high_care_quality: String = scene._roll_harvest_quality("turnip", Vector2i(12, 8), {"care_days": 3, "growth_days": 3})
	_assert(int(scene.QUALITY_SCORE.get(high_care_quality, 0)) >= int(scene.QUALITY_SCORE.get(low_care_quality, 0)), "Regression assertion 90 failed.")
	var novice_quality: String = scene._roll_harvest_quality("turnip", Vector2i(12, 8), {"care_days": 3, "growth_days": 3})
	scene.farming_xp = scene.FARMING_XP_PER_LEVEL * 5
	var skilled_quality: String = scene._roll_harvest_quality("turnip", Vector2i(12, 8), {"care_days": 3, "growth_days": 3})
	_assert(int(scene.QUALITY_SCORE.get(skilled_quality, 0)) >= int(scene.QUALITY_SCORE.get(novice_quality, 0)), "Regression assertion 91 failed.")
	scene.farming_xp = 0
	var normal_soil_quality: String = scene._roll_harvest_quality("turnip", Vector2i(12, 8), {"care_days": 0, "growth_days": 3, "soil_quality": scene.SOIL_QUALITY_NORMAL})
	var quality_soil_quality: String = scene._roll_harvest_quality("turnip", Vector2i(12, 8), {"care_days": 0, "growth_days": 3, "soil_quality": scene.SOIL_QUALITY_QUALITY})
	_assert(int(scene.QUALITY_SCORE.get(quality_soil_quality, 0)) >= int(scene.QUALITY_SCORE.get(normal_soil_quality, 0)), "Regression assertion 92 failed.")
	var farm_cell := Vector2i(10, 10)
	scene.farming_xp = 0
	scene.farm_ground.till_cell(farm_cell)
	scene.farm_ground.plant_seed(farm_cell, "turnip", 1)
	scene.farm_ground.water_cell(farm_cell)
	var growable_crop_ids: Array[String] = ["turnip"]
	scene.farm_ground.advance_day(growable_crop_ids)
	var crop_info: Dictionary = scene.farm_ground.get_crop_info(farm_cell)
	_assert(int(crop_info.get("care_days", 0)) == 1, "Regression assertion 93 failed.")
	scene._on_player_harvest_requested(scene.farm_ground.cell_to_world_center(farm_cell + Vector2i.DOWN), Vector2.UP)
	_assert(scene.farming_xp == scene.FARMING_XP_PER_HARVEST, "Regression assertion 94 failed.")
	scene.farm_ground.till_cell(farm_cell)
	scene.farm_ground.plant_seed(farm_cell, "potato", 4)
	var saved_crop: Dictionary = scene.farm_ground.planted_cells[farm_cell]
	saved_crop["care_days"] = 2
	saved_crop["growth_stage"] = 2
	scene.farm_ground.planted_cells[farm_cell] = saved_crop
	scene._save_game(false)
	scene.farming_xp = 0
	scene.farm_ground.planted_cells.clear()
	scene._load_game()
	var restored_crop: Dictionary = scene.farm_ground.get_crop_info(farm_cell)
	_assert(scene.farming_xp == scene.FARMING_XP_PER_HARVEST, "Regression assertion 95 failed.")
	_assert(int(restored_crop.get("care_days", 0)) == 2, "Regression assertion 96 failed.")
	var fertilizer_cell := Vector2i(11, 10)
	scene.farm_ground.till_cell(fertilizer_cell)
	scene._add_inventory_item(scene.FERTILIZER_QUALITY, 1)
	scene._on_player_use_tool_requested(scene.farm_ground.cell_to_world_center(fertilizer_cell + Vector2i.DOWN), Vector2.UP)
	_assert(scene._get_inventory_item_count(scene.FERTILIZER_QUALITY) == 0, "Regression assertion 97 failed.")
	_assert(scene.farm_ground.get_soil_quality(fertilizer_cell) == scene.SOIL_QUALITY_QUALITY, "Regression assertion 98 failed.")
	scene._save_game(false)
	scene.farm_ground.soil_quality_cells.clear()
	scene._load_game()
	_assert(scene.farm_ground.get_soil_quality(fertilizer_cell) == scene.SOIL_QUALITY_QUALITY, "Regression assertion 99 failed.")
	scene.community_unlocks["greenhouse_marker"] = true
	scene._sync_community_hall_visuals()
	var greenhouse_cell := FarmGround.GREENHOUSE_RECT.position
	var winter_day: int = int(scene.DAYS_PER_SEASON) * 3 + 2
	scene.current_day = winter_day
	scene.selected_seed_crop_id = "turnip"
	scene.farm_ground.till_cell(greenhouse_cell)
	scene.farm_ground.plant_seed(greenhouse_cell, "turnip", 3)
	scene.farm_ground.water_cell(greenhouse_cell)
	scene.farm_ground.advance_day(scene._season_crop_ids(scene._get_season_index()))
	var greenhouse_crop: Dictionary = scene.farm_ground.get_crop_info(greenhouse_cell)
	_assert(not bool(greenhouse_crop.get("is_withered", true)) and int(greenhouse_crop.get("growth_stage", 0)) == 1, "Regression assertion 99a failed.")
	var winter_field_cell := Vector2i(12, 10)
	scene.farm_ground.till_cell(winter_field_cell)
	_assert(not scene._can_crop_grow_at_cell("turnip", winter_field_cell) and scene._can_crop_grow_at_cell("turnip", greenhouse_cell), "Regression assertion 99b failed.")
	scene.house_level = scene.HOUSE_MAX_LEVEL
	var greenhouse_watered_count: int = scene._apply_greenhouse_auto_water(false)
	_assert(greenhouse_watered_count > 0 and scene.farm_ground.is_watered_cell(greenhouse_cell), "Regression assertion 99c failed.")
	for bundle in scene.COMMUNITY_BUNDLE_DEFINITIONS:
		var bundle_data: Dictionary = bundle
		scene.community_bundles_completed[str(bundle_data.get("id", ""))] = true
	scene._sync_community_hall_visuals()
	var upgraded_greenhouse_cell := FarmGround.GREENHOUSE_UPGRADED_RECT.position
	_assert(scene._greenhouse_advanced_unlocked() and scene.farm_ground.is_greenhouse_plot_cell(upgraded_greenhouse_cell) and not FarmGround.GREENHOUSE_RECT.has_point(upgraded_greenhouse_cell), "Regression assertion 99d failed.")
	_assert(not scene._can_crop_grow_at_cell(scene.GREENHOUSE_RARE_CROP_ID, winter_field_cell) and scene._can_crop_grow_at_cell(scene.GREENHOUSE_RARE_CROP_ID, upgraded_greenhouse_cell) and scene._is_seed_sold_today(scene.GREENHOUSE_RARE_CROP_ID), "Regression assertion 99e failed.")
	_assert(scene._community_phase_two_unlocked() and scene._community_phase_two_log_entries().size() == scene.COMMUNITY_PHASE_TWO_DEFINITIONS.size(), "Regression assertion 99f failed.")
	var base_starfruit_stock: int = scene._daily_seed_stock(scene.GREENHOUSE_RARE_CROP_ID)
	scene._add_inventory_item("inventory_starfruit_gold", 2)
	scene._add_inventory_item("starfruit_pie", 1)
	_assert(scene._try_complete_ready_community_phase_two_goal(), "Regression assertion 99g failed.")
	_assert(scene._has_community_unlock("phase2_greenhouse_exports") and scene._get_inventory_item_count("inventory_starfruit_gold") == 0 and scene._get_inventory_item_count("starfruit_pie") == 0, "Regression assertion 99h failed.")
	_assert(scene._daily_seed_stock(scene.GREENHOUSE_RARE_CROP_ID) == base_starfruit_stock + 2 and scene._seed_count(scene.GREENHOUSE_RARE_CROP_ID) >= 2, "Regression assertion 99i failed.")
	_assert(scene._daily_seed_stock(scene.GREENHOUSE_RARE_CROP_ID) <= 6, "Regression assertion 99i1 failed.")
	scene._add_inventory_item("fish_storm_pike", 1)
	scene._add_inventory_item("fish_moon_eel", 1)
	scene.language = "en"
	var phase_two_notice_lines: Array[String] = scene._town_notice_intel_lines()
	_assert(scene._community_turn_in_alert_text().contains("Rare Fish Records") and phase_two_notice_lines.size() > 0 and phase_two_notice_lines[0].contains("turn-in ready"), "Regression assertion 99i2 failed.")
	var phase_two_confirm: Dictionary = scene._community_phase_two_confirm_data()
	_assert(str(phase_two_confirm.get("title", "")).contains("Rare Fish Records") and str(" ".join(phase_two_confirm.get("cost_lines", []))).contains("Moon Eel") and str(" ".join(phase_two_confirm.get("reward_lines", []))).contains("discount"), "Regression assertion 99i3 failed.")
	scene.community_unlocks["tackle_discount"] = true
	_assert(scene._try_complete_ready_community_phase_two_goal() and scene._has_community_unlock("phase2_rare_fish") and str(scene.status_message).contains("Display lit") and str(scene.interior_map.community_hall_recent_goal_id) == "rare_fish_records", "Regression assertion 99i4 failed.")
	_assert(scene._community_tackle_discount_percent() == 10, "Regression assertion 99j failed.")
	scene.mine_deepest_unlocked_floor = scene.MINE_ELEVATOR_INTERVAL
	scene.community_unlocks["mine_shortcut"] = true
	scene.community_unlocks["phase2_deep_mine"] = true
	_assert(scene._mine_shortcut_entry_floor() == scene.MINE_ELEVATOR_INTERVAL * 2, "Regression assertion 99k failed.")
	_assert(scene._mine_shortcut_entry_floor() - scene.MINE_ELEVATOR_INTERVAL == scene.MINE_ELEVATOR_INTERVAL, "Regression assertion 99k1 failed.")
	scene.coop_built = true
	scene.coop_level = 1
	scene.chicken_count = 2
	scene.duck_count = 0
	scene.chickens_fed_today = 0
	scene.coop_feed_stock = 2
	scene.community_unlocks["auto_feed_boost"] = true
	scene.community_unlocks["phase2_premium_animals"] = true
	scene._apply_coop_auto_feed()
	_assert(scene.chickens_fed_today == 2 and scene.coop_feed_stock == 0, "Regression assertion 99l failed.")
	scene._sync_community_hall_visuals()
	_assert(scene.farm_ground.phase_two_greenhouse_exports and scene.farm_ground.phase_two_deep_mine and scene.farm_ground.phase_two_premium_animals and scene.town_map.phase_two_rare_fish_records, "Regression assertion 99m failed.")
	_assert(scene.interior_map.community_hall_phase_two_completed.has("greenhouse_exports") and scene.interior_map.community_hall_phase_two_completed.has("rare_fish_records"), "Regression assertion 99n failed.")
	scene.language = "en"
	_assert(scene._community_hall_display_status_text("agriculture").contains("Starfruit") and scene._community_phase_two_npc_dialogue_text("finn").contains("Storm Pike"), "Regression assertion 99o failed.")
	var phase_two_entries: Array[Dictionary] = scene._community_phase_two_log_entries()
	var rare_fish_entry := {}
	for entry in phase_two_entries:
		var entry_data: Dictionary = entry
		if str(entry_data.get("id", "")) == "rare_fish_records":
			rare_fish_entry = entry_data
	_assert(str(rare_fish_entry.get("source_hint", "")).contains("rainy river") and scene._community_hall_display_status_text("fish").contains("Moon Eel"), "Regression assertion 99p failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _test_fishing_system() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.language = "en"
	scene.stamina = scene.MAX_STAMINA
	scene.current_day = 2
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 9 * 60
	var farm_day_fish: Array = scene._available_fish_ids(scene.FISH_LOCATION_FARM_POND)
	var town_day_fish: Array = scene._available_fish_ids(scene.FISH_LOCATION_TOWN_POND)
	var river_day_fish: Array = scene._available_fish_ids(scene.FISH_LOCATION_RIVER)
	_assert(farm_day_fish.has(scene.FISH_POND_MINNOW) and farm_day_fish.has(scene.FISH_SUNFISH) and not farm_day_fish.has(scene.FISH_TOWN_PERCH) and town_day_fish.has(scene.FISH_CARP) and town_day_fish.has(scene.FISH_LAKE_BASS) and river_day_fish.has(scene.FISH_RIVER_DACE), "Regression assertion 288a failed.")
	_assert(farm_day_fish.size() >= 5 and town_day_fish.size() >= 5 and river_day_fish.size() >= 5 and scene._fish_category_id(scene.FISH_SUNFISH) == "weather" and scene._fish_category_id(scene.FISH_POND_MINNOW) == "common", "Regression assertion 288a1 failed.")
	scene.current_weather = scene.WEATHER_RAIN
	_assert(scene._available_fish_ids(scene.FISH_LOCATION_FARM_POND).has(scene.FISH_RAIN_TROUT) and scene._available_fish_ids(scene.FISH_LOCATION_RIVER).has(scene.FISH_CATFISH), "Regression assertion 288b failed.")
	scene.current_day = 2
	scene.game_minutes = 12 * 60
	scene.fishing_xp = 0
	var rainy_river_fish: Array[String] = scene._available_fish_ids(scene.FISH_LOCATION_RIVER)
	_assert(rainy_river_fish.has(scene.FISH_STORM_PIKE), "Regression assertion 288d failed.")
	_assert(not rainy_river_fish.has(scene.FISH_THUNDER_KING), "Regression assertion 288d1 failed.")
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 6
	_assert(scene._available_fish_ids(scene.FISH_LOCATION_RIVER).has(scene.FISH_THUNDER_KING), "Regression assertion 288d2 failed.")
	_assert(str(scene._finn_rare_fish_intel_text()).contains("Thunder King") or str(scene._finn_rare_fish_intel_text()).contains("Legend"), "Regression assertion 288d3 failed.")
	scene.fish_records[scene.FISH_THUNDER_KING] = {"caught": true, "count": 1, "max_size": 128, "best_quality": scene.QUALITY_GOLD, "perfect_count": 1, "first_caught_day": scene.current_day}
	_assert(not scene._available_fish_ids(scene.FISH_LOCATION_RIVER).has(scene.FISH_THUNDER_KING), "Regression assertion 288d4 failed.")
	scene.fish_records.erase(scene.FISH_THUNDER_KING)
	scene.current_weather = scene.WEATHER_SUNNY
	scene.current_day = 32
	scene.game_minutes = 21 * 60
	_assert(scene._available_fish_ids(scene.FISH_LOCATION_TOWN_POND).has(scene.FISH_NIGHT_EEL) and scene._available_fish_ids(scene.FISH_LOCATION_BEACH).has(scene.FISH_NIGHT_EEL), "Regression assertion 288c failed.")
	var summer_night_beach_fish: Array[String] = scene._available_fish_ids(scene.FISH_LOCATION_BEACH)
	_assert(summer_night_beach_fish.has(scene.FISH_MOON_EEL) and summer_night_beach_fish.has(scene.FISH_TIDE_FLOUNDER) and summer_night_beach_fish.size() >= 5, "Regression assertion 288e failed.")
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 7
	_assert(scene._available_fish_ids(scene.FISH_LOCATION_BEACH).has(scene.FISH_SUNSET_MARLIN), "Regression assertion 288e1 failed.")
	scene.current_day = 86
	scene.game_minutes = 11 * 60
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 6
	var winter_town_fish: Array[String] = scene._available_fish_ids(scene.FISH_LOCATION_TOWN_POND)
	_assert(winter_town_fish.has(scene.FISH_FROST_CARP) and winter_town_fish.has(scene.FISH_CRYSTAL_CARP) and winter_town_fish.has(scene.FISH_SILVER_SHINER) and winter_town_fish.size() >= 5, "Regression assertion 288f failed.")
	scene.current_location = scene.LOCATION_MINE
	scene.mine_map.set_floor(3)
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 5
	var cave_lake_cell: Vector2i = scene.mine_map.UNDERGROUND_LAKE_CELLS[0]
	var underground_fish: Array[String] = scene._available_fish_ids(scene.FISH_LOCATION_UNDERGROUND_LAKE)
	_assert(scene.mine_map.is_lake_cell(cave_lake_cell) and scene._fishing_location_id_for_cell(cave_lake_cell) == scene.FISH_LOCATION_UNDERGROUND_LAKE and underground_fish.has(scene.FISH_CAVE_GHOSTFISH) and underground_fish.has(scene.FISH_CAVE_MINNOW) and underground_fish.size() >= 5, "Regression assertion 288f1 failed.")
	scene.current_location = scene.LOCATION_FARM
	scene.current_day = 2
	scene.game_minutes = 12 * 60
	scene.fishing_xp = 0
	_assert(not scene._available_fish_ids(scene.FISH_LOCATION_TOWN_POND).has(scene.FISH_GOLDEN_KOI), "Regression assertion 288g failed.")
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 5
	_assert(scene._available_fish_ids(scene.FISH_LOCATION_TOWN_POND).has(scene.FISH_GOLDEN_KOI) and scene._fish_selection_weight(scene.FISH_GOLDEN_KOI, true) > scene._fish_selection_weight(scene.FISH_STORM_PIKE, false), "Regression assertion 288h failed.")
	scene.current_day = 2
	scene.game_minutes = 9 * 60
	scene.fishing_rod_level = 3
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 6
	scene.crafted_items[scene.FISH_BAIT] = 1
	scene.player.global_position = scene.farm_ground.cell_to_world_center(Vector2i(30, 12))
	var near_cast_cell: Vector2i = scene._fishing_cast_cell_for_distance(scene.farm_ground.cell_to_world_center(Vector2i(30, 12)), Vector2.DOWN, 1)
	var far_cast_cell: Vector2i = scene._fishing_cast_target_cell(scene.farm_ground.cell_to_world_center(Vector2i(30, 12)), Vector2.DOWN, 1.0)
	_assert(scene._is_fishable_water_cell(near_cast_cell) and scene._is_fishable_water_cell(far_cast_cell) and far_cast_cell.y > near_cast_cell.y, "Regression assertion 288i failed.")
	_assert(scene._fish_selection_weight(scene.FISH_STORM_PIKE, "", 3) == scene._fish_selection_weight(scene.FISH_STORM_PIKE, "", 0), "Regression assertion 288j failed.")
	var before_stamina: int = int(scene.stamina)
	var expected_fishing_cost: int = scene._stamina_cost(scene._fishing_stamina_cost())
	scene._try_fish_at_water(scene.farm_ground.cell_to_world_center(Vector2i(30, 12)), Vector2.DOWN, far_cast_cell, 4, 1.0)
	_assert(before_stamina - int(scene.stamina) == expected_fishing_cost and expected_fishing_cost < scene.FISHING_STAMINA_COST, "Regression assertion 289 failed.")
	_assert(scene.fishing_minigame.visible and not scene.pending_fishing_data.is_empty(), "Regression assertion 290 failed.")
	_assert(scene._get_inventory_item_count(scene.FISH_BAIT) == 0 and bool(scene.pending_fishing_data.get("bait_used", false)), "Regression assertion 290d failed.")
	_assert(int(scene.pending_fishing_data.get("cast_distance", 0)) == 4 and float(scene.pending_fishing_data.get("cast_power", 0.0)) == 1.0, "Regression assertion 290af failed.")
	_assert(int(scene.fishing_minigame.rod_level) == 3 and float(scene.fishing_minigame.catch_bar_height) > 0.34, "Regression assertion 290e failed.")
	var pending_fish_id := str(scene.pending_fishing_data.get("fish_id", ""))
	_assert(str(scene.fishing_minigame.behavior) == scene._fish_behavior(pending_fish_id) and not bool(scene.pending_fishing_data.get("is_trash", false)), "Regression assertion 290i failed.")
	_assert(bool(scene.fishing_minigame.is_rare_fish) == scene._is_rare_fish_for_feedback(pending_fish_id, false), "Regression assertion 290ar failed.")
	_assert(is_equal_approx(float(scene.fishing_minigame.behavior_intensity), scene._fish_behavior_intensity(pending_fish_id)), "Regression assertion 290l failed.")
	var pending_profile: Dictionary = scene._fish_behavior_profile(pending_fish_id)
	_assert(is_equal_approx(float(scene.fishing_minigame.behavior_speed), float(pending_profile.get("speed", 1.0))) and is_equal_approx(float(scene.fishing_minigame.behavior_pause), float(pending_profile.get("pause", 0.28))), "Regression assertion 290l1 failed.")
	var easy_profile: Dictionary = scene._fish_behavior_profile(scene.FISH_ANCHOVY)
	var hard_profile: Dictionary = scene._fish_behavior_profile(scene.FISH_OBSIDIAN_EEL)
	var easy_candidates: Array[String] = [scene.FISH_ANCHOVY]
	var hard_candidates: Array[String] = [scene.FISH_OBSIDIAN_EEL]
	_assert(scene._fishing_difficulty(scene.FISH_OBSIDIAN_EEL, hard_candidates) > scene._fishing_difficulty(scene.FISH_ANCHOVY, easy_candidates) and float(hard_profile.get("speed", 1.0)) > float(easy_profile.get("speed", 1.0)) and float(hard_profile.get("pause", 0.0)) < float(easy_profile.get("pause", 0.0)), "Regression assertion 290l2 failed.")
	var simulator_pending_data: Dictionary = {
		"difficulty": float(scene.fishing_minigame.difficulty),
		"behavior": str(scene.fishing_minigame.behavior),
		"behavior_intensity": float(scene.fishing_minigame.behavior_intensity),
		"behavior_speed": float(scene.fishing_minigame.behavior_speed),
		"behavior_pause": float(scene.fishing_minigame.behavior_pause),
		"behavior_burst": float(scene.fishing_minigame.behavior_burst),
		"behavior_bias": float(scene.fishing_minigame.behavior_bias),
		"behavior_reverse": float(scene.fishing_minigame.behavior_reverse),
		"rod_level": int(scene.fishing_minigame.rod_level),
		"skill_bar_bonus": float(scene.fishing_minigame.skill_bar_bonus),
		"tackle_bar_bonus": float(scene.fishing_minigame.tackle_bar_bonus),
		"escape_loss_multiplier": float(scene.fishing_minigame.escape_loss_multiplier),
	}
	_assert(is_equal_approx(float(scene.fishing_minigame.catch_bar_height), FishingMinigameSimulator.catch_bar_height(simulator_pending_data)), "Regression assertion 290l3 failed.")
	var dart_simulator_data: Dictionary = {
		"difficulty": 1.0,
		"behavior": "dart",
		"behavior_intensity": 1.1,
		"behavior_speed": 1.05,
		"skill_bar_bonus": 0.0,
		"tackle_bar_bonus": 0.0,
		"rod_level": 1,
		"escape_loss_multiplier": 1.0,
	}
	scene.fishing_minigame.difficulty = float(dart_simulator_data.get("difficulty", 1.0))
	scene.fishing_minigame.behavior = "dart"
	scene.fishing_minigame.behavior_intensity = float(dart_simulator_data.get("behavior_intensity", 1.0))
	scene.fishing_minigame.behavior_speed = float(dart_simulator_data.get("behavior_speed", 1.0))
	scene.fishing_minigame.escape_loss_multiplier = 1.0
	_assert(is_equal_approx(scene.fishing_minigame._fish_behavior_speed(), FishingMinigameSimulator.fish_behavior_speed(1.0, "dart", 1.1, 1.05)), "Regression assertion 290l4 failed.")
	var real_dart_gain: float = 0.24 - scene.fishing_minigame.difficulty * 0.025 + 0.035 + scene.fishing_minigame._novice_ease() * 0.035
	var real_dart_loss: float = (0.16 + scene.fishing_minigame.difficulty * 0.045 - scene.fishing_minigame._novice_ease() * 0.035) * scene.fishing_minigame.escape_loss_multiplier
	_assert(is_equal_approx(real_dart_gain, FishingMinigameSimulator.catch_gain_rate(dart_simulator_data)) and is_equal_approx(real_dart_loss, FishingMinigameSimulator.escape_loss_rate(dart_simulator_data)), "Regression assertion 290l5 failed.")
	_assert(scene.fishing_minigame.has_signal("feedback_requested") and not scene.feedback_layer._tone_for_kind("fishing_treasure_chime").is_empty() and not scene.feedback_layer._tone_for_kind("fishing_trash_bite").is_empty(), "Regression assertion 290k failed.")
	scene._add_inventory_item(scene.TACKLE_CORK_BOBBER, 1)
	scene._add_inventory_item(scene.TACKLE_TREASURE_BOBBER, 1)
	scene._add_inventory_item(scene.TACKLE_STEADY_BOBBER, 1)
	scene.equipped_fishing_tackle_id = scene.TACKLE_CORK_BOBBER
	_assert(scene._fishing_tackle_bar_bonus() > 0.0 and scene._fishing_treasure_speed_bonus() == 0.0 and scene._fishing_escape_loss_multiplier() == 1.0, "Regression assertion 290o failed.")
	_assert(scene._fishing_tackle_remaining_durability(scene.TACKLE_CORK_BOBBER) == scene._fishing_tackle_max_durability(scene.TACKLE_CORK_BOBBER), "Regression assertion 290ac failed.")
	scene.fishing_tackle_durability[scene.TACKLE_CORK_BOBBER] = 1
	var broken_tackle_text: String = scene._consume_equipped_fishing_tackle_durability(Vector2i(30, 12))
	_assert(not broken_tackle_text.is_empty() and scene.equipped_fishing_tackle_id.is_empty() and scene._get_inventory_item_count(scene.TACKLE_CORK_BOBBER) == 0, "Regression assertion 290ad failed.")
	scene._add_inventory_item(scene.TACKLE_CORK_BOBBER, 1)
	scene._add_inventory_item(scene.TACKLE_CORK_BOBBER, 1)
	scene.equipped_fishing_tackle_id = scene.TACKLE_CORK_BOBBER
	scene.fishing_tackle_durability[scene.TACKLE_CORK_BOBBER] = 1
	var spare_tackle_text: String = scene._consume_equipped_fishing_tackle_durability(Vector2i(30, 12))
	_assert(not spare_tackle_text.is_empty() and scene.equipped_fishing_tackle_id == scene.TACKLE_CORK_BOBBER and scene._get_inventory_item_count(scene.TACKLE_CORK_BOBBER) == 1 and scene._fishing_tackle_remaining_durability(scene.TACKLE_CORK_BOBBER) == scene._fishing_tackle_max_durability(scene.TACKLE_CORK_BOBBER), "Regression assertion 290ae failed.")
	scene.equipped_fishing_tackle_id = scene.TACKLE_TREASURE_BOBBER
	_assert(scene._fishing_tackle_bar_bonus() == 0.0 and scene._fishing_treasure_speed_bonus() > 0.0 and scene._fishing_escape_loss_multiplier() == 1.0, "Regression assertion 290q failed.")
	scene.equipped_fishing_tackle_id = scene.TACKLE_STEADY_BOBBER
	_assert(scene._fishing_tackle_bar_bonus() == 0.0 and scene._fishing_treasure_speed_bonus() == 0.0 and scene._fishing_escape_loss_multiplier() < 1.0, "Regression assertion 290r failed.")
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL
	scene.fishing_rod_level = 1
	scene.gold = 999
	var locked_cork_product: Dictionary = scene._fishing_tackle_product_for_shop(scene.TACKLE_CORK_BOBBER)
	_assert(int(locked_cork_product.get("max_purchase_amount", 0)) == 0 and str(locked_cork_product.get("status_en", "")).contains("Fishing Lv.2"), "Regression assertion 290t failed.")
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 3
	var rod_locked_treasure_product: Dictionary = scene._fishing_tackle_product_for_shop(scene.TACKLE_TREASURE_BOBBER)
	_assert(int(rod_locked_treasure_product.get("max_purchase_amount", 0)) == 0 and str(rod_locked_treasure_product.get("status_en", "")).contains("Rod Lv.2"), "Regression assertion 290u failed.")
	scene.fishing_rod_level = 2
	var unlocked_treasure_product: Dictionary = scene._fishing_tackle_product_for_shop(scene.TACKLE_TREASURE_BOBBER)
	_assert(int(unlocked_treasure_product.get("max_purchase_amount", 0)) >= 1 and str(scene._fishing_tackle_progression_text()).contains("Steady"), "Regression assertion 290v failed.")
	scene.fishing_bait_enabled = false
	scene.equipped_fishing_bait_id = scene.FISH_BAIT
	scene.crafted_items[scene.FISH_BAIT] = 1
	_assert(scene._consume_fishing_bait().is_empty() and scene._get_inventory_item_count(scene.FISH_BAIT) == 1, "Regression assertion 290s failed.")
	scene.fishing_bait_enabled = true
	scene.equipped_fishing_bait_id = scene.FISH_BAIT
	_assert(scene._fishing_wait_time(Vector2i(30, 12), scene.FISH_BAIT) < scene._fishing_wait_time(Vector2i(30, 12), ""), "Regression assertion 290w failed.")
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL
	scene.fishing_rod_level = 1
	var locked_advanced_bait_product: Dictionary = scene._fishing_bait_product_for_shop(scene.FISH_BAIT_ADVANCED)
	_assert(int(locked_advanced_bait_product.get("max_purchase_amount", 0)) == 0 and str(locked_advanced_bait_product.get("status_en", "")).contains("Fishing Lv.2"), "Regression assertion 290x failed.")
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 2
	var unlocked_advanced_bait_product: Dictionary = scene._fishing_bait_product_for_shop(scene.FISH_BAIT_ADVANCED)
	_assert(int(unlocked_advanced_bait_product.get("max_purchase_amount", 0)) >= 1 and scene._fish_selection_weight(scene.FISH_STORM_PIKE, scene.FISH_BAIT_ADVANCED) == scene._fish_selection_weight(scene.FISH_STORM_PIKE, scene.FISH_BAIT), "Regression assertion 290y failed.")
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 3
	scene.fishing_rod_level = 1
	var rod_locked_magnet_bait_product: Dictionary = scene._fishing_bait_product_for_shop(scene.FISH_BAIT_MAGNET)
	_assert(int(rod_locked_magnet_bait_product.get("max_purchase_amount", 0)) == 0 and str(rod_locked_magnet_bait_product.get("status_en", "")).contains("Rod Lv.2"), "Regression assertion 290z failed.")
	scene.fishing_rod_level = 2
	var unlocked_magnet_bait_product: Dictionary = scene._fishing_bait_product_for_shop(scene.FISH_BAIT_MAGNET)
	_assert(int(unlocked_magnet_bait_product.get("max_purchase_amount", 0)) >= 1 and scene._fishing_bait_treasure_bonus(scene.FISH_BAIT_MAGNET) > scene._fishing_bait_treasure_bonus(scene.FISH_BAIT), "Regression assertion 290aa failed.")
	scene._add_inventory_item(scene.FISH_BAIT_ADVANCED, 1)
	scene.equipped_fishing_bait_id = scene.FISH_BAIT_ADVANCED
	var consumed_bait_id: String = scene._consume_fishing_bait()
	_assert(consumed_bait_id == scene.FISH_BAIT_ADVANCED and scene._get_inventory_item_count(scene.FISH_BAIT_ADVANCED) == 0, "Regression assertion 290ab failed.")
	scene.fishing_rod_level = 3
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 6
	scene._reset_fishing_shop_stock()
	var fishing_shop_products: Array[Dictionary] = []
	for bait_id in scene.FISHING_BAIT_IDS:
		fishing_shop_products.append(scene._fishing_bait_product_for_shop(str(bait_id)))
	for tackle_id in scene.FISHING_TACKLE_IDS:
		fishing_shop_products.append(scene._fishing_tackle_product_for_shop(tackle_id))
	fishing_shop_products.append(scene._crab_pot_maintenance_kit_product_for_shop())
	var fishing_shop_product_ids: Array[String] = []
	for product in fishing_shop_products:
		fishing_shop_product_ids.append(str(product.get("crop_id", "")))
	_assert(fishing_shop_product_ids.has(scene.FISH_BAIT_ADVANCED) and fishing_shop_product_ids.has(scene.FISH_BAIT_MAGNET) and fishing_shop_product_ids.has(scene.TACKLE_CORK_BOBBER) and fishing_shop_product_ids.has(scene.TACKLE_TREASURE_BOBBER) and fishing_shop_product_ids.has(scene.TACKLE_STEADY_BOBBER) and fishing_shop_product_ids.has(scene.CRAB_POT_MAINTENANCE_KIT), "Regression assertion 290p failed.")
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 7 - 2
	scene.fishing_minigame.force_finish_with_quality(true, true)
	await process_frame
	var perfect_fish_item_id: String = scene._fish_item_id_for_quality(pending_fish_id, scene.QUALITY_GOLD)
	_assert(scene._get_inventory_item_count(perfect_fish_item_id) >= 1, "Regression assertion 290a failed.")
	_assert(scene.fishing_xp >= scene.FISHING_XP_PER_LEVEL * 7, "Regression assertion 290f failed.")
	var fishing_loot_lines: String = " ".join(scene.reward_summary_panel.rewards)
	_assert(scene.reward_summary_panel.visible and (str(scene.reward_summary_panel.title).contains("钓鱼") or str(scene.reward_summary_panel.title).contains("Fishing")), "Regression assertion 290ae failed.")
	_assert(fishing_loot_lines.contains("XP") and (fishing_loot_lines.contains("售价") or fishing_loot_lines.contains("value")) and (fishing_loot_lines.contains("完美") or fishing_loot_lines.contains("Perfect")), "Regression assertion 290af failed.")
	_assert(str(scene.reward_summary_panel.display_mode) == "fishing" and int(scene.reward_summary_panel.fishing_data.get("xp_after", 0)) > int(scene.reward_summary_panel.fishing_data.get("xp_before", 0)) and bool(scene.reward_summary_panel.fishing_data.get("perfect", false)) and bool(scene.reward_summary_panel.fishing_data.get("fly_to_bag", false)), "Regression assertion 290ag failed.")
	_assert(bool(scene.reward_summary_panel.fishing_data.get("level_up", false)) and int(scene.reward_summary_panel.fishing_data.get("level_after", 0)) >= 7 and (scene.reward_summary_panel.fishing_data.get("level_up_lines", []) as Array).size() >= 2, "Regression assertion 290al failed.")
	scene._open_fishing_loot_summary(scene.FISH_THUNDER_KING, scene._fish_name(scene.FISH_THUNDER_KING), 128, scene.QUALITY_GOLD, 20, 390, true, "", false, scene.fishing_xp, scene.fishing_xp + 20, true, true)
	_assert(bool(scene.reward_summary_panel.fishing_data.get("legendary", false)) and bool(scene.reward_summary_panel.fishing_data.get("first_legendary", false)) and str(scene.reward_summary_panel.fishing_data.get("fish_id", "")) == scene.FISH_THUNDER_KING and str(" ".join(scene.reward_summary_panel.rewards)).contains("Legendary"), "Regression assertion 290am failed.")
	scene._record_fish_catch(scene.FISH_THUNDER_KING, 128, scene.QUALITY_GOLD, true)
	var thunder_entry := _fish_log_entry_by_id(scene._quest_log_data().get("fish", []), scene.FISH_THUNDER_KING)
	_assert(bool(thunder_entry.get("legendary", false)) and bool(thunder_entry.get("discovered", false)) and str(scene._finn_dialogue_text()).contains("legendary"), "Regression assertion 290an failed.")
	_assert(not scene.feedback_layer._tone_for_kind("fishing_legendary_catch").is_empty(), "Regression assertion 290ao failed.")
	var thunder_record: Dictionary = scene.fish_records.get(scene.FISH_THUNDER_KING, {})
	var trophy_entries: Array[Dictionary] = scene._legendary_fish_trophy_entries()
	var thunder_trophy := _fish_log_entry_by_id(trophy_entries, scene.FISH_THUNDER_KING)
	_assert(int(thunder_record.get("first_caught_day", 0)) == scene.current_day and trophy_entries.size() == 4 and bool(thunder_trophy.get("caught", false)) and int(thunder_trophy.get("max_size", 0)) == 128 and str(thunder_trophy.get("first_caught_date", "")).length() > 0, "Regression assertion 290ap failed.")
	_assert(scene.interior_map.is_fish_trophy_cell(scene.interior_map.HOME_FISH_TROPHY_CELL), "Regression assertion 290aq failed.")
	scene._update_fish_trophy_panel()
	scene.fish_trophy_panel.open_panel()
	_assert(scene.fish_trophy_panel.visible and scene.fish_trophy_panel.entries.size() == 8 and int(scene.fish_trophy_panel.summary.get("legendary", 0)) >= 1 and int(scene.fish_trophy_panel.summary.get("aquatic_total", 0)) == 4, "Regression assertion 290ar failed.")
	_assert(int(scene.interior_map.aquatic_display_lit_count) >= 1 and int(scene.interior_map.aquatic_display_total_count) == 8, "Regression assertion 290ar1 failed.")
	scene.fish_trophy_panel.close_panel()
	for legendary_id in [scene.FISH_SUNSET_MARLIN, scene.FISH_CRYSTAL_CARP, scene.FISH_CAVE_GHOSTFISH]:
		scene._record_fish_catch(legendary_id, 120, scene.QUALITY_GOLD, true)
	_assert(scene._can_claim_legendary_display_reward() and scene._aquatic_display_level() >= 2, "Regression assertion 290ar2 failed.")
	var gold_before_legendary_display_reward: int = scene.gold
	var treasure_bobber_before: int = scene._get_inventory_item_count(scene.TACKLE_TREASURE_BOBBER)
	_assert(scene._claim_aquatic_display_reward(), "Regression assertion 290ar3 failed.")
	_assert(bool(scene.claimed_collection_rewards.get("legendary_display", false)) and scene.gold == gold_before_legendary_display_reward + 300 and scene._get_inventory_item_count(scene.TACKLE_TREASURE_BOBBER) == treasure_bobber_before + 1 and scene.reward_summary_panel.visible, "Regression assertion 290ar4 failed.")
	_assert(not scene._claim_aquatic_display_reward() and scene.gold == gold_before_legendary_display_reward + 300, "Regression assertion 290ar5 failed.")
	scene.reward_summary_panel.close_panel()
	var quick_accept_event := InputEventAction.new()
	quick_accept_event.action = "use_tool"
	quick_accept_event.pressed = true
	scene._input(quick_accept_event)
	_assert(not scene.reward_summary_panel.visible, "Regression assertion 290ah failed.")
	_assert(scene.fishing_cast_cached_cell != Vector2i(-9999, -9999) and scene._can_use_cached_fishing_cast(scene._get_player_foot_position()), "Regression assertion 290aj failed.")
	var recast_started: bool = scene._try_start_fishing_cast_charge(scene._get_player_foot_position(), Vector2.LEFT)
	_assert(recast_started and scene.fishing_cast_charging and scene.fishing_cast_use_cached_target, "Regression assertion 290ak failed.")
	scene._cancel_fishing_cast_charge()
	scene.reward_summary_panel.open_panel({"mode": "fishing", "title": "Fishing Catch", "subtitle": "Test 30cm", "rewards": ["Experience: +10 XP"], "fishing": {"xp_before": 0, "xp_after": 10, "xp_per_level": scene.FISHING_XP_PER_LEVEL, "fly_to_bag": true}})
	var enter_event := InputEventKey.new()
	enter_event.keycode = KEY_ENTER
	enter_event.pressed = true
	scene._input(enter_event)
	_assert(not scene.reward_summary_panel.visible, "Regression assertion 290ai failed.")
	_assert(int(scene.fish_records.get(pending_fish_id, {}).get("max_size", 0)) > 0 and str(scene.fish_records.get(pending_fish_id, {}).get("best_quality", "")) == scene.QUALITY_GOLD, "Regression assertion 290b failed.")
	var fish_log_entries: Array = scene._quest_log_data().get("fish", [])
	_assert(_fish_log_entry_discovered(fish_log_entries, pending_fish_id), "Regression assertion 290c failed.")
	var sea_bream_entry := _fish_log_entry_by_id(fish_log_entries, scene.FISH_SEA_BREAM)
	_assert((sea_bream_entry.get("location_ids", []) as Array).has(scene.FISH_LOCATION_BEACH), "Regression assertion 290g failed.")
	scene._record_crab_pot_catch(scene.CRAB_POT_RIVER_CRAB, 2)
	fish_log_entries = scene._quest_log_data().get("fish", [])
	var crab_entry := _fish_log_entry_by_id(fish_log_entries, scene.CRAB_POT_RIVER_CRAB)
	_assert(bool(crab_entry.get("discovered", false)) and str(crab_entry.get("source", "")) == "crab_pot" and str(crab_entry.get("category_id", "")) == "crab_pot" and int(crab_entry.get("count", 0)) == 2, "Regression assertion 290c1 failed.")
	scene._update_fish_trophy_panel()
	var aquatic_display_entry := _fish_log_entry_by_id(scene.fish_trophy_panel.entries, scene.CRAB_POT_RIVER_CRAB)
	_assert(bool(aquatic_display_entry.get("caught", false)) and str(aquatic_display_entry.get("section", "")) == "aquatic" and int(scene.fish_trophy_panel.summary.get("aquatic", 0)) >= 1, "Regression assertion 290c1a failed.")
	_assert(int(scene.interior_map.aquatic_display_lit_count) >= 2, "Regression assertion 290c1b failed.")
	var shrimp_entry := _fish_log_entry_by_id(fish_log_entries, scene.CRAB_POT_SHRIMP)
	_assert(not shrimp_entry.is_empty() and not bool(shrimp_entry.get("discovered", false)), "Regression assertion 290c2 failed.")
	scene.quest_log_panel.set_quest_data(scene._quest_log_data())
	scene.quest_log_panel.active_fish_filter = scene.FISH_LOCATION_BEACH
	var beach_fish_entries: Array = scene.quest_log_panel._filtered_fish_entries()
	_assert(_fish_log_entry_exists(beach_fish_entries, scene.FISH_SEA_BREAM) and not _fish_log_entry_exists(beach_fish_entries, scene.FISH_POND_MINNOW), "Regression assertion 290h failed.")
	scene.quest_log_panel.active_fish_filter = scene.FISH_LOCATION_RIVER
	var river_entries: Array = scene.quest_log_panel._filtered_fish_entries()
	_assert(_fish_log_entry_exists(river_entries, scene.CRAB_POT_RIVER_CRAB), "Regression assertion 290h1 failed.")
	scene._record_crab_pot_catch(scene.CRAB_POT_SHRIMP, 1)
	scene._record_crab_pot_catch(scene.CRAB_POT_CLAM, 1)
	scene._record_crab_pot_catch(scene.CRAB_POT_CRAYFISH, 1)
	_assert(scene._can_claim_crab_pot_collection_reward() and scene._finn_dialogue_text().contains("collection reward"), "Regression assertion 290h2 failed.")
	_assert(int(scene.interior_map.aquatic_display_lit_count) == scene._aquatic_display_lit_count(), "Regression assertion 290h1a failed.")
	_assert(scene._can_claim_aquatic_display_master_reward() and scene._aquatic_display_level() == 3 and int(scene.interior_map.aquatic_display_level) == 3, "Regression assertion 290h1b failed.")
	var gold_before_master_display_reward: int = scene.gold
	var magnet_bait_before_master_reward: int = scene._get_inventory_item_count(scene.FISH_BAIT_MAGNET)
	var finn_friendship_before_master_reward: int = scene._npc_friendship("finn")
	_assert(scene._current_npc_quest("finn").is_empty(), "Regression assertion 290h1b2 failed.")
	_assert(scene._claim_aquatic_display_reward(), "Regression assertion 290h1c failed.")
	_assert(bool(scene.claimed_collection_rewards.get("aquatic_display_master", false)) and scene.gold == gold_before_master_display_reward + 500 and scene._get_inventory_item_count(scene.FISH_BAIT_MAGNET) == magnet_bait_before_master_reward + 3 and scene._npc_friendship("finn") == finn_friendship_before_master_reward + 8 and str(scene._aquatic_display_next_reward_text()).contains("complete"), "Regression assertion 290h1d failed.")
	scene.reward_summary_panel.close_panel()
	var finn_survey_quest: Dictionary = scene._current_npc_quest("finn")
	_assert(str(finn_survey_quest.get("id", "")) == "finn_water_survey" and str(scene._finn_dialogue_text()).contains("survey"), "Regression assertion 290h1e failed.")
	scene._add_inventory_item(scene.FISH_CARP, 1)
	scene._add_inventory_item(scene._fish_item_id_for_quality(scene.FISH_TOWN_PERCH, scene.QUALITY_GOLD), 1)
	scene._add_inventory_item(scene.CRAB_POT_RIVER_CRAB, 1)
	scene._add_inventory_item(scene.CRAB_POT_SHRIMP, 1)
	_assert(scene._can_complete_quest(finn_survey_quest) and scene._quest_progress_text(finn_survey_quest).contains("1/1"), "Regression assertion 290h1f failed.")
	var finn_gold_before_survey: int = scene.gold
	var finn_friendship_before_survey: int = scene._npc_friendship("finn")
	var magnet_bait_before_survey: int = scene._get_inventory_item_count(scene.FISH_BAIT_MAGNET)
	var steady_bobber_before_survey: int = scene._get_inventory_item_count(scene.TACKLE_STEADY_BOBBER)
	scene._complete_quest(finn_survey_quest)
	_assert(scene._is_quest_completed("finn_water_survey") and scene.gold == finn_gold_before_survey + 650 and scene._npc_friendship("finn") == finn_friendship_before_survey + 12 and scene._get_inventory_item_count(scene.FISH_BAIT_MAGNET) == magnet_bait_before_survey + 2 and scene._get_inventory_item_count(scene.TACKLE_STEADY_BOBBER) == steady_bobber_before_survey + 1, "Regression assertion 290h1g failed.")
	_assert(scene._get_inventory_item_count(scene.FISH_CARP) == 0 and scene._get_inventory_item_count(scene._fish_item_id_for_quality(scene.FISH_TOWN_PERCH, scene.QUALITY_GOLD)) == 0 and not scene.quest_history.is_empty() and str(scene.quest_history[0].get("giver_en", "")) == "Finn", "Regression assertion 290h1h failed.")
	var river_research_quest: Dictionary = scene._current_npc_quest("finn")
	_assert(str(river_research_quest.get("id", "")) == "finn_river_ecology" and scene._water_research_level() == 0, "Regression assertion 290h1i failed.")
	scene._add_inventory_item(scene.FISH_RIVER_DACE, 1)
	scene._add_inventory_item(scene._fish_item_id_for_quality(scene.FISH_CATFISH, scene.QUALITY_SILVER), 1)
	scene._add_inventory_item(scene.CRAB_POT_RIVER_CRAB, 1)
	var advanced_bait_before_river_research: int = scene._get_inventory_item_count(scene.FISH_BAIT_ADVANCED)
	scene._complete_quest(river_research_quest)
	_assert(scene._is_quest_completed("finn_river_ecology") and scene._is_water_research_complete("river") and scene._water_research_level() == 1 and scene._get_inventory_item_count(scene.FISH_BAIT_ADVANCED) == advanced_bait_before_river_research + 4, "Regression assertion 290h1j failed.")
	_assert(str(scene._water_research_ecology_hint(scene.FISH_LOCATION_RIVER)).contains("River research"), "Regression assertion 290h1j2 failed.")
	scene.current_weather = scene.WEATHER_RAIN
	_assert(scene._water_research_fish_weight_bonus(scene.FISH_STORM_PIKE, scene.FISH_LOCATION_RIVER) == 0 and scene._fish_selection_weight(scene.FISH_STORM_PIKE, "", 0, scene.FISH_LOCATION_RIVER) == scene._fish_selection_weight(scene.FISH_STORM_PIKE, "", 0) and str(scene._fishing_spot_text(scene.FISH_LOCATION_RIVER)).contains("research focus"), "Regression assertion 290h1j3 failed.")
	var river_intel_lines: Array[String] = scene._fishing_intel_lines(scene.FISH_LOCATION_RIVER)
	_assert(river_intel_lines.size() == 3 and str(river_intel_lines[0]).contains("Focus") and str(river_intel_lines[1]).contains("Condition clue") and str(river_intel_lines[2]).contains("Known table"), "Regression assertion 290h1j4 failed.")
	var prompt_cards: Array = UI_THEME.intel_cards_from_lines(river_intel_lines, false)
	_assert(prompt_cards.size() == 3 and str(prompt_cards[0].get("kind", "")) == "focus" and str(prompt_cards[1].get("kind", "")) == "condition" and str(prompt_cards[2].get("kind", "")) == "known", "Regression assertion 290h1j5 failed.")
	var discounted_bait_product: Dictionary = scene._fishing_bait_product_for_shop(scene.FISH_BAIT)
	_assert(int(discounted_bait_product.get("price", 0)) == scene._apply_water_research_shop_discount(8) and str(scene._fishing_shop_subtitle()).contains("Water Research Lv.1"), "Regression assertion 290h1k failed.")
	var beach_research_quest: Dictionary = scene._current_npc_quest("finn")
	_assert(str(beach_research_quest.get("id", "")) == "finn_beach_ecology", "Regression assertion 290h1l failed.")
	scene._add_inventory_item(scene.FISH_SEA_BREAM, 1)
	scene._add_inventory_item(scene.FISH_TIDE_FLOUNDER, 1)
	scene._add_inventory_item(scene.CRAB_POT_SHRIMP, 1)
	scene._add_inventory_item(scene.CRAB_POT_CLAM, 1)
	var magnet_bait_before_beach_research: int = scene._get_inventory_item_count(scene.FISH_BAIT_MAGNET)
	scene._complete_quest(beach_research_quest)
	_assert(scene._is_quest_completed("finn_beach_ecology") and scene._is_water_research_complete("beach") and scene._water_research_level() == 2 and scene._get_inventory_item_count(scene.FISH_BAIT_MAGNET) == magnet_bait_before_beach_research + 2, "Regression assertion 290h1m failed.")
	_assert(str(scene._water_research_ecology_hint(scene.FISH_LOCATION_BEACH)).contains("Beach research"), "Regression assertion 290h1m2 failed.")
	scene.game_minutes = 21 * 60
	_assert(scene._water_research_fish_weight_bonus(scene.FISH_MOON_EEL, scene.FISH_LOCATION_BEACH) == 0 and str(scene._fishing_spot_text(scene.FISH_LOCATION_BEACH)).contains("research focus") and str(_fish_log_entry_by_id(scene._quest_log_data().get("fish", []), scene.FISH_MOON_EEL).get("research_clue", "")).contains("Research clue"), "Regression assertion 290h1m3 failed.")
	scene.quest_log_panel.set_quest_data(scene._quest_log_data())
	var moon_eel_entry := _fish_log_entry_by_id(scene.quest_log_panel.fish_entries, scene.FISH_MOON_EEL)
	_assert(not bool(moon_eel_entry.get("discovered", false)) and str(scene.quest_log_panel._fish_clue_tag_data(false, not str(moon_eel_entry.get("research_clue", "")).is_empty()).get("kind", "")) == "focus", "Regression assertion 290h1m3a failed.")
	_assert(str(scene._finn_intel_layered_text()).contains("Focus:") and str(scene._finn_intel_layered_text()).contains("Condition clue:") and str(scene._finn_intel_layered_text()).contains("Known table:"), "Regression assertion 290h1m4 failed.")
	var finn_intel_cards: Array = scene._finn_intel_cards()
	_assert(finn_intel_cards.size() == 3 and str(finn_intel_cards[0].get("kind", "")) == "focus" and str(finn_intel_cards[1].get("kind", "")) == "condition" and str(finn_intel_cards[2].get("kind", "")) == "known" and not str(finn_intel_cards[1].get("body", "")).contains("Condition clue:"), "Regression assertion 290h1m5 failed.")
	var underground_research_quest: Dictionary = scene._current_npc_quest("finn")
	_assert(str(underground_research_quest.get("id", "")) == "finn_underground_ecology", "Regression assertion 290h1n failed.")
	scene._add_inventory_item(scene.FISH_CAVE_MINNOW, 1)
	scene._add_inventory_item(scene.FISH_STONE_CARP, 1)
	scene._add_inventory_item(scene.FISH_LANTERN_FISH, 1)
	var treasure_bobber_before_underground_research: int = scene._get_inventory_item_count(scene.TACKLE_TREASURE_BOBBER)
	scene._complete_quest(underground_research_quest)
	_assert(scene._is_quest_completed("finn_underground_ecology") and scene._is_water_research_complete("underground") and scene._water_research_level() == 3 and scene._get_inventory_item_count(scene.TACKLE_TREASURE_BOBBER) == treasure_bobber_before_underground_research + 1 and scene._aquatic_display_level() == 4, "Regression assertion 290h1o failed.")
	_assert(str(scene._water_research_ecology_hint(scene.FISH_LOCATION_UNDERGROUND_LAKE)).contains("Underground research") and scene._fishing_feedback_kind("fishing_cast", scene.FISH_LOCATION_UNDERGROUND_LAKE) == "fishing_cast_cave", "Regression assertion 290h1o2 failed.")
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 7
	_assert(scene._water_research_fish_weight_bonus(scene.FISH_LANTERN_FISH, scene.FISH_LOCATION_UNDERGROUND_LAKE) == 0 and str(scene._fishing_spot_text(scene.FISH_LOCATION_UNDERGROUND_LAKE)).contains("research focus") and str(_fish_log_entry_by_id(scene._quest_log_data().get("fish", []), scene.FISH_CAVE_GHOSTFISH).get("research_clue", "")).contains("Research clue"), "Regression assertion 290h1o3 failed.")
	var research_log_entries: Array = scene._quest_log_data().get("research", [])
	_assert(research_log_entries.size() == 3 and str(research_log_entries[0].get("status", "")).contains("Complete") and str(research_log_entries[2].get("benefit", "")).contains("display") and str(research_log_entries[2].get("samples", "")).contains("1/1"), "Regression assertion 290h1p failed.")
	scene.quest_log_panel.set_quest_data(scene._quest_log_data())
	scene.quest_log_panel.active_tab = "research"
	_assert(scene.quest_log_panel.research_entries.size() == 3 and scene.quest_log_panel._tab_ids().has("research") and not str(scene.quest_log_panel._tab_label("research")).is_empty(), "Regression assertion 290h1q failed.")
	var gold_before_collection_reward: int = scene.gold
	var bait_before_collection_reward: int = scene._get_inventory_item_count(scene.FISH_BAIT_ADVANCED)
	var finn_friendship_before: int = scene._npc_friendship("finn")
	_assert(scene._claim_crab_pot_collection_reward(), "Regression assertion 290h3 failed.")
	_assert(bool(scene.claimed_collection_rewards.get("crab_pot_collection", false)) and scene.gold == gold_before_collection_reward + 150 and scene._get_inventory_item_count(scene.FISH_BAIT_ADVANCED) == bait_before_collection_reward + 5 and scene._npc_friendship("finn") == finn_friendship_before + 5 and scene.reward_summary_panel.visible, "Regression assertion 290h4 failed.")
	_assert(not scene._claim_crab_pot_collection_reward() and scene.gold == gold_before_collection_reward + 150, "Regression assertion 290h5 failed.")
	scene.reward_summary_panel.close_panel()
	var night_eel_candidates: Array[String] = [scene.FISH_NIGHT_EEL]
	var pond_minnow_candidates: Array[String] = [scene.FISH_POND_MINNOW]
	_assert(scene._fishing_difficulty(scene.FISH_NIGHT_EEL, night_eel_candidates) > scene._fishing_difficulty(scene.FISH_POND_MINNOW, pond_minnow_candidates) and scene._fish_sell_price(scene.FISH_NIGHT_EEL) > scene._fish_sell_price(scene.FISH_CATFISH), "Regression assertion 290m failed.")
	_assert(int(scene._fish_tuning(scene.FISH_SEA_BREAM).get("treasure", 0)) > int(scene._fish_tuning(scene.FISH_POND_MINNOW).get("treasure", 0)), "Regression assertion 290n failed.")
	scene._add_inventory_item(scene.FISHING_TRASH_ITEM, 1)
	_assert(scene._get_inventory_item_count(scene.FISHING_TRASH_ITEM) == 1 and not scene._storage_item_name(scene.FISHING_TRASH_ITEM).is_empty(), "Regression assertion 290j failed.")
	# 小游戏鱼获有随机结果，清掉随机钓获后再单独验证出售箱流程。
	for fish_id in scene.FISH_QUALITY_ITEM_IDS:
		scene.crafted_items.erase(fish_id)
	var silver_carp_item_id: String = scene._fish_item_id_for_quality(scene.FISH_CARP, scene.QUALITY_SILVER)
	scene._add_inventory_item(silver_carp_item_id, 2)
	scene._try_deposit_fish(FarmGround.SELL_BOX_CELL)
	_assert(scene._get_inventory_item_count(silver_carp_item_id) == 1 and int(scene.sell_box_fish.get(silver_carp_item_id, 0)) == 1, "Regression assertion 291 failed.")
	var gold_before_fish: int = scene.gold
	scene._settle_sell_box()
	_assert(scene.last_income == scene._fish_sell_price(silver_carp_item_id) and scene.gold == gold_before_fish + scene.last_income and scene.sell_box_fish.is_empty(), "Regression assertion 292 failed.")
	for fish_id in scene.FISH_QUALITY_ITEM_IDS:
		scene.crafted_items.erase(fish_id)
	scene._add_inventory_item(scene.CRAB_POT_CRAYFISH, 1)
	scene._try_deposit_fish(FarmGround.SELL_BOX_CELL)
	_assert(scene._get_inventory_item_count(scene.CRAB_POT_CRAYFISH) == 0 and int(scene.sell_box_fish.get(scene.CRAB_POT_CRAYFISH, 0)) == 1, "Regression assertion 292a failed.")
	var gold_before_aquatic: int = scene.gold
	scene._settle_sell_box()
	_assert(scene.last_income == scene._crab_pot_catch_sell_price(scene.CRAB_POT_CRAYFISH) and scene.gold == gold_before_aquatic + scene.last_income and scene.sell_box_fish.is_empty(), "Regression assertion 292b failed.")
	scene._add_inventory_item(scene.FISH_CATFISH, 1)
	var gold_bluegill_item_id: String = scene._fish_item_id_for_quality(scene.FISH_BLUEGILL, scene.QUALITY_GOLD)
	scene.sell_box_fish[gold_bluegill_item_id] = 1
	scene.equipped_fishing_tackle_id = scene.TACKLE_STEADY_BOBBER
	scene.fishing_tackle_durability[scene.TACKLE_STEADY_BOBBER] = 7
	scene.equipped_fishing_bait_id = scene.FISH_BAIT_MAGNET
	scene._add_inventory_item(scene.FISH_BAIT_MAGNET, 1)
	scene._save_game(false)
	scene.crafted_items.clear()
	scene.sell_box_fish.clear()
	scene.fish_records.clear()
	scene.fishing_rod_level = 1
	scene.fishing_xp = 0
	scene.equipped_fishing_tackle_id = ""
	scene.equipped_fishing_bait_id = ""
	scene.fishing_bait_enabled = false
	scene._load_game()
	_assert(scene._get_inventory_item_count(scene.FISH_CATFISH) == 1 and int(scene.sell_box_fish.get(gold_bluegill_item_id, 0)) == 1 and not scene.fish_records.is_empty() and scene.fishing_rod_level == 3 and scene.fishing_xp > 0, "Regression assertion 293 failed.")
	_assert(scene.fishing_bait_enabled, "Regression assertion 293a failed.")
	_assert(scene.equipped_fishing_tackle_id == scene.TACKLE_STEADY_BOBBER, "Regression assertion 293b failed.")
	_assert(scene.equipped_fishing_bait_id == scene.FISH_BAIT_MAGNET, "Regression assertion 293c failed.")
	_assert(scene._fishing_tackle_remaining_durability(scene.TACKLE_STEADY_BOBBER) == 7, "Regression assertion 293d failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _test_fishing_tuning_writeback() -> void:
	_backup_project_file(FISHING_TUNING_OVERRIDE_PATH, FISHING_TUNING_OVERRIDE_BACKUP_PATH)
	_backup_project_file(FISHING_TUNING_HISTORY_PATH, FISHING_TUNING_HISTORY_BACKUP_PATH)
	_backup_project_file(FISHING_TUNING_HISTORY_DATA_PATH, FISHING_TUNING_HISTORY_DATA_BACKUP_PATH)
	_write_text(FISHING_TUNING_OVERRIDE_PATH, "{}")
	_write_text(FISHING_TUNING_HISTORY_PATH, "")
	_write_text(FISHING_TUNING_HISTORY_DATA_PATH, "[]")
	var scene := await _new_scene()
	var summary := {
		"fish_id": scene.FISH_RAIN_TROUT,
		"behavior": "dart",
		"attempts": 12,
		"success_rate": 0.30,
		"sim_success_rate": 0.68,
		"perfect_rate": 0.05,
		"gold_per_attempt": 18.0,
	}
	var result: Dictionary = scene._write_fishing_tuning_suggestion(summary)
	_assert(bool(result.get("ok", false)), "Regression assertion 293e failed.")
	scene._reload_fishing_tuning_overrides(false)
	var tuning: Dictionary = scene._fish_tuning(scene.FISH_RAIN_TROUT)
	_assert(float(tuning.get("difficulty", 9.0)) < 1.2 and float(tuning.get("burst", 9.0)) < 0.18, "Regression assertion 293f failed.")
	var preview_lines: Array[String] = scene._fishing_tuning_preview_lines(scene.FISH_RAIN_TROUT, scene._fishing_tuning_patch_from_summary(scene.FISH_RAIN_TROUT, summary))
	_assert(not preview_lines.is_empty() and preview_lines[0].contains("->"), "Regression assertion 293i failed.")
	var file := FileAccess.open(FISHING_TUNING_OVERRIDE_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(file.get_as_text() if file != null else "")
	_assert(typeof(parsed) == TYPE_DICTIONARY and (parsed as Dictionary).has(scene.FISH_RAIN_TROUT), "Regression assertion 293g failed.")
	var entry: Dictionary = (parsed as Dictionary).get(scene.FISH_RAIN_TROUT, {})
	_assert(entry.has("difficulty") and entry.has("speed") and entry.has("pause"), "Regression assertion 293h failed.")
	var history_file := FileAccess.open(FISHING_TUNING_HISTORY_PATH, FileAccess.READ)
	var history_text := history_file.get_as_text() if history_file != null else ""
	_assert(history_text.contains(scene.FISH_RAIN_TROUT) and history_text.contains("| Field | Before | After |") and history_text.contains("difficulty"), "Regression assertion 293k failed.")
	var records: Array[Dictionary] = scene._read_fishing_tuning_history_records()
	_assert(records.size() == 1 and str(records[0].get("fish_id", "")) == scene.FISH_RAIN_TROUT and records[0].has("config_before") and records[0].has("config_after"), "Regression assertion 293l failed.")
	scene._on_fishing_tuning_history_restore_requested(records[0], "after")
	var after_restore_tuning: Dictionary = scene._fish_tuning(scene.FISH_RAIN_TROUT)
	_assert(float(after_restore_tuning.get("difficulty", 9.0)) < 1.2, "Regression assertion 293m failed.")
	scene._on_fishing_tuning_history_restore_requested(records[0], "before")
	var before_restore_file := FileAccess.open(FISHING_TUNING_OVERRIDE_PATH, FileAccess.READ)
	var before_restore_parsed: Variant = JSON.parse_string(before_restore_file.get_as_text() if before_restore_file != null else "")
	_assert(typeof(before_restore_parsed) == TYPE_DICTIONARY and not (before_restore_parsed as Dictionary).has(scene.FISH_RAIN_TROUT), "Regression assertion 293n failed.")
	scene._on_fishing_tuning_history_restore_requested(records[0], "after")
	scene._on_fishing_tuning_undo_requested()
	var undo_file := FileAccess.open(FISHING_TUNING_OVERRIDE_PATH, FileAccess.READ)
	var undo_parsed: Variant = JSON.parse_string(undo_file.get_as_text() if undo_file != null else "")
	_assert(typeof(undo_parsed) == TYPE_DICTIONARY and not (undo_parsed as Dictionary).has(scene.FISH_RAIN_TROUT), "Regression assertion 293j failed.")
	await _free_scene(scene)
	_restore_project_file(FISHING_TUNING_OVERRIDE_PATH, FISHING_TUNING_OVERRIDE_BACKUP_PATH)
	_restore_project_file(FISHING_TUNING_HISTORY_PATH, FISHING_TUNING_HISTORY_BACKUP_PATH)
	_restore_project_file(FISHING_TUNING_HISTORY_DATA_PATH, FISHING_TUNING_HISTORY_DATA_BACKUP_PATH)

func _test_tool_upgrades() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.language = "en"
	scene.gold = 2000
	scene.wood = 100
	scene.stone = 100
	scene.stamina = scene.MAX_STAMINA
	scene._try_upgrade_tool("hoe")
	scene._try_upgrade_tool("hoe")
	_assert(scene._tool_level("hoe") == 3, "Regression assertion 100 failed.")
	var hoe_cell := Vector2i(12, 10)
	scene._on_player_use_tool_requested(scene.farm_ground.cell_to_world_center(hoe_cell + Vector2i.LEFT), Vector2.RIGHT)
	_assert(scene.farm_ground.is_tilled_cell(hoe_cell) and scene.farm_ground.is_tilled_cell(hoe_cell + Vector2i.RIGHT) and scene.farm_ground.is_tilled_cell(hoe_cell + Vector2i.RIGHT * 2), "Regression assertion 101 failed.")
	_assert(scene.stamina == scene.MAX_STAMINA - scene._tool_stamina_cost("hoe", scene.HOE_STAMINA_COST), "Regression assertion 102 failed.")
	scene._try_upgrade_tool("watering_can")
	scene._try_upgrade_tool("watering_can")
	_assert(scene._tool_level("watering_can") == 3, "Regression assertion 103 failed.")
	for offset in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.RIGHT * 2]:
		scene.farm_ground.plant_seed(hoe_cell + offset, "turnip", 1)
	var before_water_stamina: int = int(scene.stamina)
	scene._on_player_water_crop_requested(scene.farm_ground.cell_to_world_center(hoe_cell + Vector2i.LEFT), Vector2.RIGHT)
	_assert(scene.farm_ground.is_watered_cell(hoe_cell) and scene.farm_ground.is_watered_cell(hoe_cell + Vector2i.RIGHT) and scene.farm_ground.is_watered_cell(hoe_cell + Vector2i.RIGHT * 2), "Regression assertion 104 failed.")
	_assert(scene.stamina == before_water_stamina - scene._tool_stamina_cost("watering_can", scene.WATER_STAMINA_COST), "Regression assertion 105 failed.")
	scene._save_game(false)
	scene.tool_levels = {}
	scene._load_game()
	_assert(scene._tool_level("hoe") == 3 and scene._tool_level("watering_can") == 3, "Regression assertion 106 failed.")
	scene._enter_mine()
	scene.language = "en"
	scene._move_mine_to_floor(8)
	var durable_ore_cell: Vector2i = _first_non_stone_mine_ore_cell(scene)
	var durable_ore_hp: int = int(scene.mine_map.get_ore_max_hp(durable_ore_cell))
	_assert(durable_ore_hp >= 2, "Regression assertion 106b failed.")
	scene.tool_levels["pickaxe"] = 1
	scene.stamina = scene.MAX_STAMINA
	var low_pickaxe_prompt: String = scene._mine_ore_hit_preview_text(durable_ore_cell, "pickaxe")
	_assert(str(low_pickaxe_prompt).contains("hits left") or str(low_pickaxe_prompt).contains("One-hit"), "Regression assertion 107 failed.")
	var low_pickaxe_stamina_before: int = int(scene.stamina)
	scene._try_clear_mine_ore(durable_ore_cell, "pickaxe")
	if durable_ore_hp > 1:
		_assert(scene.mine_map.has_ore_point(durable_ore_cell), "Regression assertion 108 failed.")
		_assert(str(scene.status_message).contains("hits left") or str(scene.status_message).contains("hit left") or str(scene.status_message).contains("还需") or str(scene.status_message).contains("再敲"), "Regression assertion 109 failed.")
	var low_pickaxe_cost: int = low_pickaxe_stamina_before - int(scene.stamina)
	scene._move_mine_to_floor(8)
	durable_ore_cell = _first_non_stone_mine_ore_cell(scene)
	scene.tool_levels["pickaxe"] = 3
	scene.stamina = scene.MAX_STAMINA
	var high_pickaxe_prompt: String = scene._mine_ore_hit_preview_text(durable_ore_cell, "pickaxe")
	_assert(str(high_pickaxe_prompt).contains("One-hit"), "Regression assertion 110 failed.")
	_assert(str(high_pickaxe_prompt).contains("extra drop"), "Regression assertion 111 failed.")
	var high_pickaxe_stamina_before: int = int(scene.stamina)
	scene._try_clear_mine_ore(durable_ore_cell, "pickaxe")
	_assert(not scene.mine_map.has_ore_point(durable_ore_cell), "Regression assertion 112 failed.")
	_assert(str(scene.status_message).contains("One-hit"), "Regression assertion 112b failed.")
	var high_pickaxe_cost: int = high_pickaxe_stamina_before - int(scene.stamina)
	_assert(high_pickaxe_cost < low_pickaxe_cost, "Regression assertion 113 failed.")
	scene._move_mine_to_floor(16)
	scene.tool_levels["pickaxe"] = 3
	scene.stamina = scene.MAX_STAMINA
	var deep_gem_cell := _first_mine_ore_cell_of_type(scene, "gem")
	_assert(scene._mine_pickaxe_damage("pickaxe") >= scene.mine_map.get_ore_max_hp(deep_gem_cell), "Regression assertion 113b failed.")
	var bonus_cell := _first_bonus_pickaxe_ore_cell(scene)
	var bonus_ore_type: String = scene.mine_map.get_ore_type(bonus_cell)
	_assert(scene._mine_pickaxe_extra_drop_amount(bonus_cell, bonus_ore_type, "pickaxe") >= 0, "Regression assertion 114 failed.")
	_assert(str(scene._mine_ore_hit_preview_text(bonus_cell, "pickaxe")).contains("extra drop"), "Regression assertion 115 failed.")
	scene.feedback_layer.floating_texts.clear()
	scene._move_mine_to_floor(16)
	scene.tool_levels["pickaxe"] = 3
	scene.stamina = scene.MAX_STAMINA
	var gem_cell := _first_mine_ore_cell_of_type(scene, "gem")
	var gem_item := str(scene.MINE_ORE_REWARDS.get("gem", {}).get("item", "gemstone"))
	var gem_before: int = scene._get_inventory_item_count(gem_item)
	_mine_ore_until_cleared(scene, gem_cell)
	_assert(scene._get_inventory_item_count(gem_item) > gem_before, "Regression assertion 117 failed.")
	_assert(_feedback_layer_has_kind(scene, "rare"), "Regression assertion 118 failed.")
	var quest_log_data: Dictionary = scene._quest_log_data()
	_assert(not quest_log_data.has("mine_collection"), "Regression assertion 124 failed.")
	scene._save_game(false)
	scene._load_game()
	_assert(scene.mine_resource_log.is_empty(), "Regression assertion 126 failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _test_animal_system() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.language = "en"
	scene.gold = 500
	scene.wood = 30
	scene.stone = 12
	scene.fiber = 3
	scene._use_coop()
	_assert(scene.coop_built, "Regression assertion 230 failed.")
	_assert(scene.gold == 200 and scene.wood == 5 and scene.stone == 2, "Regression assertion 231 failed.")
	scene._use_coop()
	_assert(scene.current_location == scene.LOCATION_INTERIOR and scene.current_interior_room == scene.INTERIOR_COOP_ID and scene.interior_map.is_coop_room(), "Regression assertion 231a failed.")
	scene._use_animal_room_management()
	_assert(scene.coop_panel.visible, "Regression assertion 248 failed.")
	scene._on_coop_panel_buy_requested()
	_assert(scene.chicken_count == 1 and scene.gold == 80, "Regression assertion 232 failed.")
	scene.gold = 300
	scene._on_coop_panel_buy_duck_requested()
	_assert(scene.duck_count == 1 and scene.gold == 40, "Regression assertion 260 failed.")
	scene._on_coop_panel_rename_requested(0, "Sunny")
	_assert(scene._chicken_name(0) == "Sunny", "Regression assertion 250 failed.")
	scene._on_coop_panel_rename_requested(1, "Quack")
	_assert(scene._duck_name(0) == "Quack", "Regression assertion 262 failed.")
	scene._close_coop_panel()
	scene._refresh_interior_animal_nodes()
	_assert(scene.interior_animals_root.get_child_count() == 2, "Regression assertion 262a failed.")
	var interior_chicken: Dictionary = scene._interior_animal_at_cell(scene._interior_animal_display_cell("chicken", 0))
	_assert(str(interior_chicken.get("animal_type", "")) == "chicken" and int(interior_chicken.get("index", -1)) == 0, "Regression assertion 262b failed.")
	var mood_before_pet: int = scene._chicken_mood(0)
	scene._pet_interior_animal(interior_chicken)
	_assert(scene._was_chicken_petted(0) and scene._chicken_mood(0) > mood_before_pet, "Regression assertion 242 failed.")
	scene._exit_interior()
	_assert(scene.chickens_root.get_child_count() == 2, "Regression assertion 241 failed.")
	_assert(scene.chickens_root.get_child_count() == scene.chicken_count + scene.duck_count, "Regression assertion 261 failed.")
	var duck_mood_before_pet: int = scene._duck_mood(0)
	scene._pet_duck(0)
	_assert(scene._was_duck_petted(0) and scene._duck_mood(0) > duck_mood_before_pet, "Regression assertion 263 failed.")
	scene._open_coop_panel()
	scene._on_coop_panel_stock_feed_requested()
	_assert(scene.coop_feed_stock == 3 and scene.fiber == 0, "Regression assertion 258 failed.")
	scene.farm_ground.plant_pasture_grass(Vector2i(8, 18))
	scene.farm_ground.pasture_grass_cells[Vector2i(8, 18)] = 3
	var grass_save: Dictionary = scene.farm_ground.get_save_data()
	var saved_grass: Array = grass_save.get("pasture_grass_cells", [])
	_assert(not saved_grass.is_empty() and int((saved_grass[0] as Dictionary).get("density", 0)) >= 1, "Regression assertion 283 failed.")
	scene.coop_feed_stock = 0
	scene.fiber = 0
	scene._try_clear_pasture_grass(Vector2i(8, 18), "scythe")
	_assert(scene.coop_feed_stock + scene.fiber >= 3 and not scene.farm_ground.has_pasture_grass(Vector2i(8, 18)), "Regression assertion 284 failed.")
	scene.coop_feed_stock = 1
	scene.fiber = 2
	scene._on_coop_panel_stock_feed_requested()
	_assert(scene.coop_feed_stock >= 2 and scene.fiber == 0, "Regression assertion 285 failed.")
	scene._on_coop_panel_feed_requested()
	_assert(scene.chickens_fed_today == 1 and scene.ducks_fed_today == 1 and scene.coop_feed_stock == 1, "Regression assertion 233 failed.")
	scene._update_coop_panel()
	var coop_data: Dictionary = scene._coop_panel_data()
	_assert((coop_data.get("animals", []) as Array).size() == 2 and not bool(coop_data.get("can_feed", true)), "Regression assertion 249 failed.")
	scene.current_day = 2
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = scene.PASTURE_START_MINUTES
	scene.coop_pasture_door_open = true
	scene.farm_ground.plant_pasture_grass(Vector2i(21, 21))
	scene._refresh_chicken_nodes()
	var pasture_actor := scene.chickens_root.get_node_or_null("chicken_0") as ChickenActor
	_assert(pasture_actor != null and pasture_actor.activity_state == "pasture" and pasture_actor.uses_atlas() and scene.farm_ground.uses_crop_animation_atlas(), "Regression assertion 286 failed.")
	scene.game_minutes = scene.PASTURE_END_MINUTES
	scene._refresh_chicken_nodes()
	_assert(pasture_actor.activity_state == "returning", "Regression assertion 287 failed.")
	scene.current_day = scene.DAYS_PER_SEASON * 3 + 1
	scene._apply_weather_to_pasture_doors()
	scene._refresh_chicken_nodes()
	_assert(not scene.coop_pasture_door_open and pasture_actor.activity_state == "inside", "Regression assertion 288 failed.")
	scene.current_day = 2
	scene.game_minutes = scene.DAY_START_MINUTES
	scene._sleep_and_advance_day()
	_assert(scene.chickens_fed_today == 0, "Regression assertion 234 failed.")
	_assert(scene.ducks_fed_today == 0, "Regression assertion 264 failed.")
	_assert(not scene._was_chicken_petted(0), "Regression assertion 243 failed.")
	_assert(not scene._was_duck_petted(0), "Regression assertion 265 failed.")
	var first_egg_total: int = scene._total_egg_count()
	_assert(first_egg_total == 2, "Regression assertion 235 failed.")
	scene._try_deposit_animal_product(FarmGround.SELL_BOX_CELL)
	_assert(scene._total_egg_count() == 1 and scene._total_sell_box_egg_count() == 1, "Regression assertion 236 failed.")
	scene._try_deposit_animal_product(FarmGround.SELL_BOX_CELL)
	_assert(scene._total_egg_count() == 0 and scene._total_sell_box_egg_count() == 2, "Regression assertion 266 failed.")
	scene._settle_sell_box()
	_assert(scene.last_income >= scene.EGG_SELL_PRICE + scene.DUCK_EGG_SELL_PRICES[scene.QUALITY_NORMAL] and scene.gold == 40 + scene.last_income, "Regression assertion 237 failed.")
	_assert(scene._total_sell_box_egg_count() == 0, "Regression assertion 238 failed.")
	scene.coop_built = true
	scene.chicken_count = 2
	scene.duck_count = 1
	scene.chickens_fed_today = 1
	scene.ducks_fed_today = 1
	scene.chicken_moods.clear()
	scene.chicken_moods.append(80)
	scene.chicken_moods.append(20)
	scene.duck_moods.clear()
	scene.duck_moods.append(70)
	scene.chicken_names.clear()
	scene.chicken_names.append("Sunny")
	scene.chicken_names.append("Pepper")
	scene.duck_names.clear()
	scene.duck_names.append("Quack")
	scene.chickens_petted_today = {"0": true}
	scene.ducks_petted_today = {"0": true}
	scene.coop_feed_stock = 5
	scene.sell_box_eggs = 2
	scene.sell_box_quality_eggs = {scene.QUALITY_SILVER: 1}
	scene.sell_box_duck_eggs = 1
	scene.sell_box_quality_duck_eggs = {scene.QUALITY_GOLD: 1}
	scene._add_inventory_item(scene.ANIMAL_PRODUCT_EGG, 3)
	scene._add_inventory_item(scene.ANIMAL_PRODUCT_EGG_SILVER, 1)
	scene._add_inventory_item(scene.ANIMAL_PRODUCT_DUCK_EGG, 2)
	scene._save_game(false)
	scene.coop_built = false
	scene.chicken_count = 0
	scene.duck_count = 0
	scene.chickens_fed_today = 0
	scene.ducks_fed_today = 0
	scene.chicken_moods.clear()
	scene.duck_moods.clear()
	scene.chicken_names.clear()
	scene.duck_names.clear()
	scene.chickens_petted_today = {}
	scene.ducks_petted_today = {}
	scene.coop_feed_stock = 0
	scene.sell_box_eggs = 0
	scene.sell_box_quality_eggs = {}
	scene.sell_box_duck_eggs = 0
	scene.sell_box_quality_duck_eggs = {}
	scene.crafted_items = {}
	scene._load_game()
	_assert(scene.coop_built and scene.chicken_count == 2 and scene.duck_count == 1 and scene.chickens_fed_today == 1 and scene.ducks_fed_today == 1, "Regression assertion 239 failed.")
	_assert(scene.coop_feed_stock == 5, "Regression assertion 259 failed.")
	_assert(scene._total_sell_box_egg_count() == 5 and scene._total_egg_count() == 6, "Regression assertion 240 failed.")
	_assert(scene._chicken_mood(0) == 80 and scene._chicken_mood(1) == 20, "Regression assertion 244 failed.")
	_assert(scene._duck_mood(0) == 70, "Regression assertion 267 failed.")
	_assert(scene._chicken_name(0) == "Sunny" and scene._chicken_name(1) == "Pepper", "Regression assertion 251 failed.")
	_assert(scene._duck_name(0) == "Quack", "Regression assertion 268 failed.")
	_assert(scene._was_chicken_petted(0) and not scene._was_chicken_petted(1), "Regression assertion 245 failed.")
	_assert(scene._was_duck_petted(0), "Regression assertion 269 failed.")
	scene.current_location = scene.LOCATION_FARM
	scene.current_interior_room = ""
	scene._apply_location_state()
	await process_frame
	_assert(scene.chickens_root.get_child_count() == 3, "Regression assertion 246 failed.")
	scene.chickens_fed_today = 2
	var eggs_before_second_sleep: int = scene._total_egg_count()
	scene._sleep_and_advance_day()
	_assert(scene._total_egg_count() > eggs_before_second_sleep, "Regression assertion 247 failed.")
	scene.gold = 3000
	scene.wood = 200
	scene.stone = 120
	scene.copper_ore = 10
	scene.coop_level = 1
	scene.chicken_count = 4
	scene.duck_count = 0
	scene.ducks_fed_today = 0
	scene.duck_moods.clear()
	scene.duck_names.clear()
	scene.ducks_petted_today = {}
	scene._ensure_chicken_state()
	_assert(scene._try_upgrade_coop(FarmGround.COOP_CELL) and scene.coop_level == 2 and scene._coop_capacity() == 6, "Regression assertion 252 failed.")
	scene.chicken_moods.clear()
	scene.chicken_moods.append(60)
	scene.chicken_moods.append(60)
	scene.chicken_count = 2
	scene.duck_count = 0
	scene.chickens_fed_today = 0
	scene.chickens_petted_today = {}
	scene._advance_animals_day()
	_assert(scene._chicken_mood(0) == 46 and scene._chicken_mood(1) == 46, "Regression assertion 253 failed.")
	_assert(scene._try_upgrade_coop(FarmGround.COOP_CELL) and scene.coop_level == 3 and scene._coop_capacity() == 8, "Regression assertion 254 failed.")
	scene.chicken_moods.clear()
	scene.chicken_moods.append(60)
	scene.chicken_moods.append(60)
	scene.chicken_count = 2
	scene.duck_count = 0
	scene.chickens_fed_today = 0
	scene.chickens_petted_today = {}
	scene.coop_feed_stock = 2
	scene.fiber = 0
	scene._advance_animals_day()
	_assert(scene.chickens_fed_today == 2 and scene.coop_feed_stock == 0 and scene._chicken_mood(0) == 64, "Regression assertion 255 failed.")
	scene.sell_box_eggs = 0
	scene.sell_box_quality_eggs = {}
	scene._add_sell_box_egg(scene.QUALITY_NORMAL, 1)
	scene._add_sell_box_egg(scene.QUALITY_SILVER, 1)
	scene._add_sell_box_egg(scene.QUALITY_GOLD, 1)
	var gold_before_quality_eggs: int = scene.gold
	scene._settle_sell_box()
	_assert(scene.last_income == scene.EGG_SELL_PRICE + 60 + 80 and scene.gold == gold_before_quality_eggs + scene.last_income, "Regression assertion 256 failed.")
	_assert(scene._roll_egg_quality(0, true, true) != "" and scene._egg_item_id_for_quality(scene.QUALITY_GOLD) == scene.ANIMAL_PRODUCT_EGG_GOLD, "Regression assertion 257 failed.")
	scene.gold = 2000
	scene.wood = 120
	scene.stone = 80
	scene.fiber = 4
	scene.current_location = scene.LOCATION_FARM
	scene.current_interior_room = ""
	scene._apply_location_state()
	scene._close_coop_panel()
	scene._use_barn()
	_assert(scene.barn_built and scene.gold == 1100 and scene.wood == 40 and scene.stone == 40, "Regression assertion 270 failed.")
	scene._use_barn()
	_assert(scene.current_location == scene.LOCATION_INTERIOR and scene.current_interior_room == scene.INTERIOR_BARN_ID and scene.interior_map.is_barn_room(), "Regression assertion 270a failed.")
	scene._use_animal_room_management()
	_assert(scene.coop_panel.visible and scene.animal_panel_mode == "barn", "Regression assertion 271 failed.")
	scene._on_coop_panel_buy_requested()
	_assert(scene.cow_count == 1 and scene.gold == 400, "Regression assertion 272 failed.")
	scene._on_coop_panel_rename_requested(0, "Moo")
	_assert(scene._cow_name(0) == "Moo", "Regression assertion 273 failed.")
	scene._close_coop_panel()
	var cow_mood_before_pet: int = scene._cow_mood(0)
	scene._refresh_interior_animal_nodes()
	_assert(scene.interior_animals_root.get_child_count() == 1, "Regression assertion 273a failed.")
	var interior_cow: Dictionary = scene._interior_animal_at_cell(scene._interior_animal_display_cell("cow", 0))
	_assert(str(interior_cow.get("animal_type", "")) == "cow" and int(interior_cow.get("index", -1)) == 0, "Regression assertion 273b failed.")
	scene._pet_interior_animal(interior_cow)
	_assert(scene._was_cow_petted(0) and scene._cow_mood(0) > cow_mood_before_pet, "Regression assertion 274 failed.")
	scene._open_barn_panel()
	scene._on_coop_panel_stock_feed_requested()
	_assert(scene.barn_feed_stock == 4 and scene.fiber == 0, "Regression assertion 275 failed.")
	scene._on_coop_panel_feed_requested()
	_assert(scene.cows_fed_today == 1 and scene.barn_feed_stock == 3, "Regression assertion 276 failed.")
	scene._sleep_and_advance_day()
	_assert(scene.cows_fed_today == 0 and not scene._was_cow_petted(0), "Regression assertion 277 failed.")
	_assert(scene._get_inventory_item_count(scene.ANIMAL_PRODUCT_MILK) + scene._get_inventory_item_count(scene.ANIMAL_PRODUCT_MILK_SILVER) + scene._get_inventory_item_count(scene.ANIMAL_PRODUCT_MILK_GOLD) >= 1, "Regression assertion 278 failed.")
	scene._try_deposit_animal_product(FarmGround.SELL_BOX_CELL)
	_assert(scene._total_sell_box_egg_count() >= 1, "Regression assertion 279 failed.")
	scene.sell_box_milk = 1
	scene.sell_box_quality_milk = {scene.QUALITY_GOLD: 1}
	var gold_before_milk: int = scene.gold
	scene._settle_sell_box()
	_assert(scene.last_income >= scene.MILK_SELL_PRICES[scene.QUALITY_NORMAL] + scene.MILK_SELL_PRICES[scene.QUALITY_GOLD] and scene.gold == gold_before_milk + scene.last_income, "Regression assertion 280 failed.")
	scene.barn_built = true
	scene.barn_level = 2
	scene.barn_feed_stock = 7
	scene.cow_count = 1
	scene.cows_fed_today = 1
	scene.cow_moods.clear()
	scene.cow_moods.append(77)
	scene.cow_names.clear()
	scene.cow_names.append("Moo")
	scene.cows_petted_today = {"0": true}
	scene._add_inventory_item(scene.ANIMAL_PRODUCT_MILK_GOLD, 2)
	scene._save_game(false)
	scene.barn_built = false
	scene.barn_level = 1
	scene.barn_feed_stock = 0
	scene.cow_count = 0
	scene.cows_fed_today = 0
	scene.cow_moods.clear()
	scene.cow_names.clear()
	scene.cows_petted_today = {}
	scene.crafted_items = {}
	scene._load_game()
	_assert(scene.barn_built and scene.barn_level == 2 and scene.barn_feed_stock == 7 and scene.cow_count == 1 and scene.cows_fed_today == 1, "Regression assertion 281 failed.")
	_assert(scene._cow_name(0) == "Moo" and scene._cow_mood(0) == 77 and scene._was_cow_petted(0), "Regression assertion 282 failed.")
	_assert(scene._get_inventory_item_count(scene.ANIMAL_PRODUCT_MILK_GOLD) == 2, "Regression assertion 283 failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _test_mine_flow() -> void:
	_clear_managed_files()
	var scene := await _new_scene()
	scene.language = "en"
	scene.stamina = scene.MAX_STAMINA
	scene._enter_mine()
	_assert(scene.current_location == scene.LOCATION_MINE, "Regression assertion 128 failed.")
	_assert(scene.mine_run_active and scene.active_mine_goal_id == "", "Regression assertion 129 failed.")
	_assert(scene.mine_map.visible and scene.mine_ores_root.visible, "Regression assertion 130 failed.")
	_assert(not scene.mine_map.has_discovered_ladder(), "Regression assertion 131 failed.")
	_assert(_mine_layout_has_inner_walls(scene), "Regression assertion 132 failed.")
	_assert(scene.mine_map.is_walkable_cell(scene.mine_map.spawn_cell()) and scene.mine_map.is_walkable_cell(scene.mine_map.ELEVATOR_CELL), "Regression assertion 133 failed.")
	var initial_minimap: Dictionary = scene._mine_minimap_data()
	var initial_walkable_count := (initial_minimap.get("walkable", []) as Array).size()
	_assert(initial_walkable_count > 0, "Regression assertion 134 failed.")
	_assert(initial_walkable_count < _mine_walkable_cell_count(scene), "Regression assertion 135 failed.")
	_assert(scene.mine_lighting_overlay != null and scene.mine_lighting_overlay.visible, "Regression assertion 136 failed.")
	var initial_explored_count: int = scene._mine_exploration_save_data().size()
	scene.player.global_position = scene.mine_map.cell_to_world_center(scene.mine_map.LADDER_CELL)
	scene._update_mine_exploration()
	_assert(scene._mine_exploration_save_data().size() > initial_explored_count, "Regression assertion 137 failed.")
	_assert(scene.mine_lighting_overlay.player_cell == scene.mine_map.LADDER_CELL, "Regression assertion 138 failed.")
	_assert(scene.mine_map.get_breakable_points().size() > 0, "Regression assertion 139 failed.")
	var breakable_cell: Vector2i = _first_mine_breakable_cell(scene)
	var breakable_prompt: Array[String] = scene._get_mine_prompt_lines(breakable_cell)
	_assert(str(breakable_prompt).contains("Break"), "Regression assertion 140 failed.")
	var before_break_gold: int = int(scene.gold)
	var before_break_items := _mine_breakable_inventory_snapshot(scene)
	scene._try_break_mine_breakable(breakable_cell, "pickaxe")
	_assert(not scene.mine_map.has_breakable_point(breakable_cell), "Regression assertion 141 failed.")
	_assert(scene.gold > before_break_gold or _mine_breakable_inventory_changed(scene, before_break_items), "Regression assertion 142 failed.")
	var saved_breakable_points: Dictionary = scene.mine_map.get_breakable_points()
	scene._save_game(false)
	scene.mine_map.breakable_points.clear()
	scene._load_game()
	_assert(scene.mine_map.get_breakable_points().size() == saved_breakable_points.size(), "Regression assertion 143 failed.")
	_assert_mine_depth_tiers(scene)
	var ore_cells: Array = scene.mine_map.get_ore_points().keys()
	_assert(ore_cells.size() > 0, "Regression assertion 144 failed.")
	var target_cell: Vector2i = ore_cells[0]
	var ore_type: String = scene.mine_map.get_ore_type(target_cell)
	var reward: Dictionary = scene.MINE_ORE_REWARDS.get(ore_type, {})
	var reward_item := str(reward.get("item", "stone"))
	var before_count: int = scene._get_inventory_item_count(reward_item)
	var before_stamina: int = int(scene.stamina)
	scene.feedback_layer.floating_texts.clear()
	_mine_ore_until_cleared(scene, target_cell)
	_assert(not scene.mine_map.has_ore_point(target_cell), "Regression assertion 145 failed.")
	_assert(scene._get_inventory_item_count(reward_item) > before_count, "Regression assertion 146 failed.")
	_assert(int(scene.mine_run_loot.get(reward_item, 0)) >= int(reward.get("amount", 1)), "Regression assertion 147 failed.")
	_assert(scene.stamina < before_stamina, "Regression assertion 148 failed.")
	var ore_feedback_kind: String = scene._mine_ore_break_feedback_kind(ore_type)
	_assert(_feedback_layer_has_kind(scene, ore_feedback_kind) or _feedback_layer_has_kind(scene, "mine_ladder"), "Regression assertion 148b failed.")
	if not scene.mine_map.has_discovered_ladder():
		for ore_cell in scene.mine_map.get_ore_points().keys():
			_mine_ore_until_cleared(scene, ore_cell)
			if scene.mine_map.has_discovered_ladder():
				break
	_assert(scene.mine_map.has_discovered_ladder(), "Regression assertion 149 failed.")
	_assert(_feedback_layer_has_kind(scene, "mine_ladder"), "Regression assertion 149b failed.")
	var previous_floor: int = int(scene.mine_map.current_floor)
	scene._descend_mine_floor()
	_assert(scene.mine_map.current_floor == previous_floor + 1, "Regression assertion 150 failed.")
	_assert(scene.mine_run_deepest_floor == scene.mine_map.current_floor, "Regression assertion 151 failed.")
	_assert(scene.feedback_layer.screen_flash_time > 0.0 and scene.feedback_layer.screen_flash_kind == "mine_descend", "Regression assertion 151b failed.")
	scene.mine_map.set_floor(4)
	scene.mine_map.reveal_ladder_near(scene.mine_map.spawn_cell())
	scene.mine_deepest_unlocked_floor = 1
	scene._descend_mine_floor()
	_assert(scene.mine_map.current_floor == 5, "Regression assertion 152 failed.")
	_assert(scene.mine_deepest_unlocked_floor == 5, "Regression assertion 153 failed.")
	_assert(scene.mine_route_choice == "balanced", "Regression assertion 154 failed.")
	scene._generate_mine_enemies_for_floor()
	_assert(not scene.mine_enemy_points.is_empty(), "Regression assertion 155 failed.")
	var gold_before_exit: int = int(scene.gold)
	var mine_rep_before_exit: int = int(scene.mine_reputation)
	scene._exit_mine()
	_assert(not scene.mine_run_active, "Regression assertion 156 failed.")
	_assert(scene.mine_lighting_overlay != null and not scene.mine_lighting_overlay.visible, "Regression assertion 157 failed.")
	_assert(not scene.reward_summary_panel.visible, "Regression assertion 158 failed.")
	_assert(scene.gold == gold_before_exit and scene.mine_reputation == mine_rep_before_exit, "Regression assertion 159 failed.")
	_assert(not scene.mine_run_history.is_empty(), "Regression assertion 160 failed.")
	var mine_history_entry: Dictionary = scene.mine_run_history[0]
	_assert(str(mine_history_entry.get("type", "")) == "mine" and int(mine_history_entry.get("deepest_floor", 0)) >= 5, "Regression assertion 161 failed.")
	scene._close_reward_summary_panel()
	scene._open_quest_log_panel()
	_assert(not scene.quest_log_panel.history.is_empty(), "Regression assertion 162 failed.")
	_assert(not scene.quest_log_panel.get("mine_collection"), "Regression assertion 163 failed.")
	scene._close_quest_log_panel()
	scene.community_unlocks.erase("mine_shortcut")
	scene._enter_mine()
	_assert(scene.mine_map.current_floor == 1, "Regression assertion 164 failed.")
	scene.community_unlocks["mine_shortcut"] = true
	scene._exit_mine()
	scene._enter_mine()
	_assert(scene.mine_map.current_floor == 5, "Regression assertion 164a failed.")
	scene._use_mine_elevator()
	_assert(scene.mine_map.current_floor == 1, "Regression assertion 165 failed.")
	scene._use_mine_elevator()
	_assert(scene.mine_map.current_floor == 5, "Regression assertion 166 failed.")
	scene._move_mine_to_floor(2)
	var shallow_ladder_chance: float = scene._mine_ladder_reveal_chance("ore")
	scene._move_mine_to_floor(12)
	var deep_ladder_chance: float = scene._mine_ladder_reveal_chance("ore")
	_assert(deep_ladder_chance > shallow_ladder_chance, "Regression assertion 167 failed.")
	while scene.mine_map.get_ore_points().size() > 2:
		var trim_cell: Vector2i = _first_mine_ore_cell(scene)
		scene.mine_map.clear_ore_point(trim_cell)
	var low_ore_ladder_chance: float = scene._mine_ladder_reveal_chance("ore")
	_assert(low_ore_ladder_chance > deep_ladder_chance, "Regression assertion 168 failed.")
	_assert(scene._mine_ladder_reveal_chance("enemy") > scene.MINE_LADDER_ENEMY_BASE_CHANCE, "Regression assertion 169 failed.")
	scene._move_mine_to_floor(10)
	_assert(scene._mine_floor_event_type() == "treasure", "Regression assertion 170 failed.")
	_assert(scene.mine_map.is_event_chest_cell(scene.mine_map.event_chest_cell()) and scene.mine_map.is_event_sign_cell(scene.mine_map.event_sign_cell()), "Regression assertion 171 failed.")
	_assert(not scene._mine_floor_event_summary().is_empty(), "Regression assertion 171b failed.")
	var chest_gold_before: int = scene.gold
	var chest_iron_before: int = scene.iron_ore
	scene._claim_mine_event_chest()
	_assert(scene.gold > chest_gold_before and scene.iron_ore > chest_iron_before and scene._is_mine_event_chest_claimed(), "Regression assertion 172 failed.")
	var chest_gold_after: int = scene.gold
	scene._claim_mine_event_chest()
	_assert(scene.gold == chest_gold_after, "Regression assertion 173 failed.")
	scene._move_mine_to_floor(15)
	_assert(scene._mine_floor_event_type() == "vein", "Regression assertion 174 failed.")
	_assert(scene.mine_map.is_event_sign_cell(scene.mine_map.event_sign_cell()) and not scene.mine_map.is_event_chest_cell(scene.mine_map.event_chest_cell()), "Regression assertion 174b failed.")
	_assert(scene.mine_map.get_ore_points().size() >= 8, "Regression assertion 175 failed.")
	_assert(not scene.mine_enemy_points.is_empty(), "Regression assertion 176 failed.")
	scene.mine_deepest_unlocked_floor = 1
	scene.mine_map.set_floor(2)
	scene.mine_map.reveal_ladder_near(scene.mine_map.spawn_cell())
	scene._descend_mine_floor()
	_assert(scene.mine_map.current_floor == 3 and scene.mine_deepest_unlocked_floor == 1, "Regression assertion 177 failed.")
	var ladder_recipe: Dictionary = scene._get_crafting_recipe("mine_ladder_kit")
	_assert(ladder_recipe.is_empty() or not scene._is_crafting_recipe_unlocked(ladder_recipe), "Regression assertion 178 failed.")
	var bomb_recipe: Dictionary = scene._get_crafting_recipe("mine_bomb")
	_assert(bomb_recipe.is_empty() or not scene._is_crafting_recipe_unlocked(bomb_recipe), "Regression assertion 179 failed.")
	scene.mine_enemy_points.clear()
	var enemy_cell := Vector2i(7, 5)
	scene.mine_enemy_points[enemy_cell] = scene._create_mine_enemy_data("slime", -1, -1, enemy_cell, 0)
	scene.player.global_position = scene.mine_map.cell_to_world_center(Vector2i(6, 5))
	scene.player.facing_direction = Vector2.UP
	var miss_stamina_before: int = int(scene.stamina)
	_assert(not scene._try_hit_mine_enemy(Vector2i(6, 4), "pickaxe"), "Regression assertion 180 failed.")
	_assert(scene.stamina == miss_stamina_before, "Regression assertion 181 failed.")
	scene.player.facing_direction = Vector2.RIGHT
	var enemy_data: Dictionary = scene._mine_enemy_data(scene.mine_enemy_points.get(enemy_cell, "slime"))
	var enemy_hp_before: int = int(enemy_data.get("hp", 1))
	scene._try_hit_mine_enemy(enemy_cell, "pickaxe")
	if scene.mine_enemy_points.has(enemy_cell):
		var damaged_enemy: Dictionary = scene._mine_enemy_data(scene.mine_enemy_points[enemy_cell])
		_assert(int(damaged_enemy.get("hp", 0)) < enemy_hp_before, "Regression assertion 182 failed.")
	_assert(scene.stamina < miss_stamina_before, "Regression assertion 183 failed.")
	_assert(not scene.feedback_layer.floating_texts.is_empty(), "Regression assertion 184 failed.")
	var bat_cell := Vector2i(8, 5)
	scene.mine_enemy_points.clear()
	scene.mine_enemy_points[bat_cell] = scene._create_mine_enemy_data("bat", 1, 1, bat_cell, 0)
	scene.player.global_position = scene.mine_map.cell_to_world_center(Vector2i(7, 5))
	scene.player.facing_direction = Vector2.RIGHT
	var bat_reward_item := str(scene._mine_enemy_reward_for_floor("bat", scene.mine_map.current_floor).get("item", "gemstone"))
	var bat_reward_before: int = scene._get_inventory_item_count(bat_reward_item)
	scene._try_hit_mine_enemy(bat_cell, "pickaxe")
	_assert(not scene.mine_enemy_points.has(bat_cell), "Regression assertion 185 failed.")
	_assert(scene._get_inventory_item_count(bat_reward_item) > bat_reward_before or scene._has_mine_dropped_item(bat_cell), "Regression assertion 186 failed.")
	_assert(scene.mine_run_enemies_defeated > 0, "Regression assertion 187 failed.")
	scene._move_mine_to_floor(8)
	scene._generate_mine_enemies_for_floor()
	var moving_enemy_cell: Vector2i = _first_mine_enemy_cell(scene)
	_assert(moving_enemy_cell != Vector2i(-9999, -9999), "Regression assertion 188 failed.")
	var moving_enemy_before: Dictionary = scene._mine_enemy_data(scene.mine_enemy_points[moving_enemy_cell])
	scene.player.global_position = scene.mine_map.cell_to_world_center(moving_enemy_cell + Vector2i(3, 0))
	scene._process_mine_enemy_movement(scene.MINE_ENEMY_MOVE_INTERVAL_MINUTES)
	var moved_cells: Array = scene.mine_enemy_points.keys()
	_assert(moved_cells.size() > 0, "Regression assertion 189 failed.")
	var moved_enemy: Dictionary = scene._mine_enemy_data(scene.mine_enemy_points[moved_cells[0]])
	_assert(int(moved_enemy.get("patrol_step", 0)) != int(moving_enemy_before.get("patrol_step", -1)) or moved_cells[0] != moving_enemy_cell, "Regression assertion 190 failed.")
	scene.player.global_position = scene.mine_map.cell_to_world_center(moved_cells[0])
	var warning_enemy_cell: Vector2i = moved_cells[0]
	scene._process_mine_enemy_contact()
	_assert(scene.mine_enemy_attack_warning_cell == warning_enemy_cell, "Regression assertion 194 failed.")
	scene._update_mine_enemy_attack_warning(scene.MINE_ENEMY_ATTACK_WARNING_SECONDS + 0.1)
	_assert(scene.player_damage_flash_time >= 0.0, "Regression assertion 193 failed.")
	scene.mine_health = 1
	scene.gold = 200
	scene.copper_ore = 5
	scene.iron_ore = 5
	scene.gemstone = 2
	scene._handle_mine_knockout()
	_assert(scene.current_location == scene.LOCATION_INTERIOR and scene.current_interior_room == scene.INTERIOR_HOME_ID and scene.gold < 200, "Regression assertion 196 failed.")
	_assert(scene.copper_ore < 5 or scene.iron_ore < 5 or scene.gemstone < 2, "Regression assertion 197 failed.")
	_assert(not scene.mine_run_active, "Regression assertion 198 failed.")
	_assert(not scene.reward_summary_panel.visible, "Regression assertion 199 failed.")
	scene._close_reward_summary_panel()
	scene._enter_mine()
	_assert(float(scene._current_time_scale()) > 1.0, "Regression assertion 200 failed.")
	scene.copper_ore = 2
	scene.iron_ore = 3
	scene.gemstone = 1
	scene.mine_reputation = 12
	scene.mine_route_choice = "rich"
	scene._sync_mine_route_to_map()
	scene.mine_run_history.clear()
	scene.mine_run_history.append(mine_history_entry)
	scene.mine_health = 23
	scene.mine_hazard_accumulator = 7
	scene.mine_enemy_move_accumulator = 3
	scene.mine_deepest_unlocked_floor = 10
	scene.claimed_mine_event_chests = {"B10": true}
	scene.mine_enemy_points.clear()
	scene.mine_enemy_points[Vector2i(8, 5)] = scene._create_mine_enemy_data("bat", 2, 3, Vector2i(8, 5), 4)
	scene.mine_map.reveal_ladder_near(Vector2i(7, 6))
	var saved_floor: int = int(scene.mine_map.current_floor)
	var saved_ladder_cell: Vector2i = scene.mine_map.discovered_ladder_cell()
	var saved_loot_cell: Vector2i = scene._drop_mine_item_at_cell(Vector2i(6, 5), "fiber", 2)
	scene._save_game(false)
	scene.copper_ore = 0
	scene.iron_ore = 0
	scene.gemstone = 0
	scene.mine_reputation = 99
	scene.mine_route_choice = "rich"
	scene.mine_run_history.clear()
	scene.mine_health = 1
	scene.mine_hazard_accumulator = 0
	scene.mine_enemy_move_accumulator = 0
	scene.mine_deepest_unlocked_floor = 1
	scene.claimed_mine_event_chests.clear()
	scene.mine_enemy_points.clear()
	scene.mine_dropped_items.clear()
	scene.mine_explored_cells.clear()
	scene.mine_map.current_floor = 1
	scene.mine_map.ladder_discovered = false
	scene._load_game()
	_assert(scene.current_location == scene.LOCATION_MINE, "Regression assertion 201 failed.")
	_assert(scene.mine_map.current_floor == saved_floor, "Regression assertion 202 failed.")
	_assert(scene.mine_hazard_accumulator == 7, "Regression assertion 203 failed.")
	_assert(scene.mine_enemy_move_accumulator == 3, "Regression assertion 204 failed.")
	_assert(scene.mine_deepest_unlocked_floor == 10, "Regression assertion 205 failed.")
	_assert(bool(scene.claimed_mine_event_chests.get("B10", false)), "Regression assertion 206 failed.")
	_assert(scene.mine_health == 23, "Regression assertion 207 failed.")
	_assert(scene.mine_reputation == 0, "Regression assertion 208 failed.")
	_assert(scene.mine_route_choice == "balanced", "Regression assertion 209 failed.")
	_assert(not scene.mine_run_history.is_empty(), "Regression assertion 210 failed.")
	_assert(scene.mine_enemy_points.has(Vector2i(8, 5)), "Regression assertion 211 failed.")
	_assert(scene.mine_map.has_discovered_ladder() and scene.mine_map.discovered_ladder_cell() == saved_ladder_cell, "Regression assertion 212 failed.")
	_assert(not scene.mine_explored_cells.is_empty(), "Regression assertion 213 failed.")
	var loaded_enemy_data: Dictionary = scene._mine_enemy_data(scene.mine_enemy_points[Vector2i(8, 5)])
	_assert(str(loaded_enemy_data.get("type", "")) == "bat" and int(loaded_enemy_data.get("patrol_step", 0)) == 4, "Regression assertion 214 failed.")
	_assert(scene.copper_ore == 2 and scene.iron_ore == 3 and scene.gemstone == 1, "Regression assertion 215 failed.")
	_assert(scene._has_mine_dropped_item(saved_loot_cell), "Regression assertion 216 failed.")
	await _free_scene(scene)
	_clear_managed_files()
func _test_mine_supply_services() -> void:
	var scene := await _new_scene()
	scene.gold = 500
	scene.mine_reputation = 99
	scene._reset_mine_supply_stock()
	_assert(scene.mine_supply_stock.is_empty(), "Regression assertion 217 failed.")
	_assert(scene._mine_supply_products_for_panel().is_empty(), "Regression assertion 218 failed.")
	_assert(scene._mine_supply_max_purchase_amount("field_salad") == 0, "Regression assertion 219 failed.")
	_assert(scene._mine_supply_max_purchase_amount("mine_health_potion") == 0, "Regression assertion 220 failed.")
	_assert(scene._normalize_mine_supply_stock({"mine_ladder_kit": 99, "mine_bomb": 4}).is_empty(), "Regression assertion 221 failed.")
	_assert(not scene._is_mine_supply_item("mine_ladder_kit") and not scene._is_mine_supply_item("mine_bomb"), "Regression assertion 222 failed.")
	_assert(scene._mine_reputation_level() == 1 and scene._mine_reputation_unlock_summary().contains("ladders"), "Regression assertion 223 failed.")
	scene._enter_mine()
	scene.mine_map.set_floor(6)
	scene.mine_health = 10
	var quick_supply_data: Dictionary = scene._mine_quick_supply_hud_data()
	_assert(quick_supply_data.is_empty(), "Regression assertion 224 failed.")
	var old_health: int = int(scene.mine_health)
	scene._use_quick_mine_supply()
	_assert(scene.mine_health == old_health, "Regression assertion 225 failed.")
	var normal_time_scale: float = scene._current_time_scale()
	scene.mine_time_slow_bonus = 0.5
	_assert(scene._current_time_scale() == normal_time_scale, "Regression assertion 226 failed.")
	var reward_before_stew: int = scene._mine_ore_reward_amount("copper")
	scene.mine_drop_bonus = 5
	scene.mine_drop_bonus_minutes_remaining = 66
	_assert(scene._mine_ore_reward_amount("copper") == reward_before_stew, "Regression assertion 227 failed.")
	scene._save_game(false)
	scene.mine_reputation = 55
	scene.mine_route_choice = "rich"
	scene.mine_supply_stock = {"field_salad": 1}
	scene.mine_supply_bound_item_id = "mine_bomb"
	scene._load_game()
	_assert(scene.mine_reputation == 0 and scene.mine_route_choice == "balanced", "Regression assertion 228 failed.")
	_assert(scene.mine_supply_stock.is_empty() and scene.mine_supply_bound_item_id == "", "Regression assertion 229 failed.")
	await _free_scene(scene)
	_clear_managed_files()

func _make_first_board_quest_completable(scene: Node) -> Dictionary:
	for option in scene.board_quest_options:
		var quest: Dictionary = option
		var requirements: Dictionary = quest.get("requires", {})
		for item_id in requirements.keys():
			scene._add_inventory_item(str(item_id), int(requirements[item_id]))
		if scene._can_complete_board_quest() or not quest.is_empty():
			return quest
	return {}

func _quest_ids(options: Array) -> Array[String]:
	var ids: Array[String] = []
	for option in options:
		var quest: Dictionary = option
		ids.append(str(quest.get("id", "")))
	return ids

func _board_options_have_template(options: Array, template_id: String) -> bool:
	for option in options:
		var quest: Dictionary = option
		if str(quest.get("template_id", "")) == template_id or str(quest.get("id", "")).ends_with("_%s" % template_id):
			return true
	return false

func _board_options_have_cave_commission(options: Array) -> bool:
	for option in options:
		if bool((option as Dictionary).get("cave_commission", false)):
			return true
	return false

func _board_cave_commission_count(options: Array) -> int:
	var count := 0
	for option in options:
		if bool((option as Dictionary).get("cave_commission", false)):
			count += 1
	return count

func _fish_log_entry_discovered(entries: Array, fish_id: String) -> bool:
	for raw_entry in entries:
		if typeof(raw_entry) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw_entry
		if str(entry.get("id", "")) == fish_id and bool(entry.get("discovered", false)):
			return true
	return false

func _fish_log_entry_by_id(entries: Array, fish_id: String) -> Dictionary:
	for raw_entry in entries:
		if typeof(raw_entry) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw_entry
		if str(entry.get("id", "")) == fish_id:
			return entry
	return {}

func _fish_log_entry_exists(entries: Array, fish_id: String) -> bool:
	return not _fish_log_entry_by_id(entries, fish_id).is_empty()

func _first_mine_ore_cell(scene: Node) -> Vector2i:
	var cells: Array = scene.mine_map.get_ore_points().keys()
	_assert(not cells.is_empty(), "Regression assertion 261 failed.")
	return cells[0]

func _first_mine_breakable_cell(scene: Node) -> Vector2i:
	var cells: Array = scene.mine_map.get_breakable_points().keys()
	_assert(not cells.is_empty(), "Regression assertion 262 failed.")
	return cells[0]

func _mine_breakable_inventory_snapshot(scene: Node) -> Dictionary:
	var snapshot := {}
	for item_id in ["wood", "stone", "copper_ore", "iron_ore", "gemstone", "field_salad", "miner_coffee", "mine_bomb"]:
		snapshot[item_id] = scene._get_inventory_item_count(item_id)
	return snapshot

func _mine_breakable_inventory_changed(scene: Node, before: Dictionary) -> bool:
	for item_id in before.keys():
		if scene._get_inventory_item_count(str(item_id)) > int(before[item_id]):
			return true
	return false

func _mine_layout_has_inner_walls(scene: Node) -> bool:
	for y in range(1, scene.mine_map.HEIGHT - 1):
		for x in range(1, scene.mine_map.WIDTH - 1):
			if not scene.mine_map.is_walkable_cell(Vector2i(x, y)):
				return true
	return false

func _mine_walkable_cell_count(scene: Node) -> int:
	var count := 0
	for y in range(scene.mine_map.HEIGHT):
		for x in range(scene.mine_map.WIDTH):
			if scene.mine_map.is_walkable_cell(Vector2i(x, y)):
				count += 1
	return count

func _assert_mine_depth_tiers(scene: Node) -> void:
	var original_floor: int = int(scene.mine_map.current_floor)
	var original_stamina: int = int(scene.stamina)
	var original_health: int = int(scene.mine_health)
	# 验证矿洞深度分层：越深矿物价值、怪物密度和找梯子压力越高。
	scene._move_mine_to_floor(2)
	var early_ores := _mine_ore_types(scene)
	_assert(early_ores.has("copper"), "Regression assertion 263 failed.")
	scene._move_mine_to_floor(4)
	var shallow_ores := _mine_ore_types(scene)
	_assert(shallow_ores.has("copper") and not shallow_ores.has("iron") and not shallow_ores.has("gem"), "Regression assertion 264 failed.")
	_assert(scene.mine_enemy_points.size() == 1 and _mine_enemy_types(scene).has("slime"), "Regression assertion 265 failed.")
	_assert(scene.mine_map.get_ore_points().size() >= 7 and scene.mine_map.get_breakable_points().size() >= 2, "Regression assertion 265b failed.")
	scene._move_mine_to_floor(8)
	var mid_ores := _mine_ore_types(scene)
	_assert(mid_ores.has("copper") and mid_ores.has("iron") and not mid_ores.has("gem"), "Regression assertion 266 failed.")
	_assert(_mine_ore_type_count(scene, "iron") >= 3, "Regression assertion 267 failed.")
	_assert(scene.mine_enemy_points.size() >= 2 and _mine_enemy_types(scene).has("bat"), "Regression assertion 268 failed.")
	_assert(scene.mine_map.get_ore_points().size() >= 10 and scene.mine_map.get_breakable_points().size() >= 3, "Regression assertion 268b failed.")
	scene._move_mine_to_floor(16)
	var deep_ores := _mine_ore_types(scene)
	_assert(deep_ores.has("gem") and deep_ores.has("iron"), "Regression assertion 269 failed.")
	_assert(_mine_ore_type_count(scene, "gem") >= 3, "Regression assertion 270 failed.")
	_assert(scene.mine_enemy_points.size() >= 3 and _mine_enemy_types(scene).has("bat"), "Regression assertion 271 failed.")
	_assert(scene._mine_descend_stamina_cost() <= 4, "Regression assertion 271b failed.")
	var deep_ladder_chance: float = scene._mine_ladder_reveal_chance("ore")
	while scene.mine_map.get_ore_points().size() > 2:
		scene.mine_map.clear_ore_point(_first_mine_ore_cell(scene))
	_assert(scene._mine_ladder_reveal_chance("ore") > deep_ladder_chance, "Regression assertion 272 failed.")
	scene._move_mine_to_floor(original_floor)
	scene.stamina = original_stamina
	scene.mine_health = original_health
	scene.player.global_position = scene.mine_map.cell_to_world_center(scene.mine_map.spawn_cell())
	scene._update_mine_exploration()

func _mine_ore_types(scene: Node) -> Array:
	var types: Array = []
	for ore_type in scene.mine_map.get_ore_points().values():
		if not types.has(str(ore_type)):
			types.append(str(ore_type))
	return types

func _mine_ore_type_count(scene: Node, expected_type: String) -> int:
	var count := 0
	for ore_type in scene.mine_map.get_ore_points().values():
		if str(ore_type) == expected_type:
			count += 1
	return count

func _mine_enemy_types(scene: Node) -> Array:
	var types: Array = []
	for raw_enemy in scene.mine_enemy_points.values():
		var enemy_data: Dictionary = scene._mine_enemy_data(raw_enemy)
		var enemy_type := str(enemy_data.get("type", "slime"))
		if not types.has(enemy_type):
			types.append(enemy_type)
	return types

func _first_mine_enemy_cell(scene: Node) -> Vector2i:
	for cell: Vector2i in scene.mine_enemy_points.keys():
		return cell
	return Vector2i(-9999, -9999)

func _first_non_stone_mine_ore_cell(scene: Node) -> Vector2i:
	var points: Dictionary = scene.mine_map.get_ore_points()
	for cell: Vector2i in points.keys():
		if str(points[cell]) != "stone":
			return cell
	return _first_mine_ore_cell(scene)

func _first_bonus_pickaxe_ore_cell(scene: Node) -> Vector2i:
	for cell: Vector2i in scene.mine_map.get_ore_points().keys():
		var ore_type: String = scene.mine_map.get_ore_type(cell)
		if ore_type == "stone":
			continue
		if scene._mine_pickaxe_extra_drop_amount(cell, ore_type, "pickaxe") > 0:
			return cell
	return _first_non_stone_mine_ore_cell(scene)

func _first_mine_ore_cell_of_type(scene: Node, ore_type: String) -> Vector2i:
	for cell: Vector2i in scene.mine_map.get_ore_points().keys():
		if scene.mine_map.get_ore_type(cell) == ore_type:
			return cell
	return _first_non_stone_mine_ore_cell(scene)

func _mine_collection_row_by_type(collection_data: Dictionary, ore_type: String) -> Dictionary:
	for raw_row in collection_data.get("rows", []):
		if typeof(raw_row) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = raw_row
		if str(row.get("ore_type", "")) == ore_type:
			return row
	return {}

func _social_entry_by_id(entries: Array, npc_id: String) -> Dictionary:
	for raw_entry in entries:
		if typeof(raw_entry) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw_entry
		if str(entry.get("id", "")) == npc_id:
			return entry
	return {}

func _forage_log_entry_by_id(entries: Array, item_id: String) -> Dictionary:
	for raw_entry in entries:
		if typeof(raw_entry) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw_entry
		if str(entry.get("id", "")) == item_id:
			return entry
	return {}

func _board_template_by_id(scene: Node, template_id: String) -> Dictionary:
	for raw_template in scene.BOARD_QUEST_TEMPLATES:
		var template: Dictionary = raw_template
		if str(template.get("id", "")) == template_id:
			return template
	return {}

func _feedback_layer_has_kind(scene: Node, kind: String) -> bool:
	for item in scene.feedback_layer.floating_texts:
		var feedback: Dictionary = item
		if str(feedback.get("kind", "")) == kind:
			return true
	return false

func _mine_ore_until_cleared(scene: Node, cell: Vector2i) -> void:
	var max_hits := 6
	if scene.mine_map.has_method("get_ore_max_hp"):
		max_hits = int(scene.mine_map.get_ore_max_hp(cell)) + 2
	for _index in range(max_hits):
		if not scene.mine_map.has_ore_point(cell):
			return
		scene._try_clear_mine_ore(cell, "pickaxe")

func _has_collision_shape_at(root_node: Node, cell: Vector2i, tile_size: int) -> bool:
	var expected_position := Vector2(cell) * tile_size + Vector2(tile_size, tile_size) * 0.5
	for body in root_node.get_children():
		for child in body.get_children():
			var shape := child as CollisionShape2D
			if shape != null and shape.position.distance_to(expected_position) < 0.5:
				return true
	return false

func _write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(text)

func _backup_project_file(path: String, backup_path: String) -> void:
	if FileAccess.file_exists(backup_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(backup_path))

func _restore_project_file(path: String, backup_path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if FileAccess.file_exists(backup_path):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(backup_path), ProjectSettings.globalize_path(path))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(backup_path))

