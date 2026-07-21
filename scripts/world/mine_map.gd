class_name MineMap
extends Node2D

# MineMap 负责矿洞房间、楼层和矿石节点状态；显示和碰撞都由这里统一刷新。
const TILE_SIZE := 32
const SOURCE_ID := 0
const WIDTH := 18
const HEIGHT := 12
const TILE_ATLAS_SIZE := Vector2i(4, 4)
const EXIT_CELL := Vector2i(2, 10)
const LADDER_CELL := Vector2i(15, 2)
const ELEVATOR_CELL := Vector2i(4, 10)
const SPAWN_CELL := Vector2i(3, 9)
const TILE_FLOOR := Vector2i(0, 0)
const TILE_WALL := Vector2i(1, 0)
const TILE_EXIT := Vector2i(2, 0)
const TILE_LADDER := Vector2i(3, 0)
const TILE_CRACK := Vector2i(0, 1)
const TILE_ELEVATOR := Vector2i(1, 1)
const EVENT_CHEST_CELL := Vector2i(9, 5)
const TILE_EVENT_CHEST := Vector2i(2, 1)
const TILE_EVENT_SIGN := Vector2i(3, 1)
const TILE_SAFE_FLOOR := Vector2i(0, 2)
const TILE_TREASURE_FLOOR := Vector2i(1, 2)
const TILE_VEIN_FLOOR := Vector2i(2, 2)
const TILE_VEIN_MARK := Vector2i(3, 2)
const TILE_BREAKABLE_CRATE := Vector2i(0, 3)
const TILE_BREAKABLE_BARREL := Vector2i(1, 3)
const TILE_BREAKABLE_CACHE := Vector2i(2, 3)
const TILE_UNDERGROUND_LAKE := Vector2i(3, 3)
const UNDERGROUND_LAKE_CELLS := [Vector2i(13, 7), Vector2i(14, 7), Vector2i(13, 8), Vector2i(14, 8)]
const DEPTH_TIER_SHALLOW := 0
const DEPTH_TIER_MID := 1
const DEPTH_TIER_DEEP := 2

@onready var floor_layer: TileMapLayer = $FloorLayer
@onready var object_layer: TileMapLayer = $ObjectLayer
@onready var collision_root: Node2D = $CollisionRoot

var current_floor := 1
var floor_cells: Dictionary = {}
var ore_points: Dictionary = {}
var ore_hp: Dictionary = {}
var breakable_points: Dictionary = {}
var lake_cells: Dictionary = {}
var ladder_cell := LADDER_CELL
var ladder_discovered := false
var tile_set_resource: TileSet
var preview_cells: Array[Vector2i] = []
var preview_kind := ""
var preview_layer: Node2D
var event_visuals_layer: Node2D
var route_choice := "balanced"

func _ready() -> void:
	_build_tileset()
	_setup_event_visuals_layer()
	_setup_preview_layer()
	_generate_floor(current_floor)
	hide_map()

func show_map() -> void:
	visible = true
	_paint_map()
	_build_collisions()

func hide_map() -> void:
	visible = false
	clear_supply_preview()

func show_supply_preview(cells: Array[Vector2i], kind: String) -> void:
	preview_cells = cells.duplicate()
	preview_kind = kind
	if preview_layer != null:
		preview_layer.set_preview(preview_cells, preview_kind)

func clear_supply_preview() -> void:
	if preview_cells.is_empty() and preview_kind.is_empty():
		return
	preview_cells.clear()
	preview_kind = ""
	if preview_layer != null:
		preview_layer.clear_preview()

func _event_floor_tile(event_type: String) -> Vector2i:
	match event_type:
		"safe":
			return TILE_SAFE_FLOOR
		"treasure":
			return TILE_TREASURE_FLOOR
		"vein":
			return TILE_VEIN_FLOOR
		_:
			return TILE_FLOOR

func cell_to_world_center(cell: Vector2i) -> Vector2:
	return to_global(Vector2(cell) * TILE_SIZE + Vector2(TILE_SIZE, TILE_SIZE) * 0.5)

func world_to_cell(world_position: Vector2) -> Vector2i:
	var local_position := to_local(world_position)
	return Vector2i(floori(local_position.x / TILE_SIZE), floori(local_position.y / TILE_SIZE))

func spawn_cell() -> Vector2i:
	return SPAWN_CELL

func is_exit_cell(cell: Vector2i) -> bool:
	return cell == EXIT_CELL

func is_ladder_cell(cell: Vector2i) -> bool:
	return ladder_discovered and cell == ladder_cell

func is_elevator_cell(cell: Vector2i) -> bool:
	return cell == ELEVATOR_CELL

func is_walkable_cell(cell: Vector2i) -> bool:
	return _is_floor_cell(cell) and not is_lake_cell(cell)

func is_lake_cell(cell: Vector2i) -> bool:
	return bool(lake_cells.get(cell, false))

func depth_tier_for_floor(floor_number: int) -> int:
	# 矿洞按深度分层：浅层给铜矿入门，中层引入铁矿，深层开始出现宝石和更密集资源。
	if floor_number >= 16:
		return DEPTH_TIER_DEEP
	if floor_number >= 6:
		return DEPTH_TIER_MID
	return DEPTH_TIER_SHALLOW

func event_chest_cell() -> Vector2i:
	return EVENT_CHEST_CELL

func is_event_chest_cell(cell: Vector2i) -> bool:
	return floor_event_type() == "treasure" and cell == EVENT_CHEST_CELL

func event_sign_cell() -> Vector2i:
	return Vector2i(8, 1)

func is_event_sign_cell(cell: Vector2i) -> bool:
	return not floor_event_type().is_empty() and cell == event_sign_cell()

func floor_event_type() -> String:
	return _floor_event_type(current_floor)

func set_route_choice(route_id: String) -> void:
	# 分支路线已从当前主线移除，地图始终使用基础平衡生成。
	route_choice = "balanced"

func set_floor(floor_number: int) -> void:
	current_floor = maxi(floor_number, 1)
	_generate_floor(current_floor)
	_paint_map()
	_build_collisions()

func descend_floor() -> void:
	set_floor(current_floor + 1)

func has_ore_point(cell: Vector2i) -> bool:
	return ore_points.has(cell)

func get_ore_type(cell: Vector2i) -> String:
	return str(ore_points.get(cell, ""))

func get_ore_hp(cell: Vector2i) -> int:
	return maxi(int(ore_hp.get(cell, _ore_max_hp(get_ore_type(cell)))), 0)

func get_ore_max_hp(cell: Vector2i) -> int:
	return _ore_max_hp(get_ore_type(cell))

func damage_ore_point(cell: Vector2i, amount: int) -> bool:
	if not ore_points.has(cell):
		return false
	var next_hp := get_ore_hp(cell) - maxi(amount, 1)
	if next_hp > 0:
		ore_hp[cell] = next_hp
		return false
	clear_ore_point(cell)
	return true

func clear_ore_point(cell: Vector2i) -> bool:
	if not ore_points.has(cell):
		return false
	ore_points.erase(cell)
	ore_hp.erase(cell)
	return true

func has_breakable_point(cell: Vector2i) -> bool:
	return breakable_points.has(cell)

func get_breakable_type(cell: Vector2i) -> String:
	return str(breakable_points.get(cell, ""))

func clear_breakable_point(cell: Vector2i) -> bool:
	if not breakable_points.has(cell):
		return false
	breakable_points.erase(cell)
	_paint_map()
	_build_collisions()
	return true

func get_breakable_points() -> Dictionary:
	return breakable_points.duplicate()

func reveal_ladder_near(origin_cell: Vector2i) -> Vector2i:
	ladder_cell = _find_ladder_cell(origin_cell)
	ladder_discovered = true
	_paint_map()
	_build_collisions()
	return ladder_cell

func has_discovered_ladder() -> bool:
	return ladder_discovered

func discovered_ladder_cell() -> Vector2i:
	return ladder_cell

func get_ore_points() -> Dictionary:
	return ore_points.duplicate()

func get_save_data() -> Dictionary:
	var ore_data: Array = []
	for cell: Vector2i in ore_points.keys():
		ore_data.append({
			"x": cell.x,
			"y": cell.y,
			"type": str(ore_points[cell]),
			"hp": get_ore_hp(cell),
		})
	var breakable_data: Array = []
	for cell: Vector2i in breakable_points.keys():
		breakable_data.append({
			"x": cell.x,
			"y": cell.y,
			"type": str(breakable_points[cell]),
		})
	return {
		"current_floor": current_floor,
		"ore_points": ore_data,
		"breakable_points": breakable_data,
		"ladder_discovered": ladder_discovered,
		"ladder_cell": {"x": ladder_cell.x, "y": ladder_cell.y},
	}

func apply_save_data(data: Dictionary) -> void:
	current_floor = maxi(int(data.get("current_floor", 1)), 1)
	_generate_layout(current_floor)
	_generate_lake_cells(current_floor)
	ore_points.clear()
	ore_hp.clear()
	breakable_points.clear()
	ladder_discovered = bool(data.get("ladder_discovered", false))
	var raw_ladder: Dictionary = data.get("ladder_cell", {"x": LADDER_CELL.x, "y": LADDER_CELL.y})
	ladder_cell = _find_ladder_cell(Vector2i(int(raw_ladder.get("x", LADDER_CELL.x)), int(raw_ladder.get("y", LADDER_CELL.y))))
	var raw_ore_points: Variant = data.get("ore_points", null)
	if typeof(raw_ore_points) != TYPE_ARRAY:
		_generate_floor(current_floor)
		_paint_map()
		_build_collisions()
		return
	for raw_ore in raw_ore_points:
		var ore_data: Dictionary = raw_ore
		var cell := Vector2i(int(ore_data.get("x", 0)), int(ore_data.get("y", 0)))
		var ore_type := _normalize_ore_type(str(ore_data.get("type", "stone")))
		if _is_floor_cell(cell):
			ore_points[cell] = ore_type
			ore_hp[cell] = clampi(int(ore_data.get("hp", _ore_max_hp(ore_type))), 1, _ore_max_hp(ore_type))
	for raw_breakable in data.get("breakable_points", []):
		if typeof(raw_breakable) != TYPE_DICTIONARY:
			continue
		var breakable_data: Dictionary = raw_breakable
		var cell := Vector2i(int(breakable_data.get("x", 0)), int(breakable_data.get("y", 0)))
		var breakable_type := _normalize_breakable_type(str(breakable_data.get("type", "crate")))
		if _can_place_breakable_at(cell):
			breakable_points[cell] = breakable_type
	_paint_map()
	_build_collisions()

func _generate_floor(floor_number: int) -> void:
	_generate_layout(floor_number)
	_generate_lake_cells(floor_number)
	ore_points.clear()
	ore_hp.clear()
	breakable_points.clear()
	ladder_discovered = false
	ladder_cell = LADDER_CELL
	var candidates := _randomized_ore_candidates(floor_number)
	var ore_count := _ore_count_for_floor(floor_number)
	if _floor_event_type(floor_number) == "vein":
		ore_count = mini(ore_count + 2, candidates.size())
	for index in range(mini(ore_count, candidates.size())):
		var cell := candidates[index]
		_set_ore_point(cell, _ore_type_for_floor(floor_number, index))
	_generate_breakables(floor_number)

func _set_ore_point(cell: Vector2i, ore_type: String) -> void:
	var normalized := _normalize_ore_type(ore_type)
	ore_points[cell] = normalized
	ore_hp[cell] = _ore_max_hp(normalized)

func _randomized_ore_candidates(floor_number: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(1, HEIGHT - 1):
		for x in range(1, WIDTH - 1):
			var cell := Vector2i(x, y)
			if _is_floor_cell(cell) and not _is_reserved_floor_cell(cell) and not is_lake_cell(cell):
				cells.append(cell)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(floor_number * 104729)
	var shuffled: Array[Vector2i] = []
	while not cells.is_empty():
		var index := rng.randi_range(0, cells.size() - 1)
		shuffled.append(cells[index])
		cells.remove_at(index)
	return shuffled

func _generate_breakables(floor_number: int) -> void:
	var candidates := _randomized_breakable_candidates(floor_number)
	var count := _breakable_count_for_floor(floor_number)
	if _floor_event_type(floor_number) == "treasure":
		count = mini(count + 1, 4)
	for index in range(mini(count, candidates.size())):
		var cell := candidates[index]
		breakable_points[cell] = _breakable_type_for_floor(floor_number, index)

func _randomized_breakable_candidates(floor_number: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(1, HEIGHT - 1):
		for x in range(1, WIDTH - 1):
			var cell := Vector2i(x, y)
			if _can_place_breakable_at(cell):
				cells.append(cell)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(floor_number * 65537 + 9176)
	var shuffled: Array[Vector2i] = []
	while not cells.is_empty():
		var index := rng.randi_range(0, cells.size() - 1)
		shuffled.append(cells[index])
		cells.remove_at(index)
	return shuffled

func _breakable_type_for_floor(floor_number: int, index: int) -> String:
	var tier := depth_tier_for_floor(floor_number)
	if tier == DEPTH_TIER_DEEP and index == 0:
		return "cache"
	if tier == DEPTH_TIER_MID and index == 0 and floor_number % 10 == 0:
		return "cache"
	if index % 2 == 0:
		return "crate"
	return "barrel"

func _floor_event_type(floor_number: int) -> String:
	if floor_number <= 0 or floor_number % 5 != 0:
		return ""
	match (floor_number / 5) % 3:
		1:
			return "safe"
		2:
			return "treasure"
		_:
			return "vein"

func _ore_type_for_floor(floor_number: int, index: int) -> String:
	match depth_tier_for_floor(floor_number):
		DEPTH_TIER_DEEP:
			if index % 4 == 0 or (floor_number >= 20 and index % 5 == 2):
				return "gem"
			if index % 2 == 0 or index % 5 == 1:
				return "iron"
			if index % 3 == 0:
				return "copper"
			return "stone"
		DEPTH_TIER_MID:
			if index % 7 == 0:
				return "stone"
			if index % 2 == 0 or index % 5 == 1 or floor_number >= 12 and index % 4 == 3:
				return "iron"
			return "copper"
		_:
			if floor_number >= 2 and (index == 1 or index == 3 or (floor_number >= 4 and index % 3 == 2)):
				return "copper"
			return "stone"

func _ore_count_for_floor(floor_number: int) -> int:
	match depth_tier_for_floor(floor_number):
		DEPTH_TIER_DEEP:
			return clampi(11 + floor_number / 8, 11, 14)
		DEPTH_TIER_MID:
			return clampi(9 + floor_number / 8, 9, 11)
		_:
			return clampi(7 + floor_number / 6, 7, 8)

func _breakable_count_for_floor(floor_number: int) -> int:
	match depth_tier_for_floor(floor_number):
		DEPTH_TIER_DEEP:
			return 4
		DEPTH_TIER_MID:
			return 3
		_:
			return 2 if floor_number >= 3 else 1

func _normalize_ore_type(ore_type: String) -> String:
	if ["stone", "copper", "iron", "gem"].has(ore_type):
		return ore_type
	return "stone"

func _normalize_breakable_type(breakable_type: String) -> String:
	if ["crate", "barrel", "cache"].has(breakable_type):
		return breakable_type
	return "crate"

func _ore_max_hp(ore_type: String) -> int:
	match _normalize_ore_type(ore_type):
		"copper":
			return 2
		"iron":
			return 3
		"gem":
			return 3
		_:
			return 1

func _normalize_route_choice(route_id: String) -> String:
	if ["balanced", "safe", "rich"].has(route_id):
		return route_id
	return "balanced"

func _paint_map() -> void:
	floor_layer.clear()
	object_layer.clear()
	floor_layer.tile_set = tile_set_resource
	object_layer.tile_set = tile_set_resource
	var event_type := _floor_event_type(current_floor)
	var event_floor_tile := _event_floor_tile(event_type)
	for y in range(HEIGHT):
		for x in range(WIDTH):
			var cell := Vector2i(x, y)
			var tile := event_floor_tile if _is_floor_cell(cell) else TILE_WALL
			if is_lake_cell(cell):
				tile = TILE_UNDERGROUND_LAKE
			floor_layer.set_cell(cell, SOURCE_ID, tile)
	for cell in [Vector2i(4, 6), Vector2i(11, 3), Vector2i(13, 9)]:
		if _is_floor_cell(cell):
			floor_layer.set_cell(cell, SOURCE_ID, TILE_CRACK)
	object_layer.set_cell(EXIT_CELL, SOURCE_ID, TILE_EXIT)
	if ladder_discovered:
		object_layer.set_cell(ladder_cell, SOURCE_ID, TILE_LADDER)
	object_layer.set_cell(ELEVATOR_CELL, SOURCE_ID, TILE_ELEVATOR)
	if is_event_sign_cell(event_sign_cell()):
		object_layer.set_cell(event_sign_cell(), SOURCE_ID, TILE_EVENT_SIGN)
	if is_event_chest_cell(EVENT_CHEST_CELL):
		object_layer.set_cell(EVENT_CHEST_CELL, SOURCE_ID, TILE_EVENT_CHEST)
	for cell: Vector2i in breakable_points.keys():
		object_layer.set_cell(cell, SOURCE_ID, _breakable_tile(str(breakable_points[cell])))
	if event_visuals_layer != null:
		event_visuals_layer.set_event_type(event_type)

func _build_collisions() -> void:
	for child in collision_root.get_children():
		child.queue_free()
	for y in range(HEIGHT):
		for x in range(WIDTH):
			var cell := Vector2i(x, y)
			if not _is_floor_cell(cell) or is_lake_cell(cell):
				_add_collision_cell(cell, "MineWall_%d_%d" % [x, y])
	for cell: Vector2i in breakable_points.keys():
		_add_collision_cell(cell, "MineBreakable_%d_%d" % [cell.x, cell.y])
	if is_event_sign_cell(event_sign_cell()):
		_add_collision_cell(event_sign_cell(), "MineEventSign")
	if is_event_chest_cell(EVENT_CHEST_CELL):
		_add_collision_cell(EVENT_CHEST_CELL, "MineEventChest")

func _is_floor_cell(cell: Vector2i) -> bool:
	if floor_cells.is_empty():
		return cell.x > 0 and cell.x < WIDTH - 1 and cell.y > 0 and cell.y < HEIGHT - 1
	return bool(floor_cells.get(cell, false))

func _generate_layout(floor_number: int) -> void:
	floor_cells.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(floor_number * 131071 + 5311)
	_carve_room(Rect2i(Vector2i(2, 8), Vector2i(5, 3)))
	_carve_room(Rect2i(Vector2i(2, 1), Vector2i(4, 3)))
	_carve_room(Rect2i(Vector2i(12, 1), Vector2i(4, 3)))
	_carve_room(Rect2i(Vector2i(7, 4), Vector2i(5, 3)))
	_carve_room(Rect2i(Vector2i(12, 7), Vector2i(4, 3)))
	_carve_corridor(SPAWN_CELL, EXIT_CELL)
	_carve_corridor(SPAWN_CELL, ELEVATOR_CELL)
	_carve_corridor(SPAWN_CELL, LADDER_CELL)
	var extra_rooms := rng.randi_range(3, 5)
	for _index in range(extra_rooms):
		var room_size := Vector2i(rng.randi_range(3, 5), rng.randi_range(2, 4))
		var top_left := Vector2i(rng.randi_range(1, WIDTH - room_size.x - 1), rng.randi_range(1, HEIGHT - room_size.y - 1))
		var room := Rect2i(top_left, room_size)
		_carve_room(room)
		_carve_corridor(Vector2i(8, 5), top_left + room_size / 2)
	for required_cell in _required_floor_cells():
		_carve_corridor(SPAWN_CELL, required_cell)
		floor_cells[required_cell] = true

func _generate_lake_cells(floor_number: int) -> void:
	# 地下湖固定在右下房间，保证矿洞追猎鱼有稳定钓点，同时不干扰出生点、出口和电梯。
	lake_cells.clear()
	if floor_number < 3:
		return
	for cell in UNDERGROUND_LAKE_CELLS:
		if _is_floor_cell(cell) and not _is_reserved_floor_cell(cell):
			lake_cells[cell] = true

func _required_floor_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = [
		SPAWN_CELL,
		EXIT_CELL,
		ELEVATOR_CELL,
		LADDER_CELL,
	]
	if not _floor_event_type(current_floor).is_empty():
		cells.append(event_sign_cell())
	if _floor_event_type(current_floor) == "treasure":
		cells.append(EVENT_CHEST_CELL)
	return cells

func _carve_room(room: Rect2i) -> void:
	for y in range(room.position.y, room.position.y + room.size.y):
		for x in range(room.position.x, room.position.x + room.size.x):
			var cell := Vector2i(x, y)
			if cell.x > 0 and cell.x < WIDTH - 1 and cell.y > 0 and cell.y < HEIGHT - 1:
				floor_cells[cell] = true

func _carve_corridor(from_cell: Vector2i, to_cell: Vector2i) -> void:
	var cell := from_cell
	floor_cells[cell] = true
	while cell.x != to_cell.x:
		cell.x += 1 if to_cell.x > cell.x else -1
		if cell.x > 0 and cell.x < WIDTH - 1 and cell.y > 0 and cell.y < HEIGHT - 1:
			floor_cells[cell] = true
	while cell.y != to_cell.y:
		cell.y += 1 if to_cell.y > cell.y else -1
		if cell.x > 0 and cell.x < WIDTH - 1 and cell.y > 0 and cell.y < HEIGHT - 1:
			floor_cells[cell] = true

func _is_reserved_floor_cell(cell: Vector2i) -> bool:
	if cell == EXIT_CELL or cell == ELEVATOR_CELL or cell == SPAWN_CELL:
		return true
	if not _floor_event_type(current_floor).is_empty() and cell == event_sign_cell():
		return true
	return _floor_event_type(current_floor) == "treasure" and cell == EVENT_CHEST_CELL

func _can_place_breakable_at(cell: Vector2i) -> bool:
	return _is_floor_cell(cell) and not is_lake_cell(cell) and not _is_reserved_floor_cell(cell) and not ore_points.has(cell) and not breakable_points.has(cell) and cell != ladder_cell

func _breakable_tile(breakable_type: String) -> Vector2i:
	match _normalize_breakable_type(breakable_type):
		"barrel":
			return TILE_BREAKABLE_BARREL
		"cache":
			return TILE_BREAKABLE_CACHE
		_:
			return TILE_BREAKABLE_CRATE

func _find_ladder_cell(origin_cell: Vector2i) -> Vector2i:
	var candidates := [
		origin_cell,
		origin_cell + Vector2i.RIGHT,
		origin_cell + Vector2i.LEFT,
		origin_cell + Vector2i.DOWN,
		origin_cell + Vector2i.UP,
		LADDER_CELL,
	]
	for candidate in candidates:
		if _is_floor_cell(candidate) and not is_lake_cell(candidate) and not _is_reserved_floor_cell(candidate) and not ore_points.has(candidate) and not breakable_points.has(candidate):
			return candidate
	return LADDER_CELL

func _setup_preview_layer() -> void:
	preview_layer = preload("res://scripts/world/mine_supply_preview.gd").new()
	preview_layer.name = "SupplyPreview"
	preview_layer.tile_size = TILE_SIZE
	preview_layer.z_index = 20
	add_child(preview_layer)

func _setup_event_visuals_layer() -> void:
	event_visuals_layer = preload("res://scripts/world/mine_event_visuals.gd").new()
	event_visuals_layer.name = "EventVisuals"
	event_visuals_layer.tile_size = TILE_SIZE
	event_visuals_layer.room_size = Vector2i(WIDTH, HEIGHT)
	event_visuals_layer.z_index = 10
	add_child(event_visuals_layer)

func _add_collision_cell(cell: Vector2i, body_name: String) -> void:
	var body := StaticBody2D.new()
	body.name = body_name
	body.collision_layer = 1
	body.collision_mask = 1
	var shape := RectangleShape2D.new()
	shape.size = Vector2(TILE_SIZE, TILE_SIZE)
	var collision_shape := CollisionShape2D.new()
	collision_shape.shape = shape
	collision_shape.position = Vector2(cell) * TILE_SIZE + Vector2(TILE_SIZE, TILE_SIZE) * 0.5
	body.add_child(collision_shape)
	collision_root.add_child(body)

func _build_tileset() -> void:
	tile_set_resource = TileSet.new()
	tile_set_resource.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	var image := Image.create(TILE_SIZE * TILE_ATLAS_SIZE.x, TILE_SIZE * TILE_ATLAS_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	_paint_atlas_tiles(image)
	var texture := ImageTexture.create_from_image(image)
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	for y in range(TILE_ATLAS_SIZE.y):
		for x in range(TILE_ATLAS_SIZE.x):
			source.create_tile(Vector2i(x, y))
	tile_set_resource.add_source(source, SOURCE_ID)

func _paint_atlas_tiles(image: Image) -> void:
	_fill_tile(image, TILE_FLOOR, Color("3d3f44"))
	_draw_tile_dots(image, TILE_FLOOR, Color("55585f"))
	_fill_tile(image, TILE_WALL, Color("24262b"))
	_rect_in_tile(image, TILE_WALL, Rect2i(0, 20, 32, 12), Color("181a1e"))
	_fill_tile(image, TILE_EXIT, Color("3d3f44"))
	_rect_in_tile(image, TILE_EXIT, Rect2i(6, 11, 20, 16), Color("6b4b32"))
	_rect_in_tile(image, TILE_EXIT, Rect2i(10, 15, 12, 12), Color("1b1410"))
	_fill_tile(image, TILE_LADDER, Color("3d3f44"))
	for x in [10, 21]:
		_rect_in_tile(image, TILE_LADDER, Rect2i(x, 5, 3, 24), Color("9b6a3d"))
	for y in [8, 14, 20, 26]:
		_rect_in_tile(image, TILE_LADDER, Rect2i(10, y, 14, 2), Color("c28b52"))
	_fill_tile(image, TILE_CRACK, Color("3b3d42"))
	_draw_tile_dots(image, TILE_CRACK, Color("55585f"))
	_rect_in_tile(image, TILE_CRACK, Rect2i(8, 14, 5, 2), Color("22242a"))
	_rect_in_tile(image, TILE_CRACK, Rect2i(13, 16, 8, 2), Color("22242a"))
	_rect_in_tile(image, TILE_CRACK, Rect2i(20, 18, 4, 2), Color("22242a"))
	_fill_tile(image, TILE_ELEVATOR, Color("3d3f44"))
	_rect_in_tile(image, TILE_ELEVATOR, Rect2i(7, 4, 18, 26), Color("2a2d34"))
	_rect_in_tile(image, TILE_ELEVATOR, Rect2i(9, 6, 14, 22), Color("57606d"))
	_rect_in_tile(image, TILE_ELEVATOR, Rect2i(15, 7, 2, 20), Color("24262b"))
	_rect_in_tile(image, TILE_ELEVATOR, Rect2i(20, 11, 3, 3), Color("f1d86a"))
	_fill_tile(image, TILE_EVENT_CHEST, Color("3d3f44"))
	_rect_in_tile(image, TILE_EVENT_CHEST, Rect2i(7, 12, 18, 13), Color("8a5a2b"))
	_rect_in_tile(image, TILE_EVENT_CHEST, Rect2i(5, 9, 22, 6), Color("c28b52"))
	_rect_in_tile(image, TILE_EVENT_CHEST, Rect2i(14, 10, 4, 14), Color("f1d86a"))
	_fill_tile(image, TILE_EVENT_SIGN, Color("3d3f44"))
	_rect_in_tile(image, TILE_EVENT_SIGN, Rect2i(4, 8, 24, 14), Color("1b1710"))
	_rect_in_tile(image, TILE_EVENT_SIGN, Rect2i(6, 10, 20, 2), Color("f1d86a"))
	_rect_in_tile(image, TILE_EVENT_SIGN, Rect2i(6, 18, 20, 2), Color("f1d86a"))
	_fill_tile(image, TILE_SAFE_FLOOR, Color("34433d"))
	_draw_tile_dots(image, TILE_SAFE_FLOOR, Color("5a7d68"))
	_rect_in_tile(image, TILE_SAFE_FLOOR, Rect2i(2, 2, 28, 2), Color("7bd88f"))
	_rect_in_tile(image, TILE_SAFE_FLOOR, Rect2i(2, 28, 28, 2), Color("7bd88f"))
	_fill_tile(image, TILE_TREASURE_FLOOR, Color("443f31"))
	_draw_tile_dots(image, TILE_TREASURE_FLOOR, Color("7d6a3f"))
	_rect_in_tile(image, TILE_TREASURE_FLOOR, Rect2i(5, 5, 6, 3), Color("f1d86a"))
	_rect_in_tile(image, TILE_TREASURE_FLOOR, Rect2i(20, 22, 6, 3), Color("c28b52"))
	_fill_tile(image, TILE_VEIN_FLOOR, Color("333d46"))
	_draw_tile_dots(image, TILE_VEIN_FLOOR, Color("516a80"))
	_rect_in_tile(image, TILE_VEIN_FLOOR, Rect2i(6, 16, 20, 2), Color("78b7f2"))
	_rect_in_tile(image, TILE_VEIN_FLOOR, Rect2i(12, 10, 2, 12), Color("78b7f2"))
	_fill_tile(image, TILE_VEIN_MARK, Color("333d46"))
	_rect_in_tile(image, TILE_VEIN_MARK, Rect2i(7, 9, 18, 15), Color("2b3540"))
	_rect_in_tile(image, TILE_VEIN_MARK, Rect2i(11, 12, 10, 4), Color("78b7f2"))
	_rect_in_tile(image, TILE_VEIN_MARK, Rect2i(14, 16, 4, 6), Color("a9d8ff"))
	_fill_tile(image, TILE_BREAKABLE_CRATE, Color("3d3f44"))
	_rect_in_tile(image, TILE_BREAKABLE_CRATE, Rect2i(6, 9, 20, 17), Color("6e4a2d"))
	_rect_in_tile(image, TILE_BREAKABLE_CRATE, Rect2i(8, 11, 16, 4), Color("9a6a3d"))
	_rect_in_tile(image, TILE_BREAKABLE_CRATE, Rect2i(14, 9, 4, 17), Color("4d3321"))
	_rect_in_tile(image, TILE_BREAKABLE_CRATE, Rect2i(7, 23, 18, 2), Color("2a1b12"))
	_fill_tile(image, TILE_BREAKABLE_BARREL, Color("3d3f44"))
	_rect_in_tile(image, TILE_BREAKABLE_BARREL, Rect2i(9, 7, 14, 20), Color("7d5230"))
	_rect_in_tile(image, TILE_BREAKABLE_BARREL, Rect2i(7, 11, 18, 4), Color("a46d3e"))
	_rect_in_tile(image, TILE_BREAKABLE_BARREL, Rect2i(8, 21, 16, 3), Color("2b2520"))
	_rect_in_tile(image, TILE_BREAKABLE_BARREL, Rect2i(11, 8, 10, 2), Color("d59a55"))
	_fill_tile(image, TILE_BREAKABLE_CACHE, Color("3d3f44"))
	_rect_in_tile(image, TILE_BREAKABLE_CACHE, Rect2i(6, 12, 20, 12), Color("465264"))
	_rect_in_tile(image, TILE_BREAKABLE_CACHE, Rect2i(5, 9, 22, 5), Color("8190a6"))
	_rect_in_tile(image, TILE_BREAKABLE_CACHE, Rect2i(14, 10, 4, 13), Color("f1d86a"))
	_rect_in_tile(image, TILE_BREAKABLE_CACHE, Rect2i(9, 18, 14, 2), Color("222833"))
	_fill_tile(image, TILE_UNDERGROUND_LAKE, Color("1c4157"))
	_rect_in_tile(image, TILE_UNDERGROUND_LAKE, Rect2i(3, 8, 22, 2), Color("5da9c8"))
	_rect_in_tile(image, TILE_UNDERGROUND_LAKE, Rect2i(8, 17, 20, 2), Color("76c4df"))
	_rect_in_tile(image, TILE_UNDERGROUND_LAKE, Rect2i(4, 25, 15, 2), Color("315f78"))

func _fill_tile(image: Image, tile: Vector2i, color: Color) -> void:
	image.fill_rect(Rect2i(tile * TILE_SIZE, Vector2i(TILE_SIZE, TILE_SIZE)), color)

func _rect_in_tile(image: Image, tile: Vector2i, rect: Rect2i, color: Color) -> void:
	image.fill_rect(Rect2i(tile * TILE_SIZE + rect.position, rect.size), color)

func _draw_tile_dots(image: Image, tile: Vector2i, color: Color) -> void:
	var origin := tile * TILE_SIZE
	for y in range(5, TILE_SIZE, 7):
		for x in range(4, TILE_SIZE, 9):
			image.set_pixel(origin.x + x, origin.y + y, color)
