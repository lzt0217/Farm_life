extends SceneTree

# World visual regression helper: captures fixed map views after tile/art changes.
const FARM_SCENE := preload("res://scenes/world/farm_scene.tscn")

const OUTPUT_DIR := "res://reports/world_visual"
const VIEWPORT_SIZE := Vector2i(1280, 720)

func _initialize() -> void:
	root.size = VIEWPORT_SIZE
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIR))
	call_deferred("_run")

func _run() -> void:
	var scene := FARM_SCENE.instantiate()
	root.add_child(scene)
	await _settle_frames(6)
	_prepare_scene(scene)

	await _capture(scene, "farm_core_spring.png", scene.farm_ground.cell_to_world_center(Vector2i(18, 13)))
	await _capture(scene, "farm_pond_buildings_spring.png", scene.farm_ground.cell_to_world_center(Vector2i(29, 12)))
	await _capture(scene, "farm_building_anchors_spring.png", scene.farm_ground.cell_to_world_center(Vector2i(27, 9)))
	await _capture(scene, "farm_player_sprite_spring.png", scene.farm_ground.cell_to_world_center(Vector2i(16, 12)))
	await _capture_player_action_frames(scene, scene.farm_ground.cell_to_world_center(Vector2i(16, 12)))
	await _capture_crop_atlas(scene)
	await _capture_farm_season_variants(scene)
	await _capture_interior_rooms(scene)

	scene._enter_town()
	await _settle_frames(4)
	await _capture(scene, "town_square_spring.png", scene.town_map.cell_to_world_center(Vector2i(15, 10)))
	await _capture(scene, "town_pond_tackle_spring.png", scene.town_map.cell_to_world_center(Vector2i(13, 9)))
	await _capture(scene, "town_building_anchors_spring.png", scene.town_map.cell_to_world_center(Vector2i(16, 7)))
	await _capture_npc_group_event(scene)
	await _capture_town_festival_variants(scene)
	await _capture_npc_lineup(scene, "town_npc_lineup_spring.png")
	await _capture_npc_lineup_season(scene, 3, "town_npc_lineup_winter.png")

	scene._enter_forest()
	await _settle_frames(4)
	scene.outdoor_secret_events.clear()
	scene._sync_outdoor_discovery_visuals()
	await _capture(scene, "forest_bridge_spring.png", scene.forest_map.cell_to_world_center(scene.forest_map.FOREST_BRIDGE_CELL + Vector2i(3, 0)))
	await _capture(scene, "forest_bridge_broken.png", scene.forest_map.cell_to_world_center(scene.forest_map.FOREST_BRIDGE_CELL + Vector2i(3, -2)))
	scene.outdoor_secret_events[scene.OutdoorDiscoveryService.OLD_BRIDGE_REPAIRED] = true
	scene._sync_outdoor_discovery_visuals()
	await _capture(scene, "forest_bridge_repaired.png", scene.forest_map.cell_to_world_center(scene.forest_map.FOREST_BRIDGE_CELL + Vector2i(3, -2)))
	scene._enter_forest_cave("bridge")
	await _settle_frames(3)
	await _capture(scene, "forest_cave_secret_room.png", scene.forest_cave_map.cell_to_world_center(Vector2i(9, 6)))
	scene.forest_cave_map.set_discovery_state({"hidden_grove_unlocked": false, "cave_alcove_unlocked": true, "cave_flooded": false, "cave_forage_item": "forest_mushroom"})
	await _capture(scene, "forest_cave_alcove_open.png", scene.forest_cave_map.cell_to_world_center(Vector2i(7, 5)))
	scene.forest_cave_map.set_discovery_state({"hidden_grove_unlocked": false, "cave_alcove_unlocked": true, "cave_flooded": true, "cave_forage_item": "rain_mushroom"})
	await _capture(scene, "forest_cave_flooded.png", scene.forest_cave_map.cell_to_world_center(Vector2i(10, 7)))
	scene._exit_forest_cave("bridge")
	await _capture(scene, "forest_old_trail_spring.png", scene.forest_map.cell_to_world_center(scene.forest_map.FOREST_OLD_TRAIL_CELL + Vector2i(2, 1)))
	await _capture(scene, "forest_lookout_spring.png", scene.forest_map.cell_to_world_center(scene.forest_map.FOREST_LOOKOUT_CELL + Vector2i(-2, 2)))
	scene.outdoor_secret_events.clear()
	scene.current_day = 18
	scene.current_weather = scene.WEATHER_SUNNY
	scene._sync_outdoor_discovery_visuals()
	await _capture(scene, "forest_hidden_grove_locked.png", scene.forest_map.cell_to_world_center(scene.forest_map.FOREST_HIDDEN_GROVE_GATE_CELL + Vector2i(-3, 2)))
	scene.outdoor_secret_events[scene.OutdoorDiscoveryService.HIDDEN_GROVE_UNLOCKED] = true
	scene._sync_outdoor_discovery_visuals()
	await _capture(scene, "forest_hidden_grove_unlocked.png", scene.forest_map.cell_to_world_center(scene.forest_map.FOREST_HIDDEN_GROVE_GATE_CELL + Vector2i(-3, 2)))
	scene.current_day = 7
	scene._sync_outdoor_discovery_visuals()
	await _capture(scene, "forest_rare_visitor.png", scene.forest_map.cell_to_world_center(scene.forest_map.FOREST_RARE_VISITOR_CELL + Vector2i(-3, 2)))
	await _capture_forest_season_variants(scene)

	scene._enter_beach()
	await _settle_frames(4)
	await _capture(scene, "beach_tidepool_spring.png", scene.beach_map.cell_to_world_center(scene.beach_map.BEACH_TIDEPOOL_CELL + Vector2i(2, 1)))
	await _capture(scene, "beach_tide_end_spring.png", scene.beach_map.cell_to_world_center(scene.beach_map.BEACH_TIDE_END_CELL + Vector2i(-2, 0)))
	scene.current_weather = scene.WEATHER_RAIN
	scene._sync_outdoor_discovery_visuals()
	await _capture(scene, "beach_storm_cache.png", scene.beach_map.cell_to_world_center(scene.beach_map.BEACH_WEATHER_EVENT_CELL + Vector2i(-3, -2)))
	await _capture_beach_season_variants(scene)

	scene._enter_mine()
	scene._move_mine_to_floor(10)
	await _settle_frames(4)
	await _capture(scene, "mine_treasure_floor.png", scene.mine_map.cell_to_world_center(scene.mine_map.EVENT_CHEST_CELL + Vector2i(-3, 2)))

	scene.queue_free()
	await process_frame
	print("World visual regression screenshots saved to %s" % OUTPUT_DIR)
	quit(0)

func _prepare_scene(scene: Node) -> void:
	scene.language = "en"
	scene.current_day = 15
	scene.current_weather = scene.WEATHER_SUNNY
	scene.tomorrow_weather = scene.WEATHER_SUNNY
	scene.current_location = scene.LOCATION_FARM
	scene.current_interior_room = ""
	scene._apply_location_state()
	scene._sync_season_visuals()
	scene._refresh_daily_forage_items()
	scene._update_npc_schedules(true)
	scene._update_hud()
	var hud := scene.get_node_or_null("Hud")
	if hud != null:
		hud.visible = false
	var player := scene.get_node_or_null("SortablesRoot/Player")
	if player != null and player.has_method("set_input_enabled"):
		player.set_input_enabled(false)

func _capture_farm_season_variants(scene: Node) -> void:
	var previous_day: int = scene.current_day
	for season in range(4):
		scene.current_day = season * scene.DAYS_PER_SEASON + 15
		scene._sync_season_visuals()
		await _settle_frames(3)
		await _capture(scene, "farm_core_%s.png" % _season_suffix(season), scene.farm_ground.cell_to_world_center(Vector2i(18, 13)))
	scene.current_day = previous_day
	scene._sync_season_visuals()
	await _settle_frames(2)

func _capture_player_action_frames(scene: Node, world_position: Vector2) -> void:
	var sprite: AnimatedSprite2D = scene.player.animated_sprite
	sprite.play("walk_down")
	sprite.pause()
	sprite.frame = 1
	await _capture(scene, "farm_player_walk_frame.png", world_position)
	scene.player.play_tool_action("hoe")
	await _capture(scene, "farm_player_hoe_frame.png", world_position)
	scene.player.tool_visual.stop()
	scene.player.animation_state = "idle"
	scene.player.action_time = 0.0
	scene.player._play_current_animation()

func _capture_crop_atlas(scene: Node) -> void:
	var crop_ids := ["turnip", "potato", "strawberry", "tomato", "pumpkin", "snow_yam", "starfruit"]
	var cells := [Vector2i(10, 9), Vector2i(12, 9), Vector2i(14, 9), Vector2i(16, 9), Vector2i(18, 9), Vector2i(20, 9), Vector2i(22, 9)]
	for index in range(crop_ids.size()):
		var cell: Vector2i = cells[index]
		scene.farm_ground.tilled_cells[cell] = true
		scene.farm_ground.planted_cells[cell] = {
			"crop_id": crop_ids[index],
			"growth_stage": mini(index, 3),
			"growth_days": 3,
			"care_days": index,
		}
	scene.farm_ground.planted_cells[Vector2i(24, 9)] = {
		"crop_id": "turnip",
		"growth_stage": 2,
		"growth_days": 3,
		"care_days": 0,
		"is_withered": true,
	}
	scene.farm_ground._refresh_dynamic_layers()
	await _capture(scene, "farm_crop_atlas_spring.png", scene.farm_ground.cell_to_world_center(Vector2i(17, 9)))
	scene.farm_ground.planted_cells.clear()
	scene.farm_ground.tilled_cells.clear()
	scene.farm_ground._refresh_dynamic_layers()

func _capture_interior_rooms(scene: Node) -> void:
	scene._enter_interior(scene.INTERIOR_HOME_ID)
	await _settle_frames(4)
	await _capture(scene, "interior_home_lived_in.png", scene.interior_map.cell_to_world_center(Vector2i(6, 4)))
	scene.house_level = 2
	scene.barn_built = true
	scene.barn_level = 2
	scene.fishing_xp = scene.FISHING_XP_PER_LEVEL * 2
	scene.artisan_station_states["preserves"] = {"input_item": "inventory_turnips", "output_item": "artisan_preserves", "ready": true}
	scene.artisan_station_states["cheese_press"] = {"input_item": "milk", "output_item": "", "ready": false}
	scene._sync_artisan_station_visuals()
	await _settle_frames(4)
	await _capture(scene, "interior_home_artisan_ready.png", scene.interior_map.cell_to_world_center(Vector2i(6, 4)))
	scene._exit_interior()
	await _settle_frames(3)
	scene._enter_interior(scene.INTERIOR_SHOP_ID)
	await _settle_frames(4)
	await _capture(scene, "interior_shop_lived_in.png", scene.interior_map.cell_to_world_center(Vector2i(6, 4)))
	scene._exit_interior()
	await _settle_frames(3)
	scene.coop_built = true
	scene.chicken_count = 2
	scene.duck_count = 1
	scene._ensure_chicken_state()
	scene._enter_interior(scene.INTERIOR_COOP_ID)
	await _settle_frames(4)
	await _capture(scene, "interior_coop_lived_in.png", scene.interior_map.cell_to_world_center(Vector2i(6, 4)))
	scene._exit_interior()
	await _settle_frames(3)
	scene.barn_built = true
	scene.cow_count = 1
	scene.goat_count = 1
	scene.sheep_count = 1
	scene._ensure_barn_state()
	scene._enter_interior(scene.INTERIOR_BARN_ID)
	await _settle_frames(4)
	await _capture(scene, "interior_barn_lived_in.png", scene.interior_map.cell_to_world_center(Vector2i(6, 4)))
	scene._exit_interior()
	await _settle_frames(3)
	scene._enter_town()
	await _settle_frames(3)
	scene.outdoor_secret_events[scene.OutdoorDiscoveryService.FOREST_CAVE_ORIN_BRIEFED] = true
	scene._sync_community_hall_visuals()
	scene._enter_interior(scene.INTERIOR_COMMUNITY_HALL_ID)
	await _settle_frames(4)
	await _capture(scene, "interior_community_hall_lived_in.png", scene.interior_map.cell_to_world_center(Vector2i(6, 4)))
	scene._exit_interior()
	await _settle_frames(3)

func _capture_forest_season_variants(scene: Node) -> void:
	var previous_day: int = scene.current_day
	for season in range(4):
		scene.current_day = season * scene.DAYS_PER_SEASON + 15
		scene._sync_season_visuals()
		scene.forest_map.set_season_visuals(scene._get_season_index())
		await _settle_frames(3)
		await _capture(scene, "forest_old_trail_%s.png" % _season_suffix(season), scene.forest_map.cell_to_world_center(scene.forest_map.FOREST_OLD_TRAIL_CELL + Vector2i(2, 1)))
	scene.current_day = previous_day
	scene._sync_season_visuals()
	await _settle_frames(2)

func _capture_town_festival_variants(scene: Node) -> void:
	var previous_day: int = scene.current_day
	var festival_days := [20, 14, 22, 10]
	for season in range(4):
		scene.current_day = season * scene.DAYS_PER_SEASON + int(festival_days[season])
		scene._sync_season_visuals()
		await _settle_frames(3)
		await _capture(scene, "town_festival_%s.png" % _season_suffix(season), scene.town_map.cell_to_world_center(Vector2i(16, 10)))
	scene.current_day = previous_day
	scene._sync_season_visuals()
	await _settle_frames(2)

func _capture_npc_group_event(scene: Node) -> void:
	var previous_day: int = scene.current_day
	scene.current_day = 20
	scene.current_weather = scene.WEATHER_SUNNY
	scene.game_minutes = 10 * 60
	scene.npc_seen_events["mira_10"] = true
	scene.npc_seen_events["toma_10"] = true
	scene.npc_group_events_seen.erase("square_crate_argument")
	scene._sync_season_visuals()
	if scene._try_start_npc_group_event_for_current_location():
		await _settle_frames(4)
		await _capture(scene, "town_npc_group_event_square.png", scene.town_map.cell_to_world_center(Vector2i(15, 10)))
		while bool(scene.npc_story_scene_player.get("active")):
			scene.npc_story_scene_player.advance_line()
	scene.current_day = previous_day
	scene._sync_season_visuals()
	await _settle_frames(2)

func _capture_beach_season_variants(scene: Node) -> void:
	var previous_day: int = scene.current_day
	for season in range(4):
		scene.current_day = season * scene.DAYS_PER_SEASON + 15
		scene._sync_season_visuals()
		scene.beach_map.set_season_visuals(scene._get_season_index())
		await _settle_frames(3)
		await _capture(scene, "beach_tidepool_%s.png" % _season_suffix(season), scene.beach_map.cell_to_world_center(scene.beach_map.BEACH_TIDEPOOL_CELL + Vector2i(2, 1)))
	scene.current_day = previous_day
	scene._sync_season_visuals()
	await _settle_frames(2)

func _capture_npc_lineup(scene: Node, file_name: String) -> void:
	var center: Vector2 = scene.town_map.cell_to_world_center(Vector2i(15, 10))
	var offsets := {
		"mira": Vector2(-56, 0),
		"toma": Vector2(-28, 0),
		"lina": Vector2(0, 0),
		"orin": Vector2(28, 0),
		"finn": Vector2(56, 0),
	}
	for npc_id in offsets.keys():
		var npc: Node2D = scene.npc_actors.get(npc_id, null) as Node2D
		if npc != null:
			npc.visible = true
			npc.set("is_indoors", false)
			npc.global_position = center + offsets[npc_id]
			npc.set("target_position", npc.global_position)
			npc.set("facing_direction", Vector2.DOWN)
			npc.queue_redraw()
	await _settle_frames(4)
	await _capture(scene, file_name, center)

func _capture_npc_lineup_season(scene: Node, season: int, file_name: String) -> void:
	var previous_day: int = scene.current_day
	scene.current_day = season * scene.DAYS_PER_SEASON + 15
	scene._sync_season_visuals()
	for npc_id in scene.npc_actors.keys():
		var npc: Node = scene.npc_actors.get(npc_id)
		if npc != null and npc.has_method("set_visual_context"):
			npc.set_visual_context(scene._get_season_index(), false)
	await _capture_npc_lineup(scene, file_name)
	scene.current_day = previous_day
	scene._sync_season_visuals()
	await _settle_frames(2)

func _season_suffix(season: int) -> String:
	match season:
		1:
			return "summer"
		2:
			return "autumn"
		3:
			return "winter"
		_:
			return "spring"

func _capture(scene: Node, file_name: String, world_position: Vector2) -> void:
	scene.player.global_position = world_position
	scene.player.facing_direction = Vector2.DOWN
	var camera := scene.get_node_or_null("SortablesRoot/Player/Camera2D")
	if camera != null:
		camera.position_smoothing_enabled = false
		camera.global_position = world_position
		if camera.has_method("force_update_scroll"):
			camera.force_update_scroll()
	await _settle_frames(4)
	var texture := root.get_texture()
	if texture == null:
		push_error("Could not capture world screenshot: %s" % file_name)
		return
	var image := texture.get_image()
	if image == null:
		push_error("World screenshot image was empty: %s" % file_name)
		return
	var err := image.save_png("%s/%s" % [OUTPUT_DIR, file_name])
	if err != OK:
		push_error("Failed to save world screenshot %s: %s" % [file_name, err])

func _settle_frames(frame_count: int) -> void:
	for _index in range(frame_count):
		await process_frame
