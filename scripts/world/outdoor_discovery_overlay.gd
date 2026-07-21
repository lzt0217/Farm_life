class_name OutdoorDiscoveryOverlay
extends Node2D

var map: Node
var time := 0.0

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	if map == null or not map.visible:
		return
	if map.map_id == map.MAP_FOREST:
		_draw_old_bridge()
		_draw_hidden_grove()
		if map.is_rare_visitor_active():
			_draw_cartographer(map.FOREST_RARE_VISITOR_CELL)
		if map.is_weather_discovery_active():
			_draw_stormfall(map.FOREST_WEATHER_EVENT_CELL)
	elif map.is_weather_discovery_active():
		_draw_storm_cache(map.BEACH_WEATHER_EVENT_CELL)

func _draw_hidden_grove() -> void:
	if not map.is_hidden_grove_unlocked():
		_draw_fallen_log(map.FOREST_HIDDEN_GROVE_GATE_CELL)
	_draw_chest(map.FOREST_HIDDEN_GROVE_CHEST_CELL, map.is_hidden_grove_chest_claimed())
	_draw_cave_mouth(map.FOREST_GROVE_CAVE_ENTRANCE_CELL, map.is_hidden_grove_unlocked())

func _draw_old_bridge() -> void:
	var repaired: bool = bool(map.is_old_bridge_repaired())
	var start := Vector2(map.FOREST_BRIDGE_CELL * map.TILE_SIZE) + Vector2(-4 * map.TILE_SIZE, 0)
	for index in range(7):
		if not repaired and [3, 4].has(index):
			continue
		var origin := start + Vector2(index * map.TILE_SIZE, 0)
		draw_rect(Rect2(origin + Vector2(0, 11), Vector2(32, 13)), Color("3d291b"))
		draw_rect(Rect2(origin + Vector2(1, 9 + (index % 2)), Vector2(30, 11)), Color("a06a3c" if repaired else "765035"))
		draw_line(origin + Vector2(3, 12), origin + Vector2(27, 12), Color("c68d55", 0.55), 1.0)
	if not repaired:
		var gap := start + Vector2(3 * map.TILE_SIZE, 0)
		draw_line(gap + Vector2(3, 24), gap + Vector2(27, 8), Color("6b452b"), 5.0)
		draw_line(gap + Vector2(35, 9), gap + Vector2(58, 25), Color("6b452b"), 5.0)
	_draw_repair_post(map.FOREST_BRIDGE_REPAIR_CELL, repaired)
	_draw_cave_mouth(map.FOREST_BRIDGE_CAVE_ENTRANCE_CELL, repaired)

func _draw_repair_post(cell: Vector2i, repaired: bool) -> void:
	var origin := Vector2(cell * map.TILE_SIZE)
	draw_rect(Rect2(origin + Vector2(14, 9), Vector2(4, 20)), Color("573b26"))
	draw_rect(Rect2(origin + Vector2(5, 7), Vector2(22, 11)), Color("8d6339"))
	if repaired:
		draw_line(origin + Vector2(10, 12), origin + Vector2(14, 16), Color("d8efc4"), 2.0)
		draw_line(origin + Vector2(14, 16), origin + Vector2(22, 9), Color("d8efc4"), 2.0)
	else:
		draw_line(origin + Vector2(10, 11), origin + Vector2(22, 15), Color("e8d5a6"), 1.4)

func _draw_cave_mouth(cell: Vector2i, accessible: bool) -> void:
	var origin := Vector2(cell * map.TILE_SIZE)
	draw_circle(origin + Vector2(16, 20), 17.0, Color("303836"))
	draw_rect(Rect2(origin + Vector2(3, 19), Vector2(26, 12)), Color("3c4441"))
	draw_circle(origin + Vector2(16, 21), 10.0, Color("111817"))
	if accessible:
		_draw_glint(origin + Vector2(23, 8), Color("a9eee0"))
	else:
		for x in [9, 15, 21]:
			draw_line(origin + Vector2(x, 13), origin + Vector2(x + 3, 29), Color("566b43"), 2.0)

func _draw_fallen_log(cell: Vector2i) -> void:
	var origin := Vector2(cell * map.TILE_SIZE)
	draw_rect(Rect2(origin + Vector2(-8, 11), Vector2(48, 15)), Color("3b2719"))
	draw_rect(Rect2(origin + Vector2(-7, 8), Vector2(46, 13)), Color("805333"))
	draw_line(origin + Vector2(-2, 10), origin + Vector2(35, 20), Color("b47a49"), 2.0)
	for offset in [Vector2(1, 7), Vector2(24, 20), Vector2(38, 9)]:
		draw_line(origin + offset, origin + offset + Vector2(5, -8), Color("335e32"), 2.0)

func _draw_chest(cell: Vector2i, claimed: bool) -> void:
	var origin := Vector2(cell * map.TILE_SIZE)
	var base := Color("5b3a24") if claimed else Color("8f5a2d")
	draw_rect(Rect2(origin + Vector2(5, 14), Vector2(22, 13)), Color("35241b"))
	draw_rect(Rect2(origin + Vector2(6, 10 if not claimed else 15), Vector2(20, 12)), base)
	if not claimed:
		draw_rect(Rect2(origin + Vector2(6, 8), Vector2(20, 6)), Color("c58b43"))
		draw_rect(Rect2(origin + Vector2(14, 12), Vector2(4, 10)), Color("f0cd62"))
		_draw_glint(origin + Vector2(25, 6), Color("fff3a6"))

func _draw_stormfall(cell: Vector2i) -> void:
	var origin := Vector2(cell * map.TILE_SIZE)
	draw_line(origin + Vector2(2, 23), origin + Vector2(29, 8), Color("563820"), 7.0)
	draw_line(origin + Vector2(10, 17), origin + Vector2(5, 8), Color("406b38"), 3.0)
	draw_line(origin + Vector2(21, 13), origin + Vector2(29, 3), Color("406b38"), 3.0)
	_draw_glint(origin + Vector2(18, 8), Color("d8ffd1"))

func _draw_storm_cache(cell: Vector2i) -> void:
	var origin := Vector2(cell * map.TILE_SIZE)
	draw_rect(Rect2(origin + Vector2(6, 13), Vector2(21, 13)), Color("57402b"))
	draw_rect(Rect2(origin + Vector2(8, 10), Vector2(17, 6)), Color("9a7447"))
	draw_line(origin + Vector2(5, 25), origin + Vector2(28, 11), Color("d8bf84", 0.65), 2.0)
	_draw_glint(origin + Vector2(25, 8), Color("d7f8ff"))

func _draw_cartographer(cell: Vector2i) -> void:
	var origin := Vector2(cell * map.TILE_SIZE)
	_draw_ellipse(origin + Vector2(16, 29), 11.0, 4.0, Color(0.08, 0.12, 0.10, 0.25))
	draw_rect(Rect2(origin + Vector2(10, 13), Vector2(12, 15)), Color("546b74"))
	draw_circle(origin + Vector2(16, 9), 6.0, Color("c98e66"))
	draw_rect(Rect2(origin + Vector2(8, 3), Vector2(16, 5)), Color("8a5d35"))
	draw_rect(Rect2(origin + Vector2(5, 7), Vector2(22, 3)), Color("70502f"))
	draw_line(origin + Vector2(23, 15), origin + Vector2(29, 29), Color("d5c28a"), 2.0)
	_draw_glint(origin + Vector2(27, 5), Color("dff5ff"))

func _draw_glint(center: Vector2, color: Color) -> void:
	var pulse := 0.55 + sin(time * 3.0) * 0.25
	draw_line(center + Vector2(-4, 0), center + Vector2(4, 0), Color(color.r, color.g, color.b, pulse), 1.4)
	draw_line(center + Vector2(0, -4), center + Vector2(0, 4), Color(color.r, color.g, color.b, pulse), 1.4)

func _draw_ellipse(center: Vector2, radius_x: float, radius_y: float, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(16):
		var angle := TAU * float(index) / 16.0
		points.append(center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
	draw_colored_polygon(points, color)
