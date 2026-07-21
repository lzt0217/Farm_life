class_name OutdoorMap
extends Node2D

# OutdoorMap 复用同一套脚本绘制森林和海滩，map_id 决定地形、采集点、路线奖励和氛围层。
# 后续扩山路/野外区域时优先新增区域配置和 overlay，避免把地图生活化表现写回 FarmScene。
class OutdoorTextureBreakupOverlay extends Node2D:
	var map: OutdoorMap
	var time := 0.0

	func _process(delta: float) -> void:
		time = fmod(time + delta, TAU)
		queue_redraw()

	func _draw() -> void:
		if map == null:
			return
		if map.map_id == OutdoorMap.MAP_BEACH:
			_draw_beach_water()
		else:
			_draw_forest_water()

	func _draw_beach_water() -> void:
		var rect := OutdoorMap.BEACH_WATER_RECT
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var seed := absi(x * 53 + y * 31)
				if seed % 4 == 0:
					continue
				var origin := Vector2(Vector2i(x, y) * OutdoorMap.TILE_SIZE)
				var bob := sin(time * 1.2 + float(seed) * 0.17) * 1.5
				var length := 8.0 + float(seed % 10)
				var px := 2.0 + float(seed % 19)
				var py := 5.0 + float((seed / 3) % 20) + bob
				var color := Color("e8fbff", 0.26) if y < rect.position.y + 6 else Color("b9eff4", 0.18)
				draw_line(origin + Vector2(px, py), origin + Vector2(px + length, py + float(seed % 3) - 1.0), color, 1.0)
				if seed % 13 == 0:
					draw_circle(origin + Vector2(8 + seed % 18, 8 + seed % 16), 1.3, Color("eef8e8", 0.32))

	func _draw_forest_water() -> void:
		for cell in map._forest_stream_cells():
			var seed := absi(cell.x * 47 + cell.y * 19)
			var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
			var bob := sin(time * 1.7 + float(seed) * 0.21) * 1.1
			draw_line(origin + Vector2(5 + seed % 9, 8 + seed % 13 + bob), origin + Vector2(17 + seed % 10, 7 + seed % 12 + bob), Color("b8ebff", 0.28), 1.0)
			if seed % 7 == 0:
				draw_circle(origin + Vector2(10 + seed % 11, 9 + seed % 12), 1.0, Color("7fd3f4", 0.32))

class OutdoorCanopyOverlay extends Node2D:
	var map: OutdoorMap
	var time := 0.0

	func _process(delta: float) -> void:
		time = fmod(time + delta, TAU)
		if map != null and map.map_id == OutdoorMap.MAP_FOREST:
			queue_redraw()

	func _draw() -> void:
		if map == null or map.map_id != OutdoorMap.MAP_FOREST:
			return
		_draw_understory_shadows()
		_draw_distant_forest_edges()
		_draw_path_light_patches()
		for cell in _large_tree_cells():
			_draw_large_tree_cluster(cell, cell.x >= 34 or cell.y <= 4)
		for cell in map._forest_tree_cells():
			_draw_tree_canopy(cell, cell.y <= 3 or cell.x >= 34)
		for cell in _shrub_cells():
			_draw_shrub_cluster(cell)
		_draw_bush_boundaries()
		_draw_foreground_canopy_curtain()
		_draw_foreground_trunks()

	func _draw_tree_canopy(cell: Vector2i, dark := false) -> void:
		var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
		var sway := sin(time * 1.15 + float(cell.x * 3 + cell.y)) * 1.1
		var palette := _season_tree_palette(dark)
		_draw_canopy_shadow(origin + Vector2(16, 25), Color(0.04, 0.07, 0.04, 0.20))
		draw_rect(Rect2(origin + Vector2(13, 17), Vector2(7, 17)), palette.trunk)
		for center in [Vector2(4, 6), Vector2(16, 0), Vector2(28, 7), Vector2(10, -7), Vector2(22, -6), Vector2(16, 13)]:
			draw_circle(origin + center + Vector2(sway, 0), 12.0, palette.leaf_dark)
		for center in [Vector2(5, 6), Vector2(16, 1), Vector2(27, 8), Vector2(11, -6), Vector2(21, -5), Vector2(16, 13)]:
			draw_circle(origin + center + Vector2(sway, -1), 9.2, palette.leaf_mid)
		for point in [Vector2(9, -3), Vector2(22, -4), Vector2(26, 9), Vector2(13, 15)]:
			draw_circle(origin + point + Vector2(sway, 0), 2.4, palette.leaf_highlight)
		if map.season_index == 3:
			_draw_snow_caps(origin, sway)
		_draw_root_flare(origin + Vector2(16, 30), palette)

	func _draw_shrub_cluster(cell: Vector2i) -> void:
		var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
		var palette := _season_tree_palette(false)
		for offset in [Vector2(8, 23), Vector2(18, 20), Vector2(25, 24)]:
			draw_circle(origin + offset + Vector2(-3, 1), 4.0, palette.shrub_dark)
			draw_circle(origin + offset, 5.0, palette.shrub_mid)
			draw_circle(origin + offset + Vector2(2, -2), 2.2, palette.leaf_highlight)
		_draw_shrub_edge_grass(origin, palette)

	func _large_tree_cells() -> Array[Vector2i]:
		return [
			Vector2i(2, 2), Vector2i(10, 2), Vector2i(34, 3), Vector2i(45, 4),
			Vector2i(2, 18), Vector2i(31, 22), Vector2i(44, 21)
		]

	func _shrub_cells() -> Array[Vector2i]:
		return [
			OutdoorMap.FOREST_STUMP_CELL + Vector2i(2, 1),
			OutdoorMap.FOREST_CLEARING_CELL + Vector2i(-1, 2),
			OutdoorMap.FOREST_LOOKOUT_CELL + Vector2i(-2, 3),
			Vector2i(14, 11), Vector2i(35, 12), Vector2i(48, 15), Vector2i(6, 24)
		]

	func _light_patch_cells() -> Array[Vector2i]:
		return [
			Vector2i(15, 22), Vector2i(16, 19), OutdoorMap.FOREST_BRIDGE_CELL + Vector2i(2, -1),
			Vector2i(23, 10), Vector2i(31, 10), Vector2i(37, 11),
			OutdoorMap.FOREST_OLD_TRAIL_CELL + Vector2i(-1, 1),
			OutdoorMap.FOREST_LOOKOUT_CELL + Vector2i(-2, 1)
		]

	func _foreground_canopy_cells() -> Array[Vector2i]:
		return [
			Vector2i(0, 7), Vector2i(2, 14), Vector2i(0, 23),
			Vector2i(19, 0), Vector2i(33, 0), Vector2i(48, 1),
			Vector2i(53, 7), Vector2i(54, 18)
		]

	func _foreground_trunk_cells() -> Array[Vector2i]:
		return [
			Vector2i(0, 8), Vector2i(1, 22), Vector2i(20, 0),
			Vector2i(36, 0), Vector2i(55, 8), Vector2i(54, 20)
		]

	func _draw_understory_shadows() -> void:
		for rect in [Rect2i(0, 0, 16, 4), Rect2i(34, 2, 20, 5), Rect2i(0, 18, 10, 9), Rect2i(31, 21, 21, 6)]:
			var area := Rect2(Vector2(rect.position * OutdoorMap.TILE_SIZE), Vector2(rect.size * OutdoorMap.TILE_SIZE))
			draw_rect(area, _understory_shadow_color())

	func _draw_distant_forest_edges() -> void:
		var tint := _distant_forest_color()
		draw_rect(Rect2(Vector2(0, 0), Vector2(OutdoorMap.COLUMNS * OutdoorMap.TILE_SIZE, 58)), tint)
		draw_rect(Rect2(Vector2(0, 0), Vector2(88, OutdoorMap.ROWS * OutdoorMap.TILE_SIZE)), Color(tint.r, tint.g, tint.b, tint.a * 0.70))
		draw_rect(Rect2(Vector2((OutdoorMap.COLUMNS - 3) * OutdoorMap.TILE_SIZE, 0), Vector2(96, OutdoorMap.ROWS * OutdoorMap.TILE_SIZE)), Color(tint.r, tint.g, tint.b, tint.a * 0.80))
		for cell in _distant_tree_line_cells():
			_draw_distant_tree_line_cell(cell)

	func _distant_tree_line_cells() -> Array[Vector2i]:
		return [
			Vector2i(3, 1), Vector2i(8, 1), Vector2i(14, 1), Vector2i(22, 1), Vector2i(30, 1), Vector2i(39, 1), Vector2i(48, 1),
			Vector2i(1, 6), Vector2i(1, 12), Vector2i(1, 20), Vector2i(53, 5), Vector2i(53, 13), Vector2i(53, 22)
		]

	func _draw_distant_tree_line_cell(cell: Vector2i) -> void:
		var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
		var palette := _season_tree_palette(true)
		var alpha := 0.34 if map.season_index != 3 else 0.26
		var sway := sin(time * 0.45 + float(cell.x * 2 + cell.y)) * 0.7
		draw_rect(Rect2(origin + Vector2(13, 16), Vector2(6, 22)), Color(palette.trunk.r, palette.trunk.g, palette.trunk.b, alpha * 0.72))
		for center in [Vector2(5, 10), Vector2(16, 3), Vector2(27, 11), Vector2(16, 17)]:
			draw_circle(origin + center + Vector2(sway, 0), 11.0, Color(palette.leaf_dark.r, palette.leaf_dark.g, palette.leaf_dark.b, alpha))
		for center in [Vector2(8, 10), Vector2(17, 5), Vector2(24, 12)]:
			draw_circle(origin + center + Vector2(sway, -1), 7.0, Color(palette.leaf_mid.r, palette.leaf_mid.g, palette.leaf_mid.b, alpha * 0.52))
		if map.season_index == 3:
			draw_circle(origin + Vector2(16, 5), 2.7, Color("edf6ff", 0.26))

	func _distant_forest_color() -> Color:
		match map.season_index:
			2:
				return Color("43301f", 0.115)
			3:
				return Color("36545a", 0.095)
			_:
				return Color("17321f", 0.125)

	func _draw_path_light_patches() -> void:
		var color := _path_light_color()
		for cell in _light_patch_cells():
			if _is_protected_readability_cell(cell, 0):
				continue
			var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
			var seed := float(cell.x * 11 + cell.y * 7)
			var flicker := 0.72 + sin(time * 0.85 + seed) * 0.12
			_draw_dappled_light(origin + Vector2(16, 18), color, flicker)

	func _path_light_color() -> Color:
		match map.season_index:
			1:
				return Color("fff0a8", 0.30)
			2:
				return Color("ffd08a", 0.25)
			3:
				return Color("eaf7ff", 0.22)
			_:
				return Color("f4ffd0", 0.25)

	func _draw_dappled_light(center: Vector2, color: Color, strength: float) -> void:
		for patch in [
			{"offset": Vector2(-7, -2), "radius": Vector2(9, 3)},
			{"offset": Vector2(4, 3), "radius": Vector2(11, 4)},
			{"offset": Vector2(9, -5), "radius": Vector2(5, 2)}
		]:
			var offset: Vector2 = patch.offset
			var radius: Vector2 = patch.radius
			draw_ellipse(center + offset, radius.x, radius.y, Color(color.r, color.g, color.b, color.a * strength))
		draw_circle(center + Vector2(-13, 7), 1.3, Color(color.r, color.g, color.b, color.a * strength * 1.35))
		draw_circle(center + Vector2(13, 0), 1.0, Color(color.r, color.g, color.b, color.a * strength * 1.25))

	func _understory_shadow_color() -> Color:
		match map.season_index:
			2:
				return Color("5a3a22", 0.105)
			3:
				return Color("57727a", 0.090)
			_:
				return Color("1f4529", 0.105)

	func _draw_large_tree_cluster(cell: Vector2i, dark := false) -> void:
		var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
		var sway := sin(time * 0.92 + float(cell.x + cell.y) * 0.33) * 1.7
		var palette := _season_tree_palette(dark)
		draw_circle(origin + Vector2(34, 59), 29.0, Color(0.04, 0.07, 0.04, 0.24))
		draw_rect(Rect2(origin + Vector2(28, 39), Vector2(14, 37)), palette.trunk.darkened(0.05))
		draw_line(origin + Vector2(35, 43), origin + Vector2(35, 73), Color("9b6a3c", 0.42), 1.4)
		for center in [Vector2(10, 20), Vector2(25, 7), Vector2(44, 13), Vector2(58, 28), Vector2(18, 40), Vector2(41, 42), Vector2(31, 28)]:
			draw_circle(origin + center + Vector2(sway, 0), 21.0, palette.leaf_dark)
		for center in [Vector2(12, 20), Vector2(26, 8), Vector2(43, 14), Vector2(55, 29), Vector2(20, 39), Vector2(40, 41), Vector2(31, 27)]:
			draw_circle(origin + center + Vector2(sway, -1), 16.0, palette.leaf_mid)
		for point in [Vector2(18, 12), Vector2(35, 5), Vector2(51, 24), Vector2(27, 42), Vector2(42, 34)]:
			draw_circle(origin + point + Vector2(sway, 0), 3.8, palette.leaf_highlight)
		if map.season_index == 3:
			for cap in [Vector2(16, 13), Vector2(33, 7), Vector2(52, 24), Vector2(25, 40), Vector2(43, 35)]:
				draw_circle(origin + cap + Vector2(sway, 0), 4.6, Color("edf6ff", 0.78))
		_draw_large_roots(origin + Vector2(35, 72), palette)

	func _draw_large_roots(base: Vector2, palette: Dictionary) -> void:
		var root_color: Color = palette.trunk.darkened(0.12)
		for offset in [Vector2(-18, 5), Vector2(-8, 8), Vector2(9, 7), Vector2(20, 4)]:
			draw_line(base, base + offset, root_color, 2.0)
			draw_circle(base + offset, 2.2, Color(root_color.r, root_color.g, root_color.b, 0.55))

	func _draw_root_flare(base: Vector2, palette: Dictionary) -> void:
		var color: Color = palette.trunk.darkened(0.10)
		draw_line(base + Vector2(-3, 0), base + Vector2(-11, 5), color, 1.4)
		draw_line(base + Vector2(4, 0), base + Vector2(12, 5), color, 1.4)

	func _draw_shrub_edge_grass(origin: Vector2, palette: Dictionary) -> void:
		var grass_color: Color = palette.shrub_dark
		for offset in [Vector2(4, 28), Vector2(12, 29), Vector2(21, 28), Vector2(28, 29)]:
			draw_line(origin + offset, origin + offset + Vector2(2, -6), Color(grass_color.r, grass_color.g, grass_color.b, 0.52), 1.0)

	func _draw_bush_boundaries() -> void:
		for cell in [Vector2i(14, 3), Vector2i(20, 3), Vector2i(38, 8), Vector2i(45, 9), Vector2i(7, 16), Vector2i(33, 18), Vector2i(43, 18)]:
			_draw_bush_boundary_cell(cell)

	func _draw_bush_boundary_cell(cell: Vector2i) -> void:
		var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
		var palette := _season_tree_palette(cell.x >= 34 or cell.y <= 4)
		draw_rect(Rect2(origin + Vector2(3, 22), Vector2(26, 5)), Color("1f4529", 0.12))
		for x in [7, 14, 21, 27]:
			draw_circle(origin + Vector2(x, 21 + (x % 2) * 2), 5.0, palette.shrub_dark)
			draw_circle(origin + Vector2(x - 2, 18), 4.0, palette.shrub_mid)
			draw_circle(origin + Vector2(x + 1, 17), 1.6, palette.leaf_highlight)

	func _draw_foreground_canopy_curtain() -> void:
		for cell in _foreground_canopy_cells():
			if _is_protected_readability_cell(cell, 2):
				continue
			_draw_foreground_canopy_cell(cell, cell.x <= 2 or cell.y <= 1 or cell.x >= OutdoorMap.COLUMNS - 3)

	func _draw_foreground_canopy_cell(cell: Vector2i, dark := true) -> void:
		var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
		var palette := _season_tree_palette(dark)
		var sway := sin(time * 0.78 + float(cell.x * 5 + cell.y * 2)) * 1.4
		var shadow_color := _foreground_shadow_color()
		draw_rect(Rect2(origin + Vector2(-4, 20), Vector2(45, 17)), shadow_color)
		for center in [Vector2(-4, 8), Vector2(10, -2), Vector2(26, 0), Vector2(38, 11), Vector2(18, 16)]:
			draw_circle(origin + center + Vector2(sway, 0), 14.0, Color(palette.leaf_dark.r, palette.leaf_dark.g, palette.leaf_dark.b, 0.86))
		for center in [Vector2(0, 8), Vector2(12, 0), Vector2(27, 2), Vector2(35, 12), Vector2(18, 15)]:
			draw_circle(origin + center + Vector2(sway, -1), 10.0, Color(palette.leaf_mid.r, palette.leaf_mid.g, palette.leaf_mid.b, 0.72))
		for point in [Vector2(8, 1), Vector2(24, -1), Vector2(32, 11)]:
			draw_circle(origin + point + Vector2(sway, 0), 2.0, Color(palette.leaf_highlight.r, palette.leaf_highlight.g, palette.leaf_highlight.b, palette.leaf_highlight.a * 0.70))
		if map.season_index == 3:
			for cap in [Vector2(9, 0), Vector2(26, 0), Vector2(34, 12)]:
				draw_circle(origin + cap + Vector2(sway, 0), 3.0, Color("edf6ff", 0.58))

	func _draw_foreground_trunks() -> void:
		for cell in _foreground_trunk_cells():
			if _is_protected_readability_cell(cell, 2):
				continue
			_draw_foreground_trunk_cell(cell)

	func _draw_foreground_trunk_cell(cell: Vector2i) -> void:
		var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
		var palette := _season_tree_palette(true)
		var x_offset := -7.0 if cell.x <= 1 else (18.0 if cell.x >= OutdoorMap.COLUMNS - 2 else 4.0)
		var y_offset := -10.0 if cell.y <= 1 else 4.0
		var trunk_origin := origin + Vector2(x_offset, y_offset)
		var trunk_width := 13.0 if cell.x <= 1 or cell.x >= OutdoorMap.COLUMNS - 2 else 11.0
		var trunk_height := 76.0 if cell.y <= 1 else 92.0
		var trunk_color := Color(palette.trunk.r, palette.trunk.g, palette.trunk.b, 0.78)
		var trunk_dark := Color(palette.trunk.darkened(0.28).r, palette.trunk.darkened(0.28).g, palette.trunk.darkened(0.28).b, 0.72)
		draw_rect(Rect2(trunk_origin + Vector2(2, 7), Vector2(trunk_width + 4, trunk_height)), Color("07120a", 0.20))
		draw_rect(Rect2(trunk_origin, Vector2(trunk_width, trunk_height)), trunk_color)
		draw_rect(Rect2(trunk_origin + Vector2(trunk_width - 4.0, 0), Vector2(4, trunk_height)), trunk_dark)
		draw_line(trunk_origin + Vector2(3, 9), trunk_origin + Vector2(3, trunk_height - 7), Color("b48655", 0.20), 1.0)
		draw_line(trunk_origin + Vector2(trunk_width - 6.0, 15), trunk_origin + Vector2(trunk_width - 6.0, trunk_height - 12), Color("23160f", 0.22), 1.0)
		_draw_foreground_trunk_roots(trunk_origin + Vector2(trunk_width * 0.5, trunk_height), palette)
		if cell.y <= 1:
			_draw_foreground_hanging_leaves(trunk_origin + Vector2(trunk_width * 0.5, 0), palette)

	func _draw_foreground_trunk_roots(base: Vector2, palette: Dictionary) -> void:
		var root_color := Color(palette.trunk.darkened(0.18).r, palette.trunk.darkened(0.18).g, palette.trunk.darkened(0.18).b, 0.58)
		for offset in [Vector2(-13, 7), Vector2(-5, 9), Vector2(8, 8), Vector2(16, 6)]:
			draw_line(base, base + offset, root_color, 2.0)
			draw_circle(base + offset, 1.8, Color(root_color.r, root_color.g, root_color.b, 0.52))

	func _draw_foreground_hanging_leaves(top: Vector2, palette: Dictionary) -> void:
		var sway := sin(time * 0.70 + top.x * 0.03) * 1.0
		for center in [Vector2(-12, 0), Vector2(2, -7), Vector2(18, 0), Vector2(8, 10)]:
			draw_circle(top + center + Vector2(sway, 0), 12.0, Color(palette.leaf_dark.r, palette.leaf_dark.g, palette.leaf_dark.b, 0.70))
		for center in [Vector2(-8, 1), Vector2(4, -5), Vector2(15, 2)]:
			draw_circle(top + center + Vector2(sway, -1), 8.0, Color(palette.leaf_mid.r, palette.leaf_mid.g, palette.leaf_mid.b, 0.50))

	func _foreground_shadow_color() -> Color:
		match map.season_index:
			2:
				return Color("3d291d", 0.18)
			3:
				return Color("344f56", 0.14)
			_:
				return Color("0d2615", 0.18)

	func _is_protected_readability_cell(cell: Vector2i, radius: int) -> bool:
		for protected_cell in _readability_protected_cells():
			if abs(cell.x - protected_cell.x) <= radius and abs(cell.y - protected_cell.y) <= radius:
				return true
		return false

	func _readability_protected_cells() -> Array[Vector2i]:
		var cells: Array[Vector2i] = [
			OutdoorMap.FOREST_SIGN_CELL,
			OutdoorMap.FOREST_STUMP_CELL,
			OutdoorMap.FOREST_CLEARING_CELL,
			OutdoorMap.FOREST_OLD_TRAIL_CELL,
			OutdoorMap.FOREST_BRIDGE_CELL,
			OutdoorMap.FOREST_FORK_CELL,
			OutdoorMap.FOREST_LOOKOUT_CELL,
			OutdoorMap.FOREST_TRAIL_EXIT_CELL
		]
		for forage_cell in map._forage_cells():
			cells.append(forage_cell)
		return cells

	func _draw_canopy_shadow(center: Vector2, color: Color) -> void:
		draw_circle(center + Vector2(-8, 1), 7.0, color)
		draw_circle(center, 8.5, color)
		draw_circle(center + Vector2(8, 1), 7.0, color)

	func _draw_snow_caps(origin: Vector2, sway: float) -> void:
		for cap in [Vector2(8, -5), Vector2(20, -7), Vector2(27, 8), Vector2(13, 15)]:
			draw_circle(origin + cap + Vector2(sway, 0), 3.2, Color("edf6ff", 0.80))
			draw_circle(origin + cap + Vector2(sway + 2, 1), 1.8, Color("cfe5f4", 0.56))

	func _season_tree_palette(dark := false) -> Dictionary:
		match map.season_index:
			1:
				return {
					"leaf_dark": Color("275c31") if dark else Color("316f37"),
					"leaf_mid": Color("3f843f") if dark else Color("58a653"),
					"leaf_highlight": Color("9ed96a", 0.56),
					"shrub_dark": Color("315f38"),
					"shrub_mid": Color("4d8e42"),
					"trunk": Color("4f3220") if dark else Color("68462c"),
				}
			2:
				return {
					"leaf_dark": Color("5c472d") if dark else Color("73552e"),
					"leaf_mid": Color("8f6936") if dark else Color("b37a34"),
					"leaf_highlight": Color("e0aa55", 0.58),
					"shrub_dark": Color("6b5537"),
					"shrub_mid": Color("92713b"),
					"trunk": Color("46301f") if dark else Color("644129"),
				}
			3:
				return {
					"leaf_dark": Color("233f3d") if dark else Color("294b45"),
					"leaf_mid": Color("3c6158") if dark else Color("4f7268"),
					"leaf_highlight": Color("cfe5f4", 0.46),
					"shrub_dark": Color("334f48"),
					"shrub_mid": Color("516d63"),
					"trunk": Color("3f2d22") if dark else Color("50382a"),
				}
			_:
				return {
					"leaf_dark": Color("2b5734") if dark else Color("386f3e"),
					"leaf_mid": Color("3b7d42") if dark else Color("5aa65a"),
					"leaf_highlight": Color("79c76a", 0.60),
					"shrub_dark": Color("315f38"),
					"shrub_mid": Color("4f8a43"),
					"trunk": Color("4f3220") if dark else Color("68462c"),
				}

class OutdoorForageSeasonOverlay extends Node2D:
	var map: OutdoorMap
	var time := 0.0

	func _process(delta: float) -> void:
		time = fmod(time + delta, TAU)
		if map != null and not map.forage_items.is_empty():
			queue_redraw()

	func _draw() -> void:
		if map == null:
			return
		for raw_key in map.forage_items.keys():
			var cell := map._cell_from_key(str(raw_key))
			if not map._is_inside_map(cell):
				continue
			_draw_forage_accent(cell, str(map.forage_items[raw_key]))

	func _draw_forage_accent(cell: Vector2i, item_id: String) -> void:
		var center := Vector2(cell * OutdoorMap.TILE_SIZE) + Vector2(16, 19)
		var color := _item_accent(item_id)
		var pulse := 0.5 + 0.5 * sin(time * 1.8 + float(cell.x * 2 + cell.y))
		if map.map_id == OutdoorMap.MAP_FOREST:
			_draw_forest_forage_readability(center, item_id, color, pulse)
		draw_circle(center + Vector2(0, 6), 9.0, Color(color.r, color.g, color.b, 0.10))
		draw_arc(center + Vector2(0, 2), 10.0 + pulse * 1.2, 0.0, TAU, 20, Color(color.r, color.g, color.b, 0.24), 1.0)
		if map.season_index == 3:
			draw_circle(center + Vector2(-6, -3), 1.4, Color("edf6ff", 0.70))
			draw_circle(center + Vector2(6, 1), 1.2, Color("cfe5f4", 0.56))
		elif map.season_index == 2:
			draw_circle(center + Vector2(-7, 4), 1.5, Color("e47a34", 0.60))
			draw_circle(center + Vector2(8, 5), 1.2, Color("d1a052", 0.55))

	func _draw_forest_forage_readability(center: Vector2, item_id: String, color: Color, pulse: float) -> void:
		var lift := _forest_forage_lift(item_id)
		var item_center := center + Vector2(0, lift)
		var shadow_alpha := 0.20 if _is_low_contrast_forest_item(item_id) else 0.14
		draw_circle(center + Vector2(0, 8), 8.0, Color("102214", shadow_alpha))
		draw_arc(item_center, 8.5, -0.15 * PI, 1.15 * PI, 18, Color("fff9d6", 0.18 + pulse * 0.12), 1.0)
		draw_circle(item_center + Vector2(-7, -5), 1.2, Color(color.r, color.g, color.b, 0.42 + pulse * 0.28))
		draw_circle(item_center + Vector2(7, -2), 1.0, Color("fff9d6", 0.38 + pulse * 0.24))
		if _is_low_contrast_forest_item(item_id):
			draw_arc(item_center + Vector2(0, 1), 6.0, 0.05 * PI, 0.95 * PI, 14, Color("1c2a18", 0.28), 1.0)

	func _forest_forage_lift(item_id: String) -> float:
		if item_id == "wild_herb" or item_id == "spring_flower":
			return -4.0
		if item_id == "forest_mushroom" or item_id == "rain_mushroom":
			return -2.0
		if item_id == "autumn_chestnut":
			return 1.0
		return -1.0

	func _is_low_contrast_forest_item(item_id: String) -> bool:
		return item_id == "wild_herb" or item_id == "spring_flower" or item_id == "forest_mushroom" or item_id == "rain_mushroom"

	func _item_accent(item_id: String) -> Color:
		if item_id == "winter_sea_glass":
			return Color("b7f4ff")
		if item_id == "coral":
			return Color("ff9a87")
		if item_id == "autumn_chestnut":
			return Color("d88a45")
		if item_id == "spring_flower":
			return Color("f5a3c7")
		if item_id == "wild_herb":
			return Color("d9f0a0")
		if item_id == "forest_mushroom" or item_id == "rain_mushroom":
			return Color("e6c39b")
		if item_id == "beach_shell":
			return Color("f8f1dc")
		return _season_accent()

	func _season_accent() -> Color:
		match map.season_index:
			1:
				return Color("fff06a")
			2:
				return Color("e47a34")
			3:
				return Color("dff5ff")
			_:
				return Color("f7b6d2")

const TILE_SIZE := 32
const COLUMNS := 56
const ROWS := 30
const SOURCE_ID := 0

const TILE_GRASS := Vector2i(0, 0)
const TILE_PATH := Vector2i(1, 0)
const TILE_WATER := Vector2i(2, 0)
const TILE_TREE := Vector2i(3, 0)
const TILE_ROCK := Vector2i(4, 0)
const TILE_SIGN := Vector2i(5, 0)
const TILE_SAND := Vector2i(6, 0)
const TILE_SEA := Vector2i(7, 0)
const TILE_SHELL := Vector2i(8, 0)
const TILE_FLOWER := Vector2i(9, 0)
const TILE_BERRY := Vector2i(10, 0)
const TILE_MUSHROOM := Vector2i(11, 0)
const TILE_HERB := Vector2i(12, 0)
const TILE_SPRING_FLOWER := Vector2i(13, 0)
const TILE_CHESTNUT := Vector2i(14, 0)
const TILE_CORAL := Vector2i(15, 0)
const TILE_DRIFTWOOD := Vector2i(16, 0)
const TILE_SEA_GLASS := Vector2i(17, 0)
const TILE_GRASS_DARK := Vector2i(18, 0)
const TILE_GRASS_FLOWER := Vector2i(19, 0)
const TILE_SHORE := Vector2i(20, 0)
const TILE_SEA_DEEP := Vector2i(21, 0)
const TILE_TIDEPOOL := Vector2i(22, 0)
const TILE_TREE_DARK := Vector2i(23, 0)
const TILE_OLD_STUMP_L := Vector2i(24, 0)
const TILE_OLD_STUMP_R := Vector2i(25, 0)
const TILE_OLD_TRAIL_SIGN_L := Vector2i(26, 0)
const TILE_OLD_TRAIL_SIGN_R := Vector2i(27, 0)
const TILE_FOREST_CLEARING_L := Vector2i(28, 0)
const TILE_FOREST_CLEARING_R := Vector2i(29, 0)
const TILE_TIDEPOOL_L := Vector2i(30, 0)
const TILE_TIDEPOOL_R := Vector2i(31, 0)
const TILE_DRIFTWOOD_PILE_L := Vector2i(32, 0)
const TILE_DRIFTWOOD_PILE_R := Vector2i(33, 0)
const TILE_MOUNTAIN_STELE_L := Vector2i(34, 0)
const TILE_MOUNTAIN_STELE_R := Vector2i(35, 0)
const TILE_LEAF_GRASS := Vector2i(36, 0)
const TILE_MOSS_GRASS := Vector2i(37, 0)
const TILE_WET_SAND := Vector2i(38, 0)
const TILE_SHELL_LINE_GROUND := Vector2i(39, 0)
const TILE_PEBBLE_PATH := Vector2i(40, 0)
const TILE_ROCKY_SAND := Vector2i(41, 0)
const TILE_PATH_GRASS_EDGE := Vector2i(42, 0)
const TILE_PATH_SAND_EDGE := Vector2i(43, 0)
const TILE_WATER_GRASS_EDGE := Vector2i(44, 0)
const TILE_WATER_SAND_EDGE := Vector2i(45, 0)
const TILE_WAVE_WET_SAND := Vector2i(46, 0)
const TILE_ROCK_GRASS_EDGE := Vector2i(47, 0)
const TILE_ROCK_SAND_EDGE := Vector2i(48, 0)
const TILE_REED_WATER_EDGE := Vector2i(49, 0)
const TILE_PATH_GRASS_HALF_L := Vector2i(50, 0)
const TILE_PATH_GRASS_HALF_R := Vector2i(51, 0)
const TILE_PATH_GRASS_CORNER := Vector2i(52, 0)
const TILE_WATER_GRASS_CORNER := Vector2i(53, 0)
const TILE_WATER_GRASS_BROKEN := Vector2i(54, 0)
const TILE_WATER_SAND_HALF_L := Vector2i(55, 0)
const TILE_WATER_SAND_CORNER := Vector2i(56, 0)
const TILE_WET_SAND_BROKEN := Vector2i(57, 0)
const TILE_DARK_GRASS_HALF_L := Vector2i(58, 0)
const TILE_DARK_GRASS_CORNER := Vector2i(59, 0)
const TILE_ROCK_PATH_BROKEN := Vector2i(60, 0)
const TILE_ROCK_SAND_BROKEN := Vector2i(61, 0)
const TILE_SNOW_BARE_HALF_L := Vector2i(62, 0)
const TILE_SNOW_BARE_BROKEN := Vector2i(63, 0)
const TILE_SEA_VARIANT_A := Vector2i(64, 0)
const TILE_SEA_VARIANT_B := Vector2i(65, 0)
const TILE_SEA_DEEP_VARIANT_A := Vector2i(66, 0)
const TILE_SEA_DEEP_VARIANT_B := Vector2i(67, 0)
const TILE_DARK_GRASS_BROKEN := Vector2i(68, 0)
const TILE_WET_SAND_HALF_R := Vector2i(69, 0)
const TILE_PEBBLE_PATH_HALF := Vector2i(70, 0)
const TILE_SNOW_BARE_CORNER := Vector2i(71, 0)
const TILE_WATER_GRASS_HALF_L := Vector2i(72, 0)
const TILE_WATER_GRASS_HALF_R := Vector2i(73, 0)
const TILE_WATER_GRASS_EDGE_TOP := Vector2i(74, 0)
const TILE_WATER_SAND_EDGE_TOP := Vector2i(75, 0)
const TILE_PATH_GRASS_EDGE_TOP := Vector2i(76, 0)
const TILE_PATH_GRASS_EDGE_BOTTOM := Vector2i(77, 0)
const TILE_PATH_SAND_EDGE_TOP := Vector2i(78, 0)
const TILE_PATH_SAND_EDGE_BOTTOM := Vector2i(79, 0)
const TILE_ATLAS_SIZE := Vector2i(80, 1)
const TILE_ATLAS_PATH := "res://assets/tiles/outdoor_tiles.png"

const MAP_FOREST := "forest"
const MAP_BEACH := "beach"
const DISCOVERY_OVERLAY_SCRIPT := preload("res://scripts/world/outdoor_discovery_overlay.gd")

const FOREST_SPAWN_CELL := Vector2i(15, 28)
const FOREST_EXIT_CELL := Vector2i(15, 29)
const FOREST_TRAIL_EXIT_CELL := Vector2i(48, 16)
const FOREST_SIGN_CELL := Vector2i(14, 26)
const FOREST_STUMP_CELL := Vector2i(11, 11)
const FOREST_CLEARING_CELL := Vector2i(27, 8)
const FOREST_OLD_TRAIL_CELL := Vector2i(45, 12)
const FOREST_BRIDGE_CELL := Vector2i(5, 18)
const FOREST_BRIDGE_REPAIR_CELL := Vector2i(8, 17)
const FOREST_BRIDGE_CAVE_ENTRANCE_CELL := Vector2i(1, 18)
const FOREST_FORK_CELL := Vector2i(28, 16)
const FOREST_LOOKOUT_CELL := Vector2i(52, 12)
const FOREST_HIDDEN_GROVE_GATE_CELL := Vector2i(42, 9)
const FOREST_HIDDEN_GROVE_CHEST_CELL := Vector2i(50, 7)
const FOREST_WEATHER_EVENT_CELL := Vector2i(36, 12)
const FOREST_RARE_VISITOR_CELL := Vector2i(30, 7)
const FOREST_GROVE_CAVE_ENTRANCE_CELL := Vector2i(51, 7)
const FOREST_STREAM_RECT := Rect2i(2, 3, 6, 22)
const FOREST_LAKE_RECT := Rect2i(20, 4, 7, 5)

const BEACH_SPAWN_CELL := Vector2i(15, 3)
const BEACH_EXIT_CELL := Vector2i(15, 1)
const BEACH_SIGN_CELL := Vector2i(12, 4)
const BEACH_SHELL_LINE_CELL := Vector2i(7, 12)
const BEACH_TIDEPOOL_CELL := Vector2i(27, 13)
const BEACH_DRIFTWOOD_CELL := Vector2i(39, 12)
const BEACH_MOUNTAIN_STELE_CELL := Vector2i(49, 10)
const BEACH_TIDE_END_CELL := Vector2i(45, 15)
const BEACH_WEATHER_EVENT_CELL := Vector2i(41, 13)
const BEACH_WATER_RECT := Rect2i(0, 16, 56, 14)

@export var map_id := MAP_FOREST

@onready var ground_layer: TileMapLayer = $GroundLayer
@onready var object_layer: TileMapLayer = $ObjectLayer
@onready var collision_root: Node2D = $CollisionRoot

var tile_set_resource: TileSet
var season_index := 0
var forage_items := {}
var visit_markers := {}
var highlighted_forage_items: Array[String] = []
var highlighted_forage_cells: Array[Vector2i] = []
var season_visual_overlay: Node2D
var motion_overlay: Node2D
var route_reward_overlay: Node2D
var route_sign_overlay: Node2D
var highlight_overlay: Node2D
var visit_marker_overlay: Node2D
var texture_breakup_overlay: OutdoorTextureBreakupOverlay
var canopy_overlay: OutdoorCanopyOverlay
var forage_season_overlay: OutdoorForageSeasonOverlay
var discovery_state := {}
var discovery_overlay: OutdoorDiscoveryOverlay

func _ready() -> void:
	_build_tileset()
	_paint_map()
	_build_collisions()
	season_visual_overlay = OutdoorSeasonVisualOverlay.new()
	season_visual_overlay.map = self
	season_visual_overlay.z_index = 1
	add_child(season_visual_overlay)
	motion_overlay = OutdoorMotionOverlay.new()
	motion_overlay.map = self
	motion_overlay.z_index = 3
	add_child(motion_overlay)
	texture_breakup_overlay = OutdoorTextureBreakupOverlay.new()
	texture_breakup_overlay.map = self
	texture_breakup_overlay.z_index = 3
	add_child(texture_breakup_overlay)
	canopy_overlay = OutdoorCanopyOverlay.new()
	canopy_overlay.map = self
	canopy_overlay.z_index = 4
	add_child(canopy_overlay)
	forage_season_overlay = OutdoorForageSeasonOverlay.new()
	forage_season_overlay.map = self
	forage_season_overlay.z_index = 4
	add_child(forage_season_overlay)
	route_reward_overlay = RouteRewardOverlay.new()
	route_reward_overlay.map = self
	route_reward_overlay.z_index = 4
	add_child(route_reward_overlay)
	route_sign_overlay = RouteSignOverlay.new()
	route_sign_overlay.map = self
	route_sign_overlay.z_index = 5
	add_child(route_sign_overlay)
	highlight_overlay = ForageHighlightOverlay.new()
	highlight_overlay.map = self
	highlight_overlay.z_index = 20
	add_child(highlight_overlay)
	visit_marker_overlay = VisitMarkerOverlay.new()
	visit_marker_overlay.map = self
	visit_marker_overlay.z_index = 21
	add_child(visit_marker_overlay)
	discovery_overlay = DISCOVERY_OVERLAY_SCRIPT.new()
	discovery_overlay.map = self
	discovery_overlay.z_index = 18
	add_child(discovery_overlay)
	visible = false

func show_map() -> void:
	visible = true

func hide_map() -> void:
	visible = false

func set_map_id(next_map_id: String) -> void:
	map_id = next_map_id
	if ground_layer != null:
		_paint_map()
		_build_collisions()

func set_season_visuals(next_season_index: int) -> void:
	season_index = clampi(next_season_index, 0, 3)
	_paint_map()
	_queue_season_visual_redraw()
	if canopy_overlay != null:
		canopy_overlay.queue_redraw()
	if forage_season_overlay != null:
		forage_season_overlay.queue_redraw()

func world_to_cell(world_position: Vector2) -> Vector2i:
	var local_position := to_local(world_position)
	return Vector2i(floori(local_position.x / TILE_SIZE), floori(local_position.y / TILE_SIZE))

func cell_to_world_center(cell: Vector2i) -> Vector2:
	return to_global(Vector2(cell) * TILE_SIZE + Vector2(TILE_SIZE, TILE_SIZE) * 0.5)

func spawn_cell() -> Vector2i:
	return BEACH_SPAWN_CELL if map_id == MAP_BEACH else FOREST_SPAWN_CELL

func is_exit_cell(cell: Vector2i) -> bool:
	if map_id == MAP_BEACH:
		return cell == BEACH_EXIT_CELL
	return cell == FOREST_EXIT_CELL

func is_trail_exit_cell(cell: Vector2i) -> bool:
	return map_id == MAP_FOREST and cell == FOREST_TRAIL_EXIT_CELL

func is_forest_trail_return_cell(cell: Vector2i) -> bool:
	return map_id == MAP_BEACH and cell == BEACH_MOUNTAIN_STELE_CELL

func is_fishing_sign_cell(cell: Vector2i) -> bool:
	return cell == (BEACH_SIGN_CELL if map_id == MAP_BEACH else FOREST_SIGN_CELL)

func set_discovery_state(next_state: Dictionary) -> void:
	discovery_state = next_state.duplicate(true)
	_build_collisions()
	if discovery_overlay != null:
		discovery_overlay.queue_redraw()

func is_hidden_grove_unlocked() -> bool:
	return bool(discovery_state.get("hidden_grove_unlocked", false))

func is_old_bridge_repaired() -> bool:
	return bool(discovery_state.get("old_bridge_repaired", false))

func is_hidden_grove_chest_claimed() -> bool:
	return bool(discovery_state.get("hidden_grove_chest_claimed", false))

func is_weather_discovery_active() -> bool:
	return bool(discovery_state.get("weather_event_active", false)) and not bool(discovery_state.get("weather_event_claimed", false))

func is_rare_visitor_active() -> bool:
	return bool(discovery_state.get("rare_visitor_active", false))

func is_hidden_grove_gate_cell(cell: Vector2i) -> bool:
	return map_id == MAP_FOREST and cell == FOREST_HIDDEN_GROVE_GATE_CELL

func is_hidden_grove_chest_cell(cell: Vector2i) -> bool:
	return map_id == MAP_FOREST and cell == FOREST_HIDDEN_GROVE_CHEST_CELL

func is_weather_discovery_cell(cell: Vector2i) -> bool:
	if not is_weather_discovery_active():
		return false
	return cell == (BEACH_WEATHER_EVENT_CELL if map_id == MAP_BEACH else FOREST_WEATHER_EVENT_CELL)

func is_rare_visitor_cell(cell: Vector2i) -> bool:
	return map_id == MAP_FOREST and is_rare_visitor_active() and cell == FOREST_RARE_VISITOR_CELL

func is_old_bridge_repair_cell(cell: Vector2i) -> bool:
	return map_id == MAP_FOREST and cell == FOREST_BRIDGE_REPAIR_CELL

func cave_entrance_side(cell: Vector2i) -> String:
	if map_id != MAP_FOREST:
		return ""
	if cell == FOREST_BRIDGE_CAVE_ENTRANCE_CELL and is_old_bridge_repaired():
		return "bridge"
	if cell == FOREST_GROVE_CAVE_ENTRANCE_CELL and is_hidden_grove_unlocked():
		return "grove"
	return ""

func is_landmark_cell(cell: Vector2i) -> bool:
	return not landmark_key(cell).is_empty()

func landmark_key(cell: Vector2i) -> String:
	if map_id == MAP_BEACH:
		if cell == BEACH_TIDEPOOL_CELL:
			return "tidepool"
		if cell == BEACH_DRIFTWOOD_CELL:
			return "driftwood_pile"
		if cell == BEACH_SHELL_LINE_CELL:
			return "shell_line"
		if cell == BEACH_MOUNTAIN_STELE_CELL:
			return "mountain_trail"
		if cell == BEACH_TIDE_END_CELL:
			return "tide_end"
		return ""
	if cell == FOREST_STUMP_CELL:
		return "old_stump"
	if cell == FOREST_CLEARING_CELL:
		return "forest_clearing"
	if cell == FOREST_OLD_TRAIL_CELL:
		return "old_trail"
	if cell == FOREST_BRIDGE_CELL:
		return "old_bridge"
	if cell == FOREST_FORK_CELL:
		return "forest_fork"
	if cell == FOREST_LOOKOUT_CELL:
		return "mountain_lookout"
	return ""

func is_river_cell(cell: Vector2i) -> bool:
	return map_id == MAP_FOREST and FOREST_STREAM_RECT.has_point(cell)

func is_pond_cell(cell: Vector2i) -> bool:
	return map_id == MAP_FOREST and FOREST_LAKE_RECT.has_point(cell)

func is_beach_cell(cell: Vector2i) -> bool:
	return map_id == MAP_BEACH and BEACH_WATER_RECT.has_point(cell)

func is_forage_cell(cell: Vector2i) -> bool:
	return _forage_cells().has(cell)

func has_forage_item(cell: Vector2i) -> bool:
	return not get_forage_item(cell).is_empty()

func get_forage_item(cell: Vector2i) -> String:
	return str(forage_items.get(_cell_key(cell), ""))

func set_forage_items(next_items: Dictionary) -> void:
	forage_items.clear()
	for raw_key in next_items.keys():
		var item_id := str(next_items[raw_key])
		if item_id.is_empty():
			continue
		forage_items[str(raw_key)] = item_id
	_paint_map()
	_refresh_highlighted_forage_cells()

func set_visit_markers(next_markers: Dictionary) -> void:
	visit_markers.clear()
	for raw_key in next_markers.keys():
		var marker_id := str(next_markers[raw_key])
		if marker_id.is_empty():
			continue
		visit_markers[str(raw_key)] = marker_id
	_queue_visit_marker_redraw()

func visit_marker_count() -> int:
	return visit_markers.size()

func clear_forage_item(cell: Vector2i) -> void:
	forage_items.erase(_cell_key(cell))
	highlighted_forage_cells.erase(cell)
	_paint_map()
	_queue_highlight_redraw()

func forage_cells() -> Array[Vector2i]:
	return _forage_cells()

func set_highlighted_forage_items(item_ids: Array) -> void:
	highlighted_forage_items.clear()
	for raw_item_id in item_ids:
		var item_id := str(raw_item_id)
		if not item_id.is_empty() and not highlighted_forage_items.has(item_id):
			highlighted_forage_items.append(item_id)
	_refresh_highlighted_forage_cells()

func highlighted_forage_cell_count() -> int:
	return highlighted_forage_cells.size()

func _refresh_highlighted_forage_cells() -> void:
	highlighted_forage_cells.clear()
	for raw_key in forage_items.keys():
		var item_id := str(forage_items.get(raw_key, ""))
		if highlighted_forage_items.has(item_id):
			highlighted_forage_cells.append(_cell_from_key(str(raw_key)))
	_queue_highlight_redraw()

func _queue_highlight_redraw() -> void:
	if highlight_overlay != null:
		highlight_overlay.queue_redraw()
	if forage_season_overlay != null:
		forage_season_overlay.queue_redraw()

func _queue_visit_marker_redraw() -> void:
	if visit_marker_overlay != null:
		visit_marker_overlay.queue_redraw()

func _queue_season_visual_redraw() -> void:
	if season_visual_overlay != null:
		season_visual_overlay.queue_redraw()

func forage_label(language := "zh") -> String:
	if map_id == MAP_BEACH:
		return "贝壳 / 漂流木" if language == "zh" else "shells / driftwood"
	return "野莓 / 蘑菇" if language == "zh" else "berries / mushrooms"

func _build_tileset() -> void:
	var texture := _load_tile_atlas_texture()
	var atlas_source := TileSetAtlasSource.new()
	atlas_source.texture = texture
	atlas_source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)
	for x in range(TILE_ATLAS_SIZE.x):
		atlas_source.create_tile(Vector2i(x, 0))
	tile_set_resource = TileSet.new()
	tile_set_resource.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	tile_set_resource.add_source(atlas_source, SOURCE_ID)
	ground_layer.tile_set = tile_set_resource
	object_layer.tile_set = tile_set_resource

func _load_tile_atlas_texture() -> Texture2D:
	if ResourceLoader.exists(TILE_ATLAS_PATH):
		var texture := load(TILE_ATLAS_PATH) as Texture2D
		if texture != null and texture.get_size() == Vector2(TILE_ATLAS_SIZE * TILE_SIZE):
			return texture
	var source_image := Image.load_from_file(ProjectSettings.globalize_path(TILE_ATLAS_PATH))
	if source_image != null and source_image.get_size() == TILE_ATLAS_SIZE * TILE_SIZE:
		return ImageTexture.create_from_image(source_image)
	var image := Image.create(TILE_ATLAS_SIZE.x * TILE_SIZE, TILE_ATLAS_SIZE.y * TILE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	_fill_tile(image, TILE_GRASS, Color("6fa85b"))
	_draw_tile_dots(image, TILE_GRASS, Color("5b904b"))
	_fill_tile(image, TILE_GRASS_DARK, Color("5f974f"))
	_draw_tile_dots(image, TILE_GRASS_DARK, Color("4f8244"))
	_fill_tile(image, TILE_GRASS_FLOWER, Color("72ad5c"))
	_draw_tile_dots(image, TILE_GRASS_FLOWER, Color("5f9650"))
	_rect_in_tile(image, TILE_GRASS_FLOWER, Rect2i(7, 10, 3, 3), _season_accent_color())
	_rect_in_tile(image, TILE_GRASS_FLOWER, Rect2i(20, 18, 3, 3), _season_accent_color())
	_rect_in_tile(image, TILE_GRASS_FLOWER, Rect2i(14, 24, 2, 2), Color("f8f0a8"))
	_fill_tile(image, TILE_PATH, Color("b98f58"))
	_draw_tile_dots(image, TILE_PATH, Color("8f6f45"))
	_paint_water_tile(image, TILE_WATER, Color("3f8ec4"))
	_fill_tile(image, TILE_SHORE, Color("93b66d"))
	_draw_tile_dots(image, TILE_SHORE, Color("6f9153"))
	_rect_in_tile(image, TILE_SHORE, Rect2i(0, 19, TILE_SIZE, 13), Color("d6bf79"))
	_paint_water_tile(image, TILE_SEA_DEEP, Color("3b8fb6"), true)
	_paint_sea_variant_tile(image, TILE_SEA_VARIANT_A, Color("61bdcf"), false, 1)
	_paint_sea_variant_tile(image, TILE_SEA_VARIANT_B, Color("58b7c9"), false, 2)
	_paint_sea_variant_tile(image, TILE_SEA_DEEP_VARIANT_A, Color("3d8fb4"), true, 1)
	_paint_sea_variant_tile(image, TILE_SEA_DEEP_VARIANT_B, Color("3888ae"), true, 2)
	_paint_water_tile(image, TILE_TIDEPOOL, Color("54b7bf"), true)
	_rect_in_tile(image, TILE_TIDEPOOL, Rect2i(8, 12, 16, 10), Color("4aa0a8"))
	_rect_in_tile(image, TILE_TIDEPOOL, Rect2i(12, 15, 5, 3), Color("f1d4a8"))
	_fill_tile(image, TILE_TREE, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_TREE, Rect2i(13, 15, 6, 14), Color("68462c"))
	_rect_in_tile(image, TILE_TREE, Rect2i(5, 5, 22, 16), Color("3f7f46"))
	_rect_in_tile(image, TILE_TREE, Rect2i(8, 2, 16, 10), Color("4f9654"))
	_fill_tile(image, TILE_TREE_DARK, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_TREE_DARK, Rect2i(13, 15, 6, 14), Color("5c3b25"))
	_rect_in_tile(image, TILE_TREE_DARK, Rect2i(4, 6, 24, 15), Color("2f6a3d"))
	_rect_in_tile(image, TILE_TREE_DARK, Rect2i(8, 2, 16, 10), Color("3f7f46"))
	_fill_tile(image, TILE_ROCK, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_ROCK, Rect2i(7, 13, 18, 11), Color("7b8588"))
	_rect_in_tile(image, TILE_ROCK, Rect2i(10, 10, 12, 5), Color("a0aaad"))
	_paint_sign_tile(image, TILE_SIGN)
	_fill_tile(image, TILE_SAND, Color("d6bf79"))
	_draw_tile_dots(image, TILE_SAND, Color("bfa461"))
	_paint_water_tile(image, TILE_SEA, Color("5fbccf"), true)
	_fill_tile(image, TILE_SHELL, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_SHELL, Rect2i(8, 17, 16, 6), Color("f3e4c7"))
	_rect_in_tile(image, TILE_SHELL, Rect2i(11, 13, 10, 5), Color("f8f1dc"))
	_fill_tile(image, TILE_FLOWER, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_FLOWER, Rect2i(14, 15, 4, 12), Color("4f8a43"))
	_rect_in_tile(image, TILE_FLOWER, Rect2i(9, 8, 14, 8), _season_accent_color())
	_paint_forage_tile(image, TILE_BERRY, "berry")
	_paint_forage_tile(image, TILE_MUSHROOM, "mushroom")
	_paint_forage_tile(image, TILE_HERB, "herb")
	_paint_forage_tile(image, TILE_SPRING_FLOWER, "spring_flower")
	_paint_forage_tile(image, TILE_CHESTNUT, "chestnut")
	_paint_forage_tile(image, TILE_CORAL, "coral")
	_paint_forage_tile(image, TILE_DRIFTWOOD, "driftwood")
	_paint_forage_tile(image, TILE_SEA_GLASS, "sea_glass")
	_paint_landmark_fallback_tiles(image)
	_paint_transition_fallback_tiles(image)
	return ImageTexture.create_from_image(image)

func _paint_map() -> void:
	if tile_set_resource == null:
		return
	_build_tileset()
	ground_layer.clear()
	object_layer.clear()
	if map_id == MAP_BEACH:
		_paint_beach_map()
	else:
		_paint_forest_map()

func _paint_forest_map() -> void:
	for y in range(ROWS):
		for x in range(COLUMNS):
			var cell := Vector2i(x, y)
			var tile := TILE_GRASS_DARK if _is_forest_edge_cell(cell) else TILE_GRASS
			if _is_natural_detail_cell(cell, 11):
				tile = TILE_GRASS_FLOWER
			ground_layer.set_cell(cell, SOURCE_ID, tile)
	for y in range(2, ROWS):
		var path_x := 15 + (1 if y > 14 and y % 5 == 0 else 0)
		ground_layer.set_cell(Vector2i(path_x, y), SOURCE_ID, TILE_PATH)
		if y > 18:
			ground_layer.set_cell(Vector2i(path_x - 1, y), SOURCE_ID, TILE_PATH)
	for x in range(15, 48):
		var y := 10 + (1 if x > 34 and x % 4 < 2 else 0)
		ground_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_PATH)
	for x in range(28, 53):
		var y := 16 + (1 if x > 41 and x % 5 == 0 else 0)
		ground_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_PATH)
	ground_layer.set_cell(FOREST_TRAIL_EXIT_CELL, SOURCE_ID, TILE_PATH)
	_paint_forest_water()
	for y in range(FOREST_STREAM_RECT.position.y, FOREST_STREAM_RECT.end.y):
		for x in range(FOREST_STREAM_RECT.position.x, FOREST_STREAM_RECT.end.x):
			var cell := Vector2i(x, y)
			if _is_forest_stream_cell(cell):
				ground_layer.set_cell(cell, SOURCE_ID, TILE_WATER)
	for y in range(FOREST_LAKE_RECT.position.y, FOREST_LAKE_RECT.end.y):
		for x in range(FOREST_LAKE_RECT.position.x, FOREST_LAKE_RECT.end.x):
			ground_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_WATER)
	_paint_forest_route_pacing()
	_paint_forest_ground_edges()
	_paint_forest_landmark_ground_transitions()
	for cell in _forest_tree_cells():
		object_layer.set_cell(cell, SOURCE_ID, TILE_TREE_DARK if cell.y <= 3 or cell.x >= 34 else TILE_TREE)
	for cell in _forest_rock_cells():
		object_layer.set_cell(cell, SOURCE_ID, TILE_ROCK)
	for cell in _forage_cells():
		if has_forage_item(cell):
			object_layer.set_cell(cell, SOURCE_ID, _forage_tile_for_item(get_forage_item(cell)))
		else:
			_paint_landmark_for_cell(cell)
	_paint_forest_season_decor()
	_paint_landmark_pair(FOREST_STUMP_CELL + Vector2i(-1, 0), TILE_OLD_STUMP_L, TILE_OLD_STUMP_R)
	_paint_landmark_pair(FOREST_CLEARING_CELL, TILE_FOREST_CLEARING_L, TILE_FOREST_CLEARING_R)
	_paint_landmark_pair(FOREST_OLD_TRAIL_CELL, TILE_OLD_TRAIL_SIGN_L, TILE_OLD_TRAIL_SIGN_R)
	object_layer.set_cell(FOREST_BRIDGE_CELL, SOURCE_ID, TILE_SIGN)
	object_layer.set_cell(FOREST_FORK_CELL, SOURCE_ID, TILE_SIGN)
	_paint_landmark_pair(FOREST_LOOKOUT_CELL, TILE_MOUNTAIN_STELE_L, TILE_MOUNTAIN_STELE_R)
	_paint_visible_forage_items()
	object_layer.set_cell(FOREST_SIGN_CELL, SOURCE_ID, TILE_SIGN)

func _paint_beach_map() -> void:
	for y in range(ROWS):
		for x in range(COLUMNS):
			var cell := Vector2i(x, y)
			ground_layer.set_cell(cell, SOURCE_ID, TILE_SHORE if y == BEACH_WATER_RECT.position.y - 1 else TILE_SAND)
	for x in range(6, 45):
		ground_layer.set_cell(Vector2i(x, 3), SOURCE_ID, TILE_PATH)
	for y in range(1, 15):
		ground_layer.set_cell(Vector2i(15, y), SOURCE_ID, TILE_PATH)
	for x in range(5, 45):
		var y := 12 + (1 if x > 24 and x % 6 < 3 else 0)
		ground_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_PATH if x % 6 == 0 else TILE_SAND)
	_paint_beach_route_pacing()
	for y in range(BEACH_WATER_RECT.position.y, BEACH_WATER_RECT.end.y):
		for x in range(BEACH_WATER_RECT.position.x, BEACH_WATER_RECT.end.x):
			var cell := Vector2i(x, y)
			var tile := _beach_sea_tile_for_cell(cell)
			if _is_beach_tidepool_ground_cell(cell):
				tile = TILE_TIDEPOOL
			ground_layer.set_cell(cell, SOURCE_ID, tile)
	_paint_beach_ground_edges()
	_paint_beach_landmark_ground_transitions()
	for cell in _beach_rock_cells():
		object_layer.set_cell(cell, SOURCE_ID, TILE_ROCK)
	for cell in _forage_cells():
		if has_forage_item(cell):
			object_layer.set_cell(cell, SOURCE_ID, _forage_tile_for_item(get_forage_item(cell)))
		else:
			_paint_landmark_for_cell(cell)
	_paint_beach_season_decor()
	_paint_landmark_pair(BEACH_SHELL_LINE_CELL, TILE_SHELL, TILE_SHELL)
	_paint_landmark_pair(BEACH_TIDEPOOL_CELL + Vector2i(-1, 0), TILE_TIDEPOOL_L, TILE_TIDEPOOL_R)
	_paint_landmark_pair(BEACH_DRIFTWOOD_CELL, TILE_DRIFTWOOD_PILE_L, TILE_DRIFTWOOD_PILE_R)
	_paint_landmark_pair(BEACH_MOUNTAIN_STELE_CELL, TILE_MOUNTAIN_STELE_L, TILE_MOUNTAIN_STELE_R)
	object_layer.set_cell(BEACH_TIDE_END_CELL, SOURCE_ID, TILE_SEA_GLASS)
	_paint_visible_forage_items()
	object_layer.set_cell(BEACH_SIGN_CELL, SOURCE_ID, TILE_SIGN)

func _build_collisions() -> void:
	if collision_root == null:
		return
	for child in collision_root.get_children():
		child.queue_free()
	_add_map_bounds()
	if map_id == MAP_BEACH:
		_add_collision_rect(BEACH_WATER_RECT, "BeachWater")
		_add_collision_rect_for_cells([BEACH_SIGN_CELL] + _beach_rock_cells(), "BeachObjects")
	else:
		_add_collision_rect_for_cells(_forest_stream_cells(), "ForestStream")
		_add_collision_rect(FOREST_LAKE_RECT, "ForestLake")
		_add_collision_rect_for_cells(_forest_tree_cells() + [FOREST_SIGN_CELL] + _forest_rock_cells(), "ForestObjects")
		_add_collision_rect_for_cells([FOREST_BRIDGE_CAVE_ENTRANCE_CELL, FOREST_GROVE_CAVE_ENTRANCE_CELL], "ForestCaveEntrances")
		if not is_old_bridge_repaired():
			_add_collision_rect_for_cells([FOREST_BRIDGE_CELL], "BrokenOldBridge")
		if not is_hidden_grove_unlocked():
			_add_collision_rect_for_cells([FOREST_HIDDEN_GROVE_GATE_CELL], "HiddenGroveGate")

func _add_map_bounds() -> void:
	var width := COLUMNS * TILE_SIZE
	var height := ROWS * TILE_SIZE
	_add_collision_shape(Rect2(Vector2(-TILE_SIZE, -TILE_SIZE), Vector2(width + TILE_SIZE * 2, TILE_SIZE)), "North")
	_add_collision_shape(Rect2(Vector2(-TILE_SIZE, height), Vector2(width + TILE_SIZE * 2, TILE_SIZE)), "South")
	_add_collision_shape(Rect2(Vector2(-TILE_SIZE, 0), Vector2(TILE_SIZE, height)), "West")
	_add_collision_shape(Rect2(Vector2(width, 0), Vector2(TILE_SIZE, height)), "East")

func _add_collision_rect_for_cells(cells: Array, group_name: String) -> void:
	for index in range(cells.size()):
		var cell: Vector2i = cells[index]
		_add_collision_shape(Rect2(Vector2(cell * TILE_SIZE), Vector2(TILE_SIZE, TILE_SIZE)), "%s_%d" % [group_name, index])

func _add_collision_rect(rect: Rect2i, body_name: String) -> void:
	_add_collision_shape(Rect2(Vector2(rect.position * TILE_SIZE), Vector2(rect.size * TILE_SIZE)), body_name)

func _add_collision_shape(rect: Rect2, body_name: String) -> void:
	var body := StaticBody2D.new()
	body.name = body_name
	body.collision_layer = 1
	body.collision_mask = 1
	collision_root.add_child(body)
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision_shape := CollisionShape2D.new()
	collision_shape.shape = shape
	collision_shape.position = rect.position + rect.size * 0.5
	body.add_child(collision_shape)

func _forest_tree_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = [
		Vector2i(3, 2), Vector2i(5, 2), Vector2i(8, 3), Vector2i(12, 2), Vector2i(18, 2), Vector2i(29, 3),
		Vector2i(10, 6), Vector2i(17, 6), Vector2i(31, 6), Vector2i(8, 14), Vector2i(12, 16),
		Vector2i(18, 17), Vector2i(25, 14), Vector2i(30, 16), Vector2i(4, 19), Vector2i(7, 21),
		Vector2i(36, 4), Vector2i(42, 4), Vector2i(50, 5), Vector2i(39, 14), Vector2i(47, 17),
		Vector2i(32, 24), Vector2i(41, 25), Vector2i(50, 22), Vector2i(7, 27), Vector2i(3, 25)
	]
	for x in range(1, COLUMNS - 1, 3):
		cells.append(Vector2i(x, 1))
	for y in range(3, ROWS - 2, 4):
		cells.append(Vector2i(1, y))
		cells.append(Vector2i(COLUMNS - 2, y))
	for boundary_cell in _hidden_grove_boundary_cells():
		if not cells.has(boundary_cell):
			cells.append(boundary_cell)
	return cells

func _hidden_grove_boundary_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(41, 53):
		cells.append(Vector2i(x, 5))
	for x in range(43, 53):
		cells.append(Vector2i(x, 9))
	for y in range(6, 10):
		cells.append(Vector2i(41, y))
		cells.append(Vector2i(52, y))
	return cells

func _forest_rock_cells() -> Array[Vector2i]:
	return [
		Vector2i(9, 8), Vector2i(20, 14), Vector2i(31, 9), Vector2i(12, 4),
		Vector2i(38, 13), Vector2i(47, 15), Vector2i(36, 21), Vector2i(24, 24), Vector2i(5, 23)
	]

func _beach_rock_cells() -> Array[Vector2i]:
	return [
		Vector2i(6, 6), Vector2i(25, 5), Vector2i(22, 11), Vector2i(35, 6),
		Vector2i(31, 14), Vector2i(44, 13), Vector2i(51, 12), Vector2i(3, 14)
	]

func _is_forest_edge_cell(cell: Vector2i) -> bool:
	return cell.x <= 2 or cell.x >= COLUMNS - 3 or cell.y <= 2 or cell.y >= ROWS - 3

func _is_natural_detail_cell(cell: Vector2i, salt: int) -> bool:
	if cell.x <= 1 or cell.y <= 1 or cell.x >= COLUMNS - 1 or cell.y >= ROWS - 1:
		return false
	return absi(cell.x * 19 + cell.y * 31 + season_index * 17 + salt) % 23 == 0

func _is_forest_stream_cell(cell: Vector2i) -> bool:
	if _forest_bridge_cells().has(cell):
		return false
	if cell.y < FOREST_STREAM_RECT.position.y or cell.y >= FOREST_STREAM_RECT.end.y:
		return false
	var center_x := 4 + int(round(sin(float(cell.y) * 0.72) * 1.4))
	return abs(cell.x - center_x) <= (1 if cell.y % 5 != 0 else 2)

func _forest_bridge_cells() -> Array[Vector2i]:
	return [
		FOREST_BRIDGE_CELL + Vector2i(-4, 0),
		FOREST_BRIDGE_CELL + Vector2i(-3, 0),
		FOREST_BRIDGE_CELL + Vector2i(-2, 0),
		FOREST_BRIDGE_CELL + Vector2i(-1, 0),
		FOREST_BRIDGE_CELL,
		FOREST_BRIDGE_CELL + Vector2i(1, 0),
		FOREST_BRIDGE_CELL + Vector2i(2, 0)
	]

func _forest_stream_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(FOREST_STREAM_RECT.position.y, FOREST_STREAM_RECT.end.y):
		for x in range(FOREST_STREAM_RECT.position.x, FOREST_STREAM_RECT.end.x):
			var cell := Vector2i(x, y)
			if _is_forest_stream_cell(cell):
				cells.append(cell)
	return cells

func _paint_forest_water() -> void:
	for cell in _forest_stream_cells():
		ground_layer.set_cell(cell, SOURCE_ID, TILE_WATER)

func _paint_forest_route_pacing() -> void:
	for cell in _forest_bridge_cells():
		ground_layer.set_cell(cell, SOURCE_ID, TILE_PEBBLE_PATH)
	for x in range(8, 16):
		ground_layer.set_cell(Vector2i(x, 18), SOURCE_ID, TILE_PATH)
	for x in range(16, FOREST_FORK_CELL.x + 1):
		ground_layer.set_cell(Vector2i(x, FOREST_FORK_CELL.y), SOURCE_ID, TILE_PATH)
	for y in range(FOREST_OLD_TRAIL_CELL.y + 1, FOREST_FORK_CELL.y + 1):
		ground_layer.set_cell(Vector2i(FOREST_OLD_TRAIL_CELL.x, y), SOURCE_ID, TILE_PEBBLE_PATH)
	for x in range(FOREST_OLD_TRAIL_CELL.x + 1, FOREST_LOOKOUT_CELL.x + 1):
		var y := FOREST_LOOKOUT_CELL.y + (1 if x > 48 and x % 3 == 0 else 0)
		ground_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_PEBBLE_PATH)
	for cell in [FOREST_BRIDGE_CELL, FOREST_FORK_CELL, FOREST_LOOKOUT_CELL]:
		ground_layer.set_cell(cell, SOURCE_ID, TILE_PEBBLE_PATH)
	# The visible path behind the fallen log makes the locked branch legible before it opens.
	for y in range(7, 11):
		ground_layer.set_cell(Vector2i(42, y), SOURCE_ID, TILE_PEBBLE_PATH)
	for x in range(42, FOREST_HIDDEN_GROVE_CHEST_CELL.x + 1):
		ground_layer.set_cell(Vector2i(x, 7), SOURCE_ID, TILE_MOSS_GRASS if x > 45 else TILE_PEBBLE_PATH)

func _paint_beach_route_pacing() -> void:
	for x in range(39, BEACH_MOUNTAIN_STELE_CELL.x + 1):
		var y := 12 if x < 44 else 11
		ground_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_PEBBLE_PATH)
	for y in range(11, BEACH_TIDE_END_CELL.y + 1):
		ground_layer.set_cell(Vector2i(BEACH_TIDE_END_CELL.x, y), SOURCE_ID, TILE_WET_SAND if y >= 14 else TILE_PEBBLE_PATH)
	for x in range(BEACH_TIDEPOOL_CELL.x + 2, BEACH_TIDE_END_CELL.x + 1):
		var y := BEACH_TIDE_END_CELL.y if x > 39 else 14
		ground_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_WET_SAND if x > 39 else TILE_SHELL_LINE_GROUND)

func _is_beach_tidepool_ground_cell(cell: Vector2i) -> bool:
	return Rect2i(BEACH_TIDEPOOL_CELL - Vector2i(1, 0), Vector2i(5, 3)).has_point(cell) or Rect2i(Vector2i(42, 15), Vector2i(6, 3)).has_point(cell)

func _beach_sea_tile_for_cell(cell: Vector2i) -> Vector2i:
	var deep := cell.y > BEACH_WATER_RECT.position.y + 5
	var roll := absi(cell.x * 31 + cell.y * 17) % 13
	if deep:
		if roll == 0:
			return TILE_SEA_DEEP_VARIANT_A
		if roll == 6:
			return TILE_SEA_DEEP_VARIANT_B
		return TILE_SEA_DEEP
	if roll == 0:
		return TILE_SEA_VARIANT_A
	if roll == 6:
		return TILE_SEA_VARIANT_B
	return TILE_SEA

func _paint_forest_ground_edges() -> void:
	var stream_cells := _forest_stream_cells()
	var stream_lookup := _cell_lookup(stream_cells)
	for cell in _expanded_neighbor_cells(stream_cells):
		if _can_replace_ground_for_transition(cell):
			ground_layer.set_cell(cell, SOURCE_ID, _forest_water_edge_tile(cell, stream_lookup))
	var lake_cells := _rect_cells(FOREST_LAKE_RECT)
	var lake_lookup := _cell_lookup(lake_cells)
	for cell in _expanded_neighbor_cells(lake_cells):
		if _can_replace_ground_for_transition(cell):
			ground_layer.set_cell(cell, SOURCE_ID, _forest_water_edge_tile(cell, lake_lookup))
	var path_cells := _forest_path_cells()
	var path_lookup := _cell_lookup(path_cells)
	for cell in _expanded_neighbor_cells(path_cells):
		if _can_replace_ground_for_transition(cell):
			ground_layer.set_cell(cell, SOURCE_ID, _forest_path_edge_tile(cell, path_lookup))
	for cell in _expanded_neighbor_cells(_forest_rock_cells()):
		if _can_replace_ground_for_transition(cell):
			ground_layer.set_cell(cell, SOURCE_ID, _rock_grass_edge_tile(cell))
	_paint_forest_dark_grass_edges()
	_paint_forest_broken_ground_fringe(path_lookup, stream_lookup, lake_lookup)
	_paint_winter_bare_edges()

func _paint_beach_ground_edges() -> void:
	var water_cells := _rect_cells(BEACH_WATER_RECT)
	var water_lookup := _cell_lookup(water_cells)
	for cell in _expanded_neighbor_cells(water_cells):
		if _can_replace_ground_for_transition(cell):
			ground_layer.set_cell(cell, SOURCE_ID, _beach_water_edge_tile(cell, water_lookup))
	for x in range(BEACH_WATER_RECT.position.x, BEACH_WATER_RECT.end.x):
		var wave_cell := Vector2i(x, BEACH_WATER_RECT.position.y - 1)
		if _can_replace_ground_for_transition(wave_cell):
			ground_layer.set_cell(wave_cell, SOURCE_ID, TILE_WET_SAND_BROKEN if x % 5 == 0 else TILE_WAVE_WET_SAND)
	var path_cells := _beach_path_cells()
	var path_lookup := _cell_lookup(path_cells)
	for cell in _expanded_neighbor_cells(path_cells):
		if _can_replace_ground_for_transition(cell):
			ground_layer.set_cell(cell, SOURCE_ID, _beach_path_edge_tile(cell, path_lookup))
	for cell in _expanded_neighbor_cells(_beach_rock_cells()):
		if _can_replace_ground_for_transition(cell):
			ground_layer.set_cell(cell, SOURCE_ID, _rock_sand_edge_tile(cell))
	_paint_beach_broken_ground_fringe(path_lookup, water_lookup)
	_paint_winter_bare_edges()

func _forest_water_edge_tile(cell: Vector2i, source_lookup: Dictionary) -> Vector2i:
	var mask := _direction_mask_to_source(cell, source_lookup)
	if mask.size() >= 3:
		return TILE_WATER_GRASS_BROKEN
	if _has_direction(mask, Vector2i.UP) and _has_direction(mask, Vector2i.RIGHT):
		return TILE_WATER_GRASS_CORNER
	if _has_direction(mask, Vector2i.DOWN) and _has_direction(mask, Vector2i.LEFT):
		return TILE_WATER_GRASS_CORNER
	if _has_direction(mask, Vector2i.DOWN) and _has_direction(mask, Vector2i.RIGHT):
		return TILE_WATER_GRASS_BROKEN
	if _has_direction(mask, Vector2i.UP) and _has_direction(mask, Vector2i.LEFT):
		return TILE_WATER_GRASS_BROKEN
	if _has_direction(mask, Vector2i.LEFT):
		return TILE_WATER_GRASS_HALF_L
	if _has_direction(mask, Vector2i.RIGHT):
		return TILE_WATER_GRASS_HALF_R
	if _has_direction(mask, Vector2i.UP):
		return TILE_WATER_GRASS_EDGE_TOP
	if _has_direction(mask, Vector2i.DOWN):
		return TILE_WATER_GRASS_BROKEN if _transition_noise(cell, 4, 0) else TILE_WATER_GRASS_EDGE
	if (cell.x + cell.y) % 9 == 0:
		return TILE_REED_WATER_EDGE
	if _transition_noise(cell, 7, 1):
		return TILE_WATER_GRASS_BROKEN
	return TILE_WATER_GRASS_EDGE

func _forest_path_edge_tile(cell: Vector2i, source_lookup: Dictionary) -> Vector2i:
	var mask := _direction_mask_to_source(cell, source_lookup)
	if mask.size() >= 3:
		return TILE_PATH_GRASS_CORNER
	if _has_diagonal_direction(mask):
		return TILE_PATH_GRASS_CORNER if not _transition_noise(cell, 4, 2) else TILE_ROCK_PATH_BROKEN
	if _has_direction(mask, Vector2i.LEFT):
		return TILE_PATH_GRASS_HALF_L
	if _has_direction(mask, Vector2i.RIGHT):
		return TILE_PATH_GRASS_HALF_R
	if _has_direction(mask, Vector2i.UP):
		return TILE_PATH_GRASS_EDGE_TOP
	if _has_direction(mask, Vector2i.DOWN):
		return TILE_PATH_GRASS_EDGE_BOTTOM
	if _transition_noise(cell, 6, 3):
		return TILE_PATH_GRASS_CORNER
	return TILE_PATH_GRASS_EDGE

func _beach_water_edge_tile(cell: Vector2i, source_lookup: Dictionary) -> Vector2i:
	var mask := _direction_mask_to_source(cell, source_lookup)
	if mask.size() >= 3:
		return TILE_WET_SAND_BROKEN
	if _has_diagonal_direction(mask):
		return TILE_WATER_SAND_CORNER if not _transition_noise(cell, 4, 4) else TILE_WET_SAND_BROKEN
	if _has_direction(mask, Vector2i.LEFT):
		return TILE_WATER_SAND_HALF_L
	if _has_direction(mask, Vector2i.RIGHT):
		return TILE_WET_SAND_HALF_R
	if _has_direction(mask, Vector2i.UP):
		return TILE_WATER_SAND_EDGE_TOP
	if _has_direction(mask, Vector2i.DOWN):
		return TILE_WET_SAND_BROKEN if _transition_noise(cell, 3, 5) else TILE_WATER_SAND_EDGE
	if _transition_noise(cell, 7, 6):
		return TILE_WATER_SAND_CORNER
	return TILE_WATER_SAND_EDGE

func _beach_path_edge_tile(cell: Vector2i, source_lookup: Dictionary) -> Vector2i:
	var mask := _direction_mask_to_source(cell, source_lookup)
	if mask.size() >= 3:
		return TILE_PEBBLE_PATH_HALF
	if _has_diagonal_direction(mask):
		return TILE_PATH_SAND_EDGE_BOTTOM if _has_direction(mask, Vector2i.DOWN) else TILE_PATH_SAND_EDGE_TOP
	if _has_direction(mask, Vector2i.LEFT) or _has_direction(mask, Vector2i.RIGHT):
		return TILE_PATH_SAND_EDGE
	if _has_direction(mask, Vector2i.UP):
		return TILE_PATH_SAND_EDGE_TOP
	if _has_direction(mask, Vector2i.DOWN):
		return TILE_PATH_SAND_EDGE_BOTTOM
	if _transition_noise(cell, 5, 7):
		return TILE_PEBBLE_PATH_HALF
	return TILE_PATH_SAND_EDGE

func _rock_grass_edge_tile(cell: Vector2i) -> Vector2i:
	if _transition_noise(cell, 3, 8):
		return TILE_ROCK_PATH_BROKEN
	if _transition_noise(cell, 5, 9):
		return TILE_DARK_GRASS_BROKEN
	return TILE_ROCK_GRASS_EDGE

func _rock_sand_edge_tile(cell: Vector2i) -> Vector2i:
	if _transition_noise(cell, 3, 10):
		return TILE_ROCK_SAND_BROKEN
	if _transition_noise(cell, 7, 11):
		return TILE_WET_SAND_BROKEN
	return TILE_ROCK_SAND_EDGE

func _direction_mask_to_source(cell: Vector2i, source_lookup: Dictionary) -> Array[Vector2i]:
	var directions: Array[Vector2i] = []
	for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if source_lookup.has(_cell_key(cell + offset)):
			directions.append(offset)
	return directions

func _has_direction(directions: Array[Vector2i], direction: Vector2i) -> bool:
	return directions.has(direction)

func _has_diagonal_direction(directions: Array[Vector2i]) -> bool:
	return directions.size() >= 2 and ((_has_direction(directions, Vector2i.LEFT) or _has_direction(directions, Vector2i.RIGHT)) and (_has_direction(directions, Vector2i.UP) or _has_direction(directions, Vector2i.DOWN)))

func _transition_noise(cell: Vector2i, divisor: int, salt: int) -> bool:
	return absi(cell.x * 37 + cell.y * 19 + season_index * 11 + salt * 13) % divisor == 0

func _paint_forest_broken_ground_fringe(path_lookup: Dictionary, stream_lookup: Dictionary, lake_lookup: Dictionary) -> void:
	for cell in _forest_path_cells():
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var edge_cell: Vector2i = cell + offset
			if not _can_replace_ground_for_transition(edge_cell):
				continue
			if path_lookup.has(_cell_key(edge_cell)):
				continue
			if _transition_noise(edge_cell, 9, 12):
				ground_layer.set_cell(edge_cell, SOURCE_ID, TILE_ROCK_PATH_BROKEN if offset.y == 0 else TILE_PATH_GRASS_CORNER)
	for lookup in [stream_lookup, lake_lookup]:
		for key in lookup.keys():
			var cell: Vector2i = _cell_from_key(str(key))
			for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var edge_cell: Vector2i = cell + offset
				if _can_replace_ground_for_transition(edge_cell) and _transition_noise(edge_cell, 10, 13):
					ground_layer.set_cell(edge_cell, SOURCE_ID, TILE_REED_WATER_EDGE if offset.y != 0 else TILE_WATER_GRASS_BROKEN)

func _paint_beach_broken_ground_fringe(path_lookup: Dictionary, water_lookup: Dictionary) -> void:
	for cell in _beach_path_cells():
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var edge_cell: Vector2i = cell + offset
			if not _can_replace_ground_for_transition(edge_cell):
				continue
			if path_lookup.has(_cell_key(edge_cell)):
				continue
			if _transition_noise(edge_cell, 8, 14):
				ground_layer.set_cell(edge_cell, SOURCE_ID, TILE_PEBBLE_PATH_HALF if offset.y == 0 else TILE_PATH_SAND_EDGE_BOTTOM)
	for key in water_lookup.keys():
		var cell: Vector2i = _cell_from_key(str(key))
		for offset in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]:
			var edge_cell: Vector2i = cell + offset
			if _can_replace_ground_for_transition(edge_cell) and _transition_noise(edge_cell, 7, 15):
				ground_layer.set_cell(edge_cell, SOURCE_ID, TILE_WET_SAND_BROKEN)

func _paint_forest_dark_grass_edges() -> void:
	var dark_edge_cells: Array[Vector2i] = []
	for x in range(3, COLUMNS - 3):
		dark_edge_cells.append(Vector2i(x, 3))
		dark_edge_cells.append(Vector2i(x, ROWS - 4))
	for y in range(4, ROWS - 4):
		dark_edge_cells.append(Vector2i(3, y))
		dark_edge_cells.append(Vector2i(COLUMNS - 4, y))
	for cell in dark_edge_cells:
		if not _can_replace_ground_for_transition(cell):
			continue
		var tile := TILE_DARK_GRASS_CORNER if (cell.x + cell.y) % 6 == 0 else TILE_DARK_GRASS_HALF_L
		if (cell.x * 3 + cell.y) % 11 == 0:
			tile = TILE_DARK_GRASS_BROKEN
		ground_layer.set_cell(cell, SOURCE_ID, tile)

func _paint_winter_bare_edges() -> void:
	if season_index != 3:
		return
	var winter_cells: Array[Vector2i] = []
	if map_id == MAP_FOREST:
		winter_cells = [FOREST_OLD_TRAIL_CELL + Vector2i(-2, 0), FOREST_OLD_TRAIL_CELL + Vector2i(-1, 1), FOREST_STUMP_CELL + Vector2i(2, 1), FOREST_CLEARING_CELL + Vector2i(1, 1)]
	else:
		winter_cells = [BEACH_MOUNTAIN_STELE_CELL + Vector2i(-1, 1), BEACH_DRIFTWOOD_CELL + Vector2i(2, 0), BEACH_TIDEPOOL_CELL + Vector2i(2, 1)]
	for cell in winter_cells:
		if _can_replace_ground_for_transition(cell):
			var tile := TILE_SNOW_BARE_BROKEN if (cell.x + cell.y) % 2 == 0 else TILE_SNOW_BARE_HALF_L
			if (cell.x + cell.y) % 5 == 0:
				tile = TILE_SNOW_BARE_CORNER
			ground_layer.set_cell(cell, SOURCE_ID, tile)

func _forest_path_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(2, ROWS):
		var path_x := 15 + (1 if y > 14 and y % 5 == 0 else 0)
		cells.append(Vector2i(path_x, y))
		if y > 18:
			cells.append(Vector2i(path_x - 1, y))
	for x in range(15, 48):
		var y := 10 + (1 if x > 34 and x % 4 < 2 else 0)
		cells.append(Vector2i(x, y))
	for x in range(28, 53):
		var y := 16 + (1 if x > 41 and x % 5 == 0 else 0)
		cells.append(Vector2i(x, y))
	for cell in _forest_bridge_cells():
		cells.append(cell)
	for x in range(8, 16):
		cells.append(Vector2i(x, 18))
	for x in range(16, FOREST_FORK_CELL.x + 1):
		cells.append(Vector2i(x, FOREST_FORK_CELL.y))
	for y in range(FOREST_OLD_TRAIL_CELL.y + 1, FOREST_FORK_CELL.y + 1):
		cells.append(Vector2i(FOREST_OLD_TRAIL_CELL.x, y))
	for x in range(FOREST_OLD_TRAIL_CELL.x + 1, FOREST_LOOKOUT_CELL.x + 1):
		var y := FOREST_LOOKOUT_CELL.y + (1 if x > 48 and x % 3 == 0 else 0)
		cells.append(Vector2i(x, y))
	for y in range(7, 11):
		cells.append(Vector2i(42, y))
	for x in range(42, FOREST_HIDDEN_GROVE_CHEST_CELL.x + 1):
		cells.append(Vector2i(x, 7))
	cells.append(FOREST_TRAIL_EXIT_CELL)
	return _unique_cells(cells)

func _beach_path_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(6, 45):
		cells.append(Vector2i(x, 3))
	for y in range(1, 15):
		cells.append(Vector2i(15, y))
	for x in range(5, 45):
		var y := 12 + (1 if x > 24 and x % 6 < 3 else 0)
		if x % 6 == 0:
			cells.append(Vector2i(x, y))
	for x in range(39, BEACH_MOUNTAIN_STELE_CELL.x + 1):
		var y := 12 if x < 44 else 11
		cells.append(Vector2i(x, y))
	for y in range(11, BEACH_TIDE_END_CELL.y + 1):
		cells.append(Vector2i(BEACH_TIDE_END_CELL.x, y))
	for x in range(BEACH_TIDEPOOL_CELL.x + 2, BEACH_TIDE_END_CELL.x + 1):
		var y := BEACH_TIDE_END_CELL.y if x > 39 else 14
		cells.append(Vector2i(x, y))
	return _unique_cells(cells)

func _expanded_neighbor_cells(cells: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var seen: Dictionary = {}
	var source: Dictionary = {}
	for cell in cells:
		source[_cell_key(cell)] = true
	for cell in cells:
		for offset in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var neighbor: Vector2i = cell + offset
			var key: String = _cell_key(neighbor)
			if source.has(key) or seen.has(key):
				continue
			seen[key] = true
			result.append(neighbor)
	return result

func _rect_cells(rect: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells.append(Vector2i(x, y))
	return cells

func _unique_cells(cells: Array[Vector2i]) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var seen: Dictionary = {}
	for cell in cells:
		var key: String = _cell_key(cell)
		if seen.has(key):
			continue
		seen[key] = true
		result.append(cell)
	return result

func _cell_lookup(cells: Array[Vector2i]) -> Dictionary:
	var result: Dictionary = {}
	for cell in cells:
		result[_cell_key(cell)] = true
	return result

func _paint_forest_landmark_ground_transitions() -> void:
	_paint_ground_patch(FOREST_STUMP_CELL + Vector2i(-1, 0), [
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(2, -1),
		Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(0, 1), Vector2i(1, 1)
	], TILE_LEAF_GRASS)
	_paint_ground_patch(FOREST_CLEARING_CELL, [
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(2, -1),
		Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)
	], TILE_MOSS_GRASS)
	_paint_ground_patch(FOREST_OLD_TRAIL_CELL, [
		Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)
	], TILE_PEBBLE_PATH)
	_paint_ground_patch(FOREST_OLD_TRAIL_CELL + Vector2i(0, -1), [
		Vector2i(0, 0), Vector2i(1, 0)
	], TILE_DARK_GRASS_BROKEN)
	_paint_ground_patch(FOREST_BRIDGE_CELL, [
		Vector2i(-2, -1), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(2, -1),
		Vector2i(-2, 1), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)
	], TILE_WATER_GRASS_EDGE)
	_paint_ground_patch(FOREST_FORK_CELL, [
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
		Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0),
		Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)
	], TILE_PATH_GRASS_EDGE)
	_paint_ground_patch(FOREST_LOOKOUT_CELL, [
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(2, -1),
		Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(0, 1), Vector2i(1, 1)
	], TILE_ROCK_GRASS_EDGE)
	_paint_ground_patch(FOREST_LOOKOUT_CELL + Vector2i(0, 2), [
		Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0)
	], TILE_PEBBLE_PATH_HALF)

func _paint_beach_landmark_ground_transitions() -> void:
	_paint_ground_patch(BEACH_SHELL_LINE_CELL, [
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
		Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)
	], TILE_SHELL_LINE_GROUND)
	_paint_ground_patch(BEACH_TIDEPOOL_CELL + Vector2i(-1, 0), [
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(2, -1),
		Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)
	], TILE_WET_SAND)
	_paint_ground_patch(BEACH_TIDEPOOL_CELL + Vector2i(2, 1), [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)
	], TILE_WET_SAND_HALF_R)
	_paint_ground_patch(BEACH_DRIFTWOOD_CELL, [
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(2, -1),
		Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)
	], TILE_SHELL_LINE_GROUND)
	_paint_ground_patch(BEACH_MOUNTAIN_STELE_CELL, [
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(2, -1),
		Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
		Vector2i(0, 1), Vector2i(1, 1)
	], TILE_ROCKY_SAND)
	_paint_ground_patch(BEACH_MOUNTAIN_STELE_CELL + Vector2i(0, 1), [
		Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)
	], TILE_PEBBLE_PATH_HALF)
	_paint_ground_patch(BEACH_TIDE_END_CELL, [
		Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
		Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0)
	], TILE_WET_SAND_BROKEN)

func _paint_ground_patch(anchor: Vector2i, offsets: Array[Vector2i], tile: Vector2i) -> void:
	for offset in offsets:
		var cell := anchor + offset
		if _can_replace_ground_for_transition(cell):
			ground_layer.set_cell(cell, SOURCE_ID, tile)

func _can_replace_ground_for_transition(cell: Vector2i) -> bool:
	if not _is_inside_map(cell):
		return false
	if map_id == MAP_FOREST:
		return not _is_forest_stream_cell(cell) and not FOREST_LAKE_RECT.has_point(cell)
	return not BEACH_WATER_RECT.has_point(cell)

func _forage_cells() -> Array[Vector2i]:
	if map_id == MAP_BEACH:
		return [BEACH_SHELL_LINE_CELL, BEACH_TIDEPOOL_CELL, BEACH_DRIFTWOOD_CELL, BEACH_TIDE_END_CELL, Vector2i(22, 12), Vector2i(34, 14), Vector2i(48, 13)]
	match season_index:
		0:
			return [FOREST_STUMP_CELL, FOREST_BRIDGE_CELL + Vector2i(3, 0), Vector2i(20, 10), FOREST_CLEARING_CELL, FOREST_OLD_TRAIL_CELL, FOREST_LOOKOUT_CELL, Vector2i(35, 16), Vector2i(49, 22)]
		1:
			return [FOREST_STUMP_CELL, FOREST_BRIDGE_CELL + Vector2i(3, 0), Vector2i(21, 13), Vector2i(29, 8), FOREST_OLD_TRAIL_CELL, FOREST_LOOKOUT_CELL, Vector2i(38, 17), Vector2i(50, 23)]
		2:
			return [Vector2i(10, 11), FOREST_BRIDGE_CELL + Vector2i(3, 0), Vector2i(20, 13), FOREST_CLEARING_CELL, Vector2i(32, 14), FOREST_OLD_TRAIL_CELL, FOREST_LOOKOUT_CELL, Vector2i(38, 17), Vector2i(50, 23)]
		_:
			return [Vector2i(11, 14), FOREST_BRIDGE_CELL + Vector2i(3, 0), Vector2i(26, 8), FOREST_OLD_TRAIL_CELL, FOREST_LOOKOUT_CELL, Vector2i(38, 17), Vector2i(50, 23)]

func _paint_forest_season_decor() -> void:
	match season_index:
		0:
			for cell in [Vector2i(13, 13), Vector2i(24, 10), Vector2i(34, 16), Vector2i(46, 22)]:
				object_layer.set_cell(cell, SOURCE_ID, TILE_SPRING_FLOWER)
		1:
			for cell in [Vector2i(10, 13), Vector2i(27, 10), Vector2i(36, 16), Vector2i(48, 21)]:
				object_layer.set_cell(cell, SOURCE_ID, TILE_HERB)
		2:
			for cell in [Vector2i(12, 13), Vector2i(28, 10), Vector2i(37, 18), Vector2i(49, 24)]:
				object_layer.set_cell(cell, SOURCE_ID, TILE_CHESTNUT)
		_:
			for cell in [Vector2i(10, 14), Vector2i(26, 10), Vector2i(38, 18), Vector2i(49, 23)]:
				object_layer.set_cell(cell, SOURCE_ID, TILE_MUSHROOM)

func _paint_beach_season_decor() -> void:
	match season_index:
		0:
			for cell in [Vector2i(7, 13), Vector2i(23, 12), Vector2i(34, 14), Vector2i(48, 13)]:
				object_layer.set_cell(cell, SOURCE_ID, TILE_SHELL)
		1:
			for cell in [Vector2i(9, 13), Vector2i(25, 12), Vector2i(35, 14), Vector2i(49, 13)]:
				object_layer.set_cell(cell, SOURCE_ID, TILE_CORAL)
		2:
			for cell in [Vector2i(6, 13), Vector2i(22, 12), Vector2i(36, 13), Vector2i(47, 14)]:
				object_layer.set_cell(cell, SOURCE_ID, TILE_DRIFTWOOD)
		_:
			for cell in [Vector2i(9, 13), Vector2i(24, 12), Vector2i(37, 14), Vector2i(50, 13)]:
				object_layer.set_cell(cell, SOURCE_ID, TILE_SEA_GLASS)

func _landmark_tile_for_cell(cell: Vector2i) -> Vector2i:
	match landmark_key(cell):
		"old_stump":
			return TILE_OLD_STUMP_L
		"forest_clearing":
			return TILE_FOREST_CLEARING_L
		"old_trail":
			return TILE_OLD_TRAIL_SIGN_L
		"old_bridge", "forest_fork":
			return TILE_SIGN
		"mountain_lookout", "mountain_trail":
			return TILE_MOUNTAIN_STELE_L
		"shell_line":
			return TILE_SHELL
		"tidepool":
			return TILE_TIDEPOOL_L
		"driftwood_pile":
			return TILE_DRIFTWOOD_PILE_L
		"tide_end":
			return TILE_SEA_GLASS
		_:
			return Vector2i(-1, -1)

func _paint_landmark_for_cell(cell: Vector2i) -> void:
	match landmark_key(cell):
		"old_stump":
			_paint_landmark_pair(cell + Vector2i(-1, 0), TILE_OLD_STUMP_L, TILE_OLD_STUMP_R)
		"forest_clearing":
			_paint_landmark_pair(cell, TILE_FOREST_CLEARING_L, TILE_FOREST_CLEARING_R)
		"old_trail":
			_paint_landmark_pair(cell, TILE_OLD_TRAIL_SIGN_L, TILE_OLD_TRAIL_SIGN_R)
		"old_bridge", "forest_fork":
			object_layer.set_cell(cell, SOURCE_ID, TILE_SIGN)
		"mountain_lookout":
			_paint_landmark_pair(cell, TILE_MOUNTAIN_STELE_L, TILE_MOUNTAIN_STELE_R)
		"shell_line":
			_paint_landmark_pair(cell, TILE_SHELL, TILE_SHELL)
		"tidepool":
			_paint_landmark_pair(cell + Vector2i(-1, 0), TILE_TIDEPOOL_L, TILE_TIDEPOOL_R)
		"driftwood_pile":
			_paint_landmark_pair(cell, TILE_DRIFTWOOD_PILE_L, TILE_DRIFTWOOD_PILE_R)
		"mountain_trail":
			_paint_landmark_pair(cell, TILE_MOUNTAIN_STELE_L, TILE_MOUNTAIN_STELE_R)
		"tide_end":
			object_layer.set_cell(cell, SOURCE_ID, TILE_SEA_GLASS)

func _paint_landmark_pair(left_cell: Vector2i, left_tile: Vector2i, right_tile: Vector2i) -> void:
	if not _is_inside_map(left_cell):
		return
	object_layer.set_cell(left_cell, SOURCE_ID, left_tile)
	var right_cell := left_cell + Vector2i.RIGHT
	if _is_inside_map(right_cell):
		object_layer.set_cell(right_cell, SOURCE_ID, right_tile)

func _paint_visible_forage_items() -> void:
	for cell in _forage_cells():
		if has_forage_item(cell):
			object_layer.set_cell(cell, SOURCE_ID, _forage_tile_for_item(get_forage_item(cell)))

func _is_inside_map(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < COLUMNS and cell.y >= 0 and cell.y < ROWS

func _cell_key(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]

func _cell_from_key(key: String) -> Vector2i:
	var parts := key.split(",")
	if parts.size() < 2:
		return Vector2i.ZERO
	return Vector2i(int(parts[0]), int(parts[1]))

func _forage_tile_for_item(item_id: String) -> Vector2i:
	match item_id:
		"wild_berry":
			return TILE_BERRY
		"forest_mushroom", "rain_mushroom":
			return TILE_MUSHROOM
		"wild_herb":
			return TILE_HERB
		"spring_flower":
			return TILE_SPRING_FLOWER
		"autumn_chestnut":
			return TILE_CHESTNUT
		"coral":
			return TILE_CORAL
		"driftwood":
			return TILE_DRIFTWOOD
		"winter_sea_glass":
			return TILE_SEA_GLASS
		"beach_shell":
			return TILE_SHELL
		_:
			return TILE_SHELL if map_id == MAP_BEACH else TILE_FLOWER

func _season_accent_color() -> Color:
	match season_index:
		0:
			return Color("f7b6d2")
		1:
			return Color("fff06a")
		2:
			return Color("e47a34")
		_:
			return Color("dff5ff")

func _fill_tile(image: Image, tile: Vector2i, color: Color) -> void:
	image.fill_rect(Rect2i(tile * TILE_SIZE, Vector2i(TILE_SIZE, TILE_SIZE)), color)

func _rect_in_tile(image: Image, tile: Vector2i, rect: Rect2i, color: Color) -> void:
	image.fill_rect(Rect2i(tile * TILE_SIZE + rect.position, rect.size), color)

func _circle_in_tile(image: Image, tile: Vector2i, center: Vector2i, radius: int, color: Color) -> void:
	var origin := tile * TILE_SIZE
	var radius_squared := radius * radius
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			var offset := Vector2i(x, y) - center
			if offset.length_squared() <= radius_squared:
				var pixel := origin + Vector2i(x, y)
				if pixel.x >= 0 and pixel.y >= 0 and pixel.x < image.get_width() and pixel.y < image.get_height():
					image.set_pixelv(pixel, color)

func _line_in_tile(image: Image, tile: Vector2i, from_point: Vector2i, to_point: Vector2i, color: Color, width := 1) -> void:
	var delta := to_point - from_point
	var steps: int = maxi(abs(delta.x), abs(delta.y))
	if steps <= 0:
		_circle_in_tile(image, tile, from_point, max(1, width), color)
		return
	for step in range(steps + 1):
		var t := float(step) / float(steps)
		var point := Vector2i(roundi(lerpf(float(from_point.x), float(to_point.x), t)), roundi(lerpf(float(from_point.y), float(to_point.y), t)))
		_circle_in_tile(image, tile, point, max(1, width), color)

func _draw_tile_dots(image: Image, tile: Vector2i, color: Color) -> void:
	for y in range(4, TILE_SIZE, 8):
		for x in range((y / 8) % 8, TILE_SIZE, 16):
			image.set_pixel(tile.x * TILE_SIZE + x, tile.y * TILE_SIZE + y, color)

func _paint_water_tile(image: Image, tile: Vector2i, base_color: Color, beach_wave := false) -> void:
	_fill_tile(image, tile, base_color)
	var highlight := Color("e8fbff") if beach_wave else Color("b8ebff")
	var mid := Color("b5edf1") if beach_wave else Color("7fd3f4")
	for line in [
		{"rect": Rect2i(4, 6, 9, 1), "color": highlight},
		{"rect": Rect2i(18, 9, 7, 1), "color": mid},
		{"rect": Rect2i(7, 16, 13, 2), "color": highlight},
		{"rect": Rect2i(23, 20, 6, 1), "color": mid.lightened(0.16)},
		{"rect": Rect2i(3, 26, 10, 1), "color": mid},
	]:
		_rect_in_tile(image, tile, line["rect"], line["color"])
	for point in [Vector2i(14, 7), Vector2i(27, 11), Vector2i(12, 22), Vector2i(24, 26)]:
		image.set_pixel(tile.x * TILE_SIZE + point.x, tile.y * TILE_SIZE + point.y, highlight.lightened(0.12))
	if beach_wave:
		_rect_in_tile(image, tile, Rect2i(0, 23, TILE_SIZE, 9), Color("d6bf79"))

func _paint_sea_variant_tile(image: Image, tile: Vector2i, base_color: Color, deep := false, variant := 1) -> void:
	_fill_tile(image, tile, base_color)
	_rect_in_tile(image, tile, Rect2i(0, 0, TILE_SIZE, 4), base_color.lightened(0.05))
	_rect_in_tile(image, tile, Rect2i(0, 27, TILE_SIZE, 5), base_color.darkened(0.10 if deep else 0.06))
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
		image.set_pixel(tile.x * TILE_SIZE + point.x, tile.y * TILE_SIZE + point.y, foam.lightened(0.10))

func _paint_sign_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(14, 18, 4, 10), Color("5a3a22"))
	_rect_in_tile(image, tile, Rect2i(5, 7, 22, 13), Color("ead28a"))
	_rect_in_tile(image, tile, Rect2i(8, 10, 16, 2), Color("5a3a22"))
	_rect_in_tile(image, tile, Rect2i(8, 15, 16, 2), Color("5a3a22"))

func _paint_forage_tile(image: Image, tile: Vector2i, kind: String) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	match kind:
		"berry":
			_rect_in_tile(image, tile, Rect2i(13, 13, 6, 14), Color("22391f"))
			_rect_in_tile(image, tile, Rect2i(14, 14, 4, 12), Color("3f7f46"))
			_rect_in_tile(image, tile, Rect2i(9, 10, 7, 7), Color("4f2431"))
			_rect_in_tile(image, tile, Rect2i(16, 8, 7, 7), Color("4f2431"))
			_rect_in_tile(image, tile, Rect2i(13, 15, 7, 7), Color("4f2431"))
			_rect_in_tile(image, tile, Rect2i(10, 11, 5, 5), Color("b43f5a"))
			_rect_in_tile(image, tile, Rect2i(17, 9, 5, 5), Color("d8566e"))
			_rect_in_tile(image, tile, Rect2i(14, 16, 5, 5), Color("8e2f52"))
			_rect_in_tile(image, tile, Rect2i(12, 12, 1, 1), Color("ffd4d9"))
		"mushroom":
			_rect_in_tile(image, tile, Rect2i(13, 14, 7, 12), Color("5b3a27"))
			_rect_in_tile(image, tile, Rect2i(14, 15, 5, 10), Color("efe2c1"))
			_rect_in_tile(image, tile, Rect2i(7, 8, 19, 10), Color("5d2f2c"))
			_rect_in_tile(image, tile, Rect2i(8, 9, 17, 8), Color("b7634a"))
			_rect_in_tile(image, tile, Rect2i(11, 11, 3, 2), Color("f2d8b8"))
			_rect_in_tile(image, tile, Rect2i(18, 11, 3, 2), Color("f2d8b8"))
			_rect_in_tile(image, tile, Rect2i(15, 16, 2, 1), Color("fff2d2"))
		"herb":
			_rect_in_tile(image, tile, Rect2i(14, 16, 5, 11), Color("203f25"))
			_rect_in_tile(image, tile, Rect2i(15, 17, 3, 9), Color("3e7f45"))
			_rect_in_tile(image, tile, Rect2i(8, 13, 11, 6), Color("254d2b"))
			_rect_in_tile(image, tile, Rect2i(15, 10, 11, 6), Color("2d5d32"))
			_rect_in_tile(image, tile, Rect2i(9, 14, 9, 4), Color("58a85f"))
			_rect_in_tile(image, tile, Rect2i(16, 11, 9, 4), Color("7ac06f"))
			_rect_in_tile(image, tile, Rect2i(11, 7, 7, 7), Color("4d6b35"))
			_rect_in_tile(image, tile, Rect2i(12, 8, 5, 5), Color("d9f0a0"))
			_rect_in_tile(image, tile, Rect2i(20, 12, 2, 1), Color("eaffbd"))
		"spring_flower":
			_rect_in_tile(image, tile, Rect2i(14, 14, 5, 13), Color("244727"))
			_rect_in_tile(image, tile, Rect2i(15, 15, 3, 11), Color("4a8a45"))
			_rect_in_tile(image, tile, Rect2i(9, 8, 14, 11), Color("6a3c5a"))
			_rect_in_tile(image, tile, Rect2i(10, 9, 12, 9), Color("f5a3c7"))
			_rect_in_tile(image, tile, Rect2i(14, 12, 4, 4), Color("ffe67a"))
			_rect_in_tile(image, tile, Rect2i(11, 10, 2, 2), Color("fff0f8"))
		"chestnut":
			_rect_in_tile(image, tile, Rect2i(8, 11, 17, 14), Color("4b2e22"))
			_rect_in_tile(image, tile, Rect2i(9, 12, 15, 12), Color("8b4d2f"))
			_rect_in_tile(image, tile, Rect2i(13, 9, 8, 5), Color("b36b3f"))
			_rect_in_tile(image, tile, Rect2i(16, 8, 3, 4), Color("5c3a25"))
			_rect_in_tile(image, tile, Rect2i(13, 13, 3, 2), Color("d89b61"))
		"coral":
			_rect_in_tile(image, tile, Rect2i(15, 13, 4, 13), Color("ef7f74"))
			_rect_in_tile(image, tile, Rect2i(9, 12, 5, 4), Color("ff9a87"))
			_rect_in_tile(image, tile, Rect2i(19, 9, 4, 9), Color("ff9a87"))
			_rect_in_tile(image, tile, Rect2i(11, 22, 13, 3), Color("d65c63"))
		"driftwood":
			_rect_in_tile(image, tile, Rect2i(7, 17, 19, 6), Color("8b6a45"))
			_rect_in_tile(image, tile, Rect2i(10, 14, 8, 4), Color("a58255"))
			_rect_in_tile(image, tile, Rect2i(12, 20, 10, 1), Color("5f472e"))
		"sea_glass":
			_rect_in_tile(image, tile, Rect2i(10, 13, 7, 10), Color("7fe6db"))
			_rect_in_tile(image, tile, Rect2i(18, 11, 6, 9), Color("b7f4ff"))
			_rect_in_tile(image, tile, Rect2i(12, 15, 2, 2), Color("ecffff"))
			_rect_in_tile(image, tile, Rect2i(20, 13, 2, 2), Color("ecffff"))

func _paint_landmark_fallback_tiles(image: Image) -> void:
	_paint_wide_stump_fallback(image, TILE_OLD_STUMP_L, TILE_OLD_STUMP_R)
	_paint_wide_sign_fallback(image, TILE_OLD_TRAIL_SIGN_L, TILE_OLD_TRAIL_SIGN_R)
	_paint_wide_flower_fallback(image, TILE_FOREST_CLEARING_L, TILE_FOREST_CLEARING_R)
	_paint_wide_tidepool_fallback(image, TILE_TIDEPOOL_L, TILE_TIDEPOOL_R)
	_paint_wide_driftwood_fallback(image, TILE_DRIFTWOOD_PILE_L, TILE_DRIFTWOOD_PILE_R)
	_paint_wide_stele_fallback(image, TILE_MOUNTAIN_STELE_L, TILE_MOUNTAIN_STELE_R)

func _paint_transition_fallback_tiles(image: Image) -> void:
	_fill_tile(image, TILE_LEAF_GRASS, Color("6b9f55"))
	_draw_tile_dots(image, TILE_LEAF_GRASS, Color("537f43"))
	for point in [Vector2i(7, 9), Vector2i(16, 13), Vector2i(24, 8), Vector2i(10, 22), Vector2i(21, 25)]:
		_line_in_tile(image, TILE_LEAF_GRASS, point, point + Vector2i(4, 2), Color("c9823a"), 2)
	_fill_tile(image, TILE_MOSS_GRASS, Color("5f974f"))
	_draw_tile_dots(image, TILE_MOSS_GRASS, Color("8cc36a"))
	_rect_in_tile(image, TILE_MOSS_GRASS, Rect2i(4, 8, 9, 5), Color("8cc36a"))
	_rect_in_tile(image, TILE_MOSS_GRASS, Rect2i(17, 12, 11, 6), Color("8cc36a"))
	_fill_tile(image, TILE_WET_SAND, Color("c9ad6b"))
	_rect_in_tile(image, TILE_WET_SAND, Rect2i(0, 21, TILE_SIZE, 5), Color("a98f67"))
	_rect_in_tile(image, TILE_WET_SAND, Rect2i(0, 25, TILE_SIZE, 2), Color("dfeee2"))
	_fill_tile(image, TILE_SHELL_LINE_GROUND, Color("d6bf79"))
	_draw_tile_dots(image, TILE_SHELL_LINE_GROUND, Color("bfa461"))
	for point in [Vector2i(6, 18), Vector2i(13, 15), Vector2i(21, 19), Vector2i(27, 14)]:
		_circle_in_tile(image, TILE_SHELL_LINE_GROUND, point, 3, Color("f8f1dc"))
	_fill_tile(image, TILE_PEBBLE_PATH, Color("b98f58"))
	_draw_tile_dots(image, TILE_PEBBLE_PATH, Color("8f6f45"))
	for point in [Vector2i(7, 10), Vector2i(15, 8), Vector2i(24, 12), Vector2i(10, 22), Vector2i(20, 24)]:
		_circle_in_tile(image, TILE_PEBBLE_PATH, point, 2, Color("8f9998"))
	_fill_tile(image, TILE_ROCKY_SAND, Color("d6bf79"))
	_draw_tile_dots(image, TILE_ROCKY_SAND, Color("bfa461"))
	for rect in [Rect2i(4, 18, 8, 4), Rect2i(15, 12, 10, 5), Rect2i(22, 23, 7, 3)]:
		_rect_in_tile(image, TILE_ROCKY_SAND, rect, Color("7f8582"))
	_fill_tile(image, TILE_PATH_GRASS_EDGE, Color("6fa85b"))
	_draw_tile_dots(image, TILE_PATH_GRASS_EDGE, Color("568f49"))
	_rect_in_tile(image, TILE_PATH_GRASS_EDGE, Rect2i(0, 11, TILE_SIZE, 10), Color("b98f58"))
	_rect_in_tile(image, TILE_PATH_GRASS_EDGE, Rect2i(0, 9, 9, 2), Color("84b66b"))
	_rect_in_tile(image, TILE_PATH_GRASS_EDGE, Rect2i(21, 20, 11, 2), Color("84b66b"))
	for point in [Vector2i(5, 9), Vector2i(24, 8), Vector2i(10, 23), Vector2i(27, 24)]:
		_line_in_tile(image, TILE_PATH_GRASS_EDGE, point, point + Vector2i(3, -4), Color("4f8a43"), 1)
	for point in [Vector2i(8, 14), Vector2i(20, 18)]:
		_circle_in_tile(image, TILE_PATH_GRASS_EDGE, point, 2, Color("8f6f45"))
	_fill_tile(image, TILE_PATH_SAND_EDGE, Color("d6bf79"))
	_draw_tile_dots(image, TILE_PATH_SAND_EDGE, Color("bfa461"))
	_rect_in_tile(image, TILE_PATH_SAND_EDGE, Rect2i(0, 11, TILE_SIZE, 10), Color("b98f58"))
	_rect_in_tile(image, TILE_PATH_SAND_EDGE, Rect2i(3, 21, 26, 2), Color("a98f67"))
	_rect_in_tile(image, TILE_PATH_SAND_EDGE, Rect2i(0, 9, 12, 2), Color("e2c987"))
	_rect_in_tile(image, TILE_PATH_SAND_EDGE, Rect2i(22, 20, 10, 2), Color("e2c987"))
	for point in [Vector2i(7, 15), Vector2i(25, 18)]:
		_circle_in_tile(image, TILE_PATH_SAND_EDGE, point, 2, Color("f3e4c7"))
	_fill_tile(image, TILE_WATER_GRASS_EDGE, Color("68a65a"))
	_rect_in_tile(image, TILE_WATER_GRASS_EDGE, Rect2i(0, 19, TILE_SIZE, 13), Color("3f8ec4"))
	_rect_in_tile(image, TILE_WATER_GRASS_EDGE, Rect2i(0, 17, TILE_SIZE, 2), Color("93b66d"))
	_rect_in_tile(image, TILE_WATER_GRASS_EDGE, Rect2i(2, 15, 10, 2), Color("7bad5f"))
	_rect_in_tile(image, TILE_WATER_GRASS_EDGE, Rect2i(19, 18, 9, 2), Color("7bad5f"))
	for x in [4, 11, 24]:
		_line_in_tile(image, TILE_WATER_GRASS_EDGE, Vector2i(x, 17), Vector2i(x + 2, 9), Color("4f8a43"), 1)
	_rect_in_tile(image, TILE_WATER_GRASS_EDGE, Rect2i(5, 24, 12, 1), Color("7fd3f4"))
	_fill_tile(image, TILE_WATER_SAND_EDGE, Color("d6bf79"))
	_rect_in_tile(image, TILE_WATER_SAND_EDGE, Rect2i(0, 16, TILE_SIZE, 16), Color("5fbccf"))
	_rect_in_tile(image, TILE_WATER_SAND_EDGE, Rect2i(0, 14, TILE_SIZE, 3), Color("c9ad6b"))
	_rect_in_tile(image, TILE_WATER_SAND_EDGE, Rect2i(2, 12, 10, 2), Color("e0c783"))
	_rect_in_tile(image, TILE_WATER_SAND_EDGE, Rect2i(20, 15, 9, 2), Color("a98f67"))
	_rect_in_tile(image, TILE_WATER_SAND_EDGE, Rect2i(2, 18, 18, 2), Color("eef8e8"))
	_rect_in_tile(image, TILE_WATER_SAND_EDGE, Rect2i(21, 24, 9, 1), Color("b5edf1"))
	_fill_tile(image, TILE_WAVE_WET_SAND, Color("c9ad6b"))
	for y in [9, 16, 23]:
		_rect_in_tile(image, TILE_WAVE_WET_SAND, Rect2i(3, y, 14, 2), Color("eef8e8"))
	_fill_tile(image, TILE_ROCK_GRASS_EDGE, Color("638f4f"))
	_rect_in_tile(image, TILE_ROCK_GRASS_EDGE, Rect2i(16, 10, 12, 6), Color("7f8582"))
	_fill_tile(image, TILE_ROCK_SAND_EDGE, Color("d6bf79"))
	_rect_in_tile(image, TILE_ROCK_SAND_EDGE, Rect2i(16, 10, 12, 6), Color("7f8582"))
	_fill_tile(image, TILE_REED_WATER_EDGE, Color("3f8ec4"))
	_rect_in_tile(image, TILE_REED_WATER_EDGE, Rect2i(0, 0, TILE_SIZE, 5), Color("5e7f45"))
	_paint_extra_transition_fallback_tiles(image)

func _paint_extra_transition_fallback_tiles(image: Image) -> void:
	_fill_tile(image, TILE_DARK_GRASS_BROKEN, Color("5f974f"))
	_draw_tile_dots(image, TILE_DARK_GRASS_BROKEN, Color("4f8244"))
	for rect in [Rect2i(0, 18, 12, 7), Rect2i(9, 11, 13, 9), Rect2i(21, 20, 10, 6)]:
		_rect_in_tile(image, TILE_DARK_GRASS_BROKEN, rect, Color("3f6f3f"))
	_rect_in_tile(image, TILE_DARK_GRASS_BROKEN, Rect2i(4, 7, 9, 3), Color("8cc36a"))
	for point in [Vector2i(8, 20), Vector2i(18, 15), Vector2i(26, 22)]:
		_line_in_tile(image, TILE_DARK_GRASS_BROKEN, point, point + Vector2i(3, -5), Color("2e5a34"), 1)
	_fill_tile(image, TILE_WET_SAND_HALF_R, Color("c9ad6b"))
	_draw_tile_dots(image, TILE_WET_SAND_HALF_R, Color("a98f67"))
	_rect_in_tile(image, TILE_WET_SAND_HALF_R, Rect2i(15, 0, 17, TILE_SIZE), Color("8fb9b8"))
	_rect_in_tile(image, TILE_WET_SAND_HALF_R, Rect2i(13, 0, 3, TILE_SIZE), Color("dfeee2"))
	_rect_in_tile(image, TILE_WET_SAND_HALF_R, Rect2i(12, 5, 2, 8), Color("a98f67"))
	_rect_in_tile(image, TILE_WET_SAND_HALF_R, Rect2i(14, 19, 2, 7), Color("eef8e8"))
	_rect_in_tile(image, TILE_WET_SAND_HALF_R, Rect2i(20, 10, 9, 2), Color("eef8e8"))
	_rect_in_tile(image, TILE_WET_SAND_HALF_R, Rect2i(19, 22, 11, 1), Color("b5edf1"))
	_fill_tile(image, TILE_PEBBLE_PATH_HALF, Color("6fa85b"))
	_draw_tile_dots(image, TILE_PEBBLE_PATH_HALF, Color("568f49"))
	_rect_in_tile(image, TILE_PEBBLE_PATH_HALF, Rect2i(0, 15, TILE_SIZE, 17), Color("b98f58"))
	_rect_in_tile(image, TILE_PEBBLE_PATH_HALF, Rect2i(0, 13, 12, 2), Color("84b66b"))
	_rect_in_tile(image, TILE_PEBBLE_PATH_HALF, Rect2i(19, 14, 13, 2), Color("84b66b"))
	for point in [Vector2i(7, 18), Vector2i(15, 21), Vector2i(25, 26)]:
		_circle_in_tile(image, TILE_PEBBLE_PATH_HALF, point, 2, Color("8f9998"))
	for blade in [Vector2i(5, 13), Vector2i(22, 11), Vector2i(28, 14)]:
		_line_in_tile(image, TILE_PEBBLE_PATH_HALF, blade, blade + Vector2i(2, -5), Color("4f8a43"), 1)
	_fill_tile(image, TILE_SNOW_BARE_CORNER, Color("e8f2f6"))
	_draw_tile_dots(image, TILE_SNOW_BARE_CORNER, Color("c8d8de"))
	_rect_in_tile(image, TILE_SNOW_BARE_CORNER, Rect2i(14, 15, 18, 17), Color("8a714a"))
	_rect_in_tile(image, TILE_SNOW_BARE_CORNER, Rect2i(20, 11, 12, 5), Color("8a714a"))
	_rect_in_tile(image, TILE_SNOW_BARE_CORNER, Rect2i(13, 14, 16, 3), Color("f8fbff"))
	_rect_in_tile(image, TILE_SNOW_BARE_CORNER, Rect2i(18, 10, 11, 3), Color("f8fbff"))
	_rect_in_tile(image, TILE_SNOW_BARE_CORNER, Rect2i(10, 18, 6, 2), Color("c8d8de"))
	_rect_in_tile(image, TILE_SNOW_BARE_CORNER, Rect2i(24, 8, 4, 2), Color("dce8ed"))
	_paint_oriented_transition_fallback_tile(image, TILE_WATER_GRASS_HALF_L, Color("68a65a"), Color("3f8ec4"), Color("5e7f45"), "left")
	_paint_oriented_transition_fallback_tile(image, TILE_WATER_GRASS_HALF_R, Color("68a65a"), Color("3f8ec4"), Color("5e7f45"), "right")
	_paint_oriented_transition_fallback_tile(image, TILE_WATER_GRASS_EDGE_TOP, Color("68a65a"), Color("3f8ec4"), Color("5e7f45"), "top")
	_paint_oriented_transition_fallback_tile(image, TILE_WATER_SAND_EDGE_TOP, Color("d6bf79"), Color("5fbccf"), Color("a98f67"), "top")
	_paint_oriented_transition_fallback_tile(image, TILE_PATH_GRASS_EDGE_TOP, Color("6fa85b"), Color("b98f58"), Color("8f6f45"), "top")
	_paint_oriented_transition_fallback_tile(image, TILE_PATH_GRASS_EDGE_BOTTOM, Color("6fa85b"), Color("b98f58"), Color("8f6f45"), "bottom")
	_paint_oriented_transition_fallback_tile(image, TILE_PATH_SAND_EDGE_TOP, Color("d6bf79"), Color("b98f58"), Color("a98f67"), "top")
	_paint_oriented_transition_fallback_tile(image, TILE_PATH_SAND_EDGE_BOTTOM, Color("d6bf79"), Color("b98f58"), Color("a98f67"), "bottom")

func _paint_oriented_transition_fallback_tile(image: Image, tile: Vector2i, base: Color, fill: Color, rim: Color, orientation: String) -> void:
	_fill_tile(image, tile, base)
	match orientation:
		"left":
			_rect_in_tile(image, tile, Rect2i(0, 0, 16, TILE_SIZE), fill)
			_rect_in_tile(image, tile, Rect2i(14, 0, 3, TILE_SIZE), rim)
		"right":
			_rect_in_tile(image, tile, Rect2i(16, 0, 16, TILE_SIZE), fill)
			_rect_in_tile(image, tile, Rect2i(15, 0, 3, TILE_SIZE), rim)
		"top":
			_rect_in_tile(image, tile, Rect2i(0, 0, TILE_SIZE, 15), fill)
			_rect_in_tile(image, tile, Rect2i(0, 14, TILE_SIZE, 3), rim)
		_:
			_rect_in_tile(image, tile, Rect2i(0, 17, TILE_SIZE, 15), fill)
			_rect_in_tile(image, tile, Rect2i(0, 15, TILE_SIZE, 3), rim)
	_draw_tile_dots(image, tile, base.darkened(0.12))

func _paint_wide_stump_fallback(image: Image, left_tile: Vector2i, right_tile: Vector2i) -> void:
	_fill_tile(image, left_tile, Color(0, 0, 0, 0))
	_fill_tile(image, right_tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, left_tile, Rect2i(14, 14, 18, 13), Color("5f3c25"))
	_rect_in_tile(image, right_tile, Rect2i(0, 14, 12, 13), Color("5f3c25"))
	_rect_in_tile(image, left_tile, Rect2i(17, 11, 15, 5), Color("8a5a34"))
	_rect_in_tile(image, right_tile, Rect2i(0, 11, 9, 5), Color("8a5a34"))
	_circle_in_tile(image, left_tile, Vector2i(29, 10), 4, Color("b7634a"))
	_circle_in_tile(image, right_tile, Vector2i(5, 9), 4, Color("b7634a"))

func _paint_wide_sign_fallback(image: Image, left_tile: Vector2i, right_tile: Vector2i) -> void:
	_fill_tile(image, left_tile, Color(0, 0, 0, 0))
	_fill_tile(image, right_tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, left_tile, Rect2i(28, 9, 4, 20), Color("5a3a22"))
	_rect_in_tile(image, right_tile, Rect2i(0, 9, 4, 20), Color("5a3a22"))
	_rect_in_tile(image, left_tile, Rect2i(8, 10, 24, 10), Color("9b6a3c"))
	_rect_in_tile(image, right_tile, Rect2i(0, 10, 16, 10), Color("9b6a3c"))
	_line_in_tile(image, left_tile, Vector2i(13, 18), Vector2i(24, 12), Color("5a3a22"), 2)
	_line_in_tile(image, right_tile, Vector2i(1, 12), Vector2i(11, 17), Color("5a3a22"), 2)

func _paint_wide_flower_fallback(image: Image, left_tile: Vector2i, right_tile: Vector2i) -> void:
	_fill_tile(image, left_tile, Color(0, 0, 0, 0))
	_fill_tile(image, right_tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, left_tile, Rect2i(5, 24, 27, 4), Color("4f8a43"))
	_rect_in_tile(image, right_tile, Rect2i(0, 24, 25, 4), Color("4f8a43"))
	for point in [Vector2i(10, 17), Vector2i(18, 13), Vector2i(27, 18)]:
		_circle_in_tile(image, left_tile, point, 4, Color("f7b6d2"))
	for point in [Vector2i(4, 16), Vector2i(12, 12), Vector2i(21, 18)]:
		_circle_in_tile(image, right_tile, point, 4, Color("fff0a8"))

func _paint_wide_tidepool_fallback(image: Image, left_tile: Vector2i, right_tile: Vector2i) -> void:
	_fill_tile(image, left_tile, Color(0, 0, 0, 0))
	_fill_tile(image, right_tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, left_tile, Rect2i(7, 14, 25, 13), Color("6e766f"))
	_rect_in_tile(image, right_tile, Rect2i(0, 14, 21, 13), Color("6e766f"))
	_rect_in_tile(image, left_tile, Rect2i(11, 16, 21, 8), Color("4aa0a8"))
	_rect_in_tile(image, right_tile, Rect2i(0, 16, 15, 8), Color("4aa0a8"))
	_circle_in_tile(image, left_tile, Vector2i(27, 22), 2, Color("ff9a87"))

func _paint_wide_driftwood_fallback(image: Image, left_tile: Vector2i, right_tile: Vector2i) -> void:
	_fill_tile(image, left_tile, Color(0, 0, 0, 0))
	_fill_tile(image, right_tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, left_tile, Rect2i(7, 18, 25, 6), Color("74563a"))
	_rect_in_tile(image, right_tile, Rect2i(0, 18, 15, 6), Color("74563a"))
	_rect_in_tile(image, left_tile, Rect2i(15, 13, 17, 5), Color("a58255"))
	_rect_in_tile(image, right_tile, Rect2i(0, 13, 12, 5), Color("a58255"))

func _paint_wide_stele_fallback(image: Image, left_tile: Vector2i, right_tile: Vector2i) -> void:
	_fill_tile(image, left_tile, Color(0, 0, 0, 0))
	_fill_tile(image, right_tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, left_tile, Rect2i(19, 8, 13, 20), Color("596064"))
	_rect_in_tile(image, right_tile, Rect2i(0, 8, 7, 20), Color("596064"))
	_rect_in_tile(image, left_tile, Rect2i(21, 5, 11, 5), Color("8f9998"))
	_rect_in_tile(image, right_tile, Rect2i(0, 5, 5, 5), Color("8f9998"))

class ForageHighlightOverlay:
	extends Node2D

	var map: OutdoorMap

	func _draw() -> void:
		if map == null:
			return
		for cell in map.highlighted_forage_cells:
			var center := Vector2(cell * OutdoorMap.TILE_SIZE) + Vector2(OutdoorMap.TILE_SIZE, OutdoorMap.TILE_SIZE) * 0.5
			var pulse := 0.55 + 0.25 * sin(Time.get_ticks_msec() / 260.0 + float(cell.x + cell.y))
			var color := Color(1.0, 0.90, 0.42, 0.35 + pulse * 0.25)
			draw_circle(center, 15.0 + pulse * 2.0, Color(color.r, color.g, color.b, 0.10))
			draw_arc(center, 15.0 + pulse * 2.0, 0.0, TAU, 28, color, 1.4)
			draw_line(center + Vector2(-3, -13), center + Vector2(3, -13), Color(1.0, 0.96, 0.72, 0.85), 1.0)
			draw_line(center + Vector2(0, -16), center + Vector2(0, -10), Color(1.0, 0.96, 0.72, 0.85), 1.0)
			draw_circle(center + Vector2(10, -9), 1.8, Color(1.0, 1.0, 0.82, 0.85))
			draw_circle(center + Vector2(-11, 7), 1.4, Color(1.0, 1.0, 0.82, 0.70))

	func _process(_delta: float) -> void:
		if map != null and not map.highlighted_forage_cells.is_empty():
			queue_redraw()

class OutdoorSeasonVisualOverlay:
	extends Node2D

	var map: OutdoorMap

	func _draw() -> void:
		if map == null:
			return
		draw_rect(Rect2(Vector2.ZERO, Vector2(OutdoorMap.COLUMNS * OutdoorMap.TILE_SIZE, OutdoorMap.ROWS * OutdoorMap.TILE_SIZE)), _season_tint())
		if map.map_id == OutdoorMap.MAP_BEACH:
			_draw_beach_atmosphere()
		else:
			_draw_forest_atmosphere()

	func _season_tint() -> Color:
		match map.season_index:
			0:
				return Color(0.78, 1.0, 0.72, 0.040)
			1:
				return Color(1.0, 0.83, 0.34, 0.045)
			2:
				return Color(1.0, 0.52, 0.22, 0.065)
			_:
				return Color(0.80, 0.92, 1.0, 0.115)

	func _draw_forest_atmosphere() -> void:
		_draw_forest_season_content_layers()
		for cell in _forest_decor_cells():
			_draw_forest_cell_decor(cell)
		_draw_forest_path_edges()
		_draw_forest_water_edges()

	func _draw_beach_atmosphere() -> void:
		_draw_beach_season_content_layers()
		for cell in _beach_decor_cells():
			_draw_beach_cell_decor(cell)
		_draw_beach_tide_line()
		_draw_mountain_stele_season_edge()

	func _forest_decor_cells() -> Array[Vector2i]:
		match map.season_index:
			0:
				return [Vector2i(9, 12), Vector2i(14, 14), Vector2i(23, 9), Vector2i(29, 11), Vector2i(35, 17), Vector2i(45, 21), Vector2i(50, 23)]
			1:
				return [Vector2i(8, 9), Vector2i(18, 12), Vector2i(27, 9), Vector2i(34, 15), Vector2i(42, 17), Vector2i(49, 22)]
			2:
				return [Vector2i(10, 12), Vector2i(13, 15), Vector2i(24, 11), Vector2i(31, 16), Vector2i(38, 18), Vector2i(45, 12), Vector2i(50, 24)]
			_:
				return [Vector2i(9, 13), Vector2i(18, 11), Vector2i(26, 9), Vector2i(34, 17), Vector2i(42, 18), Vector2i(49, 23)]

	func _beach_decor_cells() -> Array[Vector2i]:
		match map.season_index:
			0:
				return [Vector2i(7, 13), Vector2i(18, 12), Vector2i(27, 14), Vector2i(38, 13), Vector2i(49, 12)]
			1:
				return [Vector2i(9, 13), Vector2i(22, 12), Vector2i(31, 14), Vector2i(41, 13), Vector2i(50, 11)]
			2:
				return [Vector2i(6, 13), Vector2i(17, 12), Vector2i(29, 14), Vector2i(40, 12), Vector2i(49, 13)]
			_:
				return [Vector2i(8, 13), Vector2i(20, 12), Vector2i(28, 14), Vector2i(39, 13), Vector2i(50, 12)]

	func _draw_forest_cell_decor(cell: Vector2i) -> void:
		var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
		match map.season_index:
			0:
				_draw_petal_cluster(origin, Color("f8b8d4"), Color("fff0a8"))
				_draw_tender_grass(origin)
			1:
				_draw_sun_grass(origin)
				_draw_insect_dot(origin + Vector2(24, 16))
			2:
				_draw_leaf_cluster(origin)
				_draw_chestnuts(origin + Vector2(13, 12))
			_:
				_draw_snow_cluster(origin)
				_draw_cold_shadow(origin + Vector2(3, 22))

	func _draw_beach_cell_decor(cell: Vector2i) -> void:
		var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
		match map.season_index:
			0:
				_draw_shell_specks(origin, Color("f7ead0"))
				_draw_tide_grass(origin)
			1:
				_draw_heat_sand(origin)
				_draw_insect_dot(origin + Vector2(23, 13))
			2:
				_draw_dry_grass(origin)
				_draw_leaf_cluster(origin + Vector2(2, -1))
			_:
				_draw_shell_specks(origin, Color("dff7ff"))
				draw_circle(origin + Vector2(21, 13), 2.0, Color("b7f4ff", 0.72))
				_draw_cold_shadow(origin + Vector2(3, 23))

	func _draw_forest_season_content_layers() -> void:
		match map.season_index:
			0:
				for cell in [Vector2i(25, 8), Vector2i(27, 8), Vector2i(29, 8), Vector2i(12, 11), Vector2i(34, 13), Vector2i(43, 20)]:
					_draw_flower_patch(Vector2(cell * OutdoorMap.TILE_SIZE))
				for cell in [Vector2i(9, 8), Vector2i(30, 10), Vector2i(48, 21)]:
					_draw_light_leaf_canopy_hint(Vector2(cell * OutdoorMap.TILE_SIZE), Color("a8e98a", 0.30))
			1:
				for cell in [Vector2i(10, 10), Vector2i(22, 7), Vector2i(34, 14), Vector2i(45, 18), Vector2i(50, 22)]:
					_draw_butterfly(Vector2(cell * OutdoorMap.TILE_SIZE) + Vector2(16, 13), Color("fff06a", 0.68))
				for cell in [Vector2i(22, 5), Vector2i(25, 6), Vector2i(6, 12), Vector2i(4, 17), Vector2i(27, 8)]:
					_draw_water_glints(Vector2(cell * OutdoorMap.TILE_SIZE), Color(1.0, 0.96, 0.62, 0.30))
				for cell in [Vector2i(17, 12), Vector2i(38, 16)]:
					_draw_deep_green_patch(Vector2(cell * OutdoorMap.TILE_SIZE))
			2:
				for cell in [Vector2i(14, 13), Vector2i(21, 13), Vector2i(30, 15), Vector2i(39, 17), Vector2i(46, 12), Vector2i(50, 23), Vector2i(25, 10)]:
					_draw_leaf_carpet(Vector2(cell * OutdoorMap.TILE_SIZE))
				for cell in [Vector2i(13, 14), Vector2i(31, 16), Vector2i(44, 12)]:
					_draw_chestnuts(Vector2(cell * OutdoorMap.TILE_SIZE) + Vector2(11, 12))
				for cell in [Vector2i(8, 5), Vector2i(36, 4), Vector2i(48, 17)]:
					_draw_light_leaf_canopy_hint(Vector2(cell * OutdoorMap.TILE_SIZE), Color("e18634", 0.34))
			_:
				for cell in [Vector2i(11, 11), Vector2i(28, 8), Vector2i(45, 12), Vector2i(38, 17), Vector2i(50, 22)]:
					_draw_bare_branch(Vector2(cell * OutdoorMap.TILE_SIZE) + Vector2(15, 23))
				for cell in [Vector2i(4, 4), Vector2i(6, 12), Vector2i(23, 4), Vector2i(27, 8), Vector2i(4, 18), Vector2i(24, 5)]:
					_draw_ice_edge(Vector2(cell * OutdoorMap.TILE_SIZE))
				for cell in [Vector2i(7, 7), Vector2i(35, 6), Vector2i(47, 18)]:
					_draw_light_leaf_canopy_hint(Vector2(cell * OutdoorMap.TILE_SIZE), Color("dff4ff", 0.24))

	func _draw_beach_season_content_layers() -> void:
		match map.season_index:
			0:
				for cell in [Vector2i(7, 12), Vector2i(23, 13), Vector2i(34, 13), Vector2i(48, 12)]:
					_draw_flower_patch(Vector2(cell * OutdoorMap.TILE_SIZE) + Vector2(0, 5))
			1:
				for cell in [Vector2i(5, 15), Vector2i(16, 18), Vector2i(31, 19), Vector2i(45, 21), Vector2i(50, 18)]:
					_draw_water_glints(Vector2(cell * OutdoorMap.TILE_SIZE), Color(1.0, 0.96, 0.64, 0.34))
				for cell in [Vector2i(13, 12), Vector2i(39, 12), Vector2i(49, 13)]:
					_draw_butterfly(Vector2(cell * OutdoorMap.TILE_SIZE) + Vector2(16, 12), Color("fff06a", 0.54))
				for cell in [Vector2i(10, 14), Vector2i(36, 14)]:
					_draw_heat_haze(Vector2(cell * OutdoorMap.TILE_SIZE))
			2:
				for cell in [Vector2i(6, 13), Vector2i(18, 12), Vector2i(40, 12), Vector2i(49, 13), Vector2i(28, 14)]:
					_draw_dry_grass(Vector2(cell * OutdoorMap.TILE_SIZE))
					_draw_leaf_cluster(Vector2(cell * OutdoorMap.TILE_SIZE) + Vector2(0, -3))
			_:
				for cell in [Vector2i(4, 16), Vector2i(14, 16), Vector2i(27, 16), Vector2i(41, 16), Vector2i(51, 16), Vector2i(45, 17)]:
					_draw_ice_edge(Vector2(cell * OutdoorMap.TILE_SIZE))
				for cell in [Vector2i(12, 13), Vector2i(39, 12)]:
					_draw_bare_branch(Vector2(cell * OutdoorMap.TILE_SIZE) + Vector2(16, 23))

	func _draw_forest_path_edges() -> void:
		for cell in [Vector2i(15, 12), Vector2i(15, 20), Vector2i(27, 10), Vector2i(36, 11), Vector2i(45, 16), Vector2i(51, 12)]:
			var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
			match map.season_index:
				0:
					_draw_petal_cluster(origin + Vector2(1, 1), Color("f6a9ce"), Color("fff0a8"))
				1:
					draw_line(origin + Vector2(5, 24), origin + Vector2(15, 22), Color(0.80, 0.68, 0.32, 0.34), 1.2)
				2:
					_draw_leaf_cluster(origin + Vector2(0, 2))
				_:
					draw_line(origin + Vector2(3, 8), origin + Vector2(29, 8), Color(0.92, 0.98, 1.0, 0.42), 2.0)
					draw_line(origin + Vector2(4, 25), origin + Vector2(26, 23), Color(1.0, 1.0, 1.0, 0.35), 1.4)

	func _draw_forest_water_edges() -> void:
		for cell in [Vector2i(6, 5), Vector2i(3, 10), Vector2i(6, 15), Vector2i(4, 21), Vector2i(22, 4), Vector2i(28, 8)]:
			var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
			match map.season_index:
				0:
					draw_circle(origin + Vector2(18, 11), 1.8, Color("f8b8d4", 0.72))
					draw_circle(origin + Vector2(23, 19), 1.4, Color("fff0a8", 0.58))
				1:
					draw_line(origin + Vector2(8, 11), origin + Vector2(22, 10), Color(1.0, 1.0, 0.74, 0.28), 1.2)
				2:
					draw_line(origin + Vector2(6, 21), origin + Vector2(15, 25), Color("c9823a", 0.58), 2.0)
				_:
					draw_line(origin + Vector2(4, 6), origin + Vector2(28, 7), Color(0.92, 0.98, 1.0, 0.46), 1.6)

	func _draw_beach_tide_line() -> void:
		var y := float(OutdoorMap.BEACH_WATER_RECT.position.y * OutdoorMap.TILE_SIZE - 6)
		for x in range(0, OutdoorMap.COLUMNS * OutdoorMap.TILE_SIZE, OutdoorMap.TILE_SIZE):
			var wave_offset := sin(float(x) * 0.025) * 2.5
			var color := Color(0.93, 0.98, 1.0, 0.44)
			if map.season_index == 1:
				color = Color(1.0, 0.94, 0.62, 0.38)
			elif map.season_index == 2:
				color = Color(0.83, 0.70, 0.48, 0.34)
			elif map.season_index == 3:
				color = Color(0.86, 0.97, 1.0, 0.58)
			draw_line(Vector2(x + 4, y + wave_offset), Vector2(x + 24, y + 1.0 + wave_offset), color, 1.6)
		if map.season_index == 3:
			for cell in [Vector2i(7, 15), Vector2i(18, 15), Vector2i(29, 15), Vector2i(42, 15), Vector2i(51, 15)]:
				_draw_snow_cluster(Vector2(cell * OutdoorMap.TILE_SIZE))

	func _draw_mountain_stele_season_edge() -> void:
		var origin := Vector2(OutdoorMap.BEACH_MOUNTAIN_STELE_CELL * OutdoorMap.TILE_SIZE)
		match map.season_index:
			0:
				_draw_petal_cluster(origin + Vector2(-7, 2), Color("f6a9ce"), Color("fff0a8"))
			1:
				draw_arc(origin + Vector2(32, 23), 13.0, PI * 0.08, PI * 0.92, 16, Color(1.0, 0.90, 0.36, 0.30), 1.5)
			2:
				_draw_leaf_cluster(origin + Vector2(-2, 1))
				_draw_leaf_cluster(origin + Vector2(17, 10))
			_:
				draw_line(origin + Vector2(-5, 7), origin + Vector2(54, 8), Color(0.90, 0.98, 1.0, 0.44), 2.0)
				_draw_snow_cluster(origin + Vector2(10, 5))

	func _draw_petal_cluster(origin: Vector2, petal: Color, center: Color) -> void:
		draw_circle(origin + Vector2(9, 12), 1.8, petal)
		draw_circle(origin + Vector2(15, 16), 1.5, center)
		draw_circle(origin + Vector2(22, 11), 1.7, petal)
		draw_circle(origin + Vector2(18, 23), 1.3, Color(petal.r, petal.g, petal.b, 0.58))

	func _draw_tender_grass(origin: Vector2) -> void:
		for offset in [Vector2(7, 25), Vector2(13, 23), Vector2(20, 24), Vector2(25, 21)]:
			draw_line(origin + offset, origin + offset + Vector2(2, -8), Color("8ad36c", 0.44), 1.0)

	func _draw_tide_grass(origin: Vector2) -> void:
		for offset in [Vector2(9, 25), Vector2(18, 24), Vector2(25, 22)]:
			draw_line(origin + offset, origin + offset + Vector2(1, -7), Color("8abf71", 0.34), 1.0)

	func _draw_insect_dot(center: Vector2) -> void:
		draw_circle(center, 1.6, Color("1f2a22", 0.52))
		draw_circle(center + Vector2(3, -1), 1.0, Color("fff06a", 0.38))

	func _draw_chestnuts(origin: Vector2) -> void:
		draw_circle(origin + Vector2(2, 5), 2.3, Color("7a4228", 0.72))
		draw_circle(origin + Vector2(8, 2), 2.0, Color("9b5a31", 0.70))
		draw_circle(origin + Vector2(11, 6), 1.2, Color("d8a05a", 0.68))

	func _draw_cold_shadow(origin: Vector2) -> void:
		draw_rect(Rect2(origin, Vector2(25, 5)), Color("8aaec0", 0.10))

	func _draw_light_leaf_canopy_hint(origin: Vector2, color: Color) -> void:
		draw_circle(origin + Vector2(8, 7), 4.0, color)
		draw_circle(origin + Vector2(18, 5), 5.0, Color(color.r, color.g, color.b, color.a * 0.82))
		draw_circle(origin + Vector2(25, 11), 3.5, Color(color.r, color.g, color.b, color.a * 0.70))

	func _draw_sun_grass(origin: Vector2) -> void:
		draw_line(origin + Vector2(9, 24), origin + Vector2(12, 18), Color(0.90, 0.78, 0.28, 0.42), 1.2)
		draw_line(origin + Vector2(19, 26), origin + Vector2(22, 20), Color(0.82, 0.72, 0.22, 0.36), 1.2)
		draw_circle(origin + Vector2(24, 12), 1.7, Color(1.0, 0.90, 0.32, 0.48))

	func _draw_deep_green_patch(origin: Vector2) -> void:
		for offset in [Vector2(8, 25), Vector2(13, 23), Vector2(18, 25), Vector2(24, 22)]:
			draw_line(origin + offset, origin + offset + Vector2(1, -10), Color("2f7f3d", 0.42), 1.2)
			draw_line(origin + offset + Vector2(2, 0), origin + offset + Vector2(5, -7), Color("5fb34a", 0.36), 1.0)

	func _draw_leaf_cluster(origin: Vector2) -> void:
		draw_line(origin + Vector2(8, 12), origin + Vector2(13, 15), Color("b8612c", 0.68), 2.0)
		draw_line(origin + Vector2(20, 18), origin + Vector2(25, 20), Color("d68a2d", 0.62), 2.0)
		draw_circle(origin + Vector2(16, 24), 2.2, Color("c9823a", 0.60))

	func _draw_snow_cluster(origin: Vector2) -> void:
		draw_circle(origin + Vector2(10, 12), 2.0, Color(1.0, 1.0, 1.0, 0.70))
		draw_circle(origin + Vector2(19, 17), 2.5, Color(0.88, 0.96, 1.0, 0.62))
		draw_circle(origin + Vector2(25, 24), 1.6, Color(1.0, 1.0, 1.0, 0.55))

	func _draw_flower_patch(origin: Vector2) -> void:
		for offset in [Vector2(8, 18), Vector2(14, 14), Vector2(21, 18), Vector2(25, 12)]:
			draw_line(origin + offset + Vector2(0, 6), origin + offset, Color(0.42, 0.72, 0.32, 0.36), 1.0)
			draw_circle(origin + offset, 2.0, Color("f8b8d4", 0.72))
			draw_circle(origin + offset + Vector2(1, 0), 0.9, Color("fff0a8", 0.68))

	func _draw_butterfly(center: Vector2, color: Color) -> void:
		draw_circle(center + Vector2(-3, -1), 2.4, color)
		draw_circle(center + Vector2(3, -1), 2.4, color)
		draw_line(center + Vector2(0, -3), center + Vector2(0, 4), Color(0.30, 0.24, 0.15, color.a), 1.0)

	func _draw_water_glints(origin: Vector2, color: Color) -> void:
		draw_line(origin + Vector2(5, 10), origin + Vector2(22, 9), color, 1.4)
		draw_line(origin + Vector2(13, 19), origin + Vector2(28, 17), Color(color.r, color.g, color.b, color.a * 0.72), 1.0)
		draw_circle(origin + Vector2(24, 12), 1.4, Color(1.0, 1.0, 0.88, color.a * 0.82))

	func _draw_leaf_carpet(origin: Vector2) -> void:
		draw_circle(origin + Vector2(8, 15), 3.0, Color("c9823a", 0.62))
		draw_circle(origin + Vector2(17, 20), 2.6, Color("b8612c", 0.58))
		draw_line(origin + Vector2(21, 12), origin + Vector2(28, 16), Color("d68a2d", 0.54), 1.8)
		draw_line(origin + Vector2(11, 24), origin + Vector2(17, 26), Color("8d4a2e", 0.46), 1.5)

	func _draw_bare_branch(origin: Vector2) -> void:
		draw_line(origin + Vector2(-9, 4), origin + Vector2(8, -7), Color("6a4a35", 0.48), 1.6)
		draw_line(origin + Vector2(-2, -1), origin + Vector2(7, 5), Color("6a4a35", 0.40), 1.1)
		draw_line(origin + Vector2(1, -2), origin + Vector2(-4, -8), Color("6a4a35", 0.36), 1.0)

	func _draw_ice_edge(origin: Vector2) -> void:
		draw_rect(Rect2(origin + Vector2(3, 7), Vector2(25, 4)), Color(0.82, 0.94, 1.0, 0.28))
		draw_line(origin + Vector2(5, 13), origin + Vector2(27, 12), Color(0.95, 1.0, 1.0, 0.42), 1.2)

	func _draw_shell_specks(origin: Vector2, color: Color) -> void:
		draw_circle(origin + Vector2(9, 18), 2.0, color)
		draw_line(origin + Vector2(16, 21), origin + Vector2(22, 20), Color(color.r, color.g, color.b, 0.70), 1.2)
		draw_circle(origin + Vector2(25, 13), 1.4, Color(color.r, color.g, color.b, 0.58))

	func _draw_heat_sand(origin: Vector2) -> void:
		draw_line(origin + Vector2(6, 12), origin + Vector2(17, 11), Color(1.0, 0.86, 0.36, 0.30), 1.1)
		draw_line(origin + Vector2(15, 21), origin + Vector2(28, 22), Color(1.0, 0.76, 0.26, 0.26), 1.1)

	func _draw_heat_haze(origin: Vector2) -> void:
		draw_arc(origin + Vector2(14, 13), 9.0, PI * 0.05, PI * 0.65, 12, Color(1.0, 0.88, 0.36, 0.20), 1.1)
		draw_arc(origin + Vector2(22, 19), 7.0, PI * 1.05, PI * 1.72, 12, Color(1.0, 0.78, 0.28, 0.16), 1.0)

	func _draw_dry_grass(origin: Vector2) -> void:
		draw_line(origin + Vector2(9, 24), origin + Vector2(13, 17), Color("b8863f", 0.50), 1.3)
		draw_line(origin + Vector2(20, 25), origin + Vector2(17, 18), Color("8e6b3c", 0.44), 1.3)

class OutdoorMotionOverlay:
	extends Node2D

	var map: OutdoorMap
	var motion_time := 0.0

	func _process(delta: float) -> void:
		if map == null or not map.visible:
			return
		motion_time += delta
		queue_redraw()

	func _draw() -> void:
		if map == null:
			return
		if map.map_id == OutdoorMap.MAP_BEACH:
			_draw_beach_motion()
		else:
			_draw_forest_motion()
		if map.season_index == 3:
			_draw_winter_snow()

	func _draw_forest_motion() -> void:
		for cell in _animated_tree_cells():
			_draw_tree_sway(cell)
		_draw_stream_flow()
		_draw_lake_shimmer()

	func _draw_beach_motion() -> void:
		_draw_sea_waves()
		_draw_tidepool_shimmer()

	func _animated_tree_cells() -> Array[Vector2i]:
		return [
			Vector2i(3, 2), Vector2i(8, 3), Vector2i(18, 2), Vector2i(29, 3),
			Vector2i(10, 6), Vector2i(31, 6), Vector2i(8, 14), Vector2i(25, 14),
			Vector2i(36, 4), Vector2i(42, 4), Vector2i(50, 5), Vector2i(47, 17),
			Vector2i(32, 24), Vector2i(41, 25), Vector2i(50, 22)
		]

	func _draw_tree_sway(cell: Vector2i) -> void:
		var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
		var sway := sin(motion_time * 1.45 + float(cell.x * 0.6 + cell.y * 0.35)) * 2.4
		var leaf_color := _tree_highlight_color()
		draw_arc(origin + Vector2(16.0 + sway, 12.0), 11.0, PI * 1.05, PI * 1.78, 12, leaf_color, 1.5)
		draw_circle(origin + Vector2(10.0 + sway * 0.7, 10.0), 1.6, Color(leaf_color.r, leaf_color.g, leaf_color.b, leaf_color.a * 0.85))
		draw_circle(origin + Vector2(22.0 + sway * 0.5, 14.0), 1.4, Color(leaf_color.r, leaf_color.g, leaf_color.b, leaf_color.a * 0.65))

	func _tree_highlight_color() -> Color:
		match map.season_index:
			0:
				return Color(0.78, 1.0, 0.62, 0.24)
			1:
				return Color(1.0, 0.90, 0.38, 0.20)
			2:
				return Color(1.0, 0.50, 0.18, 0.26)
			_:
				return Color(0.92, 0.98, 1.0, 0.30)

	func _draw_stream_flow() -> void:
		for y in range(OutdoorMap.FOREST_STREAM_RECT.position.y, OutdoorMap.FOREST_STREAM_RECT.end.y, 2):
			var center_x := 4 + int(round(sin(float(y) * 0.72) * 1.4))
			var phase := fmod(motion_time * 18.0 + float(y * 5), 24.0)
			var origin := Vector2(center_x * OutdoorMap.TILE_SIZE, y * OutdoorMap.TILE_SIZE)
			var color := Color(0.78, 0.94, 1.0, 0.34)
			draw_line(origin + Vector2(phase - 8.0, 11.0), origin + Vector2(phase + 8.0, 10.0), color, 1.4)
			draw_line(origin + Vector2(phase - 18.0, 22.0), origin + Vector2(phase - 5.0, 22.0), Color(color.r, color.g, color.b, 0.22), 1.1)

	func _draw_lake_shimmer() -> void:
		for index in range(5):
			var x := OutdoorMap.FOREST_LAKE_RECT.position.x * OutdoorMap.TILE_SIZE + 16.0 + index * 35.0
			var y := OutdoorMap.FOREST_LAKE_RECT.position.y * OutdoorMap.TILE_SIZE + 18.0 + sin(motion_time * 1.2 + float(index)) * 9.0
			var pulse := 0.45 + 0.25 * sin(motion_time * 2.0 + float(index))
			draw_line(Vector2(x, y), Vector2(x + 18.0, y + 1.5), Color(0.80, 0.96, 1.0, 0.20 + pulse * 0.18), 1.4)

	func _draw_sea_waves() -> void:
		var water_top := OutdoorMap.BEACH_WATER_RECT.position.y * OutdoorMap.TILE_SIZE
		for row in range(4):
			var y := water_top + 20.0 + row * 54.0
			for x in range(0, OutdoorMap.COLUMNS * OutdoorMap.TILE_SIZE, 96):
				var phase := fmod(motion_time * (18.0 + row * 2.0) + float(x) * 0.18, 54.0)
				var start := Vector2(float(x) + phase - 18.0, y + sin(motion_time + float(x) * 0.01) * 2.0)
				var color := Color(0.86, 0.98, 1.0, 0.30 - row * 0.035)
				draw_line(start, start + Vector2(32.0, 1.0), color, 1.5)
				draw_line(start + Vector2(46.0, 8.0), start + Vector2(66.0, 8.5), Color(color.r, color.g, color.b, color.a * 0.62), 1.1)

	func _draw_tidepool_shimmer() -> void:
		for cell in [OutdoorMap.BEACH_TIDEPOOL_CELL, Vector2i(43, 16), Vector2i(45, 16)]:
			var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
			var pulse := 0.5 + 0.5 * sin(motion_time * 2.7 + float(cell.x))
			draw_arc(origin + Vector2(15, 16), 9.0 + pulse * 2.0, PI * 0.10, PI * 0.85, 14, Color(0.78, 1.0, 1.0, 0.18 + pulse * 0.14), 1.3)
			draw_circle(origin + Vector2(22, 13), 1.3 + pulse * 0.6, Color(0.93, 1.0, 1.0, 0.30 + pulse * 0.20))

	func _draw_winter_snow() -> void:
		for index in range(22):
			var x := fmod(float(index * 83) + motion_time * (9.0 + float(index % 4) * 2.0), float(OutdoorMap.COLUMNS * OutdoorMap.TILE_SIZE))
			var y := fmod(float(index * 47) + motion_time * (14.0 + float(index % 3) * 3.0), float(OutdoorMap.ROWS * OutdoorMap.TILE_SIZE))
			var drift := sin(motion_time * 0.8 + float(index)) * 5.0
			var alpha := 0.28 + float(index % 5) * 0.045
			draw_circle(Vector2(x + drift, y), 1.2 + float(index % 3) * 0.35, Color(1.0, 1.0, 1.0, alpha))

class RouteRewardOverlay:
	extends Node2D

	var map: OutdoorMap
	var motion_time := 0.0

	func _process(delta: float) -> void:
		if map == null or not map.visible:
			return
		motion_time += delta
		if _has_route_rewards():
			queue_redraw()

	func _draw() -> void:
		if map == null:
			return
		if map.map_id == OutdoorMap.MAP_BEACH:
			_draw_beach_route_rewards()
		else:
			_draw_forest_route_rewards()

	func _has_route_rewards() -> bool:
		if map == null:
			return false
		if map.map_id == OutdoorMap.MAP_BEACH:
			return map.has_forage_item(OutdoorMap.BEACH_TIDE_END_CELL)
		return map.has_forage_item(_forest_bridge_reward_cell()) or map.has_forage_item(OutdoorMap.FOREST_LOOKOUT_CELL)

	func _draw_forest_route_rewards() -> void:
		var bridge_cell := _forest_bridge_reward_cell()
		if map.has_forage_item(bridge_cell):
			_draw_bridge_herb_glint(bridge_cell)
		if map.has_forage_item(OutdoorMap.FOREST_LOOKOUT_CELL):
			_draw_lookout_wind_glint(OutdoorMap.FOREST_LOOKOUT_CELL)

	func _draw_beach_route_rewards() -> void:
		if not map.has_forage_item(OutdoorMap.BEACH_TIDE_END_CELL):
			return
		_draw_tide_end_shell_glint(OutdoorMap.BEACH_TIDE_END_CELL)
		if map.season_index == 1 or str(map.get_forage_item(OutdoorMap.BEACH_TIDE_END_CELL)) == "coral":
			_draw_tide_end_fish_shadow(OutdoorMap.BEACH_TIDE_END_CELL)

	func _forest_bridge_reward_cell() -> Vector2i:
		return OutdoorMap.FOREST_BRIDGE_CELL + Vector2i(3, 0)

	func _cell_center(cell: Vector2i) -> Vector2:
		return Vector2(cell * OutdoorMap.TILE_SIZE) + Vector2(OutdoorMap.TILE_SIZE, OutdoorMap.TILE_SIZE) * 0.5

	func _draw_bridge_herb_glint(cell: Vector2i) -> void:
		var center := _cell_center(cell)
		var pulse := 0.5 + 0.5 * sin(motion_time * 3.4)
		draw_circle(center + Vector2(0, -4), 12.0 + pulse * 2.0, Color(1.0, 0.92, 0.38, 0.08 + pulse * 0.05))
		draw_arc(center + Vector2(0, -4), 12.0 + pulse * 1.6, PI * 0.15, PI * 1.85, 18, Color(1.0, 0.90, 0.36, 0.28 + pulse * 0.22), 1.2)
		draw_line(center + Vector2(-2, 4), center + Vector2(1, -7), Color("5fae58", 0.74), 1.5)
		draw_circle(center + Vector2(-5, -3), 2.1, Color("a8e36f", 0.72))
		draw_circle(center + Vector2(4, -6), 1.7 + pulse * 0.4, Color("fff4a3", 0.70 + pulse * 0.18))
		_draw_star(center + Vector2(10, -12), 4.0 + pulse * 1.2, Color("fff4a3", 0.68 + pulse * 0.24))

	func _draw_lookout_wind_glint(cell: Vector2i) -> void:
		var center := _cell_center(cell) + Vector2(4, -5)
		var sway := sin(motion_time * 2.0) * 4.0
		draw_arc(center + Vector2(sway, -2), 18.0, PI * 1.08, PI * 1.78, 20, Color(0.86, 0.98, 1.0, 0.26), 1.3)
		draw_arc(center + Vector2(-8 + sway * 0.5, 7), 13.0, PI * 1.12, PI * 1.85, 16, Color(1.0, 0.93, 0.48, 0.22), 1.1)
		for index in range(3):
			var offset := Vector2(-12 + index * 11 + sway * 0.35, 5 + sin(motion_time * 2.8 + float(index)) * 3.0)
			_draw_leaf(center + offset, Color("d7a047", 0.62 + float(index) * 0.06))
		var pulse := 0.5 + 0.5 * sin(motion_time * 3.1)
		_draw_star(center + Vector2(12, -12), 4.0 + pulse * 1.5, Color("fff8c8", 0.60 + pulse * 0.25))

	func _draw_tide_end_shell_glint(cell: Vector2i) -> void:
		var center := _cell_center(cell)
		var pulse := 0.5 + 0.5 * sin(motion_time * 3.0)
		draw_circle(center + Vector2(1, 2), 13.0 + pulse * 2.0, Color(0.72, 1.0, 1.0, 0.07 + pulse * 0.05))
		draw_arc(center + Vector2(0, 2), 13.0 + pulse * 1.5, PI * 0.10, PI * 0.95, 16, Color(0.86, 1.0, 1.0, 0.28 + pulse * 0.18), 1.2)
		draw_circle(center + Vector2(-5, 5), 3.0, Color("f7ead0", 0.82))
		draw_line(center + Vector2(-8, 5), center + Vector2(-2, 5), Color("d3b98a", 0.70), 1.0)
		_draw_star(center + Vector2(9, -8), 4.0 + pulse * 1.3, Color("fff8c8", 0.64 + pulse * 0.24))

	func _draw_tide_end_fish_shadow(cell: Vector2i) -> void:
		var water_center := _cell_center(cell + Vector2i(0, 1)) + Vector2(sin(motion_time * 2.2) * 5.0, 4.0)
		var alpha := 0.18 + 0.08 * sin(motion_time * 3.1)
		draw_polygon([
			water_center + Vector2(-10, 0),
			water_center + Vector2(-5, -3),
			water_center + Vector2(5, -3),
			water_center + Vector2(10, 0),
			water_center + Vector2(5, 3),
			water_center + Vector2(-5, 3)
		], [Color(0.12, 0.35, 0.42, alpha)])
		draw_polygon([
			water_center + Vector2(9, 0),
			water_center + Vector2(15, -4),
			water_center + Vector2(15, 4)
		], [Color(0.12, 0.35, 0.42, alpha)])
		draw_line(water_center + Vector2(-13, -6), water_center + Vector2(11, -5), Color(0.88, 1.0, 1.0, 0.18), 1.0)

	func _draw_leaf(center: Vector2, color: Color) -> void:
		draw_circle(center, 2.4, color)
		draw_line(center + Vector2(-2, -1), center + Vector2(3, 2), Color(color.r * 0.75, color.g * 0.75, color.b * 0.75, color.a), 1.0)

	func _draw_star(center: Vector2, radius: float, color: Color) -> void:
		draw_line(center + Vector2(-radius, 0), center + Vector2(radius, 0), color, 1.2)
		draw_line(center + Vector2(0, -radius), center + Vector2(0, radius), color, 1.2)
		draw_line(center + Vector2(-radius * 0.55, -radius * 0.55), center + Vector2(radius * 0.55, radius * 0.55), Color(color.r, color.g, color.b, color.a * 0.72), 1.0)
		draw_line(center + Vector2(-radius * 0.55, radius * 0.55), center + Vector2(radius * 0.55, -radius * 0.55), Color(color.r, color.g, color.b, color.a * 0.72), 1.0)

class RouteSignOverlay:
	extends Node2D

	var map: OutdoorMap

	func _draw() -> void:
		if map == null:
			return
		if map.map_id == OutdoorMap.MAP_BEACH:
			_draw_beach_signs()
		else:
			_draw_forest_signs()

	func _draw_forest_signs() -> void:
		_draw_sign(Vector2i(14, 27), "TOWN", Vector2.DOWN, Color("ead28a"))
		_draw_sign(OutdoorMap.FOREST_SIGN_CELL + Vector2i(1, 0), "FISH", Vector2.LEFT, Color("b7e6ff"))
		_draw_sign(OutdoorMap.FOREST_BRIDGE_CELL + Vector2i(0, -2), "BRG", Vector2.RIGHT, Color("c9aa72"))
		_draw_sign(OutdoorMap.FOREST_FORK_CELL + Vector2i(0, -2), "FORK", Vector2.RIGHT, Color("d9c488"))
		_draw_sign(OutdoorMap.FOREST_OLD_TRAIL_CELL + Vector2i(-2, -1), "OLD", Vector2.RIGHT, Color("d8c27a"))
		_draw_sign(OutdoorMap.FOREST_TRAIL_EXIT_CELL + Vector2i(-2, -1), "SEA", Vector2.RIGHT, Color("d7f0ff"))
		_draw_sign(OutdoorMap.FOREST_LOOKOUT_CELL + Vector2i(-2, -1), "VIEW", Vector2.RIGHT, Color("d7f0ff"))
		_draw_icon_marker(OutdoorMap.FOREST_CLEARING_CELL + Vector2i(2, 0), "flower")
		_draw_icon_marker(OutdoorMap.FOREST_STUMP_CELL + Vector2i(1, -1), "stump")

	func _draw_beach_signs() -> void:
		_draw_sign(OutdoorMap.BEACH_EXIT_CELL + Vector2i(1, 1), "TOWN", Vector2.UP, Color("ead28a"))
		_draw_sign(OutdoorMap.BEACH_TIDEPOOL_CELL + Vector2i(2, -1), "POOL", Vector2.LEFT, Color("b7f4ff"))
		_draw_sign(OutdoorMap.BEACH_SHELL_LINE_CELL + Vector2i(1, -1), "SHELL", Vector2.LEFT, Color("fff1c4"))
		_draw_sign(OutdoorMap.BEACH_DRIFTWOOD_CELL + Vector2i(2, -1), "WOOD", Vector2.LEFT, Color("d1b083"))
		_draw_sign(OutdoorMap.BEACH_MOUNTAIN_STELE_CELL + Vector2i(-2, -1), "TRAIL", Vector2.RIGHT, Color("d7f0ff"))
		_draw_sign(OutdoorMap.BEACH_TIDE_END_CELL + Vector2i(-2, -1), "END", Vector2.RIGHT, Color("b7f4ff"))
		_draw_icon_marker(OutdoorMap.BEACH_TIDEPOOL_CELL + Vector2i(-1, 2), "water")
		_draw_icon_marker(OutdoorMap.BEACH_MOUNTAIN_STELE_CELL + Vector2i(2, 1), "stone")

	func _draw_sign(cell: Vector2i, label: String, direction: Vector2, face_color: Color) -> void:
		var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
		var center := origin + Vector2(OutdoorMap.TILE_SIZE, OutdoorMap.TILE_SIZE) * 0.5
		var post_color := Color("5a3a22")
		var outline := Color("3c2718")
		var board_rect := Rect2(center + Vector2(-18, -13), Vector2(36, 15))
		draw_rect(Rect2(center + Vector2(-2, 1), Vector2(4, 18)), post_color, true)
		draw_rect(board_rect.grow(1.0), outline, true)
		draw_rect(board_rect, face_color, true)
		draw_line(board_rect.position + Vector2(3, 4), board_rect.position + Vector2(board_rect.size.x - 4, 4), Color(1.0, 1.0, 1.0, 0.16), 1.0)
		_draw_arrow(center + Vector2(0, 13), direction)
		var text_size := 8
		var text_width := ThemeDB.fallback_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
		draw_string(ThemeDB.fallback_font, board_rect.position + Vector2((board_rect.size.x - text_width) * 0.5, 11), label, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, Color("3c2718"))

	func _draw_arrow(center: Vector2, direction: Vector2) -> void:
		if direction.length_squared() <= 0.01:
			return
		var dir := direction.normalized()
		var side := Vector2(-dir.y, dir.x)
		var tip := center + dir * 7.0
		var back := center - dir * 5.0
		var color := Color("fff7d6")
		draw_line(back, tip, color, 2.0, true)
		draw_line(tip, tip - dir * 5.0 + side * 4.0, color, 2.0, true)
		draw_line(tip, tip - dir * 5.0 - side * 4.0, color, 2.0, true)

	func _draw_icon_marker(cell: Vector2i, icon: String) -> void:
		var origin := Vector2(cell * OutdoorMap.TILE_SIZE)
		var center := origin + Vector2(OutdoorMap.TILE_SIZE, OutdoorMap.TILE_SIZE) * 0.5
		draw_circle(center + Vector2(0, 7), 8.0, Color(0.05, 0.06, 0.05, 0.22))
		match icon:
			"flower":
				draw_line(center + Vector2(0, 6), center + Vector2(0, -5), Color("4f8a43"), 2.0)
				draw_circle(center + Vector2(-4, -7), 3.0, Color("f8b8d4"))
				draw_circle(center + Vector2(3, -8), 3.0, Color("fff0a8"))
			"stump":
				draw_rect(Rect2(center + Vector2(-7, -5), Vector2(14, 10)), Color("8a5a34"), true)
				draw_rect(Rect2(center + Vector2(-5, -7), Vector2(10, 4)), Color("b37a45"), true)
				draw_arc(center + Vector2(0, -4), 4.0, 0.0, TAU, 16, Color("5a3a22"), 1.0)
			"water":
				draw_arc(center, 8.0, PI * 0.1, PI * 0.9, 18, Color("b7f4ff"), 2.0)
				draw_arc(center + Vector2(0, 4), 6.0, PI * 1.1, PI * 1.9, 18, Color("7fd3f4"), 2.0)
			"stone":
				draw_rect(Rect2(center + Vector2(-7, -7), Vector2(14, 14)), Color("596064"), true)
				draw_rect(Rect2(center + Vector2(-5, -9), Vector2(10, 4)), Color("9aa4a0"), true)
				draw_line(center + Vector2(-4, -1), center + Vector2(4, 3), Color("d2d8d4"), 1.0)

class VisitMarkerOverlay:
	extends Node2D

	var map: OutdoorMap

	func _draw() -> void:
		if map == null:
			return
		var time := Time.get_ticks_msec() / 1000.0
		for raw_key in map.visit_markers.keys():
			var cell := map._cell_from_key(str(raw_key))
			var marker_id := str(map.visit_markers.get(raw_key, ""))
			var center := Vector2(cell * OutdoorMap.TILE_SIZE) + Vector2(OutdoorMap.TILE_SIZE, OutdoorMap.TILE_SIZE) * 0.5
			var phase := sin(time * 3.0 + float(cell.x * 2 + cell.y))
			var pulse := 0.45 + 0.25 * phase
			var bob := Vector2(0, -1.0 + phase * 1.2)
			draw_circle(center, 14.0 + pulse * 2.0, _visit_marker_halo_color(marker_id, pulse))
			_draw_marker_shadow(center, marker_id)
			var marker_center := center + bob
			match marker_id:
				"note":
					_draw_note_marker(marker_center, phase)
				"pebble":
					_draw_pebble_marker(marker_center, phase)
				"footprints":
					_draw_footprint_marker(marker_center, phase)
				_:
					_draw_glint_marker(marker_center, phase)

	func _visit_marker_halo_color(marker_id: String, pulse: float) -> Color:
		var alpha := 0.10 + pulse * 0.10
		match marker_id:
			"note":
				return Color("f6d58a", alpha)
			"pebble":
				return Color("8ee6ff", alpha)
			"footprints":
				return Color("d8a56a", alpha)
			_:
				return Color("fff4a3", alpha + 0.04)

	func _draw_marker_shadow(center: Vector2, marker_id: String) -> void:
		var radius := 7.0
		if marker_id == "footprints":
			radius = 10.0
		elif marker_id == "glint":
			radius = 5.5
		draw_circle(center + Vector2(0, 8), radius, Color(0.05, 0.04, 0.03, 0.18))

	func _draw_note_marker(center: Vector2, phase: float) -> void:
		var paper := [
			center + Vector2(-8, -9),
			center + Vector2(7, -8),
			center + Vector2(8, 5),
			center + Vector2(-7, 7),
		]
		draw_polygon(paper, [Color("f6e4b5")])
		draw_polyline(paper + [paper[0]], Color("7d5f36"), 1.2, true)
		draw_polygon([
			center + Vector2(3, -8),
			center + Vector2(7, -8),
			center + Vector2(7, -4),
		], [Color("d9bd82")])
		draw_circle(center + Vector2(-5, -8), 2.0 + maxf(phase, 0.0) * 0.4, Color("c8564b"))
		draw_line(center + Vector2(-4, -3), center + Vector2(4, -3), Color("7d5f36"), 1.0)
		draw_line(center + Vector2(-4, 0), center + Vector2(3, 0), Color("7d5f36"), 1.0)
		draw_line(center + Vector2(-3, 3), center + Vector2(2, 3), Color("7d5f36"), 1.0)

	func _draw_pebble_marker(center: Vector2, phase: float) -> void:
		var water_color := Color("9eeaff", 0.38 + maxf(phase, 0.0) * 0.18)
		draw_arc(center + Vector2(0, 2), 11.0 + phase * 0.8, PI * 0.12, PI * 0.88, 18, water_color, 1.4)
		draw_arc(center + Vector2(0, 6), 8.0 - phase * 0.5, PI * 1.10, PI * 1.90, 18, Color("5fc6e8", 0.42), 1.1)
		draw_circle(center + Vector2(-5, -1), 3.6, Color("d8d0bb"))
		draw_circle(center + Vector2(2, 1), 3.0, Color("aab5b2"))
		draw_circle(center + Vector2(6, 4), 2.2, Color("f1e1bc"))
		draw_line(center + Vector2(-7, -4), center + Vector2(-3, -5), Color("f8f0d8", 0.7), 1.0)

	func _draw_footprint_marker(center: Vector2, phase: float) -> void:
		var step_alpha := 0.54 + maxf(phase, 0.0) * 0.12
		_draw_single_footprint(center + Vector2(-8, -5), -0.25, Color("6f4f32", step_alpha))
		_draw_single_footprint(center + Vector2(0, -1), 0.18, Color("6f4f32", step_alpha + 0.08))
		_draw_single_footprint(center + Vector2(8, 4), -0.18, Color("6f4f32", step_alpha - 0.04))
		draw_line(center + Vector2(-11, 7), center + Vector2(10, 9), Color("8f6b45", 0.20), 1.0)

	func _draw_single_footprint(center: Vector2, tilt: float, color: Color) -> void:
		draw_circle(center, 2.9, color)
		draw_circle(center + Vector2(-1.8, -3.0 + tilt), 0.9, color)
		draw_circle(center + Vector2(0.2, -3.4), 0.95, color)
		draw_circle(center + Vector2(2.0, -2.8 - tilt), 0.8, color)

	func _draw_glint_marker(center: Vector2, phase: float) -> void:
		var ray := 5.5 + maxf(phase, 0.0) * 2.0
		var bright := Color("fff8c8", 0.78 + maxf(phase, 0.0) * 0.18)
		draw_line(center + Vector2(-ray, 0), center + Vector2(ray, 0), Color("fff4a3"), 1.4)
		draw_line(center + Vector2(0, -ray), center + Vector2(0, ray), Color("fff4a3"), 1.4)
		draw_line(center + Vector2(-3.5, -3.5), center + Vector2(3.5, 3.5), Color("ffe38a", 0.72), 1.0)
		draw_line(center + Vector2(-3.5, 3.5), center + Vector2(3.5, -3.5), Color("ffe38a", 0.72), 1.0)
		draw_circle(center, 2.2, bright)
		draw_circle(center + Vector2(7, -6), 1.3, Color("fff8c8", 0.55))
		draw_circle(center + Vector2(-6, 5), 1.0, Color("fff8c8", 0.45))

	func _process(_delta: float) -> void:
		if map != null and not map.visit_markers.is_empty():
			queue_redraw()
