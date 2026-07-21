class_name InteriorMap
extends Node2D

class ArtisanStationOverlay extends Node2D:
	var definitions := {}
	var states := {}
	var unlocks := {}
	var tile_size := 32
	var pulse_time := 0.0

	func _process(delta: float) -> void:
		if not visible:
			return
		pulse_time = fmod(pulse_time + delta, TAU)
		queue_redraw()

	func set_station_data(next_definitions: Dictionary, next_states: Dictionary, next_unlocks: Dictionary, next_tile_size: int) -> void:
		definitions = next_definitions.duplicate(true)
		states = next_states.duplicate(true)
		unlocks = next_unlocks.duplicate(true)
		tile_size = next_tile_size
		visible = not definitions.is_empty()
		queue_redraw()

	func _draw() -> void:
		for station_id in definitions.keys():
			var definition: Dictionary = definitions[station_id]
			var raw_cell: Array = definition.get("cell", [])
			if raw_cell.size() < 2:
				continue
			var cell := Vector2i(int(raw_cell[0]), int(raw_cell[1]))
			var state: Dictionary = states.get(station_id, {})
			_draw_station(str(station_id), Vector2(cell) * tile_size, state, bool(unlocks.get(station_id, false)))

	func _draw_station(station_id: String, origin: Vector2, state: Dictionary, unlocked: bool) -> void:
		var outline := Color("3c2c25")
		var wood := Color("865735") if unlocked else Color("625d58")
		var metal := Color("b9c3bd") if unlocked else Color("777b79")
		_draw_shadow(origin + Vector2(16, 27))
		match station_id:
			"preserves":
				draw_rect(Rect2(origin + Vector2(5, 12), Vector2(22, 14)), outline)
				draw_rect(Rect2(origin + Vector2(7, 10), Vector2(18, 14)), wood)
				draw_rect(Rect2(origin + Vector2(9, 6), Vector2(14, 6)), metal)
				draw_circle(origin + Vector2(16, 17), 4.0, Color("9fbd68") if unlocked else Color("777b79"))
			"cheese_press":
				draw_rect(Rect2(origin + Vector2(7, 8), Vector2(18, 20)), outline)
				draw_rect(Rect2(origin + Vector2(9, 10), Vector2(14, 16)), wood)
				draw_line(origin + Vector2(16, 5), origin + Vector2(16, 20), metal, 3.0)
				draw_rect(Rect2(origin + Vector2(10, 19), Vector2(12, 4)), Color("e8c96b") if unlocked else metal)
			"loom":
				draw_rect(Rect2(origin + Vector2(5, 7), Vector2(22, 21)), outline, false, 2.0)
				draw_line(origin + Vector2(8, 11), origin + Vector2(24, 24), wood, 3.0)
				draw_line(origin + Vector2(24, 11), origin + Vector2(8, 24), wood, 3.0)
				for offset in range(4):
					draw_line(origin + Vector2(11 + offset * 3, 10), origin + Vector2(11 + offset * 3, 25), Color("d8e1d0") if unlocked else metal, 1.0)
			_:
				draw_rect(Rect2(origin + Vector2(6, 16), Vector2(20, 11)), outline)
				draw_rect(Rect2(origin + Vector2(8, 14), Vector2(16, 11)), wood)
				draw_line(origin + Vector2(10, 12), origin + Vector2(22, 8), metal, 2.0)
				draw_line(origin + Vector2(22, 8), origin + Vector2(25, 13), metal, 2.0)
				if unlocked:
					draw_line(origin + Vector2(12, 19), origin + Vector2(21, 19), Color("75a9bc"), 2.0)
		if not unlocked:
			draw_rect(Rect2(origin + Vector2(12, 13), Vector2(9, 8)), Color("3c2c25"))
			draw_circle(origin + Vector2(16, 13), 4.0, Color("777b79"), false, 2.0)
		elif bool(state.get("ready", false)):
			var pulse := 0.5 + 0.5 * sin(pulse_time * 3.5)
			var glow := Color(1.0, 0.86, 0.34, 0.25 + pulse * 0.35)
			draw_arc(origin + Vector2(16, 15), 13.0 + pulse * 3.0, 0.0, TAU, 24, glow, 2.0, true)
			draw_line(origin + Vector2(16, 2), origin + Vector2(16, 7), Color("fff1a8"), 2.0)
		elif not str(state.get("input_item", "")).is_empty():
			for offset in range(3):
				var smoke_x := 12.0 + offset * 4.0
				var smoke_y := 8.0 + sin(pulse_time * 1.8 + offset) * 2.0
				draw_circle(origin + Vector2(smoke_x, smoke_y), 1.6, Color(0.88, 0.88, 0.82, 0.48))
			var days_remaining := clampi(int(state.get("days_remaining", 1)), 1, 3)
			for day_index in range(days_remaining):
				draw_circle(origin + Vector2(12 + day_index * 4, 29), 1.3, Color("f0c96b"))

	func _draw_shadow(center: Vector2) -> void:
		draw_set_transform(center, 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 11.0, Color(0.12, 0.10, 0.08, 0.24))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

# 室内地图先用程序化 TileMap 占位，后续可以替换成正式室内 TileSet。
const TILE_SIZE := 32
const SOURCE_ID := 0
const WIDTH := 12
const HEIGHT := 9
const TILE_ATLAS_PATH := "res://assets/tiles/interior_tiles.png"
const TILE_ATLAS_SIZE := Vector2i(8, 6)
const HOME_ID := "home"
const SHOP_ID := "shop"
const COMMUNITY_HALL_ID := "community_hall"
const COOP_ID := "coop"
const BARN_ID := "barn"
const HOME_SPAWN_CELL := Vector2i(6, 6)
const SHOP_SPAWN_CELL := Vector2i(6, 6)
const COMMUNITY_HALL_SPAWN_CELL := Vector2i(6, 7)
const HOME_EXIT_CELL := Vector2i(6, 8)
const SHOP_EXIT_CELL := Vector2i(6, 8)
const COMMUNITY_HALL_EXIT_CELL := Vector2i(6, 8)
const HOME_BED_CELL := Vector2i(2, 2)
const HOME_CALENDAR_CELL := Vector2i(5, 1)
const HOME_TV_CELL := Vector2i(8, 2)
const HOME_CABINET_CELL := Vector2i(9, 3)
const HOME_DECOR_CELL := Vector2i(4, 4)
const HOME_DECOR_CELL_2 := Vector2i(7, 4)
const HOME_KITCHEN_CELL := Vector2i(9, 5)
const HOME_FISH_TROPHY_CELL := Vector2i(2, 5)
const SHOP_COUNTER_CELL := Vector2i(6, 2)
const COMMUNITY_HALL_DISPLAY_CELLS := {
	"agriculture": Vector2i(2, 2),
	"minerals": Vector2i(4, 2),
	"fish": Vector2i(6, 2),
	"animals": Vector2i(8, 2),
	"cooking": Vector2i(4, 5),
	"social": Vector2i(8, 5),
}

const TILE_FLOOR := Vector2i(0, 0)
const TILE_WALL := Vector2i(1, 0)
const TILE_RUG := Vector2i(2, 0)
const TILE_DOOR := Vector2i(3, 0)
const TILE_BED := Vector2i(0, 1)
const TILE_TABLE := Vector2i(1, 1)
const TILE_COUNTER := Vector2i(2, 1)
const TILE_CRATE := Vector2i(3, 1)
const TILE_CALENDAR := Vector2i(0, 2)
const TILE_TV := Vector2i(1, 2)
const TILE_CABINET := Vector2i(2, 2)
const TILE_DECOR_EMPTY := Vector2i(3, 2)
const TILE_DECOR_FIBER := Vector2i(0, 3)
const TILE_SHELF := Vector2i(1, 3)
const TILE_KITCHEN := Vector2i(2, 3)
const TILE_FISH_TROPHY := Vector2i(3, 3)
const TILE_BEDSIDE_TABLE := Vector2i(4, 0)
const TILE_DINING_TABLE := Vector2i(5, 0)
const TILE_AQUARIUM_SHELF := Vector2i(6, 0)
const TILE_SEED_BAG := Vector2i(7, 0)
const TILE_SHOP_REGISTER := Vector2i(4, 1)
const TILE_SHOP_BASKET := Vector2i(5, 1)
const TILE_HALL_LAMP := Vector2i(6, 1)
const TILE_REPAIR_PATCH := Vector2i(7, 1)
const TILE_DISPLAY_PLAQUE := Vector2i(4, 2)
const TILE_HAY_TROUGH := Vector2i(5, 2)
const TILE_NEST := Vector2i(6, 2)
const TILE_BUCKET_TOOLS := Vector2i(7, 2)
const TILE_WALL_PICTURE := Vector2i(4, 3)
const TILE_COOKING_SHELF := Vector2i(5, 3)
const TILE_GREENHOUSE_MODEL := Vector2i(6, 3)
const TILE_COMMUNITY_BANNER := Vector2i(7, 3)
const TILE_BOOK_STACK := Vector2i(0, 4)
const TILE_WATER_PAIL := Vector2i(1, 4)
const TILE_DIRTY_FLOOR := Vector2i(2, 4)
const TILE_SEED_SACK_STACK := Vector2i(3, 4)
const TILE_WALL_HOOKS := Vector2i(4, 4)
const TILE_FEED_BARREL := Vector2i(5, 4)
const TILE_STRAW_PATCH := Vector2i(6, 4)
const TILE_REPAIRED_FLOOR := Vector2i(7, 4)
const TILE_BEDSIDE_CLUTTER := Vector2i(0, 5)
const TILE_SHOP_GOODS := Vector2i(1, 5)
const TILE_WALL_HANGING := Vector2i(2, 5)
const TILE_TOOL_RACK := Vector2i(3, 5)
const TILE_LOOSE_HAY := Vector2i(4, 5)
const TILE_SMALL_ANIMAL_BED := Vector2i(5, 5)
const TILE_LEDGER_BOX := Vector2i(6, 5)
const TILE_HALL_MEMORY_NOTES := Vector2i(7, 5)

@onready var floor_layer: TileMapLayer = $FloorLayer
@onready var object_layer: TileMapLayer = $ObjectLayer
@onready var collision_root: Node2D = $CollisionRoot

var current_room_id := HOME_ID
var tile_set_resource: TileSet
var house_level := 1
var aquatic_display_lit_count := 0
var aquatic_display_total_count := 8
var aquatic_display_level := 1
var aquatic_display_anim_time := 0.0
var community_hall_completed := {}
var community_hall_phase_two_completed := {}
var community_hall_cave_research_feedback := false
var community_hall_anim_time := 0.0
var community_hall_recent_goal_id := ""
var community_hall_recent_flash_time := 0.0
var artisan_station_overlay: ArtisanStationOverlay
var artisan_station_definitions := {}

func _ready() -> void:
	_build_tileset()
	_ensure_artisan_station_overlay()
	show_room(current_room_id)

func _process(delta: float) -> void:
	if not visible:
		return
	var should_redraw := false
	if current_room_id == HOME_ID and aquatic_display_lit_count > 0:
		aquatic_display_anim_time = fmod(aquatic_display_anim_time + delta, 1000.0)
		should_redraw = true
	if current_room_id == COMMUNITY_HALL_ID:
		community_hall_anim_time = fmod(community_hall_anim_time + delta, 1000.0)
		should_redraw = true
	if community_hall_recent_flash_time > 0.0:
		community_hall_recent_flash_time = maxf(community_hall_recent_flash_time - delta, 0.0)
		if community_hall_recent_flash_time <= 0.0:
			community_hall_recent_goal_id = ""
		should_redraw = true
	if should_redraw:
		queue_redraw()

func _draw() -> void:
	if not visible:
		return
	if current_room_id == HOME_ID and aquatic_display_lit_count > 0:
		_draw_aquatic_display_effect()
	elif current_room_id == COMMUNITY_HALL_ID:
		_draw_community_hall_effect()

func show_room(room_id: String) -> void:
	current_room_id = _normalize_room_id(room_id)
	visible = true
	_paint_room()
	_build_collisions()
	if artisan_station_overlay != null:
		artisan_station_overlay.visible = current_room_id == HOME_ID

func hide_room() -> void:
	visible = false

func cell_to_world_center(cell: Vector2i) -> Vector2:
	return to_global(Vector2(cell) * TILE_SIZE + Vector2(TILE_SIZE, TILE_SIZE) * 0.5)

func world_to_cell(world_position: Vector2) -> Vector2i:
	var local_position := to_local(world_position)
	return Vector2i(floori(local_position.x / TILE_SIZE), floori(local_position.y / TILE_SIZE))

func is_exit_cell(cell: Vector2i) -> bool:
	return cell == _exit_cell()

func is_sleep_cell(cell: Vector2i) -> bool:
	return current_room_id == HOME_ID and cell == HOME_BED_CELL

func is_calendar_cell(cell: Vector2i) -> bool:
	return current_room_id == HOME_ID and cell == HOME_CALENDAR_CELL

func is_tv_cell(cell: Vector2i) -> bool:
	return current_room_id == HOME_ID and cell == HOME_TV_CELL

func is_cabinet_cell(cell: Vector2i) -> bool:
	return current_room_id == HOME_ID and cell == HOME_CABINET_CELL

func is_decor_cell(cell: Vector2i) -> bool:
	return current_room_id == HOME_ID and (cell == HOME_DECOR_CELL or (house_level >= 2 and cell == HOME_DECOR_CELL_2))

func is_kitchen_cell(cell: Vector2i) -> bool:
	return current_room_id == HOME_ID and house_level >= 3 and cell == HOME_KITCHEN_CELL

func is_fish_trophy_cell(cell: Vector2i) -> bool:
	return current_room_id == HOME_ID and cell == HOME_FISH_TROPHY_CELL

func artisan_station_id_for_cell(cell: Vector2i) -> String:
	if current_room_id != HOME_ID:
		return ""
	for station_id in artisan_station_definitions.keys():
		var raw_cell: Array = (artisan_station_definitions[station_id] as Dictionary).get("cell", [])
		if raw_cell.size() >= 2 and cell == Vector2i(int(raw_cell[0]), int(raw_cell[1])):
			return str(station_id)
	return ""

func set_artisan_station_data(definitions: Dictionary, states: Dictionary, unlocks: Dictionary) -> void:
	artisan_station_definitions = definitions.duplicate(true)
	_ensure_artisan_station_overlay()
	artisan_station_overlay.set_station_data(artisan_station_definitions, states, unlocks, TILE_SIZE)
	artisan_station_overlay.visible = current_room_id == HOME_ID
	if current_room_id == HOME_ID and collision_root != null:
		_build_collisions()

func is_shop_counter_cell(cell: Vector2i) -> bool:
	return current_room_id == SHOP_ID and cell == SHOP_COUNTER_CELL

func is_community_hall_display_cell(cell: Vector2i) -> bool:
	return current_room_id == COMMUNITY_HALL_ID and COMMUNITY_HALL_DISPLAY_CELLS.values().has(cell)

func is_animal_management_cell(cell: Vector2i) -> bool:
	if current_room_id != COOP_ID and current_room_id != BARN_ID:
		return false
	return [
		Vector2i(2, 2), Vector2i(3, 2), Vector2i(8, 2), Vector2i(9, 2),
		Vector2i(1, 5), Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 5),
		Vector2i(6, 5), Vector2i(7, 5), Vector2i(8, 5), Vector2i(10, 5),
	].has(cell)

func is_coop_room() -> bool:
	return current_room_id == COOP_ID

func is_barn_room() -> bool:
	return current_room_id == BARN_ID

func community_hall_bundle_id_for_cell(cell: Vector2i) -> String:
	if current_room_id != COMMUNITY_HALL_ID:
		return ""
	for bundle_id in COMMUNITY_HALL_DISPLAY_CELLS.keys():
		if COMMUNITY_HALL_DISPLAY_CELLS[bundle_id] == cell:
			return str(bundle_id)
	return ""

func set_house_level(next_house_level: int) -> void:
	house_level = clampi(next_house_level, 1, 3)
	if current_room_id == HOME_ID and floor_layer != null:
		_paint_room()
		_build_collisions()

func set_home_decor_item(item_id: String, extra_item_id := "") -> void:
	if current_room_id != HOME_ID or object_layer == null:
		return
	object_layer.set_cell(HOME_DECOR_CELL, SOURCE_ID, TILE_DECOR_FIBER if item_id == "fiber_decor" else TILE_DECOR_EMPTY)
	if house_level >= 2:
		object_layer.set_cell(HOME_DECOR_CELL_2, SOURCE_ID, TILE_DECOR_FIBER if extra_item_id == "fiber_decor" else TILE_DECOR_EMPTY)

func set_aquatic_display_progress(lit_count: int, total_count := 8, display_level := 1) -> void:
	aquatic_display_lit_count = clampi(lit_count, 0, maxi(total_count, 1))
	aquatic_display_total_count = maxi(total_count, 1)
	aquatic_display_level = clampi(display_level, 1, 4)
	queue_redraw()

func set_community_hall_progress(completed_ids: Dictionary) -> void:
	community_hall_completed = completed_ids.duplicate(true)
	if current_room_id == COMMUNITY_HALL_ID and object_layer != null:
		_paint_room()
	queue_redraw()

func set_community_hall_phase_two_progress(completed_ids: Dictionary) -> void:
	community_hall_phase_two_completed = completed_ids.duplicate(true)
	if current_room_id == COMMUNITY_HALL_ID and object_layer != null:
		_paint_room()
	queue_redraw()

func set_community_hall_cave_research_feedback(enabled: bool) -> void:
	community_hall_cave_research_feedback = enabled
	if current_room_id == COMMUNITY_HALL_ID and object_layer != null:
		_paint_room()
	queue_redraw()

func highlight_community_phase_two_goal(goal_id: String, duration := 5.0) -> void:
	community_hall_recent_goal_id = goal_id
	community_hall_recent_flash_time = maxf(duration, 0.1)
	queue_redraw()

func spawn_cell_for_room(room_id: String) -> Vector2i:
	match _normalize_room_id(room_id):
		SHOP_ID:
			return SHOP_SPAWN_CELL
		COMMUNITY_HALL_ID:
			return COMMUNITY_HALL_SPAWN_CELL
		COOP_ID, BARN_ID:
			return HOME_SPAWN_CELL
		_:
			return HOME_SPAWN_CELL

func room_name(language := "zh") -> String:
	if current_room_id == SHOP_ID:
		return "种子商店室内" if language == "zh" else "Seed Shop Interior"
	if current_room_id == COMMUNITY_HALL_ID:
		return "旧会馆" if language == "zh" else "Old Community Hall"
	return "玩家小屋" if language == "zh" else "Farmhouse"

func _normalize_room_id(room_id: String) -> String:
	if room_id == SHOP_ID:
		return SHOP_ID
	if room_id == COMMUNITY_HALL_ID:
		return COMMUNITY_HALL_ID
	if room_id == COOP_ID:
		return COOP_ID
	if room_id == BARN_ID:
		return BARN_ID
	return HOME_ID

func _exit_cell() -> Vector2i:
	match current_room_id:
		SHOP_ID:
			return SHOP_EXIT_CELL
		COMMUNITY_HALL_ID:
			return COMMUNITY_HALL_EXIT_CELL
		COOP_ID, BARN_ID:
			return HOME_EXIT_CELL
		_:
			return HOME_EXIT_CELL

func _paint_room() -> void:
	floor_layer.clear()
	object_layer.clear()
	floor_layer.tile_set = tile_set_resource
	object_layer.tile_set = tile_set_resource
	for y in range(HEIGHT):
		for x in range(WIDTH):
			var cell := Vector2i(x, y)
			var tile := TILE_WALL if y == 0 or x == 0 or x == WIDTH - 1 else TILE_FLOOR
			if y == HEIGHT - 1:
				tile = TILE_WALL
			floor_layer.set_cell(cell, SOURCE_ID, tile)
	floor_layer.set_cell(_exit_cell(), SOURCE_ID, TILE_DOOR)
	match current_room_id:
		HOME_ID:
			_paint_home()
		SHOP_ID:
			_paint_shop()
		COMMUNITY_HALL_ID:
			_paint_community_hall()
		COOP_ID:
			_paint_animal_room(false)
		BARN_ID:
			_paint_animal_room(true)
		_:
			_paint_home()

func _paint_home() -> void:
	for cell in [Vector2i(5, 4), Vector2i(6, 4), Vector2i(5, 5), Vector2i(6, 5)]:
		floor_layer.set_cell(cell, SOURCE_ID, TILE_RUG)
	for cell in [Vector2i(3, 3), Vector2i(4, 3), Vector2i(8, 5)]:
		floor_layer.set_cell(cell, SOURCE_ID, TILE_DIRTY_FLOOR)
	object_layer.set_cell(HOME_BED_CELL, SOURCE_ID, TILE_BED)
	object_layer.set_cell(Vector2i(3, 2), SOURCE_ID, TILE_BED)
	object_layer.set_cell(Vector2i(4, 2), SOURCE_ID, TILE_BEDSIDE_TABLE)
	object_layer.set_cell(Vector2i(4, 3), SOURCE_ID, TILE_BEDSIDE_CLUTTER)
	object_layer.set_cell(Vector2i(2, 1), SOURCE_ID, TILE_WALL_PICTURE)
	object_layer.set_cell(Vector2i(3, 1), SOURCE_ID, TILE_WALL_HANGING)
	object_layer.set_cell(Vector2i(8, 3), SOURCE_ID, TILE_TABLE)
	object_layer.set_cell(Vector2i(7, 3), SOURCE_ID, TILE_DINING_TABLE)
	object_layer.set_cell(HOME_CALENDAR_CELL, SOURCE_ID, TILE_CALENDAR)
	object_layer.set_cell(HOME_TV_CELL, SOURCE_ID, TILE_TV)
	object_layer.set_cell(HOME_CABINET_CELL, SOURCE_ID, TILE_CABINET)
	object_layer.set_cell(HOME_DECOR_CELL, SOURCE_ID, TILE_DECOR_EMPTY)
	object_layer.set_cell(HOME_FISH_TROPHY_CELL, SOURCE_ID, TILE_FISH_TROPHY)
	object_layer.set_cell(Vector2i(1, 5), SOURCE_ID, TILE_AQUARIUM_SHELF)
	object_layer.set_cell(Vector2i(1, 2), SOURCE_ID, TILE_BOOK_STACK)
	object_layer.set_cell(Vector2i(10, 2), SOURCE_ID, TILE_WALL_HOOKS)
	object_layer.set_cell(Vector2i(3, 5), SOURCE_ID, TILE_WATER_PAIL)
	object_layer.set_cell(Vector2i(8, 4), SOURCE_ID, TILE_LEDGER_BOX)
	if house_level >= 2:
		object_layer.set_cell(HOME_DECOR_CELL_2, SOURCE_ID, TILE_DECOR_EMPTY)
		object_layer.set_cell(Vector2i(6, 1), SOURCE_ID, TILE_WALL_PICTURE)
		object_layer.set_cell(Vector2i(7, 1), SOURCE_ID, TILE_WALL_HANGING)
	if house_level >= 3:
		object_layer.set_cell(HOME_KITCHEN_CELL, SOURCE_ID, TILE_KITCHEN)
		object_layer.set_cell(Vector2i(10, 5), SOURCE_ID, TILE_COOKING_SHELF)
		object_layer.set_cell(Vector2i(9, 4), SOURCE_ID, TILE_SEED_SACK_STACK)
		object_layer.set_cell(Vector2i(10, 4), SOURCE_ID, TILE_SHOP_GOODS)

func _paint_shop() -> void:
	for x in range(3, 9):
		object_layer.set_cell(Vector2i(x, 2), SOURCE_ID, TILE_COUNTER)
	object_layer.set_cell(SHOP_COUNTER_CELL, SOURCE_ID, TILE_SHOP_REGISTER)
	for cell in [Vector2i(4, 1), Vector2i(7, 1)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_WALL_HANGING)
	for cell in [Vector2i(4, 3), Vector2i(7, 3)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_SHOP_GOODS)
	for cell in [Vector2i(2, 3), Vector2i(9, 3), Vector2i(2, 5), Vector2i(9, 5), Vector2i(1, 6), Vector2i(10, 6)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_CRATE)
	for cell in [Vector2i(3, 4), Vector2i(8, 4), Vector2i(2, 1), Vector2i(9, 1)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_SHELF)
	for cell in [Vector2i(4, 4), Vector2i(7, 4), Vector2i(5, 5), Vector2i(6, 5)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_SEED_BAG)
	for cell in [Vector2i(1, 4), Vector2i(10, 4), Vector2i(5, 1), Vector2i(6, 1)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_SEED_SACK_STACK)
	for cell in [Vector2i(3, 5), Vector2i(8, 5)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_SHOP_BASKET)
	object_layer.set_cell(Vector2i(6, 3), SOURCE_ID, TILE_LEDGER_BOX)
	for x in range(4, 8):
		floor_layer.set_cell(Vector2i(x, 5), SOURCE_ID, TILE_RUG)
	floor_layer.set_cell(Vector2i(4, 3), SOURCE_ID, TILE_DIRTY_FLOOR)
	floor_layer.set_cell(Vector2i(7, 3), SOURCE_ID, TILE_DIRTY_FLOOR)

func _paint_community_hall() -> void:
	for x in range(2, 10):
		floor_layer.set_cell(Vector2i(x, 4), SOURCE_ID, TILE_RUG)
	for cell in [Vector2i(1, 2), Vector2i(10, 2), Vector2i(2, 6), Vector2i(9, 6)]:
		floor_layer.set_cell(cell, SOURCE_ID, TILE_REPAIRED_FLOOR)
	object_layer.set_cell(Vector2i(1, 1), SOURCE_ID, TILE_REPAIR_PATCH)
	object_layer.set_cell(Vector2i(10, 1), SOURCE_ID, TILE_REPAIR_PATCH)
	object_layer.set_cell(Vector2i(3, 1), SOURCE_ID, TILE_HALL_LAMP)
	object_layer.set_cell(Vector2i(8, 1), SOURCE_ID, TILE_HALL_LAMP)
	object_layer.set_cell(Vector2i(6, 1), SOURCE_ID, TILE_COMMUNITY_BANNER)
	object_layer.set_cell(Vector2i(5, 1), SOURCE_ID, TILE_WALL_HOOKS)
	object_layer.set_cell(Vector2i(4, 1), SOURCE_ID, TILE_WALL_HANGING)
	object_layer.set_cell(Vector2i(7, 1), SOURCE_ID, TILE_HALL_MEMORY_NOTES)
	object_layer.set_cell(Vector2i(1, 6), SOURCE_ID, TILE_CRATE)
	object_layer.set_cell(Vector2i(10, 6), SOURCE_ID, TILE_BOOK_STACK)
	object_layer.set_cell(Vector2i(3, 6), SOURCE_ID, TILE_TOOL_RACK)
	object_layer.set_cell(Vector2i(8, 6), SOURCE_ID, TILE_LEDGER_BOX)
	for cell in COMMUNITY_HALL_DISPLAY_CELLS.values():
		object_layer.set_cell(cell, SOURCE_ID, TILE_TABLE)
		object_layer.set_cell(cell + Vector2i(0, 1), SOURCE_ID, TILE_DISPLAY_PLAQUE)
	if bool(community_hall_completed.get("agriculture", false)):
		object_layer.set_cell(COMMUNITY_HALL_DISPLAY_CELLS["agriculture"], SOURCE_ID, TILE_DECOR_FIBER)
	if bool(community_hall_completed.get("minerals", false)):
		object_layer.set_cell(COMMUNITY_HALL_DISPLAY_CELLS["minerals"], SOURCE_ID, TILE_CRATE)
	if bool(community_hall_completed.get("fish", false)):
		object_layer.set_cell(COMMUNITY_HALL_DISPLAY_CELLS["fish"], SOURCE_ID, TILE_FISH_TROPHY)
	if bool(community_hall_completed.get("animals", false)):
		object_layer.set_cell(COMMUNITY_HALL_DISPLAY_CELLS["animals"], SOURCE_ID, TILE_CABINET)
	if bool(community_hall_completed.get("cooking", false)):
		object_layer.set_cell(COMMUNITY_HALL_DISPLAY_CELLS["cooking"], SOURCE_ID, TILE_KITCHEN)
	if bool(community_hall_completed.get("social", false)):
		object_layer.set_cell(COMMUNITY_HALL_DISPLAY_CELLS["social"], SOURCE_ID, TILE_CALENDAR)
	if bool(community_hall_phase_two_completed.get("greenhouse_exports", false)):
		object_layer.set_cell(Vector2i(2, 3), SOURCE_ID, TILE_GREENHOUSE_MODEL)
	if bool(community_hall_phase_two_completed.get("deep_mine_samples", false)):
		object_layer.set_cell(Vector2i(4, 3), SOURCE_ID, TILE_CRATE)
	if bool(community_hall_phase_two_completed.get("rare_fish_records", false)):
		object_layer.set_cell(Vector2i(6, 3), SOURCE_ID, TILE_FISH_TROPHY)
	if bool(community_hall_phase_two_completed.get("premium_animal_goods", false)):
		object_layer.set_cell(Vector2i(8, 3), SOURCE_ID, TILE_CABINET)
	if community_hall_cave_research_feedback:
		object_layer.set_cell(Vector2i(4, 1), SOURCE_ID, TILE_WALL_HANGING)

func _paint_animal_room(is_barn: bool) -> void:
	for x in range(1, WIDTH - 1):
		if x % 2 == 0:
			floor_layer.set_cell(Vector2i(x, 6), SOURCE_ID, TILE_STRAW_PATCH)
	for cell in [Vector2i(2, 4), Vector2i(4, 6), Vector2i(7, 6), Vector2i(9, 4)]:
		floor_layer.set_cell(cell, SOURCE_ID, TILE_LOOSE_HAY)
	for cell in [Vector2i(2, 2), Vector2i(3, 2), Vector2i(8, 2), Vector2i(9, 2)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_HAY_TROUGH)
	for cell in [Vector2i(1, 5), Vector2i(10, 5)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_FEED_BARREL)
	for cell in [Vector2i(4, 1), Vector2i(7, 1)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_WALL_HOOKS)
	object_layer.set_cell(Vector2i(5, 1), SOURCE_ID, TILE_TOOL_RACK)
	object_layer.set_cell(Vector2i(6, 1), SOURCE_ID, TILE_WALL_HANGING)
	for cell in [Vector2i(5, 5), Vector2i(6, 5)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_WATER_PAIL)
	if is_barn:
		for cell in [Vector2i(3, 5), Vector2i(8, 5)]:
			object_layer.set_cell(cell, SOURCE_ID, TILE_BUCKET_TOOLS)
		for cell in [Vector2i(2, 5), Vector2i(9, 5)]:
			object_layer.set_cell(cell, SOURCE_ID, TILE_SMALL_ANIMAL_BED)
	else:
		for cell in [Vector2i(3, 5), Vector2i(4, 5), Vector2i(7, 5), Vector2i(8, 5)]:
			object_layer.set_cell(cell, SOURCE_ID, TILE_NEST)
		for cell in [Vector2i(2, 5), Vector2i(9, 5)]:
			object_layer.set_cell(cell, SOURCE_ID, TILE_SMALL_ANIMAL_BED)

func _build_collisions() -> void:
	for child in collision_root.get_children():
		child.queue_free()
	var blocked: Array[Vector2i] = []
	for y in range(HEIGHT):
		for x in range(WIDTH):
			if y == 0 or x == 0 or x == WIDTH - 1 or y == HEIGHT - 1:
				var cell := Vector2i(x, y)
				blocked.append(cell)
	if current_room_id == HOME_ID:
		blocked.append_array([HOME_BED_CELL, Vector2i(3, 2), Vector2i(4, 2), Vector2i(4, 3), Vector2i(2, 1), Vector2i(3, 1), Vector2i(7, 3), Vector2i(8, 3), Vector2i(8, 4), Vector2i(1, 2), Vector2i(1, 5), Vector2i(3, 5), Vector2i(10, 2), HOME_CALENDAR_CELL, HOME_TV_CELL, HOME_CABINET_CELL, HOME_DECOR_CELL, HOME_FISH_TROPHY_CELL])
		if house_level >= 2:
			blocked.append_array([HOME_DECOR_CELL_2, Vector2i(6, 1), Vector2i(7, 1)])
		if house_level >= 3:
			blocked.append_array([HOME_KITCHEN_CELL, Vector2i(10, 5), Vector2i(9, 4), Vector2i(10, 4)])
		for definition in artisan_station_definitions.values():
			var raw_cell: Array = (definition as Dictionary).get("cell", [])
			if raw_cell.size() >= 2:
				blocked.append(Vector2i(int(raw_cell[0]), int(raw_cell[1])))
	elif current_room_id == SHOP_ID:
		for x in range(3, 9):
			blocked.append(Vector2i(x, 2))
		blocked.append_array([Vector2i(1, 4), Vector2i(1, 6), Vector2i(2, 1), Vector2i(2, 3), Vector2i(2, 5), Vector2i(3, 4), Vector2i(3, 5), Vector2i(4, 1), Vector2i(4, 3), Vector2i(4, 4), Vector2i(5, 1), Vector2i(5, 5), Vector2i(6, 1), Vector2i(6, 3), Vector2i(6, 5), Vector2i(7, 1), Vector2i(7, 3), Vector2i(7, 4), Vector2i(8, 4), Vector2i(8, 5), Vector2i(9, 1), Vector2i(9, 3), Vector2i(9, 5), Vector2i(10, 4), Vector2i(10, 6)])
	elif current_room_id == COMMUNITY_HALL_ID:
		blocked.append_array([Vector2i(1, 1), Vector2i(1, 6), Vector2i(3, 1), Vector2i(3, 6), Vector2i(4, 1), Vector2i(5, 1), Vector2i(6, 1), Vector2i(7, 1), Vector2i(8, 1), Vector2i(8, 6), Vector2i(10, 1), Vector2i(10, 6)])
		for cell in COMMUNITY_HALL_DISPLAY_CELLS.values():
			blocked.append(cell)
			blocked.append(cell + Vector2i(0, 1))
	elif current_room_id == COOP_ID or current_room_id == BARN_ID:
		blocked.append_array([Vector2i(1, 5), Vector2i(2, 2), Vector2i(2, 5), Vector2i(3, 2), Vector2i(4, 1), Vector2i(5, 1), Vector2i(5, 5), Vector2i(6, 1), Vector2i(6, 5), Vector2i(7, 1), Vector2i(8, 2), Vector2i(9, 2), Vector2i(9, 5), Vector2i(10, 5)])
		if current_room_id == BARN_ID:
			blocked.append_array([Vector2i(3, 5), Vector2i(8, 5)])
		else:
			blocked.append_array([Vector2i(3, 5), Vector2i(4, 5), Vector2i(7, 5), Vector2i(8, 5)])
	for index in range(blocked.size()):
		_add_collision_cell(blocked[index], "InteriorBlock_%d" % index)

func _ensure_artisan_station_overlay() -> void:
	artisan_station_overlay = get_node_or_null("ArtisanStationOverlay") as ArtisanStationOverlay
	if artisan_station_overlay == null:
		artisan_station_overlay = ArtisanStationOverlay.new()
		artisan_station_overlay.name = "ArtisanStationOverlay"
		add_child(artisan_station_overlay)
	artisan_station_overlay.z_index = 12

func _draw_aquatic_display_effect() -> void:
	var origin := Vector2(HOME_FISH_TROPHY_CELL) * TILE_SIZE
	var progress := float(aquatic_display_lit_count) / maxf(float(aquatic_display_total_count), 1.0)
	var water_rect := Rect2(origin + Vector2(7, 7), Vector2(18, 18))
	var pulse := 0.5 + 0.5 * sin(aquatic_display_anim_time * 2.4)
	var level_bonus := float(aquatic_display_level - 1) * 0.08
	if aquatic_display_level >= 2:
		draw_rect(Rect2(origin + Vector2(5, 4), Vector2(22, 3)), Color(0.95, 0.82, 0.34, 0.24 + pulse * 0.12))
	draw_rect(water_rect, Color(0.18, 0.58, 0.82, 0.18 + progress * 0.26 + pulse * 0.08 + level_bonus))
	for index in range(3):
		var y := water_rect.position.y + 5.0 + index * 4.5 + sin(aquatic_display_anim_time * 2.0 + index) * 0.9
		draw_line(Vector2(water_rect.position.x + 2.0, y), Vector2(water_rect.end.x - 2.0, y + sin(aquatic_display_anim_time * 3.0 + index) * 1.2), Color(0.62, 0.92, 1.0, 0.32 + progress * 0.28 + level_bonus), 1.0)
	var bubble_count := mini(aquatic_display_lit_count, 8)
	for index in range(bubble_count):
		var phase := aquatic_display_anim_time * (0.85 + index * 0.07) + index * 1.73
		var local_x := 7.0 + float((index * 5) % 18)
		var local_y := 24.0 - fmod(phase * 8.0, 20.0)
		var radius := 1.2 + float(index % 3) * 0.35
		draw_arc(origin + Vector2(local_x, local_y), radius, 0.0, TAU, 10, Color(0.82, 0.96, 1.0, 0.48 + progress * 0.25), 1.0)
	if aquatic_display_level >= 3 or aquatic_display_lit_count >= aquatic_display_total_count:
		for index in range(4):
			var sparkle := origin + Vector2(6 + index * 19, 5 + sin(aquatic_display_anim_time * 4.0 + index) * 2.0)
			draw_line(sparkle + Vector2(-3, 0), sparkle + Vector2(3, 0), Color(1.0, 0.86, 0.38, 0.72), 1.0)
			draw_line(sparkle + Vector2(0, -3), sparkle + Vector2(0, 3), Color(1.0, 0.86, 0.38, 0.72), 1.0)

func _draw_community_hall_effect() -> void:
	var completed_count := community_hall_completed.size()
	var phase_two_count := community_hall_phase_two_completed.size()
	var pulse := 0.5 + 0.5 * sin(community_hall_anim_time * 2.4)
	if completed_count > 0:
		draw_rect(Rect2(Vector2(2 * TILE_SIZE, 18), Vector2(8 * TILE_SIZE, 5)), Color(1.0, 0.84, 0.36, 0.10 + pulse * 0.08))
	if community_hall_cave_research_feedback:
		_draw_cave_mural_rubbing_feedback()
	for bundle_id in COMMUNITY_HALL_DISPLAY_CELLS.keys():
		var cell: Vector2i = COMMUNITY_HALL_DISPLAY_CELLS[bundle_id]
		var is_lit := bool(community_hall_completed.get(bundle_id, false))
		var center := Vector2(cell) * TILE_SIZE + Vector2(TILE_SIZE, TILE_SIZE) * 0.5
		var color := _community_bundle_color(str(bundle_id))
		if is_lit:
			draw_circle(center + Vector2(0, -11), 7.0 + pulse * 1.8, Color(color.r, color.g, color.b, 0.22))
			draw_circle(center + Vector2(0, -11), 3.2, Color(color.r, color.g, color.b, 0.92))
		else:
			draw_arc(center + Vector2(0, -11), 4.0, 0.0, TAU, 12, Color(0.4, 0.34, 0.28, 0.46), 1.0)
	var phase_two_display_cells := {
		"greenhouse_exports": COMMUNITY_HALL_DISPLAY_CELLS["agriculture"],
		"deep_mine_samples": COMMUNITY_HALL_DISPLAY_CELLS["minerals"],
		"rare_fish_records": COMMUNITY_HALL_DISPLAY_CELLS["fish"],
		"premium_animal_goods": COMMUNITY_HALL_DISPLAY_CELLS["animals"],
	}
	for goal_id in phase_two_display_cells.keys():
		if not bool(community_hall_phase_two_completed.get(goal_id, false)):
			continue
		var base_cell: Vector2i = phase_two_display_cells[goal_id]
		var base_center := Vector2(base_cell) * TILE_SIZE + Vector2(TILE_SIZE, TILE_SIZE) * 0.5
		var color := _community_phase_two_color(str(goal_id))
		draw_circle(base_center + Vector2(0, 8), 5.0 + pulse * 1.4, Color(color.r, color.g, color.b, 0.24))
		draw_circle(base_center + Vector2(0, 8), 2.4, Color(color.r, color.g, color.b, 0.94))
		if community_hall_recent_goal_id == str(goal_id) and community_hall_recent_flash_time > 0.0:
			_draw_community_hall_recent_flash(base_center, color)
	if completed_count >= COMMUNITY_HALL_DISPLAY_CELLS.size():
		for index in range(5):
			var sparkle := Vector2(52 + index * 43, 35 + sin(community_hall_anim_time * 3.0 + index) * 3.0)
			draw_line(sparkle + Vector2(-4, 0), sparkle + Vector2(4, 0), Color(1.0, 0.88, 0.42, 0.82), 1.2)
			draw_line(sparkle + Vector2(0, -4), sparkle + Vector2(0, 4), Color(1.0, 0.88, 0.42, 0.82), 1.2)
	if phase_two_count > 0:
		for index in range(phase_two_count):
			var sparkle := Vector2(72 + index * 56, 118 + sin(community_hall_anim_time * 3.8 + index) * 3.0)
			draw_line(sparkle + Vector2(-3, 0), sparkle + Vector2(3, 0), Color(0.72, 0.94, 1.0, 0.76), 1.1)
			draw_line(sparkle + Vector2(0, -3), sparkle + Vector2(0, 3), Color(0.72, 0.94, 1.0, 0.76), 1.1)

func _draw_cave_mural_rubbing_feedback() -> void:
	var center := Vector2(4 * TILE_SIZE + TILE_SIZE * 0.5, TILE_SIZE + TILE_SIZE * 0.5)
	var paper := Rect2(center + Vector2(-10, -11), Vector2(20, 18))
	var paper_color := Color("d8c38b")
	var edge_color := Color("6c5944")
	draw_rect(paper, Color(0.10, 0.08, 0.06, 0.28))
	draw_rect(paper, paper_color)
	draw_rect(Rect2(paper.position + Vector2(1, 1), paper.size - Vector2(2, 2)), Color("efe0ad"), false, 1.0)
	var line_color := Color("4d8190")
	var stream := PackedVector2Array([
		center + Vector2(-7, -4),
		center + Vector2(-3, -6),
		center + Vector2(0, -3),
		center + Vector2(2, 0),
		center + Vector2(6, 1),
		center + Vector2(7, 5),
	])
	draw_polyline(stream, line_color, 1.4, true)
	draw_line(center + Vector2(-7, 6), center + Vector2(-2, 6), edge_color, 1.0)
	draw_line(center + Vector2(1, 6), center + Vector2(7, 6), edge_color, 1.0)
	var pulse := 0.5 + 0.5 * sin(community_hall_anim_time * 3.0)
	draw_circle(center + Vector2(8, -8), 1.4 + pulse * 0.8, Color(0.45, 0.80, 0.86, 0.62))

func _draw_community_hall_recent_flash(center: Vector2, color: Color) -> void:
	var progress := clampf(community_hall_recent_flash_time / 5.0, 0.0, 1.0)
	var alpha := 0.18 + 0.34 * absf(sin(community_hall_anim_time * 8.0))
	var flash_color := Color(color.r, color.g, color.b, alpha * progress)
	draw_circle(center + Vector2(0, 2), 24.0 + 8.0 * (1.0 - progress), flash_color)
	draw_arc(center + Vector2(0, 2), 27.0 + 9.0 * (1.0 - progress), 0.0, TAU, 40, Color(1.0, 0.94, 0.62, 0.75 * progress), 2.2, true)
	for index in range(6):
		var angle := community_hall_anim_time * 2.8 + float(index) * TAU / 6.0
		var sparkle := center + Vector2(cos(angle), sin(angle)) * (17.0 + 4.0 * sin(community_hall_anim_time * 4.0 + index))
		draw_line(sparkle + Vector2(-4, 0), sparkle + Vector2(4, 0), Color(1.0, 0.92, 0.46, 0.86 * progress), 1.3)
		draw_line(sparkle + Vector2(0, -4), sparkle + Vector2(0, 4), Color(1.0, 0.92, 0.46, 0.86 * progress), 1.3)

func _community_bundle_color(bundle_id: String) -> Color:
	match bundle_id:
		"agriculture":
			return Color("8ed06c")
		"minerals":
			return Color("9db3c7")
		"fish":
			return Color("68c7df")
		"animals":
			return Color("f0d879")
		"cooking":
			return Color("e69b64")
		"social":
			return Color("d98bd8")
		_:
			return Color("f1d86a")

func _community_phase_two_color(goal_id: String) -> Color:
	match goal_id:
		"greenhouse_exports":
			return Color("b8ec77")
		"deep_mine_samples":
			return Color("a7bdd8")
		"rare_fish_records":
			return Color("78e4ff")
		"premium_animal_goods":
			return Color("ffe088")
		_:
			return Color("d8f0ff")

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
	var image := _load_or_generate_atlas_image()
	var texture := ImageTexture.create_from_image(image)
	var source := TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	for y in range(TILE_ATLAS_SIZE.y):
		for x in range(TILE_ATLAS_SIZE.x):
			source.create_tile(Vector2i(x, y))
	tile_set_resource.add_source(source, SOURCE_ID)

func _load_or_generate_atlas_image() -> Image:
	if ResourceLoader.exists(TILE_ATLAS_PATH):
		var texture := load(TILE_ATLAS_PATH) as Texture2D
		if texture != null and texture.get_size() == Vector2(TILE_ATLAS_SIZE * TILE_SIZE):
			return texture.get_image()
	var image := Image.create(TILE_SIZE * TILE_ATLAS_SIZE.x, TILE_SIZE * TILE_ATLAS_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	_paint_atlas_tiles(image)
	return image

func _paint_atlas_tiles(image: Image) -> void:
	_fill_tile(image, TILE_FLOOR, Color("c49a63"))
	_draw_plank_lines(image, TILE_FLOOR, Color("9e784c"))
	_fill_tile(image, TILE_WALL, Color("80604a"))
	_rect_in_tile(image, TILE_WALL, Rect2i(0, 23, 32, 9), Color("5f4636"))
	_fill_tile(image, TILE_RUG, Color("7b5fad"))
	_rect_in_tile(image, TILE_RUG, Rect2i(3, 3, 26, 26), Color("b87972"))
	_fill_tile(image, TILE_DOOR, Color("5a3926"))
	_rect_in_tile(image, TILE_DOOR, Rect2i(8, 4, 16, 26), Color("8b5a34"))
	_fill_tile(image, TILE_BED, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_BED, Rect2i(3, 5, 26, 23), Color("79543a"))
	_rect_in_tile(image, TILE_BED, Rect2i(6, 8, 20, 8), Color("f1e4c2"))
	_rect_in_tile(image, TILE_BED, Rect2i(6, 16, 20, 9), Color("6f95c7"))
	_fill_tile(image, TILE_TABLE, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_TABLE, Rect2i(5, 9, 22, 14), Color("7a4c2a"))
	_rect_in_tile(image, TILE_TABLE, Rect2i(7, 7, 18, 14), Color("b4773e"))
	_fill_tile(image, TILE_COUNTER, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_COUNTER, Rect2i(2, 9, 28, 17), Color("6b3f24"))
	_rect_in_tile(image, TILE_COUNTER, Rect2i(4, 7, 24, 7), Color("c69a54"))
	_fill_tile(image, TILE_CRATE, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_CRATE, Rect2i(5, 7, 22, 21), Color("8e5b2e"))
	_rect_in_tile(image, TILE_CRATE, Rect2i(8, 10, 16, 15), Color("b8793d"))
	_fill_tile(image, TILE_CALENDAR, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_CALENDAR, Rect2i(7, 4, 18, 24), Color("f4ead0"))
	_rect_in_tile(image, TILE_CALENDAR, Rect2i(7, 4, 18, 5), Color("c95b4b"))
	for dot in [Vector2i(11, 13), Vector2i(16, 13), Vector2i(21, 13), Vector2i(11, 18), Vector2i(16, 18), Vector2i(21, 18)]:
		_rect_in_tile(image, TILE_CALENDAR, Rect2i(dot, Vector2i(2, 2)), Color("735542"))
	_fill_tile(image, TILE_TV, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_TV, Rect2i(4, 8, 24, 16), Color("2b2f36"))
	_rect_in_tile(image, TILE_TV, Rect2i(7, 11, 18, 10), Color("7bb8d8"))
	_rect_in_tile(image, TILE_TV, Rect2i(13, 24, 6, 4), Color("4a4f58"))
	_fill_tile(image, TILE_CABINET, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_CABINET, Rect2i(5, 5, 22, 24), Color("704728"))
	_rect_in_tile(image, TILE_CABINET, Rect2i(7, 7, 8, 20), Color("9c6537"))
	_rect_in_tile(image, TILE_CABINET, Rect2i(17, 7, 8, 20), Color("9c6537"))
	_rect_in_tile(image, TILE_CABINET, Rect2i(14, 17, 2, 3), Color("e0bf65"))
	_rect_in_tile(image, TILE_CABINET, Rect2i(17, 17, 2, 3), Color("e0bf65"))
	_fill_tile(image, TILE_DECOR_EMPTY, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_DECOR_EMPTY, Rect2i(9, 23, 14, 4), Color("8c6c4d"))
	_rect_in_tile(image, TILE_DECOR_EMPTY, Rect2i(13, 15, 6, 8), Color("684530"))
	_fill_tile(image, TILE_DECOR_FIBER, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_DECOR_FIBER, Rect2i(9, 23, 14, 4), Color("8c6c4d"))
	_rect_in_tile(image, TILE_DECOR_FIBER, Rect2i(13, 15, 6, 8), Color("684530"))
	_circle_in_tile(image, TILE_DECOR_FIBER, Vector2i(16, 10), 6, Color("6fb05a"))
	_circle_in_tile(image, TILE_DECOR_FIBER, Vector2i(11, 15), 4, Color("82c96b"))
	_circle_in_tile(image, TILE_DECOR_FIBER, Vector2i(21, 15), 4, Color("5b9f4a"))
	_fill_tile(image, TILE_SHELF, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_SHELF, Rect2i(4, 9, 24, 5), Color("8d5a31"))
	_rect_in_tile(image, TILE_SHELF, Rect2i(4, 20, 24, 5), Color("8d5a31"))
	_rect_in_tile(image, TILE_SHELF, Rect2i(8, 5, 4, 16), Color("d7b15b"))
	_rect_in_tile(image, TILE_SHELF, Rect2i(17, 14, 7, 6), Color("77a35f"))
	_fill_tile(image, TILE_KITCHEN, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_KITCHEN, Rect2i(4, 7, 24, 20), Color("5c6468"))
	_rect_in_tile(image, TILE_KITCHEN, Rect2i(7, 10, 18, 4), Color("d7d0b8"))
	_rect_in_tile(image, TILE_KITCHEN, Rect2i(8, 17, 6, 6), Color("2e3336"))
	_rect_in_tile(image, TILE_KITCHEN, Rect2i(18, 17, 6, 6), Color("2e3336"))
	_fill_tile(image, TILE_FISH_TROPHY, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_FISH_TROPHY, Rect2i(4, 4, 24, 24), Color("6e4b2d"))
	_rect_in_tile(image, TILE_FISH_TROPHY, Rect2i(7, 7, 18, 18), Color("1d3d52"))
	_rect_in_tile(image, TILE_FISH_TROPHY, Rect2i(10, 14, 12, 5), Color("d6a34b"))
	_rect_in_tile(image, TILE_FISH_TROPHY, Rect2i(7, 12, 6, 3), Color("d6a34b"))
	_rect_in_tile(image, TILE_FISH_TROPHY, Rect2i(7, 18, 6, 3), Color("d6a34b"))
	_rect_in_tile(image, TILE_FISH_TROPHY, Rect2i(22, 15, 4, 2), Color("f0d879"))
	_paint_bedside_table_tile(image, TILE_BEDSIDE_TABLE)
	_paint_dining_table_tile(image, TILE_DINING_TABLE)
	_paint_aquarium_shelf_tile(image, TILE_AQUARIUM_SHELF)
	_paint_seed_bag_tile(image, TILE_SEED_BAG)
	_paint_shop_register_tile(image, TILE_SHOP_REGISTER)
	_paint_shop_basket_tile(image, TILE_SHOP_BASKET)
	_paint_hall_lamp_tile(image, TILE_HALL_LAMP)
	_paint_repair_patch_tile(image, TILE_REPAIR_PATCH)
	_paint_display_plaque_tile(image, TILE_DISPLAY_PLAQUE)
	_paint_hay_trough_tile(image, TILE_HAY_TROUGH)
	_paint_nest_tile(image, TILE_NEST)
	_paint_bucket_tools_tile(image, TILE_BUCKET_TOOLS)
	_paint_wall_picture_tile(image, TILE_WALL_PICTURE)
	_paint_cooking_shelf_tile(image, TILE_COOKING_SHELF)
	_paint_greenhouse_model_tile(image, TILE_GREENHOUSE_MODEL)
	_paint_community_banner_tile(image, TILE_COMMUNITY_BANNER)
	_paint_book_stack_tile(image, TILE_BOOK_STACK)
	_paint_water_pail_tile(image, TILE_WATER_PAIL)
	_paint_dirty_floor_tile(image, TILE_DIRTY_FLOOR)
	_paint_seed_sack_stack_tile(image, TILE_SEED_SACK_STACK)
	_paint_wall_hooks_tile(image, TILE_WALL_HOOKS)
	_paint_feed_barrel_tile(image, TILE_FEED_BARREL)
	_paint_straw_patch_tile(image, TILE_STRAW_PATCH)
	_paint_repaired_floor_tile(image, TILE_REPAIRED_FLOOR)
	_paint_bedside_clutter_tile(image, TILE_BEDSIDE_CLUTTER)
	_paint_shop_goods_tile(image, TILE_SHOP_GOODS)
	_paint_wall_hanging_tile(image, TILE_WALL_HANGING)
	_paint_tool_rack_tile(image, TILE_TOOL_RACK)
	_paint_loose_hay_tile(image, TILE_LOOSE_HAY)
	_paint_small_animal_bed_tile(image, TILE_SMALL_ANIMAL_BED)
	_paint_ledger_box_tile(image, TILE_LEDGER_BOX)
	_paint_hall_memory_notes_tile(image, TILE_HALL_MEMORY_NOTES)

func _paint_bedside_table_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(8, 12, 16, 14), Color("7a4c2a"))
	_rect_in_tile(image, tile, Rect2i(10, 9, 12, 6), Color("b4773e"))
	_rect_in_tile(image, tile, Rect2i(13, 14, 6, 3), Color("e0bf65"))
	_circle_in_tile(image, tile, Vector2i(21, 7), 3, Color("f2d879"))
	_rect_in_tile(image, tile, Rect2i(20, 9, 2, 4), Color("7a4c2a"))

func _paint_dining_table_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 10, 24, 14), Color("6b3f24"))
	_rect_in_tile(image, tile, Rect2i(6, 7, 20, 13), Color("b4773e"))
	_rect_in_tile(image, tile, Rect2i(10, 10, 6, 4), Color("f4ead0"))
	_rect_in_tile(image, tile, Rect2i(17, 12, 5, 3), Color("8ed06c"))
	_rect_in_tile(image, tile, Rect2i(8, 23, 3, 5), Color("5a3926"))
	_rect_in_tile(image, tile, Rect2i(21, 23, 3, 5), Color("5a3926"))

func _paint_aquarium_shelf_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 4, 24, 22), Color("6e4b2d"))
	_rect_in_tile(image, tile, Rect2i(7, 7, 18, 14), Color("245f76"))
	_rect_in_tile(image, tile, Rect2i(8, 17, 16, 3), Color("c9a66b"))
	_rect_in_tile(image, tile, Rect2i(10, 11, 8, 3), Color("f0d879"))
	_rect_in_tile(image, tile, Rect2i(17, 10, 4, 2), Color("f0d879"))
	_circle_in_tile(image, tile, Vector2i(21, 9), 1, Color("d8f8ff"))
	_circle_in_tile(image, tile, Vector2i(13, 8), 1, Color("d8f8ff"))
	_rect_in_tile(image, tile, Rect2i(6, 25, 20, 3), Color("5a3926"))

func _paint_seed_bag_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(9, 9, 14, 18), Color("c9a66b"))
	_rect_in_tile(image, tile, Rect2i(11, 6, 10, 5), Color("9a673c"))
	_rect_in_tile(image, tile, Rect2i(12, 15, 8, 5), Color("8ed06c"))
	_circle_in_tile(image, tile, Vector2i(16, 17), 2, Color("f1d86a"))
	_draw_line_in_tile(image, tile, Vector2i(10, 11), Vector2i(22, 25), Color("8b6a3d"))

func _paint_shop_register_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(2, 9, 28, 17), Color("6b3f24"))
	_rect_in_tile(image, tile, Rect2i(4, 7, 24, 7), Color("c69a54"))
	_rect_in_tile(image, tile, Rect2i(12, 5, 10, 8), Color("5c6468"))
	_rect_in_tile(image, tile, Rect2i(14, 7, 6, 3), Color("9ed6e8"))
	_circle_in_tile(image, tile, Vector2i(24, 10), 2, Color("e0bf65"))

func _paint_shop_basket_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(7, 14, 18, 11), Color("8e5b2e"))
	_rect_in_tile(image, tile, Rect2i(9, 16, 14, 7), Color("b8793d"))
	_draw_line_in_tile(image, tile, Vector2i(10, 14), Vector2i(14, 9), Color("6b3f24"))
	_draw_line_in_tile(image, tile, Vector2i(22, 14), Vector2i(18, 9), Color("6b3f24"))
	_circle_in_tile(image, tile, Vector2i(13, 13), 2, Color("8ed06c"))
	_circle_in_tile(image, tile, Vector2i(18, 12), 2, Color("d95b48"))

func _paint_hall_lamp_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(15, 4, 2, 18), Color("5f4636"))
	_rect_in_tile(image, tile, Rect2i(12, 20, 8, 4), Color("5f4636"))
	_circle_in_tile(image, tile, Vector2i(16, 9), 6, Color("f1d86a"))
	_circle_in_tile(image, tile, Vector2i(16, 9), 3, Color("fff1a3"))

func _paint_repair_patch_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 8, 22, 5), Color("9a673c"))
	_rect_in_tile(image, tile, Rect2i(4, 17, 24, 5), Color("7a4c2a"))
	_rect_in_tile(image, tile, Rect2i(9, 6, 3, 19), Color("5f4636"))
	_rect_in_tile(image, tile, Rect2i(21, 6, 3, 19), Color("5f4636"))
	_circle_in_tile(image, tile, Vector2i(10, 11), 1, Color("d3b780"))
	_circle_in_tile(image, tile, Vector2i(23, 20), 1, Color("d3b780"))

func _paint_display_plaque_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(8, 11, 16, 13), Color("6e4b2d"))
	_rect_in_tile(image, tile, Rect2i(10, 13, 12, 8), Color("d3b780"))
	_rect_in_tile(image, tile, Rect2i(12, 15, 8, 1), Color("735542"))
	_rect_in_tile(image, tile, Rect2i(12, 18, 8, 1), Color("735542"))

func _paint_hay_trough_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 16, 24, 9), Color("704728"))
	_rect_in_tile(image, tile, Rect2i(6, 13, 20, 6), Color("d7b15b"))
	for x in [8, 12, 16, 20, 24]:
		_draw_line_in_tile(image, tile, Vector2i(x, 12), Vector2i(x - 3, 21), Color("f1d86a"))

func _paint_nest_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_circle_in_tile(image, tile, Vector2i(16, 19), 10, Color("8e5b2e"))
	_circle_in_tile(image, tile, Vector2i(16, 17), 7, Color("d7b15b"))
	_circle_in_tile(image, tile, Vector2i(13, 16), 3, Color("f4ead0"))
	_circle_in_tile(image, tile, Vector2i(19, 17), 3, Color("f4ead0"))

func _paint_bucket_tools_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(8, 14, 11, 12), Color("5c6468"))
	_rect_in_tile(image, tile, Rect2i(7, 12, 13, 4), Color("8d9aa0"))
	_draw_line_in_tile(image, tile, Vector2i(24, 5), Vector2i(18, 25), Color("704728"))
	_draw_line_in_tile(image, tile, Vector2i(25, 5), Vector2i(27, 24), Color("704728"))
	_rect_in_tile(image, tile, Rect2i(22, 4, 6, 3), Color("d7b15b"))
	_rect_in_tile(image, tile, Rect2i(25, 23, 5, 3), Color("5c6468"))

func _paint_wall_picture_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 5, 22, 18), Color("6e4b2d"))
	_rect_in_tile(image, tile, Rect2i(8, 8, 16, 12), Color("8ed06c"))
	_rect_in_tile(image, tile, Rect2i(8, 15, 16, 5), Color("5f9ad0"))
	_rect_in_tile(image, tile, Rect2i(12, 11, 8, 5), Color("f1d86a"))

func _paint_cooking_shelf_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 8, 24, 4), Color("8d5a31"))
	_rect_in_tile(image, tile, Rect2i(4, 20, 24, 4), Color("8d5a31"))
	_rect_in_tile(image, tile, Rect2i(7, 11, 5, 8), Color("f4ead0"))
	_rect_in_tile(image, tile, Rect2i(15, 10, 4, 9), Color("c95b4b"))
	_rect_in_tile(image, tile, Rect2i(22, 13, 4, 6), Color("7bb8d8"))

func _paint_greenhouse_model_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(6, 12, 20, 13), Color("6fa755"))
	_draw_line_in_tile(image, tile, Vector2i(6, 12), Vector2i(16, 5), Color("d8f8ff"))
	_draw_line_in_tile(image, tile, Vector2i(26, 12), Vector2i(16, 5), Color("d8f8ff"))
	_rect_in_tile(image, tile, Rect2i(8, 13, 16, 10), Color("9ed6e8"))
	_circle_in_tile(image, tile, Vector2i(13, 20), 3, Color("f1d86a"))
	_circle_in_tile(image, tile, Vector2i(19, 19), 3, Color("8ed06c"))

func _paint_community_banner_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 5, 22, 18), Color("7b5fad"))
	_rect_in_tile(image, tile, Rect2i(7, 7, 18, 4), Color("d3b780"))
	_triangle_in_tile(image, tile, Vector2i(5, 23), Vector2i(12, 23), Vector2i(8, 28), Color("7b5fad"))
	_triangle_in_tile(image, tile, Vector2i(20, 23), Vector2i(27, 23), Vector2i(24, 28), Color("7b5fad"))
	_circle_in_tile(image, tile, Vector2i(16, 16), 4, Color("f1d86a"))

func _paint_book_stack_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	var book_colors: Array[Color] = [Color("7b5fad"), Color("c95b4b"), Color("5f9ad0"), Color("d7b15b")]
	for index in range(4):
		var y := 18 - index * 4
		var color: Color = book_colors[index]
		_rect_in_tile(image, tile, Rect2i(7 + index % 2, y, 18, 4), color)
		_rect_in_tile(image, tile, Rect2i(9, y + 1, 3, 1), Color("f4ead0"))
	_rect_in_tile(image, tile, Rect2i(6, 23, 20, 3), Color("6e4b2d"))

func _paint_water_pail_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(9, 13, 14, 12), Color("5c6468"))
	_rect_in_tile(image, tile, Rect2i(8, 11, 16, 4), Color("8d9aa0"))
	_rect_in_tile(image, tile, Rect2i(11, 15, 10, 4), Color("7bb8d8"))
	_draw_line_in_tile(image, tile, Vector2i(10, 12), Vector2i(16, 7), Color("d7d0b8"))
	_draw_line_in_tile(image, tile, Vector2i(22, 12), Vector2i(16, 7), Color("d7d0b8"))

func _paint_dirty_floor_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("c49a63"))
	_draw_plank_lines(image, tile, Color("9e784c"))
	for patch in [Rect2i(5, 8, 8, 3), Rect2i(18, 13, 9, 4), Rect2i(9, 23, 15, 2)]:
		_rect_in_tile(image, tile, patch, Color("8b6a3d"))

func _paint_seed_sack_stack_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	for rect in [Rect2i(5, 17, 12, 10), Rect2i(15, 14, 12, 13), Rect2i(9, 8, 13, 11)]:
		_rect_in_tile(image, tile, rect, Color("c9a66b"))
		_rect_in_tile(image, tile, Rect2i(rect.position + Vector2i(2, 2), Vector2i(rect.size.x - 4, 3)), Color("8ed06c"))
		_draw_line_in_tile(image, tile, rect.position + Vector2i(1, 2), rect.position + rect.size - Vector2i(2, 2), Color("8b6a3d"))

func _paint_wall_hooks_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 8, 24, 4), Color("7a4c2a"))
	for x in [8, 16, 24]:
		_rect_in_tile(image, tile, Rect2i(x, 12, 2, 8), Color("5c6468"))
		_rect_in_tile(image, tile, Rect2i(x - 1, 19, 4, 2), Color("d7d0b8"))
	_draw_line_in_tile(image, tile, Vector2i(9, 13), Vector2i(5, 25), Color("704728"))
	_draw_line_in_tile(image, tile, Vector2i(17, 13), Vector2i(20, 25), Color("704728"))

func _paint_feed_barrel_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(8, 9, 16, 18), Color("704728"))
	_rect_in_tile(image, tile, Rect2i(7, 11, 18, 3), Color("b4773e"))
	_rect_in_tile(image, tile, Rect2i(7, 22, 18, 3), Color("b4773e"))
	_rect_in_tile(image, tile, Rect2i(10, 6, 12, 5), Color("d7b15b"))
	for x in [12, 17, 21]:
		_draw_line_in_tile(image, tile, Vector2i(x, 7), Vector2i(x - 3, 17), Color("f1d86a"))

func _paint_straw_patch_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("c49a63"))
	_draw_plank_lines(image, tile, Color("9e784c"))
	for blade in [Vector2i(5, 18), Vector2i(9, 23), Vector2i(15, 16), Vector2i(20, 24), Vector2i(26, 19)]:
		_draw_line_in_tile(image, tile, blade, blade + Vector2i(7, 2), Color("d7b15b"))
		_draw_line_in_tile(image, tile, blade + Vector2i(1, 2), blade + Vector2i(8, 4), Color("f1d86a"))

func _paint_repaired_floor_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("b88954"))
	_draw_plank_lines(image, tile, Color("8d6844"))
	_rect_in_tile(image, tile, Rect2i(0, 14, 32, 4), Color("d0a56b"))
	for x in [6, 17, 27]:
		_circle_in_tile(image, tile, Vector2i(x, 16), 1, Color("735542"))

func _paint_bedside_clutter_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 22, 21, 4), Color("6e4b2d", 0.75))
	_rect_in_tile(image, tile, Rect2i(8, 16, 8, 7), Color("f4ead0"))
	_rect_in_tile(image, tile, Rect2i(10, 18, 10, 2), Color("7b5fad"))
	_rect_in_tile(image, tile, Rect2i(18, 13, 5, 11), Color("5f9ad0"))
	_circle_in_tile(image, tile, Vector2i(22, 11), 2, Color("d8f8ff"))
	_rect_in_tile(image, tile, Rect2i(6, 11, 5, 10), Color("c95b4b"))
	_rect_in_tile(image, tile, Rect2i(7, 9, 3, 3), Color("f1d86a"))

func _paint_shop_goods_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 21, 24, 4), Color("6e4b2d"))
	for index in range(3):
		var x := 6 + index * 7
		_rect_in_tile(image, tile, Rect2i(x, 12, 5, 9), Color("c9a66b"))
		_rect_in_tile(image, tile, Rect2i(x + 1, 14, 3, 3), Color("8ed06c" if index != 1 else "f1d86a"))
	_circle_in_tile(image, tile, Vector2i(22, 16), 3, Color("d95b48"))
	_circle_in_tile(image, tile, Vector2i(25, 18), 2, Color("8ed06c"))

func _paint_wall_hanging_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 6, 22, 3), Color("704728"))
	_draw_line_in_tile(image, tile, Vector2i(10, 9), Vector2i(8, 22), Color("d7b15b"))
	_draw_line_in_tile(image, tile, Vector2i(16, 9), Vector2i(16, 24), Color("7bb8d8"))
	_draw_line_in_tile(image, tile, Vector2i(22, 9), Vector2i(25, 21), Color("c95b4b"))
	_rect_in_tile(image, tile, Rect2i(7, 21, 5, 3), Color("d7b15b"))
	_rect_in_tile(image, tile, Rect2i(14, 23, 5, 3), Color("7bb8d8"))
	_rect_in_tile(image, tile, Rect2i(23, 20, 4, 3), Color("c95b4b"))

func _paint_tool_rack_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 7, 24, 4), Color("704728"))
	for x in [8, 16, 24]:
		_rect_in_tile(image, tile, Rect2i(x, 11, 2, 3), Color("5c6468"))
	_draw_line_in_tile(image, tile, Vector2i(8, 13), Vector2i(6, 27), Color("8b5a34"))
	_rect_in_tile(image, tile, Rect2i(4, 24, 6, 3), Color("8d9aa0"))
	_draw_line_in_tile(image, tile, Vector2i(16, 13), Vector2i(16, 27), Color("8b5a34"))
	_rect_in_tile(image, tile, Rect2i(13, 24, 7, 3), Color("5c6468"))
	_draw_line_in_tile(image, tile, Vector2i(24, 13), Vector2i(27, 26), Color("8b5a34"))
	_rect_in_tile(image, tile, Rect2i(25, 24, 5, 3), Color("d7b15b"))

func _paint_loose_hay_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("c49a63"))
	_draw_plank_lines(image, tile, Color("9e784c"))
	for blade in [Vector2i(3, 18), Vector2i(6, 22), Vector2i(12, 16), Vector2i(18, 23), Vector2i(23, 17), Vector2i(26, 22)]:
		_draw_line_in_tile(image, tile, blade, blade + Vector2i(6, 2), Color("d7b15b"))
		_draw_line_in_tile(image, tile, blade + Vector2i(1, 2), blade + Vector2i(7, 4), Color("f1d86a"))
	for seed in [Vector2i(8, 13), Vector2i(20, 14), Vector2i(15, 25)]:
		_circle_in_tile(image, tile, seed, 1, Color("8b6a3d"))

func _paint_small_animal_bed_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 18, 22, 8), Color("704728"))
	_rect_in_tile(image, tile, Rect2i(7, 14, 18, 9), Color("d7b15b"))
	for x in [8, 13, 18, 23]:
		_draw_line_in_tile(image, tile, Vector2i(x, 14), Vector2i(x - 2, 23), Color("f1d86a"))
	_circle_in_tile(image, tile, Vector2i(14, 17), 2, Color("f4ead0"))

func _paint_ledger_box_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(6, 16, 20, 10), Color("8e5b2e"))
	_rect_in_tile(image, tile, Rect2i(8, 13, 16, 6), Color("b8793d"))
	_rect_in_tile(image, tile, Rect2i(10, 9, 13, 8), Color("f4ead0"))
	_rect_in_tile(image, tile, Rect2i(12, 11, 8, 1), Color("735542"))
	_rect_in_tile(image, tile, Rect2i(12, 14, 7, 1), Color("735542"))
	_rect_in_tile(image, tile, Rect2i(20, 10, 3, 5), Color("c95b4b"))

func _paint_hall_memory_notes_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 5, 22, 20), Color("7a4c2a"))
	for rect in [Rect2i(8, 8, 7, 6), Rect2i(17, 9, 6, 7), Rect2i(10, 17, 12, 5)]:
		_rect_in_tile(image, tile, rect, Color("f4ead0"))
		_rect_in_tile(image, tile, Rect2i(rect.position + Vector2i(2, 2), Vector2i(rect.size.x - 3, 1)), Color("735542"))
	_circle_in_tile(image, tile, Vector2i(16, 7), 1, Color("f1d86a"))

func _fill_tile(image: Image, tile: Vector2i, color: Color) -> void:
	image.fill_rect(Rect2i(tile * TILE_SIZE, Vector2i(TILE_SIZE, TILE_SIZE)), color)

func _rect_in_tile(image: Image, tile: Vector2i, rect: Rect2i, color: Color) -> void:
	image.fill_rect(Rect2i(tile * TILE_SIZE + rect.position, rect.size), color)

func _circle_in_tile(image: Image, tile: Vector2i, center: Vector2i, radius: int, color: Color) -> void:
	var origin := tile * TILE_SIZE
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			if x < 0 or x >= TILE_SIZE or y < 0 or y >= TILE_SIZE:
				continue
			if Vector2i(x, y).distance_squared_to(center) <= radius * radius:
				image.set_pixel(origin.x + x, origin.y + y, color)

func _draw_line_in_tile(image: Image, tile: Vector2i, from_point: Vector2i, to_point: Vector2i, color: Color) -> void:
	var delta := to_point - from_point
	var steps := maxi(absi(delta.x), absi(delta.y))
	if steps <= 0:
		_set_pixel_in_tile(image, tile, from_point, color)
		return
	for index in range(steps + 1):
		var t := float(index) / float(steps)
		var point := Vector2i(roundi(lerpf(float(from_point.x), float(to_point.x), t)), roundi(lerpf(float(from_point.y), float(to_point.y), t)))
		_set_pixel_in_tile(image, tile, point, color)

func _triangle_in_tile(image: Image, tile: Vector2i, a: Vector2i, b: Vector2i, c: Vector2i, color: Color) -> void:
	var min_x := mini(a.x, mini(b.x, c.x))
	var max_x := maxi(a.x, maxi(b.x, c.x))
	var min_y := mini(a.y, mini(b.y, c.y))
	var max_y := maxi(a.y, maxi(b.y, c.y))
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var point := Vector2(x + 0.5, y + 0.5)
			if _point_in_triangle(point, Vector2(a), Vector2(b), Vector2(c)):
				_set_pixel_in_tile(image, tile, Vector2i(x, y), color)

func _point_in_triangle(point: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var area := absf((b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y))
	var area_1 := absf((a.x - point.x) * (b.y - point.y) - (b.x - point.x) * (a.y - point.y))
	var area_2 := absf((b.x - point.x) * (c.y - point.y) - (c.x - point.x) * (b.y - point.y))
	var area_3 := absf((c.x - point.x) * (a.y - point.y) - (a.x - point.x) * (c.y - point.y))
	return absf(area - (area_1 + area_2 + area_3)) <= 0.5

func _set_pixel_in_tile(image: Image, tile: Vector2i, point: Vector2i, color: Color) -> void:
	if point.x < 0 or point.x >= TILE_SIZE or point.y < 0 or point.y >= TILE_SIZE:
		return
	var origin := tile * TILE_SIZE
	image.set_pixel(origin.x + point.x, origin.y + point.y, color)

func _draw_plank_lines(image: Image, tile: Vector2i, color: Color) -> void:
	for y in [8, 16, 24]:
		_rect_in_tile(image, tile, Rect2i(0, y, 32, 1), color)
	for x in [10, 22]:
		_rect_in_tile(image, tile, Rect2i(x, 0, 1, 32), color)
