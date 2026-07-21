class_name MineLightingOverlay
extends Node2D

# 矿洞照明遮罩：未探索区域最暗，已探索远处半暗，玩家周围保持清晰。
const UNEXPLORED_COLOR := Color(0.0, 0.0, 0.0, 0.78)
const EXPLORED_DIM_COLOR := Color(0.0, 0.0, 0.0, 0.42)
const EDGE_DIM_COLOR := Color(0.0, 0.0, 0.0, 0.24)

var tile_size := 32
var room_size := Vector2i(18, 12)
var explored_cells: Dictionary = {}
var player_cell := Vector2i.ZERO
var vision_radius := 2.6

func set_lighting_data(next_explored_cells: Dictionary, next_player_cell: Vector2i, next_tile_size: int, next_room_size: Vector2i) -> void:
	# 主场景每次更新迷雾时传入最新玩家格子和已探索格子。
	explored_cells = next_explored_cells.duplicate(true)
	player_cell = next_player_cell
	tile_size = maxi(next_tile_size, 1)
	room_size = next_room_size
	queue_redraw()

func clear_lighting() -> void:
	# 离开矿洞时清空遮罩数据，避免回到农场后残留暗层。
	explored_cells.clear()
	queue_redraw()

func _draw() -> void:
	if not visible:
		return
	for y in range(room_size.y):
		for x in range(room_size.x):
			var cell := Vector2i(x, y)
			_draw_cell_overlay(cell)

func _draw_cell_overlay(cell: Vector2i) -> void:
	var rect := Rect2(Vector2(cell) * tile_size, Vector2(tile_size, tile_size))
	if not _is_explored(cell):
		draw_rect(rect, UNEXPLORED_COLOR)
		return
	var distance := Vector2(cell - player_cell).length()
	if distance <= vision_radius - 0.8:
		return
	if distance <= vision_radius:
		var fade_ratio := clampf((distance - (vision_radius - 0.8)) / 0.8, 0.0, 1.0)
		draw_rect(rect, EDGE_DIM_COLOR.lerp(EXPLORED_DIM_COLOR, fade_ratio))
		return
	draw_rect(rect, EXPLORED_DIM_COLOR)

func _is_explored(cell: Vector2i) -> bool:
	return explored_cells.has("%d,%d" % [cell.x, cell.y])
