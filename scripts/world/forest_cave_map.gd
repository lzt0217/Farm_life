class_name ForestCaveMap
extends Node2D

const TILE_SIZE := 32
const SOURCE_ID := 0
const WIDTH := 18
const HEIGHT := 12

const BRIDGE_EXIT_CELL := Vector2i(3, 10)
const BRIDGE_SPAWN_CELL := Vector2i(3, 9)
const GROVE_EXIT_CELL := Vector2i(15, 1)
const GROVE_SPAWN_CELL := Vector2i(15, 2)
const CAMP_NOTE_CELL := Vector2i(5, 7)
const CACHE_CELL := Vector2i(14, 7)
const MURAL_CELL := Vector2i(12, 3)
const CRACKED_WALL_CELL := Vector2i(7, 4)
const SECRET_FORAGE_CELL := Vector2i(3, 2)
const SECRET_ALCOVE_RECT := Rect2i(1, 1, 6, 4)
const BASE_WATER_CELLS := [Vector2i(11, 8), Vector2i(12, 8), Vector2i(13, 8), Vector2i(11, 9), Vector2i(12, 9), Vector2i(13, 9)]
const FLOOD_WATER_CELLS := [Vector2i(8, 7), Vector2i(9, 7), Vector2i(8, 8), Vector2i(9, 8), Vector2i(10, 8)]

const TILE_FLOOR := Vector2i(0, 0)
const TILE_WALL := Vector2i(1, 0)
const TILE_PATH := Vector2i(2, 0)
const TILE_WATER := Vector2i(3, 0)
const TILE_EXIT := Vector2i(4, 0)
const TILE_ROOT_EXIT := Vector2i(5, 0)
const TILE_CAMP := Vector2i(6, 0)
const TILE_CACHE := Vector2i(7, 0)
const TILE_CACHE_OPEN := Vector2i(0, 1)
const TILE_MURAL := Vector2i(1, 1)
const TILE_CRYSTAL := Vector2i(2, 1)
const TILE_RUBBLE := Vector2i(3, 1)
const TILE_CRACKED_WALL := Vector2i(4, 1)
const TILE_CAVE_MUSHROOM := Vector2i(5, 1)
const TILE_CAVE_HERB := Vector2i(6, 1)
const TILE_RAIN_MUSHROOM := Vector2i(7, 1)
const ATLAS_SIZE := Vector2i(8, 2)

@onready var floor_layer: TileMapLayer = $FloorLayer
@onready var object_layer: TileMapLayer = $ObjectLayer
@onready var collision_root: Node2D = $CollisionRoot

var tile_set_resource: TileSet
var grove_exit_unlocked := false
var cache_claimed := false
var alcove_unlocked := false
var flooded := false
var forage_item := ""
var anim_time := 0.0

func _ready() -> void:
	_build_tileset()
	_paint_map()
	_build_collisions()
	visible = false

func _process(delta: float) -> void:
	if not visible:
		return
	anim_time = fmod(anim_time + delta, 1000.0)
	queue_redraw()

func _draw() -> void:
	if not visible:
		return
	for cell in [Vector2i(8, 4), Vector2i(14, 4), Vector2i(15, 8)]:
		var center := Vector2(cell * TILE_SIZE) + Vector2(16, 12)
		var pulse := 0.45 + sin(anim_time * 2.2 + cell.x) * 0.16
		draw_circle(center, 9.0, Color(0.34, 0.82, 0.82, 0.06 + pulse * 0.05))
		draw_line(center + Vector2(-3, 0), center + Vector2(3, 0), Color(0.64, 0.96, 0.94, pulse), 1.2)
	for cell in water_cells():
		var origin := Vector2(cell * TILE_SIZE)
		var wave_y := 13.0 + sin(anim_time * 2.0 + cell.x) * 1.4
		draw_line(origin + Vector2(5, wave_y), origin + Vector2(27, wave_y), Color(0.60, 0.92, 0.96, 0.34), 1.0)

func show_map() -> void:
	visible = true
	queue_redraw()

func hide_map() -> void:
	visible = false

func set_discovery_state(state: Dictionary) -> void:
	var next_grove_unlocked := bool(state.get("hidden_grove_unlocked", false))
	var next_cache_claimed := bool(state.get("cave_cache_claimed", false))
	var next_alcove_unlocked := bool(state.get("cave_alcove_unlocked", false))
	var next_flooded := bool(state.get("cave_flooded", false))
	var next_forage_item := str(state.get("cave_forage_item", ""))
	if next_grove_unlocked == grove_exit_unlocked and next_cache_claimed == cache_claimed and next_alcove_unlocked == alcove_unlocked and next_flooded == flooded and next_forage_item == forage_item:
		return
	grove_exit_unlocked = next_grove_unlocked
	cache_claimed = next_cache_claimed
	alcove_unlocked = next_alcove_unlocked
	flooded = next_flooded
	forage_item = next_forage_item
	_paint_map()
	_build_collisions()
	queue_redraw()

func cell_to_world_center(cell: Vector2i) -> Vector2:
	return to_global(Vector2(cell) * TILE_SIZE + Vector2(TILE_SIZE, TILE_SIZE) * 0.5)

func world_to_cell(world_position: Vector2) -> Vector2i:
	var local_position := to_local(world_position)
	return Vector2i(floori(local_position.x / TILE_SIZE), floori(local_position.y / TILE_SIZE))

func spawn_cell_for_side(side: String) -> Vector2i:
	return GROVE_SPAWN_CELL if side == "grove" else BRIDGE_SPAWN_CELL

func is_bridge_exit_cell(cell: Vector2i) -> bool:
	return cell == BRIDGE_EXIT_CELL

func is_grove_exit_cell(cell: Vector2i) -> bool:
	return cell == GROVE_EXIT_CELL

func is_camp_note_cell(cell: Vector2i) -> bool:
	return cell == CAMP_NOTE_CELL

func is_mural_cell(cell: Vector2i) -> bool:
	return cell == MURAL_CELL

func is_cache_cell(cell: Vector2i) -> bool:
	return cell == CACHE_CELL

func is_cache_claimed() -> bool:
	return cache_claimed

func is_grove_exit_unlocked() -> bool:
	return grove_exit_unlocked

func is_cracked_wall_cell(cell: Vector2i) -> bool:
	return cell == CRACKED_WALL_CELL

func is_alcove_unlocked() -> bool:
	return alcove_unlocked

func is_flooded() -> bool:
	return flooded

func water_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell in BASE_WATER_CELLS:
		cells.append(cell)
	if flooded:
		for cell in FLOOD_WATER_CELLS:
			cells.append(cell)
	return cells

func is_secret_forage_cell(cell: Vector2i) -> bool:
	return cell == SECRET_FORAGE_CELL and not forage_item.is_empty()

func get_secret_forage_item() -> String:
	return forage_item

func is_walkable_cell(cell: Vector2i) -> bool:
	return _active_floor_cells().has(cell) and not water_cells().has(cell) and not _blocked_object_cells().has(cell) and not is_secret_forage_cell(cell)

func _paint_map() -> void:
	if tile_set_resource == null:
		return
	floor_layer.clear()
	object_layer.clear()
	floor_layer.tile_set = tile_set_resource
	object_layer.tile_set = tile_set_resource
	var walkable := _active_floor_cells()
	for y in range(HEIGHT):
		for x in range(WIDTH):
			var cell := Vector2i(x, y)
			floor_layer.set_cell(cell, SOURCE_ID, TILE_FLOOR if walkable.has(cell) else TILE_WALL)
	for cell in _path_cells():
		floor_layer.set_cell(cell, SOURCE_ID, TILE_PATH)
	for cell in water_cells():
		floor_layer.set_cell(cell, SOURCE_ID, TILE_WATER)
	object_layer.set_cell(BRIDGE_EXIT_CELL, SOURCE_ID, TILE_EXIT)
	object_layer.set_cell(GROVE_EXIT_CELL, SOURCE_ID, TILE_EXIT if grove_exit_unlocked else TILE_ROOT_EXIT)
	object_layer.set_cell(CAMP_NOTE_CELL, SOURCE_ID, TILE_CAMP)
	object_layer.set_cell(CACHE_CELL, SOURCE_ID, TILE_CACHE_OPEN if cache_claimed else TILE_CACHE)
	object_layer.set_cell(MURAL_CELL, SOURCE_ID, TILE_MURAL)
	if not alcove_unlocked:
		object_layer.set_cell(CRACKED_WALL_CELL, SOURCE_ID, TILE_CRACKED_WALL)
	if not forage_item.is_empty():
		object_layer.set_cell(SECRET_FORAGE_CELL, SOURCE_ID, _forage_tile())
	for cell in [Vector2i(8, 4), Vector2i(14, 4), Vector2i(15, 8)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_CRYSTAL)
	for cell in [Vector2i(3, 6), Vector2i(8, 8), Vector2i(13, 6), Vector2i(16, 5)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_RUBBLE)

func _floor_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	_add_rect_cells(cells, Rect2i(1, 5, 9, 6))
	_add_rect_cells(cells, Rect2i(8, 2, 3, 7))
	_add_rect_cells(cells, Rect2i(9, 1, 8, 5))
	_add_rect_cells(cells, Rect2i(10, 5, 7, 5))
	_add_rect_cells(cells, SECRET_ALCOVE_RECT)
	if not cells.has(CRACKED_WALL_CELL):
		cells.append(CRACKED_WALL_CELL)
	return cells

func _active_floor_cells() -> Array[Vector2i]:
	var cells := _floor_cells()
	if alcove_unlocked:
		return cells
	for y in range(SECRET_ALCOVE_RECT.position.y, SECRET_ALCOVE_RECT.end.y):
		for x in range(SECRET_ALCOVE_RECT.position.x, SECRET_ALCOVE_RECT.end.x):
			cells.erase(Vector2i(x, y))
	cells.erase(CRACKED_WALL_CELL)
	return cells

func _forage_tile() -> Vector2i:
	if forage_item == "rain_mushroom":
		return TILE_RAIN_MUSHROOM
	if forage_item == "wild_herb":
		return TILE_CAVE_HERB
	return TILE_CAVE_MUSHROOM

func _path_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(3, 10):
		cells.append(Vector2i(9, y))
	for x in range(3, 10):
		cells.append(Vector2i(x, 9))
	for x in range(9, 16):
		cells.append(Vector2i(x, 3))
	if alcove_unlocked:
		for x in range(2, 8):
			cells.append(Vector2i(x, 4))
	return cells

func _add_rect_cells(cells: Array[Vector2i], rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			if not cells.has(cell):
				cells.append(cell)

func _build_collisions() -> void:
	if collision_root == null:
		return
	for child in collision_root.get_children():
		child.queue_free()
	var walkable := _active_floor_cells()
	for y in range(HEIGHT):
		for x in range(WIDTH):
			var cell := Vector2i(x, y)
			if not walkable.has(cell) or water_cells().has(cell):
				_add_collision_cell(cell, "CaveWall_%d_%d" % [x, y])
	for cell in _blocked_object_cells():
		_add_collision_cell(cell, "CaveObject_%d_%d" % [cell.x, cell.y])
	if not grove_exit_unlocked:
		_add_collision_cell(GROVE_EXIT_CELL, "CaveRootExit")
	if not forage_item.is_empty():
		_add_collision_cell(SECRET_FORAGE_CELL, "CaveForage")

func _blocked_object_cells() -> Array[Vector2i]:
	return [CAMP_NOTE_CELL, CACHE_CELL, MURAL_CELL, Vector2i(8, 4), Vector2i(14, 4), Vector2i(15, 8), Vector2i(3, 6), Vector2i(8, 8), Vector2i(13, 6), Vector2i(16, 5)]

func _add_collision_cell(cell: Vector2i, body_name: String) -> void:
	var body := StaticBody2D.new()
	body.name = body_name
	body.collision_layer = 1
	body.collision_mask = 1
	collision_root.add_child(body)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(TILE_SIZE, TILE_SIZE)
	var collision_shape := CollisionShape2D.new()
	collision_shape.shape = shape
	collision_shape.position = Vector2(cell * TILE_SIZE) + Vector2(TILE_SIZE, TILE_SIZE) * 0.5
	body.add_child(collision_shape)

func _build_tileset() -> void:
	var image := Image.create(ATLAS_SIZE.x * TILE_SIZE, ATLAS_SIZE.y * TILE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	_paint_tiles(image)
	var source := TileSetAtlasSource.new()
	source.texture = ImageTexture.create_from_image(image)
	source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	for y in range(ATLAS_SIZE.y):
		for x in range(ATLAS_SIZE.x):
			source.create_tile(Vector2i(x, y))
	tile_set_resource = TileSet.new()
	tile_set_resource.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	tile_set_resource.add_source(source, SOURCE_ID)
	floor_layer.tile_set = tile_set_resource
	object_layer.tile_set = tile_set_resource

func _paint_tiles(image: Image) -> void:
	_fill_tile(image, TILE_FLOOR, Color("3d403f"))
	_dots(image, TILE_FLOOR, Color("505553"))
	_fill_tile(image, TILE_WALL, Color("202625"))
	_rect(image, TILE_WALL, Rect2i(0, 22, 32, 10), Color("151918"))
	_dots(image, TILE_WALL, Color("303735"))
	_fill_tile(image, TILE_PATH, Color("49443a"))
	_dots(image, TILE_PATH, Color("655b49"))
	_fill_tile(image, TILE_WATER, Color("234f5b"))
	for y in [8, 17, 26]:
		_rect(image, TILE_WATER, Rect2i(3, y, 22, 2), Color("4a8490"))
	_fill_tile(image, TILE_EXIT, Color(0, 0, 0, 0))
	_rect(image, TILE_EXIT, Rect2i(3, 4, 26, 27), Color("101616"))
	_rect(image, TILE_EXIT, Rect2i(8, 9, 16, 22), Color("344643"))
	_fill_tile(image, TILE_ROOT_EXIT, Color(0, 0, 0, 0))
	_rect(image, TILE_ROOT_EXIT, Rect2i(3, 4, 26, 27), Color("111716"))
	for x in [7, 13, 20, 25]:
		_rect(image, TILE_ROOT_EXIT, Rect2i(x, 5, 3, 26), Color("60452c"))
	_fill_tile(image, TILE_CAMP, Color(0, 0, 0, 0))
	_rect(image, TILE_CAMP, Rect2i(5, 17, 22, 10), Color("745035"))
	_rect(image, TILE_CAMP, Rect2i(8, 11, 16, 8), Color("b68a54"))
	_fill_tile(image, TILE_CACHE, Color(0, 0, 0, 0))
	_rect(image, TILE_CACHE, Rect2i(5, 13, 22, 14), Color("82512c"))
	_rect(image, TILE_CACHE, Rect2i(5, 10, 22, 6), Color("c08a43"))
	_rect(image, TILE_CACHE, Rect2i(14, 12, 4, 14), Color("e2c45b"))
	_fill_tile(image, TILE_CACHE_OPEN, Color(0, 0, 0, 0))
	_rect(image, TILE_CACHE_OPEN, Rect2i(5, 18, 22, 9), Color("573b29"))
	_rect(image, TILE_CACHE_OPEN, Rect2i(6, 11, 20, 6), Color("775034"))
	_fill_tile(image, TILE_MURAL, Color(0, 0, 0, 0))
	_rect(image, TILE_MURAL, Rect2i(4, 4, 24, 25), Color("59605b"))
	_rect(image, TILE_MURAL, Rect2i(8, 9, 16, 2), Color("92b0a1"))
	_rect(image, TILE_MURAL, Rect2i(11, 15, 10, 2), Color("92b0a1"))
	_fill_tile(image, TILE_CRYSTAL, Color(0, 0, 0, 0))
	for rect in [Rect2i(7, 17, 6, 11), Rect2i(14, 9, 6, 19), Rect2i(21, 15, 5, 13)]:
		_rect(image, TILE_CRYSTAL, rect, Color("71c9c7"))
	_fill_tile(image, TILE_RUBBLE, Color(0, 0, 0, 0))
	for rect in [Rect2i(5, 20, 8, 7), Rect2i(12, 16, 10, 11), Rect2i(21, 21, 6, 6)]:
		_rect(image, TILE_RUBBLE, rect, Color("646b68"))
	_fill_tile(image, TILE_CRACKED_WALL, Color(0, 0, 0, 0))
	_rect(image, TILE_CRACKED_WALL, Rect2i(1, 1, 30, 30), Color("343b39"))
	for segment in [Rect2i(14, 2, 3, 9), Rect2i(10, 10, 7, 3), Rect2i(15, 13, 3, 8), Rect2i(17, 19, 7, 3), Rect2i(22, 21, 3, 9)]:
		_rect(image, TILE_CRACKED_WALL, segment, Color("111716"))
	_paint_cave_forage_tile(image, TILE_CAVE_MUSHROOM, Color("d6b985"), Color("816249"))
	_paint_cave_forage_tile(image, TILE_CAVE_HERB, Color("89bc72"), Color("4f7650"))
	_paint_cave_forage_tile(image, TILE_RAIN_MUSHROOM, Color("82d5c8"), Color("477d76"))

func _paint_cave_forage_tile(image: Image, tile: Vector2i, cap: Color, stem: Color) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect(image, tile, Rect2i(14, 15, 4, 12), stem)
	_rect(image, tile, Rect2i(8, 10, 16, 7), cap)
	_rect(image, tile, Rect2i(11, 7, 10, 5), cap.lightened(0.12))

func _fill_tile(image: Image, tile: Vector2i, color: Color) -> void:
	_rect(image, tile, Rect2i(0, 0, TILE_SIZE, TILE_SIZE), color)

func _rect(image: Image, tile: Vector2i, rect: Rect2i, color: Color) -> void:
	var origin := tile * TILE_SIZE
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			image.set_pixel(origin.x + x, origin.y + y, color)

func _dots(image: Image, tile: Vector2i, color: Color) -> void:
	for point in [Vector2i(5, 8), Vector2i(18, 5), Vector2i(26, 13), Vector2i(10, 24), Vector2i(23, 27)]:
		_rect(image, tile, Rect2i(point, Vector2i(2, 2)), color)
