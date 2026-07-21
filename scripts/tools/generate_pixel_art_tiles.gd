extends SceneTree

const PIXEL_ART_SPEC := preload("res://scripts/art/pixel_art_spec.gd")
# 当前唯一推荐的图块生成入口。
# 旧的 placeholder 生成器已移除，避免误把新版 atlas 覆盖回旧尺寸或旧风格。
# 美术替换时保持 atlas 尺寸和坐标稳定，地图脚本会继续读取同一套 TILE_* 常量。
const TILE_SIZE := PIXEL_ART_SPEC.TILE_SIZE
const FARM_ATLAS_SIZE := Vector2i(8, 9)
const OUTDOOR_ATLAS_SIZE := Vector2i(80, 1)
const INTERIOR_ATLAS_SIZE := Vector2i(8, 5)
const FARM_ATLAS_PATH := "res://assets/tiles/farm_tiles.png"
const OUTDOOR_ATLAS_PATH := "res://assets/tiles/outdoor_tiles.png"
const INTERIOR_ATLAS_PATH := "res://assets/tiles/interior_tiles.png"
const MANIFEST_PATH := "res://assets/tiles/pixel_art_manifest.md"
const KENNEY_TILE_DIR := "res://assets/third_party/kenney_tiny_town/source/Tiles"

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/tiles"))
	var farm_image := Image.create(FARM_ATLAS_SIZE.x * TILE_SIZE, FARM_ATLAS_SIZE.y * TILE_SIZE, false, Image.FORMAT_RGBA8)
	farm_image.fill(Color(0, 0, 0, 0))
	_paint_farm_atlas(farm_image)
	farm_image.save_png(FARM_ATLAS_PATH)
	var outdoor_image := Image.create(OUTDOOR_ATLAS_SIZE.x * TILE_SIZE, OUTDOOR_ATLAS_SIZE.y * TILE_SIZE, false, Image.FORMAT_RGBA8)
	outdoor_image.fill(Color(0, 0, 0, 0))
	_paint_outdoor_atlas(outdoor_image)
	outdoor_image.save_png(OUTDOOR_ATLAS_PATH)
	var interior_image := Image.create(INTERIOR_ATLAS_SIZE.x * TILE_SIZE, INTERIOR_ATLAS_SIZE.y * TILE_SIZE, false, Image.FORMAT_RGBA8)
	interior_image.fill(Color(0, 0, 0, 0))
	_paint_interior_atlas(interior_image)
	interior_image.save_png(INTERIOR_ATLAS_PATH)
	_write_manifest()
	print("Generated pixel art tile atlases: %s, %s, %s" % [FARM_ATLAS_PATH, OUTDOOR_ATLAS_PATH, INTERIOR_ATLAS_PATH])
	quit()

func _paint_farm_atlas(image: Image) -> void:
	_paint_grass_tile(image, Vector2i(0, 0), Color("6fa755"), Color("568c46"))
	_paint_grass_tile(image, Vector2i(1, 0), Color("78b45e"), Color("5f9a4d"), true)
	_paint_soil_tile(image, Vector2i(2, 0), Color("9a673c"), Color("80502e"))
	_paint_soil_tile(image, Vector2i(3, 0), Color("7e5130"), Color("664026"))
	_paint_path_tile(image, Vector2i(4, 0), Color("c9a66b"), Color("9c7a47"))
	_paint_water_tile(image, Vector2i(5, 0), Color("4e9ad0"), Color("8cd7f4"))
	_paint_water_edge_tile(image, Vector2i(6, 0))
	_paint_soil_tile(image, Vector2i(0, 1), Color("5f3b24"), Color("b07a45"))
	_paint_watered_soil_tile(image, Vector2i(1, 1))
	_paint_fence_tile(image, Vector2i(2, 1))
	_paint_house_wall_tile(image, Vector2i(3, 1))
	_paint_house_roof_tile(image, Vector2i(4, 1))
	_paint_house_door_tile(image, Vector2i(5, 1))
	_paint_sell_box_tile(image, Vector2i(6, 1))
	_paint_seed_shop_tile(image, Vector2i(7, 1))
	_paint_sleep_tile(image, Vector2i(0, 2))
	for stage in range(4):
		_paint_crop_tile(image, Vector2i(1 + stage, 2), stage, "turnip")
	_paint_withered_crop_tile(image, Vector2i(5, 2))
	_paint_mine_entrance_tile(image, Vector2i(6, 2))
	_paint_wood_fence_item_tile(image, Vector2i(0, 3))
	_paint_stone_path_item_tile(image, Vector2i(1, 3))
	_paint_chest_tile(image, Vector2i(2, 3))
	_paint_fiber_decor_tile(image, Vector2i(3, 3))
	_paint_board_tile(image, Vector2i(4, 3), false)
	_paint_board_tile(image, Vector2i(5, 3), true)
	_paint_fertilizer_tile(image, Vector2i(6, 3), false)
	_paint_fertilizer_tile(image, Vector2i(7, 3), true)
	for stage in range(4):
		_paint_crop_tile(image, Vector2i(stage, 4), stage, "potato")
		_paint_crop_tile(image, Vector2i(4 + stage, 4), stage, "strawberry")
	_paint_mine_supply_tile(image, Vector2i(0, 5))
	_paint_mine_worker_tile(image, Vector2i(1, 5))
	_paint_coop_tile(image, Vector2i(2, 5))
	_paint_barn_tile(image, Vector2i(3, 5))
	_paint_pasture_grass_tile(image, Vector2i(4, 5), 1)
	_paint_pasture_grass_tile(image, Vector2i(5, 5), 2)
	_paint_pasture_grass_tile(image, Vector2i(6, 5), 3)
	_paint_fishing_sign_tile(image, Vector2i(7, 5))
	_paint_crab_pot_tile(image, Vector2i(0, 6))
	_paint_greenhouse_marker_tile(image, Vector2i(1, 6))
	_paint_greenhouse_glass_tile(image, Vector2i(2, 6))
	_paint_greenhouse_door_tile(image, Vector2i(3, 6))
	_paint_greenhouse_sprinkler_tile(image, Vector2i(4, 6))
	_paint_greenhouse_decor_tile(image, Vector2i(5, 6))
	_paint_wild_flower_patch_tile(image, Vector2i(6, 6))
	_paint_pond_stone_tile(image, Vector2i(7, 6))
	for stage in range(4):
		_paint_crop_tile(image, Vector2i(stage, 7), stage, "starfruit")
	_paint_farm_path_grass_half_tile(image, Vector2i(4, 7))
	_paint_farm_path_grass_corner_tile(image, Vector2i(5, 7))
	_paint_farm_soil_grass_broken_tile(image, Vector2i(6, 7))
	_paint_farm_snow_bare_edge_tile(image, Vector2i(7, 7))
	_paint_farm_water_grass_corner_tile(image, Vector2i(0, 8))
	_paint_soil_tile(image, Vector2i(1, 8), Color("a06d40"), Color("835331"))
	_paint_soil_tile(image, Vector2i(2, 8), Color("74492d"), Color("5d3924"))
	_paint_soil_scuffed_tile(image, Vector2i(3, 8))
	_paint_tilled_variant_tile(image, Vector2i(4, 8), false)
	_paint_tilled_variant_tile(image, Vector2i(5, 8), true)

func _paint_outdoor_atlas(image: Image) -> void:
	_paint_grass_tile(image, Vector2i(0, 0), Color("6fa85b"), Color("568f49"))
	_paint_path_tile(image, Vector2i(1, 0), Color("b98f58"), Color("8f6f45"))
	_paint_water_tile(image, Vector2i(2, 0), Color("3f8ec4"), Color("8bd8f4"))
	_paint_tree_tile(image, Vector2i(3, 0), false)
	_paint_rock_tile(image, Vector2i(4, 0))
	_paint_fishing_sign_tile(image, Vector2i(5, 0))
	_paint_sand_tile(image, Vector2i(6, 0))
	_paint_sea_tile(image, Vector2i(7, 0), Color("5fbccf"))
	_paint_shell_tile(image, Vector2i(8, 0))
	_paint_flower_tile(image, Vector2i(9, 0))
	_paint_berry_tile(image, Vector2i(10, 0))
	_paint_mushroom_tile(image, Vector2i(11, 0))
	_paint_herb_tile(image, Vector2i(12, 0))
	_paint_spring_flower_tile(image, Vector2i(13, 0))
	_paint_chestnut_tile(image, Vector2i(14, 0))
	_paint_coral_tile(image, Vector2i(15, 0))
	_paint_driftwood_tile(image, Vector2i(16, 0))
	_paint_sea_glass_tile(image, Vector2i(17, 0))
	_paint_grass_tile(image, Vector2i(18, 0), Color("5f974f"), Color("4d7f42"))
	_paint_grass_tile(image, Vector2i(19, 0), Color("72ad5c"), Color("5f9650"), true)
	_paint_shore_tile(image, Vector2i(20, 0))
	_paint_sea_tile(image, Vector2i(21, 0), Color("3b8fb6"))
	_paint_tidepool_tile(image, Vector2i(22, 0))
	_paint_tree_tile(image, Vector2i(23, 0), true)
	_paint_old_stump_landmark_tiles(image, Vector2i(24, 0))
	_paint_old_trail_sign_landmark_tiles(image, Vector2i(26, 0))
	_paint_forest_clearing_landmark_tiles(image, Vector2i(28, 0))
	_paint_tidepool_landmark_tiles(image, Vector2i(30, 0))
	_paint_driftwood_pile_landmark_tiles(image, Vector2i(32, 0))
	_paint_mountain_stele_landmark_tiles(image, Vector2i(34, 0))
	_paint_leaf_grass_transition_tile(image, Vector2i(36, 0))
	_paint_moss_grass_transition_tile(image, Vector2i(37, 0))
	_paint_wet_sand_transition_tile(image, Vector2i(38, 0))
	_paint_shell_line_transition_tile(image, Vector2i(39, 0))
	_paint_pebble_path_transition_tile(image, Vector2i(40, 0))
	_paint_rocky_sand_transition_tile(image, Vector2i(41, 0))
	_paint_path_grass_edge_tile(image, Vector2i(42, 0))
	_paint_path_sand_edge_tile(image, Vector2i(43, 0))
	_paint_water_grass_edge_tile(image, Vector2i(44, 0))
	_paint_water_sand_edge_tile(image, Vector2i(45, 0))
	_paint_wave_wet_sand_edge_tile(image, Vector2i(46, 0))
	_paint_rock_grass_edge_tile(image, Vector2i(47, 0))
	_paint_rock_sand_edge_tile(image, Vector2i(48, 0))
	_paint_reed_water_edge_tile(image, Vector2i(49, 0))
	_paint_half_edge_tile(image, Vector2i(50, 0), "path_grass_left")
	_paint_half_edge_tile(image, Vector2i(51, 0), "path_grass_right")
	_paint_corner_edge_tile(image, Vector2i(52, 0), "path_grass")
	_paint_corner_edge_tile(image, Vector2i(53, 0), "water_grass")
	_paint_broken_edge_tile(image, Vector2i(54, 0), "water_grass")
	_paint_half_edge_tile(image, Vector2i(55, 0), "water_sand_left")
	_paint_corner_edge_tile(image, Vector2i(56, 0), "water_sand")
	_paint_broken_edge_tile(image, Vector2i(57, 0), "wet_sand")
	_paint_half_edge_tile(image, Vector2i(58, 0), "dark_grass_left")
	_paint_corner_edge_tile(image, Vector2i(59, 0), "dark_grass")
	_paint_broken_edge_tile(image, Vector2i(60, 0), "rock_path")
	_paint_broken_edge_tile(image, Vector2i(61, 0), "rock_sand")
	_paint_half_edge_tile(image, Vector2i(62, 0), "snow_bare_left")
	_paint_broken_edge_tile(image, Vector2i(63, 0), "snow_bare")
	_paint_sea_variant_tile(image, Vector2i(64, 0), Color("61bdcf"), false, 1)
	_paint_sea_variant_tile(image, Vector2i(65, 0), Color("58b7c9"), false, 2)
	_paint_sea_variant_tile(image, Vector2i(66, 0), Color("3d8fb4"), true, 1)
	_paint_sea_variant_tile(image, Vector2i(67, 0), Color("3888ae"), true, 2)
	_paint_broken_edge_tile(image, Vector2i(68, 0), "dark_grass")
	_paint_half_edge_tile(image, Vector2i(69, 0), "water_sand_right")
	_paint_half_edge_tile(image, Vector2i(70, 0), "path_grass_right")
	_paint_corner_edge_tile(image, Vector2i(71, 0), "snow_bare")
	_paint_half_edge_tile(image, Vector2i(72, 0), "water_grass_left")
	_paint_half_edge_tile(image, Vector2i(73, 0), "water_grass_right")
	_paint_edge_tile_with_orientation(image, Vector2i(74, 0), "water_grass", "top")
	_paint_edge_tile_with_orientation(image, Vector2i(75, 0), "water_sand", "top")
	_paint_edge_tile_with_orientation(image, Vector2i(76, 0), "path_grass", "top")
	_paint_edge_tile_with_orientation(image, Vector2i(77, 0), "path_grass", "bottom")
	_paint_edge_tile_with_orientation(image, Vector2i(78, 0), "path_sand", "top")
	_paint_edge_tile_with_orientation(image, Vector2i(79, 0), "path_sand", "bottom")

func _paint_interior_atlas(image: Image) -> void:
	_paint_interior_floor_tile(image, Vector2i(0, 0), false)
	_fill_tile(image, Vector2i(1, 0), Color("80604a"))
	_rect_in_tile(image, Vector2i(1, 0), Rect2i(0, 23, 32, 9), Color("5f4636"))
	_fill_tile(image, Vector2i(2, 0), Color("7b5fad"))
	_rect_in_tile(image, Vector2i(2, 0), Rect2i(3, 3, 26, 26), Color("b87972"))
	_fill_tile(image, Vector2i(3, 0), Color("5a3926"))
	_rect_in_tile(image, Vector2i(3, 0), Rect2i(8, 4, 16, 26), Color("8b5a34"))
	_paint_small_table_tile(image, Vector2i(4, 0), true)
	_paint_small_table_tile(image, Vector2i(5, 0), false)
	_paint_aquarium_tile(image, Vector2i(6, 0))
	_paint_seed_bag_tile(image, Vector2i(7, 0))

	_paint_bed_tile(image, Vector2i(0, 1))
	_paint_small_table_tile(image, Vector2i(1, 1), false)
	_paint_counter_tile(image, Vector2i(2, 1), false)
	_paint_crate_tile(image, Vector2i(3, 1))
	_paint_counter_tile(image, Vector2i(4, 1), true)
	_paint_shop_basket_tile(image, Vector2i(5, 1))
	_paint_lamp_tile(image, Vector2i(6, 1))
	_paint_repair_patch_tile(image, Vector2i(7, 1))

	_paint_calendar_tile(image, Vector2i(0, 2))
	_paint_tv_tile(image, Vector2i(1, 2))
	_paint_cabinet_tile(image, Vector2i(2, 2))
	_paint_potted_tile(image, Vector2i(3, 2), false)
	_paint_plaque_tile(image, Vector2i(4, 2))
	_paint_hay_trough_tile(image, Vector2i(5, 2))
	_paint_nest_tile(image, Vector2i(6, 2))
	_paint_bucket_tools_tile(image, Vector2i(7, 2))

	_paint_potted_tile(image, Vector2i(0, 3), true)
	_paint_shelf_tile(image, Vector2i(1, 3))
	_paint_kitchen_tile(image, Vector2i(2, 3))
	_paint_fish_trophy_tile(image, Vector2i(3, 3))
	_paint_wall_picture_tile(image, Vector2i(4, 3))
	_paint_cooking_shelf_tile(image, Vector2i(5, 3))
	_paint_greenhouse_model_tile(image, Vector2i(6, 3))
	_paint_banner_tile(image, Vector2i(7, 3))

	_paint_book_stack_tile(image, Vector2i(0, 4))
	_paint_water_pail_tile(image, Vector2i(1, 4))
	_paint_interior_floor_tile(image, Vector2i(2, 4), true)
	_paint_seed_sack_stack_tile(image, Vector2i(3, 4))
	_paint_wall_hooks_tile(image, Vector2i(4, 4))
	_paint_feed_barrel_tile(image, Vector2i(5, 4))
	_paint_straw_patch_tile(image, Vector2i(6, 4))
	_paint_repaired_floor_tile(image, Vector2i(7, 4))

func _paint_interior_floor_tile(image: Image, tile: Vector2i, dirty: bool) -> void:
	_fill_tile(image, tile, Color("c49a63"))
	for y in [8, 16, 24]:
		_rect_in_tile(image, tile, Rect2i(0, y, 32, 1), Color("9e784c"))
	for x in [10, 22]:
		_rect_in_tile(image, tile, Rect2i(x, 0, 1, 32), Color("9e784c"))
	if dirty:
		for patch in [Rect2i(5, 8, 8, 3), Rect2i(18, 13, 9, 4), Rect2i(9, 23, 15, 2)]:
			_rect_in_tile(image, tile, patch, Color("8b6a3d"))

func _paint_bed_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(3, 5, 26, 23), Color("79543a"))
	_rect_in_tile(image, tile, Rect2i(6, 8, 20, 8), Color("f1e4c2"))
	_rect_in_tile(image, tile, Rect2i(6, 16, 20, 9), Color("6f95c7"))

func _paint_small_table_tile(image: Image, tile: Vector2i, bedside: bool) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 10, 22, 14), Color("7a4c2a"))
	_rect_in_tile(image, tile, Rect2i(7, 7, 18, 13), Color("b4773e"))
	if bedside:
		_circle_in_tile(image, tile, Vector2i(22, 7), 3, Color("f2d879"))
	else:
		_rect_in_tile(image, tile, Rect2i(10, 10, 6, 4), Color("f4ead0"))
		_rect_in_tile(image, tile, Rect2i(17, 12, 5, 3), Color("8ed06c"))

func _paint_counter_tile(image: Image, tile: Vector2i, register: bool) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(2, 9, 28, 17), Color("6b3f24"))
	_rect_in_tile(image, tile, Rect2i(4, 7, 24, 7), Color("c69a54"))
	if register:
		_rect_in_tile(image, tile, Rect2i(12, 5, 10, 8), Color("5c6468"))
		_rect_in_tile(image, tile, Rect2i(14, 7, 6, 3), Color("9ed6e8"))

func _paint_crate_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 7, 22, 21), Color("8e5b2e"))
	_rect_in_tile(image, tile, Rect2i(8, 10, 16, 15), Color("b8793d"))

func _paint_calendar_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(7, 4, 18, 24), Color("f4ead0"))
	_rect_in_tile(image, tile, Rect2i(7, 4, 18, 5), Color("c95b4b"))
	for dot in [Vector2i(11, 13), Vector2i(16, 13), Vector2i(21, 13), Vector2i(11, 18), Vector2i(16, 18), Vector2i(21, 18)]:
		_rect_in_tile(image, tile, Rect2i(dot, Vector2i(2, 2)), Color("735542"))

func _paint_tv_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 8, 24, 16), Color("2b2f36"))
	_rect_in_tile(image, tile, Rect2i(7, 11, 18, 10), Color("7bb8d8"))
	_rect_in_tile(image, tile, Rect2i(13, 24, 6, 4), Color("4a4f58"))

func _paint_cabinet_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 5, 22, 24), Color("704728"))
	_rect_in_tile(image, tile, Rect2i(7, 7, 8, 20), Color("9c6537"))
	_rect_in_tile(image, tile, Rect2i(17, 7, 8, 20), Color("9c6537"))

func _paint_potted_tile(image: Image, tile: Vector2i, leafy: bool) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(9, 23, 14, 4), Color("8c6c4d"))
	_rect_in_tile(image, tile, Rect2i(13, 15, 6, 8), Color("684530"))
	if leafy:
		_circle_in_tile(image, tile, Vector2i(16, 10), 6, Color("6fb05a"))
		_circle_in_tile(image, tile, Vector2i(11, 15), 4, Color("82c96b"))
		_circle_in_tile(image, tile, Vector2i(21, 15), 4, Color("5b9f4a"))

func _paint_shelf_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	for y in [9, 20]:
		_rect_in_tile(image, tile, Rect2i(4, y, 24, 5), Color("8d5a31"))
	for rect in [Rect2i(8, 5, 4, 16), Rect2i(17, 14, 7, 6), Rect2i(23, 6, 3, 13)]:
		_rect_in_tile(image, tile, rect, Color("d7b15b"))

func _paint_kitchen_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 7, 24, 20), Color("5c6468"))
	_rect_in_tile(image, tile, Rect2i(7, 10, 18, 4), Color("d7d0b8"))
	_rect_in_tile(image, tile, Rect2i(8, 17, 6, 6), Color("2e3336"))
	_rect_in_tile(image, tile, Rect2i(18, 17, 6, 6), Color("2e3336"))

func _paint_fish_trophy_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 4, 24, 24), Color("6e4b2d"))
	_rect_in_tile(image, tile, Rect2i(7, 7, 18, 18), Color("1d3d52"))
	_rect_in_tile(image, tile, Rect2i(10, 14, 12, 5), Color("d6a34b"))

func _paint_aquarium_tile(image: Image, tile: Vector2i) -> void:
	_paint_fish_trophy_tile(image, tile)
	_rect_in_tile(image, tile, Rect2i(8, 17, 16, 3), Color("c9a66b"))
	_circle_in_tile(image, tile, Vector2i(21, 9), 1, Color("d8f8ff"))

func _paint_seed_bag_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(9, 9, 14, 18), Color("c9a66b"))
	_rect_in_tile(image, tile, Rect2i(11, 6, 10, 5), Color("9a673c"))
	_rect_in_tile(image, tile, Rect2i(12, 15, 8, 5), Color("8ed06c"))
	_circle_in_tile(image, tile, Vector2i(16, 17), 2, Color("f1d86a"))

func _paint_shop_basket_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(7, 14, 18, 11), Color("8e5b2e"))
	_circle_in_tile(image, tile, Vector2i(13, 13), 2, Color("8ed06c"))
	_circle_in_tile(image, tile, Vector2i(18, 12), 2, Color("d95b48"))

func _paint_lamp_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(15, 4, 2, 18), Color("5f4636"))
	_circle_in_tile(image, tile, Vector2i(16, 9), 6, Color("f1d86a"))

func _paint_repair_patch_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	for rect in [Rect2i(5, 8, 22, 5), Rect2i(4, 17, 24, 5)]:
		_rect_in_tile(image, tile, rect, Color("9a673c"))

func _paint_plaque_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(8, 11, 16, 13), Color("6e4b2d"))
	_rect_in_tile(image, tile, Rect2i(10, 13, 12, 8), Color("d3b780"))

func _paint_hay_trough_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 16, 24, 9), Color("704728"))
	_rect_in_tile(image, tile, Rect2i(6, 13, 20, 6), Color("d7b15b"))

func _paint_nest_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_circle_in_tile(image, tile, Vector2i(16, 19), 10, Color("8e5b2e"))
	_circle_in_tile(image, tile, Vector2i(16, 17), 7, Color("d7b15b"))
	_circle_in_tile(image, tile, Vector2i(13, 16), 3, Color("f4ead0"))

func _paint_bucket_tools_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(8, 14, 11, 12), Color("5c6468"))
	_line_in_tile(image, tile, Vector2i(24, 5), Vector2i(18, 25), Color("704728"))
	_line_in_tile(image, tile, Vector2i(25, 5), Vector2i(27, 24), Color("704728"))

func _paint_wall_picture_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 5, 22, 18), Color("6e4b2d"))
	_rect_in_tile(image, tile, Rect2i(8, 8, 16, 12), Color("8ed06c"))
	_rect_in_tile(image, tile, Rect2i(8, 15, 16, 5), Color("5f9ad0"))

func _paint_cooking_shelf_tile(image: Image, tile: Vector2i) -> void:
	_paint_shelf_tile(image, tile)
	_rect_in_tile(image, tile, Rect2i(15, 10, 4, 9), Color("c95b4b"))
	_rect_in_tile(image, tile, Rect2i(22, 13, 4, 6), Color("7bb8d8"))

func _paint_greenhouse_model_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(6, 12, 20, 13), Color("6fa755"))
	_line_in_tile(image, tile, Vector2i(6, 12), Vector2i(16, 5), Color("d8f8ff"))
	_line_in_tile(image, tile, Vector2i(26, 12), Vector2i(16, 5), Color("d8f8ff"))
	_rect_in_tile(image, tile, Rect2i(8, 13, 16, 10), Color("9ed6e8"))

func _paint_banner_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 5, 22, 18), Color("7b5fad"))
	_rect_in_tile(image, tile, Rect2i(7, 7, 18, 4), Color("d3b780"))
	_circle_in_tile(image, tile, Vector2i(16, 16), 4, Color("f1d86a"))

func _paint_book_stack_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	var colors: Array[Color] = [Color("7b5fad"), Color("c95b4b"), Color("5f9ad0"), Color("d7b15b")]
	for index in range(4):
		var y := 18 - index * 4
		_rect_in_tile(image, tile, Rect2i(7 + index % 2, y, 18, 4), colors[index])

func _paint_water_pail_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(9, 13, 14, 12), Color("5c6468"))
	_rect_in_tile(image, tile, Rect2i(11, 15, 10, 4), Color("7bb8d8"))

func _paint_seed_sack_stack_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	for rect in [Rect2i(5, 17, 12, 10), Rect2i(15, 14, 12, 13), Rect2i(9, 8, 13, 11)]:
		_rect_in_tile(image, tile, rect, Color("c9a66b"))
		_rect_in_tile(image, tile, Rect2i(rect.position + Vector2i(2, 2), Vector2i(rect.size.x - 4, 3)), Color("8ed06c"))

func _paint_wall_hooks_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 8, 24, 4), Color("7a4c2a"))
	for x in [8, 16, 24]:
		_rect_in_tile(image, tile, Rect2i(x, 12, 2, 8), Color("5c6468"))

func _paint_feed_barrel_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(8, 9, 16, 18), Color("704728"))
	_rect_in_tile(image, tile, Rect2i(10, 6, 12, 5), Color("d7b15b"))

func _paint_straw_patch_tile(image: Image, tile: Vector2i) -> void:
	_paint_interior_floor_tile(image, tile, false)
	for blade in [Vector2i(5, 18), Vector2i(9, 23), Vector2i(15, 16), Vector2i(20, 24), Vector2i(26, 19)]:
		_line_in_tile(image, tile, blade, blade + Vector2i(7, 2), Color("d7b15b"))

func _paint_repaired_floor_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("b88954"))
	for y in [8, 16, 24]:
		_rect_in_tile(image, tile, Rect2i(0, y, 32, 1), Color("8d6844"))
	_rect_in_tile(image, tile, Rect2i(0, 14, 32, 4), Color("d0a56b"))

func _paint_grass_tile(image: Image, tile: Vector2i, base: Color, detail: Color, flowers := false) -> void:
	_fill_tile(image, tile, base)
	_noise_pixels(image, tile, [detail, base.lightened(0.08), base.darkened(0.06)], 34)
	for patch in [Rect2i(2, 5, 9, 4), Rect2i(18, 9, 10, 3), Rect2i(6, 20, 12, 4), Rect2i(22, 24, 7, 3)]:
		_rect_in_tile(image, tile, patch, Color(base.r * 0.93, base.g * 1.06, base.b * 0.92, 0.45))
	for blade in [Vector2i(5, 24), Vector2i(10, 19), Vector2i(15, 27), Vector2i(22, 25), Vector2i(27, 20)]:
		_line_in_tile(image, tile, blade, blade + Vector2i(2, -5), detail.darkened(0.12), 1)
		_set_px(image, tile, blade + Vector2i(1, -2), base.lightened(0.16))
	for blade in [Vector2i(3, 12), Vector2i(13, 8), Vector2i(21, 15), Vector2i(29, 10)]:
		_line_in_tile(image, tile, blade, blade + Vector2i(1, -4), detail.lightened(0.10), 1)
	for tuft in [Vector2i(7, 9), Vector2i(24, 12), Vector2i(18, 21)]:
		_set_px(image, tile, tuft, detail.darkened(0.18))
		_set_px(image, tile, tuft + Vector2i(1, 1), base.lightened(0.12))
	if flowers:
		for point in [Vector2i(8, 11), Vector2i(21, 17), Vector2i(15, 24)]:
			_circle_in_tile(image, tile, point, 1, Color("f7b6d2"))
			_set_px(image, tile, point + Vector2i(1, 0), Color("fff0a8"))

func _paint_soil_tile(image: Image, tile: Vector2i, base: Color, line: Color) -> void:
	_fill_tile(image, tile, base)
	for y in [6, 13, 21, 27]:
		_rect_in_tile(image, tile, Rect2i(2 + (y % 3), y, 26 - (y % 5), 1), line)
		_rect_in_tile(image, tile, Rect2i(7, y + 3, 18, 1), line.darkened(0.10))
	_noise_pixels(image, tile, [base.lightened(0.12), base.darkened(0.09), line.darkened(0.08)], 42)
	for clod in [Rect2i(5, 8, 6, 3), Rect2i(18, 15, 8, 3), Rect2i(10, 24, 7, 2)]:
		_rect_in_tile(image, tile, clod, base.darkened(0.12))
		_rect_in_tile(image, tile, Rect2i(clod.position, Vector2i(clod.size.x, 1)), base.lightened(0.08))
	for pebble in [Vector2i(8, 11), Vector2i(22, 19), Vector2i(15, 27)]:
		_set_px(image, tile, pebble, base.lightened(0.24))

func _paint_path_tile(image: Image, tile: Vector2i, base: Color, detail: Color) -> void:
	_fill_tile(image, tile, base)
	for rect in [Rect2i(2, 7, 12, 6), Rect2i(15, 4, 12, 7), Rect2i(19, 16, 10, 8), Rect2i(6, 22, 13, 5)]:
		_rect_in_tile(image, tile, rect, detail.darkened(0.14))
		_rect_in_tile(image, tile, Rect2i(rect.position + Vector2i(1, 1), rect.size - Vector2i(2, 2)), base.lightened(0.10))
		_set_px(image, tile, rect.position + Vector2i(2, 2), Color("f0d69a"))
	for pebble in [Vector2i(5, 17), Vector2i(13, 14), Vector2i(27, 25), Vector2i(22, 9)]:
		_circle_in_tile(image, tile, pebble, 1, detail.darkened(0.22))
	_noise_pixels(image, tile, [detail, base.darkened(0.07), base.lightened(0.12)], 24)

func _paint_water_tile(image: Image, tile: Vector2i, base: Color, wave: Color) -> void:
	_fill_tile(image, tile, base)
	_rect_in_tile(image, tile, Rect2i(0, 0, TILE_SIZE, 3), base.lightened(0.05))
	_rect_in_tile(image, tile, Rect2i(0, 27, TILE_SIZE, 5), base.darkened(0.07))
	for line in [
		{"rect": Rect2i(3, 5, 10, 1), "color": wave},
		{"rect": Rect2i(18, 8, 8, 1), "color": wave.lightened(0.16)},
		{"rect": Rect2i(7, 14, 14, 2), "color": wave},
		{"rect": Rect2i(23, 18, 6, 1), "color": wave.lightened(0.22)},
		{"rect": Rect2i(2, 23, 9, 1), "color": wave.darkened(0.04)},
		{"rect": Rect2i(16, 27, 12, 1), "color": wave.lightened(0.10)},
	]:
		_rect_in_tile(image, tile, line["rect"], line["color"])
	for point in [Vector2i(15, 6), Vector2i(27, 10), Vector2i(12, 20), Vector2i(25, 25)]:
		_set_px(image, tile, point, wave.lightened(0.28))
	_noise_pixels(image, tile, [base.lightened(0.08), base.darkened(0.08), wave.darkened(0.10)], 18)

func _paint_water_edge_tile(image: Image, tile: Vector2i) -> void:
	_paint_water_tile(image, tile, Color("3f82b0"), Color("7cc9f2"))
	_rect_in_tile(image, tile, Rect2i(0, 23, 32, 9), Color("5f9a4d"))
	_rect_in_tile(image, tile, Rect2i(0, 22, 32, 2), Color("d8c27a"))

func _paint_sand_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("d6bf79"))
	_noise_pixels(image, tile, [Color("c6aa65"), Color("ead296"), Color("b99c58")], 44)
	for ripple in [Rect2i(3, 7, 11, 1), Rect2i(18, 11, 9, 1), Rect2i(8, 20, 15, 1), Rect2i(21, 25, 7, 1)]:
		_rect_in_tile(image, tile, ripple, Color("ead296"))
	for point in [Vector2i(8, 8), Vector2i(21, 14), Vector2i(14, 24), Vector2i(27, 22)]:
		_set_px(image, tile, point, Color("9f8650"))
		_set_px(image, tile, point + Vector2i(1, 0), Color("ead296"))

func _paint_sea_tile(image: Image, tile: Vector2i, base: Color) -> void:
	_paint_water_tile(image, tile, base, Color("b9eff4"))
	_rect_in_tile(image, tile, Rect2i(0, 23, 32, 9), Color(0.93, 0.82, 0.53, 0.55))
	_rect_in_tile(image, tile, Rect2i(2, 21, 10, 2), Color("f6f0c4"))
	_rect_in_tile(image, tile, Rect2i(15, 23, 7, 1), Color("e8fbff"))
	_rect_in_tile(image, tile, Rect2i(24, 20, 5, 1), Color("d4f4f2"))

func _paint_sea_variant_tile(image: Image, tile: Vector2i, base: Color, deep := false, variant := 1) -> void:
	_fill_tile(image, tile, base)
	_rect_in_tile(image, tile, Rect2i(0, 0, TILE_SIZE, 4), base.lightened(0.05))
	_rect_in_tile(image, tile, Rect2i(0, 27, TILE_SIZE, 5), base.darkened(0.10 if deep else 0.06))
	var foam := Color("dff8fb") if not deep else Color("b9eff4")
	var soft := Color("b5edf1") if not deep else Color("7fcfe8")
	var lines := [
		Rect2i(2 + variant, 6, 8 + variant * 2, 1),
		Rect2i(16, 10 + variant, 9, 1),
		Rect2i(6, 17, 11 + variant, 2),
		Rect2i(22, 23 - variant, 6, 1),
		Rect2i(4 + variant * 3, 27, 10, 1),
	]
	for index in range(lines.size()):
		_rect_in_tile(image, tile, lines[index], foam if index % 2 == 0 else soft)
	for point in [Vector2i(9 + variant, 8), Vector2i(24, 14 + variant), Vector2i(13, 25), Vector2i(28 - variant, 21)]:
		_set_px(image, tile, point, foam.lightened(0.10))
	_noise_pixels(image, tile, [base.lightened(0.08), base.darkened(0.08), soft.darkened(0.08)], 14)

func _paint_shore_tile(image: Image, tile: Vector2i) -> void:
	_paint_grass_tile(image, tile, Color("93b66d"), Color("6f9153"))
	_rect_in_tile(image, tile, Rect2i(0, 18, 32, 14), Color("d6bf79"))
	_noise_pixels(image, tile, [Color("bfa461"), Color("ead296")], 20)

func _paint_tidepool_tile(image: Image, tile: Vector2i) -> void:
	_paint_sea_tile(image, tile, Color("54b7bf"))
	_rect_in_tile(image, tile, Rect2i(6, 10, 20, 13), Color("2f7f86"))
	_rect_in_tile(image, tile, Rect2i(8, 12, 16, 9), Color("4aa0a8"))
	_rect_in_tile(image, tile, Rect2i(10, 14, 7, 3), Color("f1d4a8"))
	_circle_in_tile(image, tile, Vector2i(22, 17), 2, Color("ff9a87"))
	_circle_in_tile(image, tile, Vector2i(13, 19), 2, Color("b7f4ff"))
	_set_px(image, tile, Vector2i(18, 13), Color("ecffff"))

func _paint_tree_tile(image: Image, tile: Vector2i, dark := false) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	var trunk := Color("4f3220") if dark else Color("68462c")
	var leaf_a := Color("2f6338") if dark else Color("3f7f46")
	var leaf_b := Color("3b7d42") if dark else Color("5aa65a")
	var outline := Color("25381f") if dark else Color("2f4a2b")
	_rect_in_tile(image, tile, Rect2i(8, 28, 18, 3), Color(0.08, 0.09, 0.06, 0.30))
	_rect_in_tile(image, tile, Rect2i(13, 16, 7, 13), trunk.darkened(0.08))
	_rect_in_tile(image, tile, Rect2i(16, 17, 2, 10), trunk.lightened(0.18))
	for blob in [
		{"center": Vector2i(9, 15), "radius": 8, "color": outline},
		{"center": Vector2i(23, 15), "radius": 8, "color": outline},
		{"center": Vector2i(16, 8), "radius": 9, "color": outline},
		{"center": Vector2i(16, 19), "radius": 8, "color": outline},
		{"center": Vector2i(10, 14), "radius": 7, "color": leaf_a},
		{"center": Vector2i(22, 14), "radius": 7, "color": leaf_a.darkened(0.06)},
		{"center": Vector2i(16, 8), "radius": 8, "color": leaf_b},
		{"center": Vector2i(16, 18), "radius": 7, "color": leaf_a.lightened(0.05)},
	]:
		_circle_in_tile(image, tile, blob["center"], blob["radius"], blob["color"])
	for leaf in [Vector2i(8, 17), Vector2i(14, 7), Vector2i(21, 9), Vector2i(25, 17), Vector2i(15, 22)]:
		_set_px(image, tile, leaf, leaf_b.lightened(0.30))
		_set_px(image, tile, leaf + Vector2i(1, 0), leaf_a.darkened(0.10))
	_rect_in_tile(image, tile, Rect2i(13, 27, 7, 3), trunk.darkened(0.25))

func _paint_rock_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 25, 22, 3), Color(0.08, 0.09, 0.08, 0.28))
	_rect_in_tile(image, tile, Rect2i(5, 16, 22, 9), Color("3f4848"))
	_rect_in_tile(image, tile, Rect2i(7, 13, 18, 9), Color("6f7a7a"))
	_rect_in_tile(image, tile, Rect2i(11, 9, 12, 7), Color("aeb8b8"))
	_rect_in_tile(image, tile, Rect2i(9, 18, 8, 4), Color("8f9998"))
	_rect_in_tile(image, tile, Rect2i(13, 11, 6, 2), Color("d2d8d4"))
	_line_in_tile(image, tile, Vector2i(8, 18), Vector2i(17, 24), Color("525c5c"), 1)
	_line_in_tile(image, tile, Vector2i(20, 14), Vector2i(25, 20), Color("5a6464"), 1)
	_set_px(image, tile, Vector2i(22, 11), Color("e3e8df"))

func _paint_fishing_sign_tile(image: Image, tile: Vector2i) -> void:
	if _blit_kenney_tile(image, tile, 83):
		return
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(14, 18, 4, 10), Color("5a3a22"))
	_rect_in_tile(image, tile, Rect2i(5, 7, 22, 13), Color("ead28a"))
	_rect_in_tile(image, tile, Rect2i(7, 9, 18, 9), Color("5f8fb5"))
	_rect_in_tile(image, tile, Rect2i(10, 12, 8, 3), Color("f6f0c4"))
	_rect_in_tile(image, tile, Rect2i(19, 11, 3, 3), Color("f6f0c4"))

func _paint_flower_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	for point in [Vector2i(11, 13), Vector2i(17, 10), Vector2i(22, 15)]:
		_line_in_tile(image, tile, point + Vector2i(0, 12), point, Color("4f8a43"), 2)
		_circle_in_tile(image, tile, point, 3, Color("d86b8c"))
		_circle_in_tile(image, tile, point, 1, Color("fff0a8"))

func _paint_shell_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(8, 20, 17, 3), Color(0.12, 0.10, 0.08, 0.20))
	_circle_in_tile(image, tile, Vector2i(16, 18), 8, Color("d8bfa4"))
	_circle_in_tile(image, tile, Vector2i(16, 16), 7, Color("f8f1dc"))
	_rect_in_tile(image, tile, Rect2i(8, 18, 16, 7), Color("f3e4c7"))
	for x in [10, 13, 16, 19, 22]:
		_line_in_tile(image, tile, Vector2i(x, 14), Vector2i(16, 23), Color("d6bfa0"), 1)
	_set_px(image, tile, Vector2i(13, 14), Color("fff8e8"))

func _paint_berry_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_circle_in_tile(image, tile, Vector2i(16, 19), 9, Color("315f38"))
	_circle_in_tile(image, tile, Vector2i(16, 17), 8, Color("3f7f46"))
	for point in [Vector2i(11, 15), Vector2i(18, 12), Vector2i(20, 20), Vector2i(14, 21)]:
		_circle_in_tile(image, tile, point, 2, Color("d8566e"))
		_set_px(image, tile, point + Vector2i(-1, -1), Color("ffd0d8"))

func _paint_mushroom_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(11, 25, 13, 2), Color(0.10, 0.08, 0.06, 0.22))
	_rect_in_tile(image, tile, Rect2i(14, 15, 5, 10), Color("efe2c1"))
	_rect_in_tile(image, tile, Rect2i(13, 22, 7, 3), Color("d8c19f"))
	_circle_in_tile(image, tile, Vector2i(16, 12), 8, Color("8d3f35"))
	_rect_in_tile(image, tile, Rect2i(8, 11, 17, 6), Color("b7634a"))
	for spot in [Vector2i(11, 11), Vector2i(17, 9), Vector2i(21, 12)]:
		_rect_in_tile(image, tile, Rect2i(spot, Vector2i(3, 2)), Color("f2d8b8"))

func _paint_herb_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	for point in [Vector2i(9, 24), Vector2i(14, 26), Vector2i(19, 25), Vector2i(24, 23)]:
		_line_in_tile(image, tile, point, point + Vector2i(0, -13), Color("347a3d"), 3)
		_line_in_tile(image, tile, point + Vector2i(0, -5), point + Vector2i(5, -10), Color("72bd66"), 2)
		_line_in_tile(image, tile, point + Vector2i(0, -8), point + Vector2i(-5, -12), Color("58a85f"), 2)
	_circle_in_tile(image, tile, Vector2i(16, 11), 3, Color("d9f0a0"))
	_rect_in_tile(image, tile, Rect2i(7, 27, 20, 2), Color("2f6a3d"))

func _paint_spring_flower_tile(image: Image, tile: Vector2i) -> void:
	_paint_flower_tile(image, tile)
	_circle_in_tile(image, tile, Vector2i(17, 10), 4, Color("f5a3c7"))

func _paint_chestnut_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_circle_in_tile(image, tile, Vector2i(16, 18), 9, Color("5f3322"))
	_circle_in_tile(image, tile, Vector2i(16, 17), 8, Color("8b4d2f"))
	_rect_in_tile(image, tile, Rect2i(13, 10, 7, 5), Color("b36b3f"))
	_rect_in_tile(image, tile, Rect2i(16, 8, 3, 4), Color("5c3a25"))
	_set_px(image, tile, Vector2i(12, 14), Color("d09a62"))

func _paint_coral_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	for point in [Vector2i(16, 25), Vector2i(16, 13), Vector2i(10, 16), Vector2i(23, 10), Vector2i(22, 18)]:
		_line_in_tile(image, tile, Vector2i(16, 25), point, Color("ff8a7a"), 3)
	for point in [Vector2i(9, 13), Vector2i(22, 9), Vector2i(25, 17)]:
		_circle_in_tile(image, tile, point, 2, Color("ffd0c8"))
	_rect_in_tile(image, tile, Rect2i(10, 25, 14, 3), Color("d65c63"))

func _paint_driftwood_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(6, 22, 21, 2), Color(0.10, 0.08, 0.06, 0.22))
	_rect_in_tile(image, tile, Rect2i(7, 17, 19, 6), Color("74563a"))
	_rect_in_tile(image, tile, Rect2i(10, 14, 8, 4), Color("a58255"))
	_line_in_tile(image, tile, Vector2i(9, 19), Vector2i(24, 19), Color("5f472e"), 1)
	_line_in_tile(image, tile, Vector2i(11, 15), Vector2i(17, 17), Color("c09a63"), 1)
	_rect_in_tile(image, tile, Rect2i(24, 16, 3, 4), Color("5f472e"))

func _paint_sea_glass_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(8, 23, 17, 2), Color(0.10, 0.12, 0.12, 0.20))
	_rect_in_tile(image, tile, Rect2i(10, 13, 7, 10), Color("66cfc8"))
	_rect_in_tile(image, tile, Rect2i(18, 11, 6, 9), Color("a4edf7"))
	_rect_in_tile(image, tile, Rect2i(12, 15, 2, 2), Color("ecffff"))
	_rect_in_tile(image, tile, Rect2i(20, 13, 2, 2), Color("ecffff"))
	_set_px(image, tile, Vector2i(15, 21), Color("2d8f8f"))

func _paint_old_stump_landmark_tiles(image: Image, left_tile: Vector2i) -> void:
	var right_tile := left_tile + Vector2i(1, 0)
	_fill_tile(image, left_tile, Color(0, 0, 0, 0))
	_fill_tile(image, right_tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, left_tile, Rect2i(12, 26, 20, 3), Color(0.06, 0.05, 0.04, 0.28))
	_rect_in_tile(image, right_tile, Rect2i(0, 26, 18, 3), Color(0.06, 0.05, 0.04, 0.28))
	_rect_in_tile(image, left_tile, Rect2i(14, 14, 18, 13), Color("5f3c25"))
	_rect_in_tile(image, right_tile, Rect2i(0, 14, 12, 13), Color("5f3c25"))
	_rect_in_tile(image, left_tile, Rect2i(17, 11, 15, 5), Color("8a5a34"))
	_rect_in_tile(image, right_tile, Rect2i(0, 11, 9, 5), Color("8a5a34"))
	_rect_in_tile(image, left_tile, Rect2i(21, 13, 8, 3), Color("c08a4c"))
	_rect_in_tile(image, right_tile, Rect2i(1, 13, 6, 3), Color("c08a4c"))
	for point in [Vector2i(12, 22), Vector2i(18, 20), Vector2i(26, 24)]:
		_line_in_tile(image, left_tile, point, point + Vector2i(0, -8), Color("4f8a43"), 2)
	for point in [Vector2i(2, 23), Vector2i(10, 21)]:
		_line_in_tile(image, right_tile, point, point + Vector2i(0, -8), Color("4f8a43"), 2)
	_circle_in_tile(image, left_tile, Vector2i(29, 10), 4, Color("b7634a"))
	_circle_in_tile(image, right_tile, Vector2i(5, 9), 4, Color("b7634a"))
	_rect_in_tile(image, left_tile, Rect2i(19, 20, 2, 2), Color("f1d86a"))

func _paint_old_trail_sign_landmark_tiles(image: Image, left_tile: Vector2i) -> void:
	var right_tile := left_tile + Vector2i(1, 0)
	_fill_tile(image, left_tile, Color(0, 0, 0, 0))
	_fill_tile(image, right_tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, left_tile, Rect2i(10, 27, 22, 2), Color(0.07, 0.05, 0.03, 0.25))
	_rect_in_tile(image, right_tile, Rect2i(0, 27, 14, 2), Color(0.07, 0.05, 0.03, 0.25))
	_rect_in_tile(image, left_tile, Rect2i(28, 9, 4, 20), Color("5a3a22"))
	_rect_in_tile(image, right_tile, Rect2i(0, 9, 4, 20), Color("5a3a22"))
	_rect_in_tile(image, left_tile, Rect2i(8, 10, 24, 10), Color("9b6a3c"))
	_rect_in_tile(image, right_tile, Rect2i(0, 10, 16, 10), Color("9b6a3c"))
	_rect_in_tile(image, left_tile, Rect2i(10, 12, 22, 2), Color("d2ae6a"))
	_rect_in_tile(image, right_tile, Rect2i(0, 12, 11, 2), Color("d2ae6a"))
	_line_in_tile(image, left_tile, Vector2i(13, 18), Vector2i(24, 12), Color("5a3a22"), 2)
	_line_in_tile(image, right_tile, Vector2i(1, 12), Vector2i(11, 17), Color("5a3a22"), 2)
	for grass in [Vector2i(12, 27), Vector2i(18, 26), Vector2i(24, 28)]:
		_line_in_tile(image, left_tile, grass, grass + Vector2i(2, -8), Color("4f8a43"), 2)
	_circle_in_tile(image, right_tile, Vector2i(12, 24), 3, Color("f7b6d2"))

func _paint_forest_clearing_landmark_tiles(image: Image, left_tile: Vector2i) -> void:
	var right_tile := left_tile + Vector2i(1, 0)
	_fill_tile(image, left_tile, Color(0, 0, 0, 0))
	_fill_tile(image, right_tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, left_tile, Rect2i(5, 24, 27, 4), Color("4f8a43"))
	_rect_in_tile(image, right_tile, Rect2i(0, 24, 25, 4), Color("4f8a43"))
	for point in [Vector2i(10, 17), Vector2i(18, 13), Vector2i(27, 18)]:
		_line_in_tile(image, left_tile, point + Vector2i(0, 10), point, Color("3f7f38"), 2)
		_circle_in_tile(image, left_tile, point, 4, Color("f7b6d2"))
		_circle_in_tile(image, left_tile, point, 1, Color("fff0a8"))
	for point in [Vector2i(4, 16), Vector2i(12, 12), Vector2i(21, 18)]:
		_line_in_tile(image, right_tile, point + Vector2i(0, 10), point, Color("3f7f38"), 2)
		_circle_in_tile(image, right_tile, point, 4, Color("fff0a8"))
		_circle_in_tile(image, right_tile, point, 1, Color("f7b6d2"))
	_circle_in_tile(image, left_tile, Vector2i(30, 23), 3, Color("86cc6b"))
	_circle_in_tile(image, right_tile, Vector2i(2, 23), 3, Color("86cc6b"))

func _paint_tidepool_landmark_tiles(image: Image, left_tile: Vector2i) -> void:
	var right_tile := left_tile + Vector2i(1, 0)
	_fill_tile(image, left_tile, Color(0, 0, 0, 0))
	_fill_tile(image, right_tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, left_tile, Rect2i(7, 14, 25, 13), Color("6e766f"))
	_rect_in_tile(image, right_tile, Rect2i(0, 14, 21, 13), Color("6e766f"))
	_rect_in_tile(image, left_tile, Rect2i(11, 16, 21, 8), Color("4aa0a8"))
	_rect_in_tile(image, right_tile, Rect2i(0, 16, 15, 8), Color("4aa0a8"))
	_rect_in_tile(image, left_tile, Rect2i(14, 18, 9, 3), Color("b7f4ff"))
	_rect_in_tile(image, right_tile, Rect2i(4, 19, 6, 2), Color("ecffff"))
	_circle_in_tile(image, left_tile, Vector2i(27, 22), 2, Color("ff9a87"))
	_circle_in_tile(image, right_tile, Vector2i(13, 17), 2, Color("f1d4a8"))
	_rect_in_tile(image, left_tile, Rect2i(7, 27, 25, 2), Color("d6bf79"))
	_rect_in_tile(image, right_tile, Rect2i(0, 27, 21, 2), Color("d6bf79"))

func _paint_driftwood_pile_landmark_tiles(image: Image, left_tile: Vector2i) -> void:
	var right_tile := left_tile + Vector2i(1, 0)
	_fill_tile(image, left_tile, Color(0, 0, 0, 0))
	_fill_tile(image, right_tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, left_tile, Rect2i(6, 25, 26, 3), Color(0.08, 0.06, 0.04, 0.24))
	_rect_in_tile(image, right_tile, Rect2i(0, 25, 21, 3), Color(0.08, 0.06, 0.04, 0.24))
	_rect_in_tile(image, left_tile, Rect2i(7, 18, 25, 6), Color("74563a"))
	_rect_in_tile(image, right_tile, Rect2i(0, 18, 15, 6), Color("74563a"))
	_rect_in_tile(image, left_tile, Rect2i(15, 13, 17, 5), Color("a58255"))
	_rect_in_tile(image, right_tile, Rect2i(0, 13, 12, 5), Color("a58255"))
	_line_in_tile(image, left_tile, Vector2i(8, 21), Vector2i(31, 21), Color("5f472e"), 1)
	_line_in_tile(image, right_tile, Vector2i(0, 16), Vector2i(12, 17), Color("c09a63"), 1)
	_rect_in_tile(image, right_tile, Rect2i(12, 15, 5, 8), Color("5f472e"))
	_circle_in_tile(image, left_tile, Vector2i(11, 15), 2, Color("f3e4c7"))

func _paint_mountain_stele_landmark_tiles(image: Image, left_tile: Vector2i) -> void:
	var right_tile := left_tile + Vector2i(1, 0)
	_fill_tile(image, left_tile, Color(0, 0, 0, 0))
	_fill_tile(image, right_tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, left_tile, Rect2i(12, 26, 20, 3), Color(0.06, 0.06, 0.05, 0.24))
	_rect_in_tile(image, right_tile, Rect2i(0, 26, 13, 3), Color(0.06, 0.06, 0.05, 0.24))
	_rect_in_tile(image, left_tile, Rect2i(19, 8, 13, 20), Color("596064"))
	_rect_in_tile(image, right_tile, Rect2i(0, 8, 7, 20), Color("596064"))
	_rect_in_tile(image, left_tile, Rect2i(21, 5, 11, 5), Color("8f9998"))
	_rect_in_tile(image, right_tile, Rect2i(0, 5, 5, 5), Color("8f9998"))
	_rect_in_tile(image, left_tile, Rect2i(24, 12, 8, 2), Color("c6d0cc"))
	_rect_in_tile(image, right_tile, Rect2i(0, 12, 2, 2), Color("c6d0cc"))
	_rect_in_tile(image, left_tile, Rect2i(23, 17, 9, 2), Color("3f4548"))
	_rect_in_tile(image, left_tile, Rect2i(26, 21, 6, 2), Color("3f4548"))
	for grass in [Vector2i(13, 26), Vector2i(18, 27)]:
		_line_in_tile(image, left_tile, grass, grass + Vector2i(2, -7), Color("4f8a43"), 2)

func _paint_leaf_grass_transition_tile(image: Image, tile: Vector2i) -> void:
	_paint_grass_tile(image, tile, Color("6b9f55"), Color("537f43"))
	for leaf in [Vector2i(7, 9), Vector2i(16, 13), Vector2i(24, 8), Vector2i(10, 22), Vector2i(21, 25), Vector2i(27, 18)]:
		_line_in_tile(image, tile, leaf, leaf + Vector2i(4, 2), Color("c9823a"), 2)
		_set_px(image, tile, leaf + Vector2i(1, 0), Color("f0b05a"))
	for leaf in [Vector2i(13, 17), Vector2i(25, 23)]:
		_line_in_tile(image, tile, leaf, leaf + Vector2i(-3, 2), Color("8d4a2e"), 2)

func _paint_moss_grass_transition_tile(image: Image, tile: Vector2i) -> void:
	_paint_grass_tile(image, tile, Color("5f974f"), Color("487a3f"))
	for patch in [Rect2i(4, 8, 9, 5), Rect2i(17, 12, 11, 6), Rect2i(8, 22, 16, 5)]:
		_rect_in_tile(image, tile, patch, Color("8cc36a"))
	for point in [Vector2i(8, 10), Vector2i(20, 14), Vector2i(12, 24), Vector2i(24, 23)]:
		_set_px(image, tile, point, Color("d8f0a0"))
		_set_px(image, tile, point + Vector2i(1, 0), Color("5c9a4f"))

func _paint_wet_sand_transition_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("c9ad6b"))
	_noise_pixels(image, tile, [Color("b7985a"), Color("e2ca8a"), Color("a98d58")], 42)
	_rect_in_tile(image, tile, Rect2i(0, 21, 32, 5), Color("a98f67"))
	_rect_in_tile(image, tile, Rect2i(0, 25, 32, 2), Color("dfeee2"))
	_rect_in_tile(image, tile, Rect2i(8, 13, 12, 2), Color("efe2b0"))
	_rect_in_tile(image, tile, Rect2i(20, 17, 8, 1), Color("f6f0c4"))

func _paint_shell_line_transition_tile(image: Image, tile: Vector2i) -> void:
	_paint_sand_tile(image, tile)
	for shell in [Vector2i(6, 18), Vector2i(13, 15), Vector2i(21, 19), Vector2i(27, 14)]:
		_circle_in_tile(image, tile, shell, 3, Color("f8f1dc"))
		_rect_in_tile(image, tile, Rect2i(shell + Vector2i(-3, 1), Vector2i(6, 2)), Color("d8bfa4"))
	for chip in [Vector2i(10, 23), Vector2i(19, 11), Vector2i(25, 24)]:
		_set_px(image, tile, chip, Color("ff9a87"))
		_set_px(image, tile, chip + Vector2i(1, 0), Color("b7f4ff"))

func _paint_pebble_path_transition_tile(image: Image, tile: Vector2i) -> void:
	_paint_path_tile(image, tile, Color("b98f58"), Color("8f6f45"))
	for pebble in [Vector2i(7, 10), Vector2i(15, 8), Vector2i(24, 12), Vector2i(10, 22), Vector2i(20, 24), Vector2i(27, 20)]:
		_circle_in_tile(image, tile, pebble, 2, Color("8f9998"))
		_set_px(image, tile, pebble + Vector2i(-1, -1), Color("d6d4c8"))

func _paint_rocky_sand_transition_tile(image: Image, tile: Vector2i) -> void:
	_paint_sand_tile(image, tile)
	for stone in [Rect2i(4, 18, 8, 4), Rect2i(15, 12, 10, 5), Rect2i(22, 23, 7, 3)]:
		_rect_in_tile(image, tile, stone, Color("7f8582"))
		_rect_in_tile(image, tile, Rect2i(stone.position + Vector2i(1, 1), stone.size - Vector2i(2, 2)), Color("b3b8ad"))
	for grass in [Vector2i(8, 25), Vector2i(18, 24)]:
		_line_in_tile(image, tile, grass, grass + Vector2i(2, -6), Color("7f9a58"), 2)

func _paint_path_grass_edge_tile(image: Image, tile: Vector2i) -> void:
	_paint_grass_tile(image, tile, Color("6fa85b"), Color("568f49"))
	for rect in [Rect2i(0, 10, 32, 11), Rect2i(4, 7, 9, 6), Rect2i(19, 19, 10, 5)]:
		_rect_in_tile(image, tile, rect, Color("b98f58"))
	_noise_pixels(image, tile, [Color("8f6f45"), Color("d2ac6d"), Color("5f9048")], 24)
	for blade in [Vector2i(7, 20), Vector2i(13, 10), Vector2i(24, 21)]:
		_line_in_tile(image, tile, blade, blade + Vector2i(1, -6), Color("4f8a43"), 2)

func _paint_path_sand_edge_tile(image: Image, tile: Vector2i) -> void:
	_paint_sand_tile(image, tile)
	for rect in [Rect2i(0, 11, 32, 10), Rect2i(5, 8, 8, 5), Rect2i(18, 19, 11, 5)]:
		_rect_in_tile(image, tile, rect, Color("b98f58"))
	_noise_pixels(image, tile, [Color("8f6f45"), Color("ead296"), Color("b99c58")], 26)
	for point in [Vector2i(8, 9), Vector2i(23, 23), Vector2i(28, 14)]:
		_set_px(image, tile, point, Color("f6e0a3"))

func _paint_water_grass_edge_tile(image: Image, tile: Vector2i) -> void:
	_paint_grass_tile(image, tile, Color("68a65a"), Color("4f8846"))
	_rect_in_tile(image, tile, Rect2i(0, 19, 32, 13), Color("3f8ec4"))
	_rect_in_tile(image, tile, Rect2i(0, 18, 32, 2), Color("5e7f45"))
	for reed_x in [5, 11, 23, 28]:
		_line_in_tile(image, tile, Vector2i(reed_x, 25), Vector2i(reed_x + 1, 12), Color("8dbb54"), 2)
	_rect_in_tile(image, tile, Rect2i(6, 24, 9, 2), Color("8bd8f4"))
	_rect_in_tile(image, tile, Rect2i(20, 27, 7, 1), Color("b8ebff"))

func _paint_water_sand_edge_tile(image: Image, tile: Vector2i) -> void:
	_paint_sand_tile(image, tile)
	_rect_in_tile(image, tile, Rect2i(0, 16, 32, 16), Color("5fbccf"))
	_rect_in_tile(image, tile, Rect2i(0, 15, 32, 3), Color("a98f67"))
	_rect_in_tile(image, tile, Rect2i(0, 18, 32, 2), Color("e8fbff"))
	_rect_in_tile(image, tile, Rect2i(4, 24, 11, 2), Color("b9eff4"))
	_rect_in_tile(image, tile, Rect2i(20, 27, 8, 1), Color("f6f0c4"))

func _paint_wave_wet_sand_edge_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("c9ad6b"))
	_noise_pixels(image, tile, [Color("b7985a"), Color("ead296"), Color("a98d58")], 48)
	for y in [9, 16, 23]:
		_rect_in_tile(image, tile, Rect2i(3, y, 14, 2), Color("eef8e8"))
		_rect_in_tile(image, tile, Rect2i(19, y + 2, 9, 1), Color("dfeee2"))
	_rect_in_tile(image, tile, Rect2i(0, 27, 32, 2), Color("a98f67"))

func _paint_rock_grass_edge_tile(image: Image, tile: Vector2i) -> void:
	_paint_grass_tile(image, tile, Color("638f4f"), Color("4d7f42"))
	for stone in [Rect2i(3, 17, 10, 5), Rect2i(16, 10, 12, 6), Rect2i(21, 23, 8, 4)]:
		_rect_in_tile(image, tile, stone, Color("6f7878"))
		_rect_in_tile(image, tile, Rect2i(stone.position + Vector2i(1, 1), stone.size - Vector2i(2, 2)), Color("9aa4a0"))
	for grass in [Vector2i(7, 25), Vector2i(18, 18), Vector2i(27, 26)]:
		_line_in_tile(image, tile, grass, grass + Vector2i(1, -6), Color("8cc36a"), 2)

func _paint_rock_sand_edge_tile(image: Image, tile: Vector2i) -> void:
	_paint_sand_tile(image, tile)
	for stone in [Rect2i(4, 16, 10, 5), Rect2i(17, 9, 12, 6), Rect2i(22, 23, 7, 4)]:
		_rect_in_tile(image, tile, stone, Color("7f8582"))
		_rect_in_tile(image, tile, Rect2i(stone.position + Vector2i(1, 1), stone.size - Vector2i(2, 2)), Color("b3b8ad"))
	for point in [Vector2i(8, 10), Vector2i(15, 25), Vector2i(28, 19)]:
		_set_px(image, tile, point, Color("9f8650"))

func _paint_reed_water_edge_tile(image: Image, tile: Vector2i) -> void:
	_paint_water_tile(image, tile, Color("3f8ec4"), Color("8bd8f4"))
	_rect_in_tile(image, tile, Rect2i(0, 0, 32, 5), Color("5e7f45"))
	for reed_x in [4, 8, 14, 22, 27]:
		_line_in_tile(image, tile, Vector2i(reed_x, 12), Vector2i(reed_x + 1, 1), Color("95bd5a"), 2)
		_set_px(image, tile, Vector2i(reed_x + 2, 3), Color("d8c27a"))

func _paint_farm_path_grass_half_tile(image: Image, tile: Vector2i) -> void:
	_paint_grass_tile(image, tile, Color("6fa755"), Color("568c46"))
	_rect_in_tile(image, tile, Rect2i(0, 12, 32, 14), Color("c9a66b"))
	_rect_in_tile(image, tile, Rect2i(0, 10, 13, 3), Color("8bc76c"))
	_rect_in_tile(image, tile, Rect2i(18, 25, 10, 3), Color("9c7a47"))
	_noise_pixels(image, tile, [Color("9c7a47"), Color("d9b47a"), Color("5c8f46")], 22)

func _paint_farm_path_grass_corner_tile(image: Image, tile: Vector2i) -> void:
	_paint_grass_tile(image, tile, Color("6fa755"), Color("568c46"))
	_rect_in_tile(image, tile, Rect2i(14, 13, 18, 19), Color("c9a66b"))
	_rect_in_tile(image, tile, Rect2i(20, 8, 12, 7), Color("c9a66b"))
	_rect_in_tile(image, tile, Rect2i(13, 12, 3, 10), Color("8bc76c"))
	_rect_in_tile(image, tile, Rect2i(18, 10, 8, 2), Color("d9b47a"))
	_noise_pixels(image, tile, [Color("9c7a47"), Color("d9b47a"), Color("5c8f46")], 20)

func _paint_farm_soil_grass_broken_tile(image: Image, tile: Vector2i) -> void:
	_paint_grass_tile(image, tile, Color("6fa755"), Color("568c46"))
	for rect in [Rect2i(0, 17, 15, 9), Rect2i(13, 12, 13, 14), Rect2i(23, 19, 9, 8)]:
		_rect_in_tile(image, tile, rect, Color("9a673c"))
		_rect_in_tile(image, tile, Rect2i(rect.position + Vector2i(1, 1), rect.size - Vector2i(2, 2)), Color("80502e"))
	for blade in [Vector2i(8, 18), Vector2i(18, 14), Vector2i(27, 19)]:
		_line_in_tile(image, tile, blade, blade + Vector2i(1, -6), Color("5c8f46"), 1)

func _paint_farm_snow_bare_edge_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("e8f2f6"))
	_noise_pixels(image, tile, [Color("f8fbff"), Color("c8d8de"), Color("bfae8a")], 32)
	_rect_in_tile(image, tile, Rect2i(0, 19, 32, 13), Color("8a714a"))
	_rect_in_tile(image, tile, Rect2i(0, 17, 15, 4), Color("f8fbff"))
	_rect_in_tile(image, tile, Rect2i(18, 16, 11, 4), Color("f8fbff"))
	for point in [Vector2i(7, 24), Vector2i(20, 22), Vector2i(27, 28)]:
		_set_px(image, tile, point, Color("5b4630"))

func _paint_farm_water_grass_corner_tile(image: Image, tile: Vector2i) -> void:
	_paint_grass_tile(image, tile, Color("6fa755"), Color("568c46"))
	_rect_in_tile(image, tile, Rect2i(13, 15, 19, 17), Color("4e9ad0"))
	_rect_in_tile(image, tile, Rect2i(18, 11, 14, 5), Color("4e9ad0"))
	_rect_in_tile(image, tile, Rect2i(13, 14, 19, 2), Color("d8c27a"))
	_rect_in_tile(image, tile, Rect2i(20, 23, 8, 2), Color("8cd7f4"))

func _paint_half_edge_tile(image: Image, tile: Vector2i, kind: String) -> void:
	var colors := _edge_colors(kind)
	_fill_tile(image, tile, colors["base"])
	var vertical_left := kind.ends_with("_left")
	var edge_x := 13 if vertical_left else 16
	var fill_x := 0 if vertical_left else edge_x
	var fill_width := edge_x + 2 if vertical_left else 32 - edge_x
	_rect_in_tile(image, tile, Rect2i(fill_x, 0, fill_width, 32), colors["fill"])
	for y in [4, 10, 17, 24]:
		var wobble := 2 if (y / 7) % 2 == 0 else -1
		_rect_in_tile(image, tile, Rect2i(edge_x + wobble, y, 3, 6), colors["rim"])
	_noise_pixels(image, tile, [colors["detail"], colors["base"].lightened(0.08), colors["fill"].darkened(0.08)], 28)

func _paint_corner_edge_tile(image: Image, tile: Vector2i, kind: String) -> void:
	var colors := _edge_colors(kind)
	_fill_tile(image, tile, colors["base"])
	_rect_in_tile(image, tile, Rect2i(15, 14, 17, 18), colors["fill"])
	_rect_in_tile(image, tile, Rect2i(22, 8, 10, 8), colors["fill"])
	for rect in [Rect2i(14, 13, 4, 12), Rect2i(19, 10, 12, 3), Rect2i(24, 6, 7, 3)]:
		_rect_in_tile(image, tile, rect, colors["rim"])
	_noise_pixels(image, tile, [colors["detail"], colors["base"].lightened(0.08), colors["fill"].darkened(0.08)], 26)

func _paint_broken_edge_tile(image: Image, tile: Vector2i, kind: String) -> void:
	var colors := _edge_colors(kind)
	_fill_tile(image, tile, colors["base"])
	var patches := [Rect2i(0, 18, 12, 8), Rect2i(10, 12, 12, 13), Rect2i(21, 19, 11, 9)]
	if kind.contains("snow"):
		patches = [Rect2i(0, 17, 15, 8), Rect2i(13, 21, 19, 7), Rect2i(20, 13, 8, 6)]
	for rect in patches:
		_rect_in_tile(image, tile, rect, colors["fill"])
		_rect_in_tile(image, tile, Rect2i(rect.position, Vector2i(rect.size.x, 2)), colors["rim"])
	_noise_pixels(image, tile, [colors["detail"], colors["base"].lightened(0.08), colors["fill"].darkened(0.08)], 34)

func _paint_edge_tile_with_orientation(image: Image, tile: Vector2i, kind: String, orientation: String) -> void:
	var colors := _edge_colors(kind)
	_fill_tile(image, tile, colors["base"])
	if orientation == "top":
		_rect_in_tile(image, tile, Rect2i(0, 0, 32, 15), colors["fill"])
		for x in [3, 10, 18, 25]:
			_rect_in_tile(image, tile, Rect2i(x, 13, 6, 3), colors["rim"])
	else:
		_rect_in_tile(image, tile, Rect2i(0, 17, 32, 15), colors["fill"])
		for x in [2, 9, 19, 26]:
			_rect_in_tile(image, tile, Rect2i(x, 16, 6, 3), colors["rim"])
	if kind.contains("water"):
		for point in [Vector2i(7, 7), Vector2i(20, 10), Vector2i(25, 24)]:
			_rect_in_tile(image, tile, Rect2i(point, Vector2i(8, 1)), colors["detail"])
	elif kind.contains("path"):
		for point in [Vector2i(8, 9), Vector2i(22, 18), Vector2i(14, 24)]:
			_circle_in_tile(image, tile, point, 2, colors["detail"])
	_noise_pixels(image, tile, [colors["detail"], colors["base"].lightened(0.08), colors["fill"].darkened(0.08)], 26)

func _edge_colors(kind: String) -> Dictionary:
	if kind.contains("water_grass"):
		return {"base": Color("68a65a"), "fill": Color("3f8ec4"), "rim": Color("5e7f45"), "detail": Color("8bd8f4")}
	if kind.contains("water_sand"):
		return {"base": Color("d6bf79"), "fill": Color("5fbccf"), "rim": Color("a98f67"), "detail": Color("e8fbff")}
	if kind.contains("wet_sand"):
		return {"base": Color("d6bf79"), "fill": Color("a98f67"), "rim": Color("f6f0c4"), "detail": Color("c9ad6b")}
	if kind.contains("dark_grass"):
		return {"base": Color("6fa85b"), "fill": Color("4d7f42"), "rim": Color("5f974f"), "detail": Color("8cc36a")}
	if kind.contains("rock_path"):
		return {"base": Color("b98f58"), "fill": Color("7f8582"), "rim": Color("b3b8ad"), "detail": Color("8f6f45")}
	if kind.contains("rock_sand"):
		return {"base": Color("d6bf79"), "fill": Color("7f8582"), "rim": Color("b3b8ad"), "detail": Color("bfa461")}
	if kind.contains("snow_bare"):
		return {"base": Color("e8f2f6"), "fill": Color("8a714a"), "rim": Color("f8fbff"), "detail": Color("c8d8de")}
	return {"base": Color("6fa85b"), "fill": Color("b98f58"), "rim": Color("8f6f45"), "detail": Color("568f49")}

func _paint_watered_soil_tile(image: Image, tile: Vector2i) -> void:
	_paint_soil_tile(image, tile, Color("3f2f28"), Color("6f5c4d"))
	_rect_in_tile(image, tile, Rect2i(5, 5, 7, 2), Color(0.5, 0.66, 0.72, 0.55))

func _paint_soil_scuffed_tile(image: Image, tile: Vector2i) -> void:
	_paint_soil_tile(image, tile, Color("8d5d38"), Color("724729"))
	for patch in [Rect2i(4, 8, 8, 4), Rect2i(18, 14, 9, 3), Rect2i(9, 24, 14, 2)]:
		_rect_in_tile(image, tile, patch, Color("b37a46"))
	for blade in [Vector2i(5, 27), Vector2i(23, 6), Vector2i(27, 25)]:
		_line_in_tile(image, tile, blade, blade + Vector2i(2, -5), Color("568c46"), 1)

func _paint_tilled_variant_tile(image: Image, tile: Vector2i, watered := false) -> void:
	var base := Color("3e3029") if watered else Color("654026")
	var line := Color("736052") if watered else Color("c08a50")
	_fill_tile(image, tile, base)
	for rect in [Rect2i(2, 6, 18, 1), Rect2i(10, 12, 17, 1), Rect2i(4, 20, 11, 1), Rect2i(16, 25, 13, 1)]:
		_rect_in_tile(image, tile, rect, line)
	for clod in [Rect2i(6, 9, 7, 3), Rect2i(19, 16, 8, 3), Rect2i(9, 25, 7, 2)]:
		_rect_in_tile(image, tile, clod, base.darkened(0.13))
		_rect_in_tile(image, tile, Rect2i(clod.position, Vector2i(clod.size.x, 1)), base.lightened(0.10))
	for point in [Vector2i(8, 13), Vector2i(23, 21), Vector2i(15, 28)]:
		_set_px(image, tile, point, line.lightened(0.16))

func _paint_fence_tile(image: Image, tile: Vector2i) -> void:
	if _blit_kenney_tile(image, tile, 45):
		return
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(6, 13, 20, 5), Color("9a6338"))
	_rect_in_tile(image, tile, Rect2i(6, 22, 20, 4), Color("7d4e2d"))
	_rect_in_tile(image, tile, Rect2i(12, 5, 8, 22), Color("6b462a"))

func _paint_house_wall_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("b66a4d"))
	_rect_in_tile(image, tile, Rect2i(0, 0, 32, 4), Color("8f4e3d"))
	_noise_pixels(image, tile, [Color("c37b58"), Color("9f543f"), Color("d08a62")], 20)
	for window in [Rect2i(4, 12, 8, 8), Rect2i(20, 12, 8, 8)]:
		_rect_in_tile(image, tile, window, Color("4d6f86"))
		_rect_in_tile(image, tile, Rect2i(window.position + Vector2i(2, 2), Vector2i(4, 4)), Color("f0d97a"))
		_rect_in_tile(image, tile, Rect2i(window.position + Vector2i(0, 8), Vector2i(8, 2)), Color("704832"))

func _paint_house_roof_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("6f3c2e"))
	for y in [4, 10, 16, 22, 28]:
		_rect_in_tile(image, tile, Rect2i(0, y, 32, 2), Color("593025"))
		_rect_in_tile(image, tile, Rect2i((y / 2) % 6, y + 2, 14, 1), Color("8f4e3d"))
	_rect_in_tile(image, tile, Rect2i(0, 0, 32, 3), Color("9c5a42"))

func _paint_house_door_tile(image: Image, tile: Vector2i) -> void:
	_paint_house_wall_tile(image, tile)
	_rect_in_tile(image, tile, Rect2i(7, 7, 18, 25), Color("3d291d"))
	_rect_in_tile(image, tile, Rect2i(9, 9, 14, 23), Color("704832"))
	_rect_in_tile(image, tile, Rect2i(10, 11, 12, 3), Color("94603b"))
	_rect_in_tile(image, tile, Rect2i(20, 18, 3, 3), Color("d7b15b"))

func _paint_sell_box_tile(image: Image, tile: Vector2i) -> void:
	if _blit_kenney_tile(image, tile, 101):
		return
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 8, 22, 20), Color("8c5a2e"))
	_rect_in_tile(image, tile, Rect2i(7, 8, 18, 4), Color("5d361c"))
	_rect_in_tile(image, tile, Rect2i(8, 15, 16, 2), Color("d0a15a"))

func _paint_seed_shop_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 8, 24, 19), Color("e4d26a"))
	_rect_in_tile(image, tile, Rect2i(4, 21, 24, 4), Color("6b462a"))
	_rect_in_tile(image, tile, Rect2i(3, 6, 26, 4), Color("8f4e3d"))
	_rect_in_tile(image, tile, Rect2i(8, 11, 5, 5), Color("6fb05a"))
	_rect_in_tile(image, tile, Rect2i(19, 11, 5, 5), Color("d86b8c"))
	_rect_in_tile(image, tile, Rect2i(11, 18, 10, 2), Color("fff0a8"))

func _paint_sleep_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("e6d3a4"))
	_rect_in_tile(image, tile, Rect2i(4, 4, 24, 24), Color("7d5a36"))
	_rect_in_tile(image, tile, Rect2i(8, 8, 16, 12), Color("f4f0dc"))
	_rect_in_tile(image, tile, Rect2i(8, 20, 16, 6), Color("6f95c7"))

func _paint_crop_tile(image: Image, tile: Vector2i, growth_stage: int, crop_id := "turnip") -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	var height := 8 + growth_stage * 3
	_rect_in_tile(image, tile, Rect2i(15, 18 - height, 3, height + 6), Color("3f7f38"))
	_circle_in_tile(image, tile, Vector2i(11, 14 - growth_stage), 4 + growth_stage, Color("77c65d"))
	_circle_in_tile(image, tile, Vector2i(21, 12 - growth_stage), 4 + growth_stage, Color("6abf59"))
	if growth_stage >= 3:
		match crop_id:
			"potato":
				_circle_in_tile(image, tile, Vector2i(12, 21), 5, Color("b98b53"))
				_circle_in_tile(image, tile, Vector2i(20, 20), 5, Color("d0a96a"))
			"strawberry":
				for berry_center in [Vector2i(10, 16), Vector2i(17, 13), Vector2i(23, 17)]:
					_circle_in_tile(image, tile, berry_center, 3, Color("d94f5f"))
			"starfruit":
				_paint_star_shape(image, tile, Vector2i(16, 18), Color("fff08a"))
			_:
				_circle_in_tile(image, tile, Vector2i(16, 18), 6, Color("d986df"))

func _paint_star_shape(image: Image, tile: Vector2i, center: Vector2i, color: Color) -> void:
	for point in [center, center + Vector2i(0, -6), center + Vector2i(5, -2), center + Vector2i(4, 5), center + Vector2i(-4, 5), center + Vector2i(-5, -2)]:
		_circle_in_tile(image, tile, point, 3, color)

func _paint_withered_crop_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(15, 12, 3, 16), Color("5b4630"))
	_line_in_tile(image, tile, Vector2i(16, 21), Vector2i(7, 14), Color("6f5637"), 3)
	_line_in_tile(image, tile, Vector2i(16, 20), Vector2i(25, 13), Color("7a603d"), 3)

func _paint_mine_entrance_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 8, 24, 19), Color("5b5145"))
	_rect_in_tile(image, tile, Rect2i(8, 12, 16, 15), Color("1d1d20"))
	_rect_in_tile(image, tile, Rect2i(6, 7, 20, 4), Color("8b7b67"))

func _paint_wood_fence_item_tile(image: Image, tile: Vector2i) -> void:
	_paint_fence_tile(image, tile)

func _paint_stone_path_item_tile(image: Image, tile: Vector2i) -> void:
	_paint_path_tile(image, tile, Color("a9a18b"), Color("777260"))

func _paint_chest_tile(image: Image, tile: Vector2i) -> void:
	if _blit_kenney_tile(image, tile, 101):
		return
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 10, 22, 16), Color("4a2b18"))
	_rect_in_tile(image, tile, Rect2i(7, 8, 18, 18), Color("9b6232"))
	_rect_in_tile(image, tile, Rect2i(14, 13, 4, 6), Color("d7b15b"))

func _paint_fiber_decor_tile(image: Image, tile: Vector2i) -> void:
	_paint_herb_tile(image, tile)
	_rect_in_tile(image, tile, Rect2i(9, 26, 14, 2), Color("3f6f34"))

func _paint_board_tile(image: Image, tile: Vector2i, done: bool) -> void:
	if _blit_kenney_tile(image, tile, 83):
		if done:
			_line_in_tile(image, tile, Vector2i(9, 17), Vector2i(14, 22), Color("74d680"), 3)
			_line_in_tile(image, tile, Vector2i(14, 22), Vector2i(24, 11), Color("74d680"), 3)
		return
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(6, 8, 20, 15), Color("7a4a27"))
	_rect_in_tile(image, tile, Rect2i(8, 10, 16, 11), Color("c99b58"))
	_rect_in_tile(image, tile, Rect2i(10, 12, 5, 7), Color("f0e1ad"))
	_rect_in_tile(image, tile, Rect2i(17, 12, 5, 7), Color("e8d28b"))
	if done:
		_line_in_tile(image, tile, Vector2i(11, 16), Vector2i(15, 20), Color("74d680"), 3)
		_line_in_tile(image, tile, Vector2i(15, 20), Vector2i(23, 11), Color("74d680"), 3)

func _paint_fertilizer_tile(image: Image, tile: Vector2i, quality: bool) -> void:
	_paint_soil_tile(image, tile, Color("56341f") if quality else Color("5f3b24"), Color("d9b35f") if quality else Color("9ec46a"))
	for point in [Vector2i(8, 10), Vector2i(20, 9), Vector2i(13, 20), Vector2i(25, 22)]:
		_circle_in_tile(image, tile, point, 2, Color("f1d86a") if quality else Color("9ed56b"))

func _paint_mine_supply_tile(image: Image, tile: Vector2i) -> void:
	if not _blit_kenney_tile(image, tile, 130):
		_paint_chest_tile(image, tile)
	_circle_in_tile(image, tile, Vector2i(24, 8), 4, Color("e35b45"))

func _paint_mine_worker_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_circle_in_tile(image, tile, Vector2i(16, 10), 5, Color("d7a279"))
	_rect_in_tile(image, tile, Rect2i(9, 5, 14, 5), Color("d8b15f"))
	_rect_in_tile(image, tile, Rect2i(10, 16, 12, 11), Color("4d6f86"))

func _paint_coop_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 12, 24, 15), Color("8c5a32"))
	_rect_in_tile(image, tile, Rect2i(2, 9, 28, 6), Color("b65a3a"))
	_rect_in_tile(image, tile, Rect2i(5, 15, 20, 2), Color("b7824d"))
	_rect_in_tile(image, tile, Rect2i(11, 17, 10, 10), Color("4a2b1b"))
	_rect_in_tile(image, tile, Rect2i(13, 19, 6, 8), Color("654028"))
	_circle_in_tile(image, tile, Vector2i(25, 25), 3, Color("f3e6c4"))
	_circle_in_tile(image, tile, Vector2i(24, 24), 1, Color("e35b45"))

func _paint_barn_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(3, 11, 26, 17), Color("7b4c2a"))
	_rect_in_tile(image, tile, Rect2i(1, 7, 30, 7), Color("8f3f32"))
	_rect_in_tile(image, tile, Rect2i(4, 14, 22, 2), Color("a96a45"))
	_rect_in_tile(image, tile, Rect2i(10, 17, 12, 11), Color("3d291d"))
	_line_in_tile(image, tile, Vector2i(11, 18), Vector2i(21, 28), Color("8f6a45"), 2)
	_line_in_tile(image, tile, Vector2i(21, 18), Vector2i(11, 28), Color("8f6a45"), 2)
	_circle_in_tile(image, tile, Vector2i(25, 25), 3, Color("d8c27a"))

func _paint_pasture_grass_tile(image: Image, tile: Vector2i, density: int) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	var blade_groups := [
		[Vector2i(10, 26), Vector2i(15, 17), Vector2i(20, 26)],
		[Vector2i(5, 27), Vector2i(9, 19), Vector2i(14, 27)],
		[Vector2i(18, 27), Vector2i(23, 16), Vector2i(28, 27)],
		[Vector2i(13, 28), Vector2i(16, 12), Vector2i(19, 28)],
	]
	var colors := [Color("74b85f"), Color("86cc6b"), Color("5f9f4f")]
	var group_count := clampi(density + 1, 2, blade_groups.size())
	for index in range(group_count):
		var group: Array = blade_groups[index]
		_line_in_tile(image, tile, group[0], group[1], colors[index % colors.size()], 3)
		_line_in_tile(image, tile, group[2], group[1], colors[(index + 1) % colors.size()], 3)
	_rect_in_tile(image, tile, Rect2i(5, 27, 22, 2), Color("3f7c34"))
	if density >= 3:
		for point in [Vector2i(8, 21), Vector2i(16, 16), Vector2i(24, 20)]:
			_circle_in_tile(image, tile, point, 2, Color("b7e36a"))

func _paint_crab_pot_tile(image: Image, tile: Vector2i) -> void:
	if not _blit_kenney_tile(image, tile, 131):
		_paint_chest_tile(image, tile)
	_circle_in_tile(image, tile, Vector2i(16, 5), 4, Color("6fb5ff"))

func _paint_greenhouse_marker_tile(image: Image, tile: Vector2i) -> void:
	_paint_fishing_sign_tile(image, tile)
	_rect_in_tile(image, tile, Rect2i(11, 12, 10, 5), Color("3f7c34"))

func _paint_greenhouse_glass_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(2, 6, 28, 22), Color(0.55, 0.86, 0.84, 0.72))
	_line_in_tile(image, tile, Vector2i(6, 25), Vector2i(24, 7), Color("f5fff8"), 2)

func _paint_greenhouse_door_tile(image: Image, tile: Vector2i) -> void:
	_paint_greenhouse_glass_tile(image, tile)
	_rect_in_tile(image, tile, Rect2i(14, 8, 2, 20), Color("5a8d86"))
	_rect_in_tile(image, tile, Rect2i(17, 18, 3, 3), Color("d7b15b"))

func _paint_greenhouse_sprinkler_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_circle_in_tile(image, tile, Vector2i(16, 16), 5, Color("b8b2a3"))
	for end_point in [Vector2i(7, 9), Vector2i(25, 9), Vector2i(6, 22), Vector2i(26, 22)]:
		_line_in_tile(image, tile, Vector2i(16, 16), end_point, Color(0.55, 0.86, 1.0, 0.72), 2)

func _paint_greenhouse_decor_tile(image: Image, tile: Vector2i) -> void:
	_paint_fiber_decor_tile(image, tile)
	_circle_in_tile(image, tile, Vector2i(22, 14), 4, Color("f1d86a"))

func _paint_wild_flower_patch_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	for blade in [Vector2i(8, 26), Vector2i(14, 24), Vector2i(20, 26), Vector2i(25, 23)]:
		_line_in_tile(image, tile, blade, blade + Vector2i(0, -8), Color("4f8a43"), 2)
	for point in [Vector2i(8, 16), Vector2i(14, 14), Vector2i(20, 16), Vector2i(25, 13)]:
		_circle_in_tile(image, tile, point, 2, Color("f7b6d2"))
		_circle_in_tile(image, tile, point + Vector2i(1, 1), 1, Color("fff0a8"))
	_rect_in_tile(image, tile, Rect2i(5, 27, 23, 2), Color("3f7c34"))

func _paint_pond_stone_tile(image: Image, tile: Vector2i) -> void:
	_paint_rock_tile(image, tile)
	_line_in_tile(image, tile, Vector2i(7, 27), Vector2i(25, 27), Color("4e9ad0"), 2)

func _write_manifest() -> void:
	var lines := PackedStringArray([
		"# 像素图块资源管线",
		"",
		"由以下命令生成：",
		"",
		"```powershell",
		"godot --headless --path . -s res://scripts/tools/generate_pixel_art_tiles.gd",
		"```",
		"",
		"统一规格源头：",
		"",
		"- 文档：`docs/pixel_art_style_guide.md`",
		"- 代码：`scripts/art/pixel_art_spec.gd`",
		"",
		"## Atlas",
		"",
		"- `farm_tiles.png`：`8x9` atlas，每格 `32x32`，用于 `scripts/world/farm_ground.gd`。",
		"- `outdoor_tiles.png`：`80x1` atlas，每格 `32x32`，用于 `scripts/world/outdoor_map.gd`。",
		"- `interior_tiles.png`：`8x5` atlas，每格 `32x32`，用于 `scripts/world/interior_map.gd`。",
		"",
		"## 替换规则",
		"",
		"保持画布尺寸、单格尺寸和图块坐标不变。美术可以直接替换 PNG 中的单元格，地图代码会继续读取同一套坐标。",
		"",
		"第一版覆盖重点：农场地表、耕地、水、道路、树、石头、钓点牌、森林/海滩采集物、温室、动物建筑、自然细节、地表过渡图块和室内生活化小物件。",
	])
	var file := FileAccess.open(ProjectSettings.globalize_path(MANIFEST_PATH), FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")

func _fill_tile(image: Image, tile: Vector2i, color: Color) -> void:
	image.fill_rect(Rect2i(tile * TILE_SIZE, Vector2i(TILE_SIZE, TILE_SIZE)), color)

func _rect_in_tile(image: Image, tile: Vector2i, rect: Rect2i, color: Color) -> void:
	image.fill_rect(Rect2i(tile * TILE_SIZE + rect.position, rect.size), color)

func _circle_in_tile(image: Image, tile: Vector2i, center: Vector2i, radius: int, color: Color) -> void:
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			if x < 0 or x >= TILE_SIZE or y < 0 or y >= TILE_SIZE:
				continue
			if Vector2i(x, y).distance_squared_to(center) <= radius * radius:
				_set_px(image, tile, Vector2i(x, y), color)

func _line_in_tile(image: Image, tile: Vector2i, from_point: Vector2i, to_point: Vector2i, color: Color, width := 1) -> void:
	var from := tile * TILE_SIZE + from_point
	var to := tile * TILE_SIZE + to_point
	var steps := maxi(absi(to.x - from.x), absi(to.y - from.y))
	for index in range(steps + 1):
		var t := float(index) / float(maxi(steps, 1))
		var point := Vector2i(roundi(lerpf(from.x, to.x, t)), roundi(lerpf(from.y, to.y, t)))
		image.fill_rect(Rect2i(point - Vector2i(width / 2, width / 2), Vector2i(width, width)), color)

func _noise_pixels(image: Image, tile: Vector2i, colors: Array[Color], count: int) -> void:
	for index in range(count):
		var x := absi(tile.x * 37 + tile.y * 11 + index * 13) % TILE_SIZE
		var y := absi(tile.x * 17 + tile.y * 29 + index * 7) % TILE_SIZE
		_set_px(image, tile, Vector2i(x, y), colors[index % colors.size()])

func _blit_kenney_tile(image: Image, tile: Vector2i, tile_index: int) -> bool:
	var path := "%s/tile_%04d.png" % [KENNEY_TILE_DIR, tile_index]
	if not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		return false
	var source := Image.load_from_file(ProjectSettings.globalize_path(path))
	if source == null:
		return false
	if source.get_size() != Vector2i(16, 16):
		return false
	source.convert(Image.FORMAT_RGBA8)
	source.resize(TILE_SIZE, TILE_SIZE, Image.INTERPOLATE_NEAREST)
	image.blend_rect(source, Rect2i(Vector2i.ZERO, Vector2i(TILE_SIZE, TILE_SIZE)), tile * TILE_SIZE)
	return true

func _set_px(image: Image, tile: Vector2i, point: Vector2i, color: Color) -> void:
	if point.x < 0 or point.x >= TILE_SIZE or point.y < 0 or point.y >= TILE_SIZE:
		return
	image.set_pixelv(tile * TILE_SIZE + point, color)
