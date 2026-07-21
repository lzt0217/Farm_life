class_name FarmGround
extends Node2D

# FarmGround 只保存和绘制农场格子状态；金币、背包、任务和每日结算仍由 FarmScene 编排。
# 图块 atlas 可被正式美术替换，但 TILE_* 坐标必须稳定，存档和回归测试都依赖这些坐标。

# FarmGround 保存农田格子状态，并用 TileMapLayer 展示真实地图层。
class CrabPotStatusOverlay extends Node2D:
	# 独立覆盖层只负责画蟹笼状态提示，避免把日常反馈绑死到 TileSet 图块里。
	var crab_pot_states: Array[Dictionary] = []
	var tile_size := 32
	var pulse_time := 0.0
	var focus_cell := Vector2i(-9999, -9999)
	var focus_radius := 4

	func _process(delta: float) -> void:
		pulse_time = fmod(pulse_time + delta, TAU)
		if not crab_pot_states.is_empty():
			queue_redraw()

	func set_crab_pot_states(next_states: Array[Dictionary], next_tile_size: int) -> void:
		crab_pot_states = next_states
		tile_size = next_tile_size
		visible = not crab_pot_states.is_empty()
		queue_redraw()

	func set_focus_cell(next_cell: Vector2i, next_radius: int) -> void:
		if focus_cell == next_cell and focus_radius == next_radius:
			return
		focus_cell = next_cell
		focus_radius = next_radius
		queue_redraw()

	func _draw() -> void:
		for state in crab_pot_states:
			var cell: Vector2i = state.get("cell", Vector2i.ZERO)
			var is_ready := bool(state.get("ready", false))
			var is_baited := bool(state.get("baited", false))
			if not is_ready and not is_baited:
				continue
			var center := Vector2(cell) * tile_size + Vector2(tile_size, tile_size) * 0.5
			if is_ready:
				_draw_ready_bubble(center)
				if _is_near_focus(cell):
					_draw_nearby_ready_flash(center)
			else:
				_draw_baited_float(center)

	func _is_near_focus(cell: Vector2i) -> bool:
		if focus_cell.x < -9000:
			return false
		return cell.distance_to(focus_cell) <= float(focus_radius)

	func _draw_ready_bubble(center: Vector2) -> void:
		var bob := sin(pulse_time * 2.2) * 2.0
		var bubble_center := center + Vector2(0, -23 + bob)
		draw_circle(bubble_center + Vector2(0, 2), 10.0, Color(0.11, 0.12, 0.10, 0.72))
		draw_circle(bubble_center, 9.0, Color("fff3b0"))
		draw_circle(bubble_center + Vector2(-3, -3), 2.0, Color("ffffff"))
		draw_line(bubble_center + Vector2(0, -5), bubble_center + Vector2(0, 2), Color("5b4630"), 2.4)
		draw_circle(bubble_center + Vector2(0, 5), 1.7, Color("5b4630"))

	func _draw_baited_float(center: Vector2) -> void:
		var bob := sin(pulse_time * 1.6) * 1.1
		var float_center := center + Vector2(9, -10 + bob)
		draw_circle(float_center, 4.0, Color("f6efe2"))
		draw_circle(float_center + Vector2(0, 3), 3.0, Color("d9554f"))
		draw_line(float_center + Vector2(0, 5), center + Vector2(4, 2), Color(0.15, 0.19, 0.22, 0.65), 1.2)

	func _draw_nearby_ready_flash(center: Vector2) -> void:
		var pulse := 0.5 + 0.5 * sin(pulse_time * 4.0)
		var flash_color := Color("fff3b0")
		flash_color.a = 0.18 + pulse * 0.24
		draw_arc(center, 18.0 + pulse * 5.0, 0.0, TAU, 32, flash_color, 2.0, true)
		draw_arc(center, 25.0 + pulse * 6.0, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, flash_color.a * 0.42), 1.2, true)

class FarmCropAnimationOverlay extends Node2D:
	const ATLAS_PATH := "res://assets/crops/crops_v1.png"
	const FRAME_SIZE := Vector2i(32, 32)
	const CROP_ORDER := ["turnip", "potato", "strawberry", "tomato", "pumpkin", "snow_yam", "starfruit"]
	var map: FarmGround
	var texture: Texture2D
	var time := 0.0

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if ResourceLoader.exists(ATLAS_PATH):
			texture = load(ATLAS_PATH) as Texture2D

	func uses_texture() -> bool:
		return texture != null

	func _process(delta: float) -> void:
		if map == null or texture == null:
			return
		time = fmod(time + delta, 60.0)
		queue_redraw()

	func _draw() -> void:
		if map == null or texture == null:
			return
		for cell: Vector2i in map.planted_cells.keys():
			var crop_info := map.get_crop_info(cell)
			if crop_info.is_empty():
				continue
			var row := _atlas_row(crop_info)
			var frame := (int(floor(time * 4.0)) + absi(cell.x * 3 + cell.y * 5)) % 4
			var destination := Rect2(Vector2(cell * FRAME_SIZE), Vector2(FRAME_SIZE))
			var source := Rect2(Vector2(frame * FRAME_SIZE.x, row * FRAME_SIZE.y), Vector2(FRAME_SIZE))
			draw_texture_rect_region(texture, destination, source)

	func _atlas_row(crop_info: Dictionary) -> int:
		if bool(crop_info.get("is_withered", false)):
			return CROP_ORDER.size() * 4
		var crop_id := str(crop_info.get("crop_id", "turnip"))
		var crop_index := CROP_ORDER.find(crop_id)
		if crop_index < 0:
			crop_index = 0
		var growth_days := maxi(int(crop_info.get("growth_days", 4)), 1)
		var growth_stage := clampi(int(crop_info.get("growth_stage", 0)), 0, growth_days)
		var visual_stage := clampi(floori(float(growth_stage) / float(growth_days) * 3.0), 0, 3)
		return crop_index * 4 + visual_stage

class SeasonVisualOverlay extends Node2D:
	var season_index := 0
	var columns := 40
	var rows := 24
	var tile_size := 32

	func set_season(next_season_index: int, next_columns: int, next_rows: int, next_tile_size: int) -> void:
		season_index = clampi(next_season_index, 0, 3)
		columns = next_columns
		rows = next_rows
		tile_size = next_tile_size
		queue_redraw()

	func _draw() -> void:
		var map_rect := Rect2(Vector2.ZERO, Vector2(columns * tile_size, rows * tile_size))
		draw_rect(map_rect, _season_tint())
		_draw_season_content_layers()
		for cell in _season_decor_cells():
			_draw_decor_cell(cell)

	func _season_tint() -> Color:
		match season_index:
			0:
				return Color(0.78, 1.0, 0.70, 0.045)
			1:
				return Color(1.0, 0.86, 0.42, 0.050)
			2:
				return Color(1.0, 0.54, 0.22, 0.070)
			_:
				return Color(0.82, 0.93, 1.0, 0.115)

	func _season_decor_cells() -> Array:
		match season_index:
			0:
				return [Vector2i(7, 6), Vector2i(10, 16), Vector2i(20, 6), Vector2i(32, 10), Vector2i(35, 19)]
			1:
				return [Vector2i(8, 8), Vector2i(14, 5), Vector2i(22, 15), Vector2i(29, 12), Vector2i(36, 18)]
			2:
				return [Vector2i(6, 7), Vector2i(11, 15), Vector2i(18, 5), Vector2i(25, 16), Vector2i(34, 9), Vector2i(37, 20)]
			_:
				return [Vector2i(7, 8), Vector2i(13, 16), Vector2i(20, 14), Vector2i(28, 9), Vector2i(34, 18), Vector2i(36, 7)]

	func _draw_decor_cell(cell: Vector2i) -> void:
		var origin := Vector2(cell * tile_size)
		match season_index:
			0:
				draw_circle(origin + Vector2(10, 12), 2.3, Color("f7b6d2"))
				draw_circle(origin + Vector2(15, 14), 2.0, Color("fff1a6"))
				draw_circle(origin + Vector2(20, 10), 1.8, Color("f7b6d2"))
			1:
				draw_circle(origin + Vector2(11, 11), 2.1, Color(1.0, 0.92, 0.35, 0.66))
				draw_circle(origin + Vector2(21, 19), 1.8, Color(1.0, 0.78, 0.28, 0.52))
			2:
				draw_circle(origin + Vector2(12, 12), 3.0, Color(0.86, 0.32, 0.16, 0.70))
				draw_circle(origin + Vector2(19, 19), 2.3, Color(0.96, 0.65, 0.24, 0.62))
				draw_line(origin + Vector2(10, 12), origin + Vector2(15, 15), Color(0.45, 0.20, 0.10, 0.42), 1.0)
			_:
				draw_circle(origin + Vector2(11, 11), 2.2, Color(1.0, 1.0, 1.0, 0.72))
				draw_circle(origin + Vector2(20, 16), 2.6, Color(0.88, 0.96, 1.0, 0.66))
				draw_circle(origin + Vector2(15, 23), 1.8, Color(1.0, 1.0, 1.0, 0.55))

	func _draw_season_content_layers() -> void:
		match season_index:
			0:
				_draw_spring_growth()
			1:
				_draw_summer_light()
			2:
				_draw_fall_leaf_runs()
			_:
				_draw_winter_edges()

	func _draw_spring_growth() -> void:
		for cell in [Vector2i(6, 5), Vector2i(9, 6), Vector2i(14, 15), Vector2i(24, 9), Vector2i(31, 13), Vector2i(27, 8), Vector2i(35, 11)]:
			var origin := Vector2(cell * tile_size)
			draw_line(origin + Vector2(7, 24), origin + Vector2(10, 17), Color(0.42, 0.72, 0.32, 0.42), 1.2)
			draw_line(origin + Vector2(18, 25), origin + Vector2(21, 18), Color(0.50, 0.78, 0.36, 0.38), 1.2)
			draw_circle(origin + Vector2(12, 18), 2.0, Color("f8b8d4", 0.74))
			draw_circle(origin + Vector2(22, 16), 1.6, Color("fff0a8", 0.66))
			_draw_spring_flower_clump(origin + Vector2(8, 8))
		for cell in [Vector2i(5, 18), Vector2i(19, 18), Vector2i(33, 16)]:
			_draw_tender_grass(Vector2(cell * tile_size))

	func _draw_summer_light() -> void:
		for cell in [Vector2i(8, 9), Vector2i(16, 6), Vector2i(25, 16), Vector2i(34, 19), Vector2i(30, 7), Vector2i(36, 13)]:
			var origin := Vector2(cell * tile_size)
			_draw_butterfly(origin + Vector2(14, 13), Color("fff06a", 0.68))
			_draw_insect_dot(origin + Vector2(24, 21))
		for cell in [Vector2i(4, 20), Vector2i(5, 21), Vector2i(11, 20)]:
			var origin := Vector2(cell * tile_size)
			draw_line(origin + Vector2(5, 12), origin + Vector2(24, 10), Color(1.0, 0.96, 0.66, 0.24), 1.4)
			draw_line(origin + Vector2(12, 20), origin + Vector2(29, 18), Color(1.0, 0.90, 0.48, 0.18), 1.0)
			_draw_water_highlight(origin + Vector2(0, 3), Color(1.0, 0.94, 0.58, 0.28))
		for cell in [Vector2i(28, 5), Vector2i(33, 7), Vector2i(36, 16)]:
			_draw_dense_summer_grass(Vector2(cell * tile_size))

	func _draw_fall_leaf_runs() -> void:
		for cell in [Vector2i(6, 7), Vector2i(12, 15), Vector2i(19, 6), Vector2i(28, 16), Vector2i(35, 10), Vector2i(31, 8), Vector2i(24, 18)]:
			var origin := Vector2(cell * tile_size)
			_draw_leaf_pile(origin + Vector2(7, 12))
			draw_line(origin + Vector2(18, 21), origin + Vector2(26, 24), Color("b8612c", 0.42), 2.0)
		for cell in [Vector2i(11, 13), Vector2i(30, 18), Vector2i(7, 19), Vector2i(34, 14)]:
			var origin := Vector2(cell * tile_size)
			_draw_chestnuts(origin + Vector2(17, 14))

	func _draw_winter_edges() -> void:
		for cell in [Vector2i(5, 6), Vector2i(14, 17), Vector2i(25, 8), Vector2i(34, 18), Vector2i(29, 7), Vector2i(36, 12)]:
			var origin := Vector2(cell * tile_size)
			draw_line(origin + Vector2(5, 8), origin + Vector2(27, 9), Color(0.92, 0.98, 1.0, 0.46), 2.0)
			_draw_bare_branch(origin + Vector2(17, 22))
			_draw_cold_shadow(origin + Vector2(2, 20))
		for cell in [Vector2i(4, 20), Vector2i(8, 21), Vector2i(12, 20), Vector2i(30, 13), Vector2i(34, 14)]:
			var origin := Vector2(cell * tile_size)
			draw_rect(Rect2(origin + Vector2(3, 7), Vector2(25, 4)), Color(0.82, 0.94, 1.0, 0.28))
			draw_line(origin + Vector2(5, 13), origin + Vector2(26, 12), Color(0.95, 1.0, 1.0, 0.38), 1.2)
			_draw_ice_cracks(origin)

	func _draw_butterfly(center: Vector2, color: Color) -> void:
		draw_circle(center + Vector2(-3, -1), 2.4, color)
		draw_circle(center + Vector2(3, -1), 2.4, color)
		draw_line(center + Vector2(0, -3), center + Vector2(0, 4), Color(0.30, 0.24, 0.15, color.a), 1.0)

	func _draw_spring_flower_clump(origin: Vector2) -> void:
		for offset in [Vector2(2, 11), Vector2(8, 7), Vector2(14, 10), Vector2(19, 6)]:
			draw_line(origin + offset + Vector2(0, 6), origin + offset, Color("5fa85a", 0.46), 1.0)
			draw_circle(origin + offset, 1.9, Color("f8b8d4", 0.70))
			draw_circle(origin + offset + Vector2(1, 0), 0.8, Color("fff0a8", 0.68))

	func _draw_tender_grass(origin: Vector2) -> void:
		for offset in [Vector2(7, 24), Vector2(13, 22), Vector2(19, 25), Vector2(24, 21)]:
			draw_line(origin + offset, origin + offset + Vector2(2, -8), Color("8ad36c", 0.48), 1.1)

	func _draw_insect_dot(center: Vector2) -> void:
		draw_circle(center, 1.7, Color("1f2a22", 0.56))
		draw_circle(center + Vector2(3, -1), 1.1, Color("fff06a", 0.42))

	func _draw_water_highlight(origin: Vector2, color: Color) -> void:
		draw_line(origin + Vector2(5, 9), origin + Vector2(24, 8), color, 1.3)
		draw_line(origin + Vector2(13, 18), origin + Vector2(29, 16), Color(color.r, color.g, color.b, color.a * 0.68), 1.0)

	func _draw_dense_summer_grass(origin: Vector2) -> void:
		for offset in [Vector2(8, 25), Vector2(13, 23), Vector2(18, 25), Vector2(23, 22)]:
			draw_line(origin + offset, origin + offset + Vector2(1, -10), Color("3f8f3f", 0.46), 1.2)
			draw_line(origin + offset + Vector2(2, 0), origin + offset + Vector2(5, -7), Color("5fb34a", 0.40), 1.0)

	func _draw_leaf_pile(origin: Vector2) -> void:
		draw_circle(origin + Vector2(5, 4), 3.0, Color("c9823a", 0.68))
		draw_circle(origin + Vector2(12, 8), 2.8, Color("b8612c", 0.62))
		draw_circle(origin + Vector2(18, 5), 2.4, Color("e0a044", 0.58))

	func _draw_chestnuts(origin: Vector2) -> void:
		draw_circle(origin + Vector2(2, 5), 2.4, Color("7a4228", 0.74))
		draw_circle(origin + Vector2(8, 2), 2.0, Color("9b5a31", 0.72))
		draw_circle(origin + Vector2(11, 6), 1.3, Color("d8a05a", 0.70))

	func _draw_bare_branch(origin: Vector2) -> void:
		draw_line(origin + Vector2(-8, 3), origin + Vector2(8, -6), Color("6a4a35", 0.48), 1.6)
		draw_line(origin + Vector2(0, -1), origin + Vector2(8, 5), Color("6a4a35", 0.40), 1.1)

	func _draw_cold_shadow(origin: Vector2) -> void:
		draw_rect(Rect2(origin, Vector2(26, 5)), Color("8aaec0", 0.11))

	func _draw_ice_cracks(origin: Vector2) -> void:
		draw_line(origin + Vector2(8, 10), origin + Vector2(15, 13), Color(0.66, 0.86, 0.94, 0.30), 1.0)
		draw_line(origin + Vector2(15, 13), origin + Vector2(20, 10), Color(0.66, 0.86, 0.94, 0.24), 1.0)

class FarmTextureBreakupOverlay extends Node2D:
	var tile_size := 32
	var time := 0.0

	func _process(delta: float) -> void:
		time = fmod(time + delta, TAU)
		queue_redraw()

	func set_tile_size(next_tile_size: int) -> void:
		tile_size = next_tile_size
		queue_redraw()

	func _draw() -> void:
		_draw_field_breakup(Rect2i(6, 5, 18, 12))
		_draw_pond_breakup(Rect2i(30, 13, 7, 5))

	func _draw_field_breakup(rect: Rect2i) -> void:
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var cell := Vector2i(x, y)
				var seed := absi(x * 37 + y * 61)
				var origin := Vector2(cell * tile_size)
				if seed % 5 == 0:
					draw_line(origin + Vector2(4, 9 + seed % 7), origin + Vector2(25, 7 + seed % 5), Color("c08a50", 0.18), 1.0)
				if seed % 7 == 0:
					draw_rect(Rect2(origin + Vector2(6 + seed % 9, 18), Vector2(9 + seed % 5, 2)), Color("5b351f", 0.18))
				if seed % 11 == 0:
					draw_circle(origin + Vector2(9 + seed % 13, 8 + seed % 15), 1.4, Color("d2a066", 0.24))
		for cell in [Vector2i(8, 7), Vector2i(14, 10), Vector2i(19, 6), Vector2i(21, 14), Vector2i(11, 15)]:
			var origin := Vector2(cell * tile_size)
			draw_line(origin + Vector2(8, 24), origin + Vector2(11, 16), Color("568c46", 0.38), 1.0)
			draw_line(origin + Vector2(13, 25), origin + Vector2(16, 18), Color("6fa755", 0.32), 1.0)

	func _draw_pond_breakup(rect: Rect2i) -> void:
		var wave_color := Color("d5f4ff", 0.32)
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				var seed := absi(x * 41 + y * 29)
				var origin := Vector2(Vector2i(x, y) * tile_size)
				if seed % 3 != 0:
					var bob := sin(time * 1.5 + float(seed)) * 1.2
					var px := 4.0 + float(seed % 13)
					var py := 7.0 + float(seed % 17) + bob
					draw_line(origin + Vector2(px, py), origin + Vector2(px + 10.0 + float(seed % 5), py), wave_color, 1.0)
				if seed % 8 == 0:
					draw_circle(origin + Vector2(8 + seed % 16, 8 + seed % 15), 1.2, Color("7cc9f2", 0.34))

class FarmTreeCanopyOverlay extends Node2D:
	var map: FarmGround
	var time := 0.0

	func _process(delta: float) -> void:
		time = fmod(time + delta, TAU)
		queue_redraw()

	func _draw() -> void:
		if map == null:
			return
		var points := map.get_resource_points()
		for cell: Vector2i in points.keys():
			if str(points[cell]) == "tree":
				_draw_layered_tree(cell)
		_draw_shrub_cluster(Vector2i(32, 8))
		_draw_shrub_cluster(Vector2i(36, 19))

	func _draw_layered_tree(cell: Vector2i) -> void:
		var origin := Vector2(cell * FarmGround.TILE_SIZE)
		var base := origin + Vector2(16, 27)
		var sway := sin(time * 1.3 + float(cell.x + cell.y)) * 1.4
		var palette := _season_tree_palette()
		_draw_canopy_shadow(origin + Vector2(16, 25), Color(0.05, 0.08, 0.04, 0.18))
		draw_rect(Rect2(origin + Vector2(13, 19), Vector2(7, 17)), palette.trunk)
		draw_line(origin + Vector2(17, 21), origin + Vector2(17, 34), palette.trunk_light, 1.2)
		var centers := [
			Vector2(4 + sway, 4), Vector2(18 + sway, 3), Vector2(30 + sway, 8),
			Vector2(10 + sway, -5), Vector2(22 + sway, -7), Vector2(16 + sway, 12)
		]
		for center in centers:
			draw_circle(origin + center, 13.0, palette.leaf_dark)
		for center in centers:
			draw_circle(origin + center + Vector2(1, -1), 10.5, palette.leaf_mid)
		for highlight in [Vector2(9, -2), Vector2(21, -4), Vector2(27, 9), Vector2(12, 14)]:
			draw_circle(origin + highlight + Vector2(sway, 0), 3.0, palette.leaf_highlight)
		if _current_season_index() == 3:
			_draw_snow_caps(origin, sway)
		_draw_low_shrub(base + Vector2(-17, 2), palette.shrub_dark)
		_draw_low_shrub(base + Vector2(16, 3), palette.shrub_mid)

	func _draw_shrub_cluster(cell: Vector2i) -> void:
		var origin := Vector2(cell * FarmGround.TILE_SIZE)
		var palette := _season_tree_palette()
		_draw_low_shrub(origin + Vector2(9, 22), palette.shrub_dark)
		_draw_low_shrub(origin + Vector2(21, 24), palette.shrub_mid)
		draw_circle(origin + Vector2(16, 18), 2.0, palette.accent)

	func _draw_low_shrub(center: Vector2, color: Color) -> void:
		draw_circle(center + Vector2(-5, 1), 5.0, color.darkened(0.12))
		draw_circle(center + Vector2(2, -2), 6.0, color)
		draw_circle(center + Vector2(8, 1), 4.0, color.lightened(0.08))
		draw_line(center + Vector2(-7, 5), center + Vector2(9, 5), Color("2f6338", 0.70), 1.0)

	func _draw_canopy_shadow(center: Vector2, color: Color) -> void:
		draw_circle(center + Vector2(-7, 1), 7.0, color)
		draw_circle(center, 8.5, color)
		draw_circle(center + Vector2(8, 1), 6.5, color)

	func _draw_snow_caps(origin: Vector2, sway: float) -> void:
		for cap in [Vector2(8, -4), Vector2(20, -7), Vector2(28, 7), Vector2(13, 12)]:
			draw_circle(origin + cap + Vector2(sway, 0), 3.4, Color("edf6ff", 0.82))
			draw_circle(origin + cap + Vector2(sway + 2, 1), 2.0, Color("cfe5f4", 0.58))

	func _season_tree_palette() -> Dictionary:
		match _current_season_index():
			1:
				return {
					"leaf_dark": Color("2f6c36"),
					"leaf_mid": Color("4e9a43"),
					"leaf_highlight": Color("9bd765", 0.58),
					"shrub_dark": Color("477f3f"),
					"shrub_mid": Color("5fa346"),
					"accent": Color("ffd56f", 0.64),
					"trunk": Color("6b452b"),
					"trunk_light": Color("9f6d3b"),
				}
			2:
				return {
					"leaf_dark": Color("73552e"),
					"leaf_mid": Color("b37a34"),
					"leaf_highlight": Color("e1b35b", 0.62),
					"shrub_dark": Color("80643b"),
					"shrub_mid": Color("a47a3d"),
					"accent": Color("e89049", 0.66),
					"trunk": Color("644129"),
					"trunk_light": Color("956338"),
				}
			3:
				return {
					"leaf_dark": Color("294b45"),
					"leaf_mid": Color("477064"),
					"leaf_highlight": Color("cfe5f4", 0.48),
					"shrub_dark": Color("3d5d54"),
					"shrub_mid": Color("58756b"),
					"accent": Color("edf6ff", 0.68),
					"trunk": Color("4f392b"),
					"trunk_light": Color("79604b"),
				}
			_:
				return {
					"leaf_dark": Color("2f5f37"),
					"leaf_mid": Color("4f9a4f"),
					"leaf_highlight": Color("7ac96a", 0.62),
					"shrub_dark": Color("4f8a43"),
					"shrub_mid": Color("5fa04f"),
					"accent": Color("f8b8d4", 0.74),
					"trunk": Color("68462c"),
					"trunk_light": Color("9b6a3c"),
				}

	func _current_season_index() -> int:
		if map != null and map.season_visual_overlay != null:
			return int(map.season_visual_overlay.season_index)
		return 0

class FarmSeasonalSmallPropsOverlay extends Node2D:
	var map: FarmGround
	var time := 0.0

	func _process(delta: float) -> void:
		time = fmod(time + delta, TAU)
		if map != null:
			queue_redraw()

	func _draw() -> void:
		if map == null:
			return
		if not map.uses_crop_animation_atlas():
			_draw_crop_accents()
		_draw_pasture_accents()
		_draw_environment_accents()

	func _draw_crop_accents() -> void:
		var tint := _crop_tint()
		var sparkle := _season_accent()
		for cell: Vector2i in map.planted_cells.keys():
			if map.is_withered_crop(cell):
				continue
			var crop_info := map.get_crop_info(cell)
			if crop_info.is_empty():
				continue
			var center := Vector2(cell * FarmGround.TILE_SIZE) + Vector2(16, 21)
			var progress := float(crop_info.get("progress", 0.0))
			var frame: int = (int(floor(time * 4.0)) + absi(cell.x * 3 + cell.y * 5)) % 4
			var sway: float = [-1.0, 0.0, 1.0, 0.0][frame]
			draw_circle(center + Vector2(0, 3), 8.0 + progress * 3.0, tint)
			if progress >= 0.20:
				var stem_top := center + Vector2(sway, -4.0 - progress * 7.0)
				draw_line(center + Vector2(0, 4), stem_top, Color("315f36", 0.72), 1.0)
				draw_line(stem_top + Vector2(0, 3), stem_top + Vector2(-4 + sway, 0), Color("75b65e", 0.70), 2.0)
				draw_line(stem_top + Vector2(0, 5), stem_top + Vector2(4 + sway, 2), Color("5c9b4c", 0.68), 2.0)
			if progress >= 0.66:
				draw_circle(center + Vector2(6 + sway, -7), 1.6, sparkle)
				draw_circle(center + Vector2(-5 + sway, -5), 1.2, sparkle.lightened(0.12))
			if _current_season_index() == 3:
				draw_circle(center + Vector2(-6, 6), 1.4, Color("edf6ff", 0.58))

	func _draw_pasture_accents() -> void:
		var palette := _grass_palette()
		for cell: Vector2i in map.pasture_grass_cells.keys():
			var origin := Vector2(cell * FarmGround.TILE_SIZE)
			var density := map.get_pasture_grass_density(cell)
			for index in range(density):
				var x := 8 + index * 7
				draw_line(origin + Vector2(x, 26), origin + Vector2(x + 2, 18 - density), palette.blade, 1.4)
				draw_circle(origin + Vector2(x + 3, 18 - density), 1.3, palette.tip)

	func _draw_environment_accents() -> void:
		var accent := _season_accent()
		for cell in [Vector2i(6, 3), Vector2i(12, 3), Vector2i(18, 3), Vector2i(34, 4), Vector2i(3, 10), Vector2i(36, 12), Vector2i(8, 20), Vector2i(21, 21)]:
			var origin := Vector2(cell * FarmGround.TILE_SIZE)
			match _current_season_index():
				2:
					draw_circle(origin + Vector2(10, 21), 2.0, accent)
					draw_circle(origin + Vector2(22, 24), 1.6, accent.darkened(0.12))
				3:
					draw_circle(origin + Vector2(13, 20), 1.8, Color("edf6ff", 0.66))
					draw_circle(origin + Vector2(20, 23), 1.5, Color("cfe5f4", 0.55))
				_:
					draw_circle(origin + Vector2(16, 19), 1.7, accent)

	func _crop_tint() -> Color:
		match _current_season_index():
			1:
				return Color("fff06a", 0.085)
			2:
				return Color("e47a34", 0.115)
			3:
				return Color("dff5ff", 0.100)
			_:
				return Color("f7b6d2", 0.075)

	func _grass_palette() -> Dictionary:
		match _current_season_index():
			1:
				return {"blade": Color("6faa43", 0.82), "tip": Color("e6d96a", 0.75)}
			2:
				return {"blade": Color("8f6a3a", 0.78), "tip": Color("e2a94f", 0.72)}
			3:
				return {"blade": Color("58756b", 0.70), "tip": Color("edf6ff", 0.66)}
			_:
				return {"blade": Color("5fa04f", 0.82), "tip": Color("f8b8d4", 0.72)}

	func _season_accent() -> Color:
		match _current_season_index():
			1:
				return Color("fff06a", 0.78)
			2:
				return Color("e47a34", 0.76)
			3:
				return Color("edf6ff", 0.74)
			_:
				return Color("f7b6d2", 0.76)

	func _current_season_index() -> int:
		if map != null and map.season_visual_overlay != null:
			return int(map.season_visual_overlay.season_index)
		return 0

class FarmBuildingFacadeOverlay extends Node2D:
	var tile_size := 32
	var greenhouse_unlocked := false
	var greenhouse_upgraded := false
	var phase_two_premium_animals := false

	func set_state(next_tile_size: int, next_greenhouse_unlocked: bool, next_greenhouse_upgraded: bool, next_phase_two_premium_animals: bool) -> void:
		tile_size = next_tile_size
		greenhouse_unlocked = next_greenhouse_unlocked
		greenhouse_upgraded = next_greenhouse_upgraded
		phase_two_premium_animals = next_phase_two_premium_animals
		queue_redraw()

	func _draw() -> void:
		_draw_farmhouse()
		_draw_seed_kiosk()
		_draw_animal_building(Vector2i(22, 17), "coop")
		_draw_animal_building(Vector2i(18, 17), "barn")
		if greenhouse_unlocked:
			_draw_greenhouse()

	func _cell_rect(cell: Vector2i, size: Vector2i) -> Rect2:
		return Rect2(Vector2(cell * tile_size), Vector2(size * tile_size))

	func _draw_farmhouse() -> void:
		var rect := _cell_rect(Vector2i(26, 2), Vector2i(8, 6))
		_draw_ground_wear(rect, 14.0)
		_draw_shadow(rect.grow_individual(2, 0, 2, -6))
		var roof := PackedVector2Array([
			rect.position + Vector2(0, 48),
			rect.position + Vector2(rect.size.x * 0.5, 2),
			rect.position + Vector2(rect.size.x, 48),
			rect.position + Vector2(rect.size.x - 14, 68),
			rect.position + Vector2(14, 68),
		])
		draw_polygon(roof, PackedColorArray([Color("6f3c2e")]))
		draw_polyline(roof + PackedVector2Array([roof[0]]), Color("4a2d24"), 2.0, true)
		for row in range(4):
			draw_line(rect.position + Vector2(18, 18 + row * 10), rect.position + Vector2(rect.size.x - 18, 18 + row * 10), Color("8c4a39"), 1.4)
		_draw_roof_tiles(rect.position + Vector2(18, 28), rect.size.x - 36, 3)
		_draw_farmhouse_dormer(rect.position + Vector2(rect.size.x * 0.5, 36))
		var body := Rect2(rect.position + Vector2(22, 66), Vector2(rect.size.x - 44, 106))
		_draw_foundation(body, 8.0)
		draw_rect(body, Color("b66a4d"))
		draw_rect(body, Color("6f3f33"), false, 2.0)
		_draw_wall_planks(body, Color("8f4e3d", 0.34))
		_draw_window(body.position + Vector2(24, 24), Color("f0d88a"))
		_draw_window(body.position + Vector2(body.size.x - 48, 24), Color("f0d88a"))
		_draw_window_box(body.position + Vector2(19, 42), 30, Color("f8b8d4"))
		_draw_window_box(body.position + Vector2(body.size.x - 53, 42), 30, Color("fff0a8"))
		_draw_door(body.position + Vector2(body.size.x * 0.5 - 16, body.size.y - 48), Vector2(32, 48), Color("704832"))
		_draw_porch_awning(body.position + Vector2(body.size.x * 0.5, body.size.y - 55), 58)
		_draw_chimney(rect.position + Vector2(rect.size.x - 58, 10))
		draw_rect(Rect2(body.position + Vector2(14, body.size.y - 12), Vector2(body.size.x - 28, 5)), Color("7c5a36"))
		_draw_front_steps(body.position + Vector2(body.size.x * 0.5 - 24, body.size.y - 8), 48)
		_draw_door_path(body.position + Vector2(body.size.x * 0.5 - 18, body.size.y + 9), 36, 44)
		_draw_planter(body.position + Vector2(8, body.size.y - 16), Color("f8b8d4"))
		_draw_planter(body.position + Vector2(body.size.x - 28, body.size.y - 16), Color("fff0a8"))
		_draw_farmhouse_nameplate(body.position + Vector2(body.size.x * 0.5 - 34, body.size.y - 72))
		_draw_mailbox(body.position + Vector2(-26, body.size.y - 20))
		_draw_lantern(body.position + Vector2(body.size.x - 48, body.size.y - 55))
		_draw_barrel(body.position + Vector2(body.size.x - 12, body.size.y - 34))
		_draw_crate(body.position + Vector2(-14, body.size.y - 23))
		_draw_firewood_stack(body.position + Vector2(body.size.x - 2, body.size.y - 18))
		_draw_clothesline(body.position + Vector2(-33, body.size.y - 48))
		_draw_herb_pots(body.position + Vector2(body.size.x - 70, body.size.y - 11))
		_draw_small_stones(body.position + Vector2(body.size.x * 0.5 - 38, body.size.y + 36), 4)

	func _draw_seed_kiosk() -> void:
		var rect := _cell_rect(Vector2i(25, 7), Vector2i(3, 2))
		_draw_ground_wear(rect, 8.0)
		_draw_shadow(rect)
		draw_rect(Rect2(rect.position + Vector2(10, 18), Vector2(rect.size.x - 20, 44)), Color("e4d26a"))
		draw_rect(Rect2(rect.position + Vector2(6, 10), Vector2(rect.size.x - 12, 16)), Color("8f4e3d"))
		for index in range(3):
			var flap := Rect2(rect.position + Vector2(8 + index * 25, 12), Vector2(18, 12))
			draw_rect(flap, Color("f6f0c4") if index % 2 == 0 else Color("7fbf8a"))
		_draw_seed_shop_sign(rect.position + Vector2(rect.size.x * 0.5 - 20, 25))
		_draw_awning_poles(rect.position + Vector2(12, 24), rect.size.x - 24)
		draw_rect(Rect2(rect.position + Vector2(20, 34), Vector2(18, 16)), Color("7fbf8a"))
		draw_rect(Rect2(rect.position + Vector2(48, 34), Vector2(25, 13)), Color("f1d86a"))
		draw_rect(Rect2(rect.position + Vector2(8, 58), Vector2(rect.size.x - 16, 5)), Color("6b462a"))
		_draw_seed_sacks(rect.position + Vector2(10, 52))
		_draw_seed_display_table(rect.position + Vector2(38, 50))
		_draw_tiny_price_tags(rect.position + Vector2(15, 31), 3)
		_draw_crate(rect.position + Vector2(rect.size.x - 20, 49))
		_draw_small_stones(rect.position + Vector2(10, 62), 3)

	func _draw_animal_building(anchor: Vector2i, kind: String) -> void:
		var rect := _cell_rect(anchor, Vector2i(3, 2))
		_draw_muddy_ground(rect)
		_draw_shadow(rect)
		var body_color := Color("8c5a32") if kind == "coop" else Color("7b4c2a")
		var roof_color := Color("b65a3a") if kind == "coop" else Color("8f3f32")
		draw_rect(Rect2(rect.position + Vector2(8, 28), Vector2(rect.size.x - 16, 35)), body_color)
		var roof := PackedVector2Array([
			rect.position + Vector2(4, 30),
			rect.position + Vector2(rect.size.x * 0.5, 4),
			rect.position + Vector2(rect.size.x - 4, 30),
			rect.position + Vector2(rect.size.x - 12, 42),
			rect.position + Vector2(12, 42),
		])
		draw_polygon(roof, PackedColorArray([roof_color]))
		draw_polyline(roof + PackedVector2Array([roof[0]]), Color("4a2d24"), 1.6, true)
		_draw_roof_tiles(rect.position + Vector2(13, 20), rect.size.x - 26, 2)
		_draw_door(rect.position + Vector2(rect.size.x * 0.5 - 13, 38), Vector2(26, 25), Color("3d291d"))
		if kind == "coop":
			_draw_rooster_vane(rect.position + Vector2(rect.size.x * 0.5, 3))
			_draw_window(rect.position + Vector2(16, 38), Color("f0d97a"), Vector2(12, 10))
			draw_circle(rect.position + Vector2(rect.size.x - 19, 57), 4.0, Color("f3e6c4"))
			_draw_animal_sign(rect.position + Vector2(rect.size.x * 0.5 - 24, 25), "coop")
		else:
			_draw_barn_loft(rect.position + Vector2(rect.size.x * 0.5, 24))
			_draw_window(rect.position + Vector2(14, 37), Color("d8b15f"), Vector2(14, 12))
			_draw_window(rect.position + Vector2(rect.size.x - 28, 37), Color("d8b15f"), Vector2(14, 12))
			draw_line(rect.position + Vector2(37, 39), rect.position + Vector2(60, 62), Color("8f6a45"), 2.0)
			draw_line(rect.position + Vector2(60, 39), rect.position + Vector2(37, 62), Color("8f6a45"), 2.0)
			_draw_animal_sign(rect.position + Vector2(7, 27), "barn")
		if phase_two_premium_animals:
			draw_circle(rect.position + Vector2(rect.size.x - 14, 18), 5.0, Color("f1d86a", 0.88))
		_draw_building_foundation_line(rect.position + Vector2(8, 62), rect.size.x - 16)
		_draw_feed_bin(rect.position + Vector2(rect.size.x - 24, 52), kind)
		_draw_hay_stack(rect.position + Vector2(9, 50))
		_draw_water_trough(rect.position + Vector2(rect.size.x - 49, 68), kind)
		_draw_feed_scatter(rect.position + Vector2(16, 66), kind)
		_draw_fence_link(rect.position + Vector2(4, 59), rect.size.x - 8)
		_draw_tool_hook(rect.position + Vector2(rect.size.x - 11, 34))
		_draw_animal_yard_props(rect.position + Vector2(rect.size.x * 0.5 - 18, 66), kind)
		_draw_animal_tracks(rect.position + Vector2(rect.size.x * 0.5 + 15, 71), kind)
		_draw_small_stones(rect.position + Vector2(12, 66), 3)

	func _draw_greenhouse() -> void:
		var rect := _cell_rect(Vector2i(18, 7) if greenhouse_upgraded else Vector2i(21, 8), Vector2i(7, 5) if greenhouse_upgraded else Vector2i(5, 4))
		_draw_ground_wear(rect, 10.0)
		_draw_shadow(rect.grow(-4))
		var frame := Rect2(rect.position + Vector2(9, 11), rect.size - Vector2(18, 18))
		_draw_foundation(frame, 6.0)
		draw_rect(frame, Color(0.45, 0.78, 0.74, 0.62))
		draw_rect(frame, Color("5a8d86"), false, 2.0)
		for x in range(1, 4 if greenhouse_upgraded else 3):
			var px := frame.position.x + frame.size.x * float(x) / float(4 if greenhouse_upgraded else 3)
			draw_line(Vector2(px, frame.position.y + 3), Vector2(px, frame.end.y - 3), Color("5a8d86"), 1.2)
		for y in range(1, 3):
			var py := frame.position.y + frame.size.y * float(y) / 3.0
			draw_line(Vector2(frame.position.x + 3, py), Vector2(frame.end.x - 3, py), Color("5a8d86"), 1.2)
		draw_line(frame.position + Vector2(10, frame.size.y - 5), frame.position + Vector2(frame.size.x - 10, 8), Color(1.0, 1.0, 1.0, 0.60), 2.0)
		draw_line(frame.position + Vector2(16, frame.size.y - 11), frame.position + Vector2(frame.size.x - 18, 15), Color(1.0, 1.0, 1.0, 0.35), 1.2)
		_draw_greenhouse_plants(frame)
		_draw_door(Vector2(frame.position.x + frame.size.x * 0.5 - 13, frame.end.y - 34), Vector2(26, 34), Color("d8f6ef"))
		if greenhouse_upgraded:
			draw_circle(frame.position + Vector2(frame.size.x - 22, 25), 6.0, Color("f8b8d4"))
			_draw_auto_water_pipe(frame.position + Vector2(16, frame.size.y - 21), frame.size.x - 32)
		_draw_greenhouse_sign(frame.position + Vector2(frame.size.x * 0.5 - 25, frame.size.y - 54))
		_draw_front_steps(Vector2(frame.position.x + frame.size.x * 0.5 - 20, frame.end.y - 4), 40)
		_draw_planter(frame.position + Vector2(8, frame.size.y - 18), Color("86cc6b"))
		_draw_planter(frame.position + Vector2(frame.size.x - 28, frame.size.y - 18), Color("f8b8d4"))
		_draw_water_can(frame.position + Vector2(frame.size.x - 42, frame.size.y - 19))
		_draw_seedling_tray(frame.position + Vector2(16, frame.size.y - 18))
		_draw_compost_bin(frame.position + Vector2(frame.size.x - 62, frame.size.y - 18))
		_draw_glass_reflection_markers(frame)

	func _draw_shadow(rect: Rect2) -> void:
		draw_rect(Rect2(rect.position + Vector2(5, rect.size.y - 8), Vector2(rect.size.x - 10, 9)), Color(0.05, 0.04, 0.03, 0.20))

	func _draw_ground_wear(rect: Rect2, padding: float) -> void:
		var base := Rect2(rect.position + Vector2(padding, rect.size.y - 18), Vector2(rect.size.x - padding * 2.0, 30))
		draw_rect(base, Color(0.54, 0.41, 0.24, 0.22))
		for index in range(7):
			var x := base.position.x + 8.0 + fmod(float(index) * 23.0, maxf(base.size.x - 18.0, 1.0))
			var y := base.position.y + 5.0 + fmod(float(index) * 11.0, 18.0)
			draw_line(Vector2(x, y), Vector2(x + 12.0, y - 2.0), Color(0.77, 0.62, 0.36, 0.32), 1.0)

	func _draw_foundation(rect: Rect2, height: float) -> void:
		var foundation := Rect2(rect.position + Vector2(8, rect.size.y - height), Vector2(rect.size.x - 16, height + 3.0))
		draw_rect(foundation, Color("6f6f65"))
		for x in range(0, int(foundation.size.x), 18):
			var start := foundation.position + Vector2(x, 1)
			draw_rect(Rect2(start, Vector2(15, 4)), Color("9ca8a6"))
			draw_line(start + Vector2(0, 5), start + Vector2(15, 5), Color("4f5552"), 1.0)

	func _draw_wall_planks(rect: Rect2, color: Color) -> void:
		for y in range(13, int(rect.size.y) - 16, 18):
			draw_line(rect.position + Vector2(8, y), rect.position + Vector2(rect.size.x - 8, y + 2), color, 1.0)
		for x in range(28, int(rect.size.x) - 20, 42):
			draw_line(rect.position + Vector2(x, 8), rect.position + Vector2(x + 2, rect.size.y - 16), Color("7a4935", 0.18), 1.0)

	func _draw_window(position: Vector2, color: Color, size := Vector2(20, 16)) -> void:
		draw_rect(Rect2(position, size), Color("6f3f33"))
		draw_rect(Rect2(position + Vector2(3, 3), size - Vector2(6, 6)), color)
		draw_line(position + Vector2(size.x * 0.5, 2), position + Vector2(size.x * 0.5, size.y - 2), Color("6f3f33"), 1.0)

	func _draw_door(position: Vector2, size: Vector2, color: Color) -> void:
		draw_rect(Rect2(position, size), Color("3d291d"))
		draw_rect(Rect2(position + Vector2(3, 3), size - Vector2(6, 3)), color)
		draw_circle(position + Vector2(size.x - 8, size.y * 0.55), 2.0, Color("d8b15f"))

	func _draw_chimney(position: Vector2) -> void:
		draw_rect(Rect2(position, Vector2(16, 34)), Color("4f3028"))
		draw_rect(Rect2(position + Vector2(-2, -4), Vector2(20, 6)), Color("8b7b67"))
		draw_rect(Rect2(position + Vector2(3, -9), Vector2(10, 5)), Color(0.18, 0.16, 0.14, 0.35))

	func _draw_farmhouse_dormer(center: Vector2) -> void:
		var body := Rect2(center + Vector2(-22, -6), Vector2(44, 31))
		var roof := PackedVector2Array([
			center + Vector2(-27, -6),
			center + Vector2(0, -24),
			center + Vector2(27, -6),
		])
		draw_polygon(roof, PackedColorArray([Color("4a2d24")]))
		draw_rect(body, Color("a95d45"))
		draw_rect(body, Color("4a2d24"), false, 1.5)
		_draw_window(body.position + Vector2(12, 8), Color("f0d88a"), Vector2(20, 14))
		draw_rect(Rect2(center + Vector2(-26, 23), Vector2(52, 4)), Color("6f3c2e"))

	func _draw_porch_awning(center: Vector2, width: float) -> void:
		draw_rect(Rect2(center + Vector2(-width * 0.5, 0), Vector2(width, 7)), Color("6f3c2e"))
		draw_rect(Rect2(center + Vector2(-width * 0.5 + 5, 7), Vector2(width - 10, 4)), Color("d3b780"))
		draw_line(center + Vector2(-width * 0.5 + 8, 10), center + Vector2(-width * 0.5 + 8, 32), Color("6b462a"), 2.0)
		draw_line(center + Vector2(width * 0.5 - 8, 10), center + Vector2(width * 0.5 - 8, 32), Color("6b462a"), 2.0)

	func _draw_rooster_vane(apex: Vector2) -> void:
		draw_line(apex + Vector2(0, 4), apex + Vector2(0, -14), Color("5a3a22"), 1.5)
		draw_line(apex + Vector2(-8, -8), apex + Vector2(9, -8), Color("d8b15f"), 1.2)
		draw_circle(apex + Vector2(0, -13), 3.0, Color("f3e6c4"))
		draw_circle(apex + Vector2(3, -14), 1.5, Color("d95b48"))
		draw_polygon(PackedVector2Array([apex + Vector2(-2, -12), apex + Vector2(-8, -16), apex + Vector2(-6, -9)]), PackedColorArray([Color("b65a3a")]))

	func _draw_barn_loft(center: Vector2) -> void:
		var loft := Rect2(center + Vector2(-12, -7), Vector2(24, 19))
		draw_rect(loft, Color("4a2d24"))
		draw_rect(Rect2(loft.position + Vector2(3, 3), loft.size - Vector2(6, 6)), Color("8f6a45"))
		draw_line(loft.position + Vector2(4, 4), loft.end - Vector2(4, 4), Color("d8b15f"), 1.3)
		draw_line(Vector2(loft.end.x - 4, loft.position.y + 4), Vector2(loft.position.x + 4, loft.end.y - 4), Color("d8b15f"), 1.3)

	func _draw_roof_tiles(position: Vector2, width: float, rows: int) -> void:
		for row in range(rows):
			for x in range(0, int(width), 18):
				var origin := position + Vector2(x + (row % 2) * 8, row * 9)
				draw_line(origin, origin + Vector2(12, 0), Color("4a2d24"), 1.0)
				draw_line(origin + Vector2(1, 3), origin + Vector2(10, 3), Color("8c4a39"), 1.0)

	func _draw_window_box(position: Vector2, width: float, flower_color: Color) -> void:
		draw_rect(Rect2(position, Vector2(width, 5)), Color("6f4a2f"))
		for index in range(3):
			draw_circle(position + Vector2(6 + index * ((width - 12) / 2.0), -2), 2.2, flower_color)

	func _draw_door_path(position: Vector2, width: float, height: float) -> void:
		draw_rect(Rect2(position + Vector2(2, 0), Vector2(width - 4, height)), Color(0.62, 0.48, 0.28, 0.72))
		for y in range(6, int(height), 11):
			draw_line(position + Vector2(6, y), position + Vector2(width - 6, y - 2), Color(0.82, 0.66, 0.38, 0.55), 1.0)
		draw_line(position + Vector2(1, 0), position + Vector2(-4, height), Color(0.31, 0.48, 0.22, 0.30), 1.0)
		draw_line(position + Vector2(width - 1, 0), position + Vector2(width + 4, height), Color(0.31, 0.48, 0.22, 0.30), 1.0)

	func _draw_animal_sign(position: Vector2, kind: String) -> void:
		draw_rect(Rect2(position, Vector2(48, 12)), Color("5a3a22"))
		draw_rect(Rect2(position + Vector2(3, 2), Vector2(42, 8)), Color("d3b780"))
		if kind == "coop":
			draw_circle(position + Vector2(14, 6), 3.0, Color("f3e6c4"))
			draw_circle(position + Vector2(19, 6), 2.0, Color("d95b48"))
		else:
			draw_circle(position + Vector2(15, 6), 3.0, Color("f4efe4"))
			draw_rect(Rect2(position + Vector2(13, 5), Vector2(5, 3)), Color("5a4034"))
		draw_rect(Rect2(position + Vector2(27, 5), Vector2(13, 2)), Color("704832"))

	func _draw_hay_stack(position: Vector2) -> void:
		draw_rect(Rect2(position + Vector2(1, 7), Vector2(20, 8)), Color("a8742d"))
		draw_rect(Rect2(position + Vector2(4, 3), Vector2(15, 8)), Color("d8b15f"))
		draw_line(position + Vector2(6, 6), position + Vector2(17, 12), Color("f1d86a"), 1.0)
		draw_line(position + Vector2(15, 4), position + Vector2(8, 13), Color("8f6a45"), 1.0)

	func _draw_greenhouse_plants(frame: Rect2) -> void:
		for index in range(4):
			var base := frame.position + Vector2(22 + index * 24, frame.size.y - 18 - (index % 2) * 5)
			draw_line(base, base + Vector2(0, -13), Color("4f8a43"), 2.0)
			draw_circle(base + Vector2(-5, -9), 4.0, Color(0.28, 0.58, 0.34, 0.42))
			draw_circle(base + Vector2(5, -12), 4.0, Color(0.42, 0.75, 0.42, 0.45))
			draw_rect(Rect2(base + Vector2(-6, 2), Vector2(12, 3)), Color(0.20, 0.36, 0.22, 0.35))

	func _draw_auto_water_pipe(position: Vector2, width: float) -> void:
		draw_line(position, position + Vector2(width, 0), Color("6e7f83"), 2.0)
		for x in range(8, int(width), 24):
			draw_circle(position + Vector2(x, 0), 2.2, Color("b8b2a3"))
			draw_line(position + Vector2(x, 2), position + Vector2(x - 5, 8), Color(0.55, 0.86, 1.0, 0.45), 1.0)
			draw_line(position + Vector2(x, 2), position + Vector2(x + 5, 8), Color(0.55, 0.86, 1.0, 0.45), 1.0)

	func _draw_front_steps(position: Vector2, width: float) -> void:
		draw_rect(Rect2(position + Vector2(4, 0), Vector2(width - 8, 5)), Color("9ca8a6"))
		draw_rect(Rect2(position + Vector2(0, 6), Vector2(width, 5)), Color("7b8588"))
		draw_rect(Rect2(position + Vector2(-5, 12), Vector2(width + 10, 5)), Color("6f7a7a"))

	func _draw_planter(position: Vector2, flower_color: Color) -> void:
		draw_rect(Rect2(position + Vector2(0, 8), Vector2(20, 7)), Color("6f4a2f"))
		draw_rect(Rect2(position + Vector2(2, 6), Vector2(16, 4)), Color("9b6232"))
		for offset in [Vector2(4, 4), Vector2(10, 2), Vector2(16, 4)]:
			draw_circle(position + offset, 3.0, flower_color)
			draw_line(position + offset + Vector2(0, 3), position + offset + Vector2(0, 8), Color("4f8a43"), 1.2)

	func _draw_seed_sacks(position: Vector2) -> void:
		for index in range(3):
			var origin := position + Vector2(index * 13, 0)
			draw_rect(Rect2(origin + Vector2(1, 4), Vector2(10, 12)), Color("caa56a"))
			draw_rect(Rect2(origin + Vector2(2, 2), Vector2(8, 4)), Color("e8d28b"))
			draw_circle(origin + Vector2(6, 10), 2.0, Color("7fbf8a"))

	func _draw_seed_display_table(position: Vector2) -> void:
		draw_rect(Rect2(position + Vector2(0, 8), Vector2(35, 6)), Color("6b462a"))
		draw_rect(Rect2(position + Vector2(3, 3), Vector2(29, 7)), Color("d3b780"))
		for index in range(4):
			var origin := position + Vector2(5 + index * 7, 2)
			draw_circle(origin + Vector2(2, 3), 2.0, [Color("7fbf8a"), Color("f1d86a"), Color("f8b8d4"), Color("86cc6b")][index])
		draw_line(position + Vector2(5, 14), position + Vector2(5, 22), Color("5a3a22"), 1.5)
		draw_line(position + Vector2(30, 14), position + Vector2(30, 22), Color("5a3a22"), 1.5)

	func _draw_tiny_price_tags(position: Vector2, count: int) -> void:
		for index in range(count):
			var origin := position + Vector2(index * 18, 0)
			draw_rect(Rect2(origin, Vector2(10, 6)), Color("f6f0c4"))
			draw_rect(Rect2(origin + Vector2(2, 2), Vector2(5, 1)), Color("704832"))

	func _draw_feed_bin(position: Vector2, kind: String) -> void:
		draw_rect(Rect2(position, Vector2(18, 9)), Color("5a3a22"))
		draw_rect(Rect2(position + Vector2(2, 2), Vector2(14, 5)), Color("d8b15f" if kind == "barn" else "f3e6c4"))
		draw_rect(Rect2(position + Vector2(4, -5), Vector2(10, 5)), Color("8f6a45"))

	func _draw_water_trough(position: Vector2, kind: String) -> void:
		draw_rect(Rect2(position + Vector2(0, 3), Vector2(32, 10)), Color("5a3a22"))
		draw_rect(Rect2(position + Vector2(3, 5), Vector2(26, 5)), Color("6fb9d0" if kind == "barn" else "8fd0e0"))
		draw_line(position + Vector2(5, 6), position + Vector2(25, 5), Color("d9f6ff", 0.55), 1.0)

	func _draw_feed_scatter(position: Vector2, kind: String) -> void:
		var color := Color("d8b15f", 0.72) if kind == "barn" else Color("f3e6c4", 0.70)
		for offset in [Vector2(0, 0), Vector2(7, 4), Vector2(13, 1), Vector2(20, 6), Vector2(27, 2)]:
			draw_circle(position + offset, 1.4, color)

	func _draw_fence_link(position: Vector2, width: float) -> void:
		draw_line(position, position + Vector2(width, 0), Color("8a5a35"), 2.0)
		draw_line(position + Vector2(0, 6), position + Vector2(width, 6), Color("6b462a"), 2.0)
		for x in range(0, int(width) + 1, 16):
			draw_rect(Rect2(position + Vector2(x - 2, -6), Vector2(4, 16)), Color("6b462a"))

	func _draw_muddy_ground(rect: Rect2) -> void:
		_draw_ground_wear(rect, 4.0)
		for offset in [Vector2(9, 58), Vector2(31, 66), Vector2(69, 59), Vector2(82, 68)]:
			draw_circle(rect.position + offset, 5.0, Color(0.33, 0.22, 0.13, 0.24))
			draw_circle(rect.position + offset + Vector2(2, -1), 2.0, Color(0.66, 0.50, 0.30, 0.22))

	func _draw_crate(position: Vector2) -> void:
		draw_rect(Rect2(position, Vector2(18, 16)), Color("6b462a"))
		draw_rect(Rect2(position + Vector2(2, 2), Vector2(14, 12)), Color("9b6232"))
		draw_line(position + Vector2(3, 4), position + Vector2(15, 12), Color("d0a15a"), 1.0)
		draw_line(position + Vector2(15, 4), position + Vector2(3, 12), Color("5a351f"), 1.0)

	func _draw_barrel(position: Vector2) -> void:
		draw_rect(Rect2(position + Vector2(3, 2), Vector2(14, 18)), Color("7a4c27"))
		draw_rect(Rect2(position + Vector2(1, 4), Vector2(18, 4)), Color("a8742d"))
		draw_rect(Rect2(position + Vector2(1, 14), Vector2(18, 3)), Color("5a3a22"))
		draw_line(position + Vector2(8, 3), position + Vector2(8, 19), Color("d0a15a"), 1.0)

	func _draw_firewood_stack(position: Vector2) -> void:
		draw_rect(Rect2(position + Vector2(0, 12), Vector2(30, 6)), Color("5a3a22"))
		for index in range(5):
			var origin := position + Vector2(2 + index * 5, 4 + (index % 2) * 4)
			draw_rect(Rect2(origin, Vector2(12, 4)), Color("8a5a35"))
			draw_circle(origin + Vector2(1, 2), 2.0, Color("d0a15a"))

	func _draw_clothesline(position: Vector2) -> void:
		draw_line(position + Vector2(0, 0), position + Vector2(64, -5), Color("e8d9b8"), 1.1)
		draw_line(position + Vector2(0, 0), position + Vector2(0, 28), Color("5a3a22"), 1.6)
		draw_line(position + Vector2(64, -5), position + Vector2(64, 24), Color("5a3a22"), 1.6)
		for index in range(3):
			var origin := position + Vector2(12 + index * 16, -1 - index)
			var color: Color = [Color("f6f0c4"), Color("7fbf8a"), Color("d98bd8")][index]
			draw_rect(Rect2(origin, Vector2(11, 13)), color)
			draw_line(origin, origin + Vector2(11, 0), Color("704832"), 1.0)

	func _draw_herb_pots(position: Vector2) -> void:
		for index in range(3):
			var origin := position + Vector2(index * 13, 0)
			draw_rect(Rect2(origin + Vector2(2, 7), Vector2(9, 7)), Color("7a4c27"))
			draw_line(origin + Vector2(6, 7), origin + Vector2(6, 0), Color("4f8a43"), 1.0)
			draw_circle(origin + Vector2(4, 2), 2.0, Color("86cc6b"))
			draw_circle(origin + Vector2(8, 2), 1.8, Color("5fa04f"))

	func _draw_water_can(position: Vector2) -> void:
		draw_rect(Rect2(position + Vector2(4, 6), Vector2(17, 11)), Color("6f8f9a"))
		draw_rect(Rect2(position + Vector2(6, 3), Vector2(9, 4)), Color("a8c3c8"))
		draw_arc(position + Vector2(21, 11), 7.0, -PI * 0.4, PI * 0.55, 10, Color("a8c3c8"), 1.6)
		draw_line(position + Vector2(3, 10), position + Vector2(-4, 7), Color("a8c3c8"), 1.6)

	func _draw_tool_hook(position: Vector2) -> void:
		draw_line(position, position + Vector2(0, 20), Color("d8b15f"), 1.2)
		draw_arc(position + Vector2(0, 23), 4.0, 0.1, PI * 1.25, 8, Color("c8c2b0"), 1.2)

	func _draw_farmhouse_nameplate(position: Vector2) -> void:
		draw_rect(Rect2(position, Vector2(68, 12)), Color("5a3a22"))
		draw_rect(Rect2(position + Vector2(3, 2), Vector2(62, 8)), Color("d3b780"))
		draw_rect(Rect2(position + Vector2(11, 5), Vector2(30, 2)), Color("704832"))
		draw_circle(position + Vector2(50, 6), 2.0, Color("f8b8d4"))

	func _draw_mailbox(position: Vector2) -> void:
		draw_rect(Rect2(position + Vector2(8, 12), Vector2(4, 18)), Color("5a3a22"))
		draw_rect(Rect2(position + Vector2(2, 4), Vector2(18, 11)), Color("7fbf8a"))
		draw_arc(position + Vector2(11, 5), 9.0, PI, TAU, 10, Color("f6f0c4"), 3.0)
		draw_rect(Rect2(position + Vector2(16, 1), Vector2(3, 9)), Color("d95b48"))

	func _draw_lantern(position: Vector2) -> void:
		draw_line(position + Vector2(4, 0), position + Vector2(4, 14), Color("4a3526"), 1.5)
		draw_rect(Rect2(position + Vector2(0, 12), Vector2(9, 11)), Color("4a3526"))
		draw_rect(Rect2(position + Vector2(2, 14), Vector2(5, 6)), Color("f0d88a"))
		draw_circle(position + Vector2(4, 17), 8.0, Color(1.0, 0.74, 0.32, 0.14))

	func _draw_seed_shop_sign(position: Vector2) -> void:
		draw_rect(Rect2(position, Vector2(40, 13)), Color("5a3a22"))
		draw_rect(Rect2(position + Vector2(2, 2), Vector2(36, 9)), Color("d3b780"))
		draw_circle(position + Vector2(12, 7), 3.0, Color("7fbf8a"))
		draw_circle(position + Vector2(20, 7), 2.2, Color("f1d86a"))
		draw_rect(Rect2(position + Vector2(26, 6), Vector2(8, 2)), Color("704832"))

	func _draw_awning_poles(position: Vector2, width: float) -> void:
		for x in [0.0, width]:
			draw_line(position + Vector2(x, 0), position + Vector2(x, 36), Color("5a3a22"), 2.0)

	func _draw_building_foundation_line(position: Vector2, width: float) -> void:
		draw_rect(Rect2(position, Vector2(width, 4)), Color("6f6f65"))
		for x in range(4, int(width), 18):
			draw_line(position + Vector2(x, 0), position + Vector2(x - 4, 4), Color("9ca8a6"), 1.0)

	func _draw_animal_yard_props(position: Vector2, kind: String) -> void:
		if kind == "coop":
			for offset in [Vector2(0, 0), Vector2(12, 4), Vector2(25, 1)]:
				draw_circle(position + offset, 2.0, Color("f3e6c4", 0.86))
				draw_circle(position + offset + Vector2(1, 0), 1.1, Color("d95b48", 0.82))
		else:
			draw_rect(Rect2(position + Vector2(0, 2), Vector2(30, 7)), Color("6f4a2f"))
			draw_rect(Rect2(position + Vector2(3, 0), Vector2(24, 5)), Color("d8b15f"))
			draw_line(position + Vector2(5, 4), position + Vector2(25, 7), Color("f1d86a"), 1.0)

	func _draw_animal_tracks(position: Vector2, kind: String) -> void:
		var color := Color("5a3a22", 0.30)
		if kind == "coop":
			for index in range(4):
				var origin := position + Vector2(index * 8, (index % 2) * 5)
				draw_line(origin, origin + Vector2(2, 3), color, 1.0)
				draw_line(origin + Vector2(4, 0), origin + Vector2(2, 3), color, 1.0)
		else:
			for index in range(3):
				var origin := position + Vector2(index * 12, (index % 2) * 4)
				draw_rect(Rect2(origin, Vector2(5, 3)), color)
				draw_rect(Rect2(origin + Vector2(6, 1), Vector2(5, 3)), color)

	func _draw_greenhouse_sign(position: Vector2) -> void:
		draw_rect(Rect2(position + Vector2(23, 11), Vector2(4, 19)), Color("5a3a22"))
		draw_rect(Rect2(position, Vector2(50, 14)), Color("5a8d86"))
		draw_rect(Rect2(position + Vector2(3, 3), Vector2(44, 8)), Color("d8f6ef"))
		draw_line(position + Vector2(9, 9), position + Vector2(16, 5), Color("4f8a43"), 1.2)
		draw_line(position + Vector2(16, 5), position + Vector2(23, 9), Color("4f8a43"), 1.2)
		draw_rect(Rect2(position + Vector2(29, 6), Vector2(12, 2)), Color("5a8d86"))

	func _draw_seedling_tray(position: Vector2) -> void:
		draw_rect(Rect2(position, Vector2(32, 12)), Color("5a3a22"))
		for index in range(4):
			var cell := position + Vector2(3 + index * 7, 3)
			draw_rect(Rect2(cell, Vector2(5, 6)), Color("704832"))
			draw_circle(cell + Vector2(2.5, 2), 1.7, Color("86cc6b"))

	func _draw_compost_bin(position: Vector2) -> void:
		draw_rect(Rect2(position + Vector2(0, 5), Vector2(24, 14)), Color("5a3a22"))
		draw_rect(Rect2(position + Vector2(3, 7), Vector2(18, 9)), Color("7a4c27"))
		draw_circle(position + Vector2(7, 5), 2.0, Color("86cc6b"))
		draw_circle(position + Vector2(14, 4), 1.8, Color("d8b15f"))

	func _draw_glass_reflection_markers(frame: Rect2) -> void:
		draw_line(frame.position + Vector2(22, 18), frame.position + Vector2(48, 8), Color(1.0, 1.0, 1.0, 0.32), 1.2)
		draw_line(frame.position + Vector2(frame.size.x - 56, 24), frame.position + Vector2(frame.size.x - 28, 12), Color(1.0, 1.0, 1.0, 0.26), 1.0)

	func _draw_small_stones(position: Vector2, count: int) -> void:
		for index in range(count):
			var offset := Vector2(index * 9, (index % 2) * 5)
			draw_circle(position + offset, 2.2, Color("7b8588", 0.82))
			draw_circle(position + offset + Vector2(-1, -1), 1.0, Color("c8d0c8", 0.72))

const TILE_SIZE := 32
const COLUMNS := 40
const ROWS := 24
const FARM_RECT := Rect2i(6, 5, 18, 12)

const MAX_GROWTH_STAGE := 3
const SELL_BOX_CELL := Vector2i(25, 18)
const CRAFTING_TABLE_CELL := Vector2i(24, 18)
const BARN_CELL := Vector2i(19, 18)
const COOP_CELL := Vector2i(22, 18)
const SEED_SHOP_CELL := Vector2i(26, 8)
const BULLETIN_BOARD_CELL := Vector2i(27, 8)
const SLEEP_CELL := Vector2i(30, 8)
const MINE_ENTRANCE_CELL := Vector2i(37, 6)
const MINE_SUPPLY_CELL := Vector2i(36, 7)
const MINE_WORKER_CELL := Vector2i(38, 7)
const FARM_FISHING_SIGN_CELL := Vector2i(29, 14)
const GREENHOUSE_MARKER_CELL := Vector2i(24, 9)
const GREENHOUSE_RECT := Rect2i(21, 8, 3, 3)
const GREENHOUSE_UPGRADED_RECT := Rect2i(18, 7, 5, 4)
const TOWN_GATE_CELLS := [Vector2i(16, 23), Vector2i(17, 23)]
const FENCE_GATE_CELLS := [
	Vector2i(25, 8),
	Vector2i(25, 9),
	Vector2i(16, 17),
	Vector2i(17, 17),
]
const DEFAULT_RESOURCE_POINTS := [
	{"cell": Vector2i(8, 7), "type": "weed"},
	{"cell": Vector2i(12, 6), "type": "stone"},
	{"cell": Vector2i(19, 7), "type": "tree"},
	{"cell": Vector2i(7, 14), "type": "stone"},
	{"cell": Vector2i(13, 15), "type": "weed"},
	{"cell": Vector2i(21, 14), "type": "tree"},
	{"cell": Vector2i(33, 9), "type": "tree"},
	{"cell": Vector2i(35, 11), "type": "stone"},
	{"cell": Vector2i(32, 20), "type": "weed"},
	{"cell": Vector2i(36, 20), "type": "stone"},
]

const SOURCE_ID := 0
const TILE_GRASS_A := Vector2i(0, 0)
const TILE_GRASS_B := Vector2i(1, 0)
const TILE_SOIL := Vector2i(2, 0)
const TILE_SOIL_DARK := Vector2i(3, 0)
const TILE_PATH := Vector2i(4, 0)
const TILE_WATER := Vector2i(5, 0)
const TILE_WATER_EDGE := Vector2i(6, 0)
const TILE_TILLED := Vector2i(0, 1)
const TILE_WATERED := Vector2i(1, 1)
const TILE_FENCE := Vector2i(2, 1)
const TILE_HOUSE_WALL := Vector2i(3, 1)
const TILE_HOUSE_ROOF := Vector2i(4, 1)
const TILE_HOUSE_DOOR := Vector2i(5, 1)
const TILE_SELL_BOX := Vector2i(6, 1)
const TILE_SEED_SHOP := Vector2i(7, 1)
const TILE_SLEEP := Vector2i(0, 2)
const TILE_TURNIP_CROP_0 := Vector2i(1, 2)
const TILE_TURNIP_CROP_1 := Vector2i(2, 2)
const TILE_TURNIP_CROP_2 := Vector2i(3, 2)
const TILE_TURNIP_CROP_3 := Vector2i(4, 2)
const TILE_POTATO_CROP_0 := Vector2i(0, 4)
const TILE_POTATO_CROP_1 := Vector2i(1, 4)
const TILE_POTATO_CROP_2 := Vector2i(2, 4)
const TILE_POTATO_CROP_3 := Vector2i(3, 4)
const TILE_STRAWBERRY_CROP_0 := Vector2i(4, 4)
const TILE_STRAWBERRY_CROP_1 := Vector2i(5, 4)
const TILE_STRAWBERRY_CROP_2 := Vector2i(6, 4)
const TILE_STRAWBERRY_CROP_3 := Vector2i(7, 4)
const TILE_WITHERED_CROP := Vector2i(5, 2)
const TILE_CRAFT_WOOD_FENCE := Vector2i(0, 3)
const TILE_CRAFT_STONE_PATH := Vector2i(1, 3)
const TILE_CRAFT_SIMPLE_CHEST := Vector2i(2, 3)
const TILE_CRAFT_FIBER_DECOR := Vector2i(3, 3)
const TILE_BULLETIN_BOARD := Vector2i(4, 3)
const TILE_BULLETIN_BOARD_DONE := Vector2i(5, 3)
const TILE_FERTILIZED := Vector2i(6, 3)
const TILE_QUALITY_FERTILIZED := Vector2i(7, 3)
const TILE_MINE_ENTRANCE := Vector2i(6, 2)
const TILE_MINE_SUPPLY_CRATE := Vector2i(0, 5)
const TILE_MINE_WORKER := Vector2i(1, 5)
const TILE_COOP := Vector2i(2, 5)
const TILE_BARN := Vector2i(3, 5)
const TILE_PASTURE_GRASS_LIGHT := Vector2i(4, 5)
const TILE_PASTURE_GRASS_MEDIUM := Vector2i(5, 5)
const TILE_PASTURE_GRASS_DENSE := Vector2i(6, 5)
const TILE_FISHING_SIGN := Vector2i(7, 5)
const TILE_CRAB_POT := Vector2i(0, 6)
const TILE_GREENHOUSE_MARKER := Vector2i(1, 6)
const TILE_GREENHOUSE_GLASS := Vector2i(2, 6)
const TILE_GREENHOUSE_DOOR := Vector2i(3, 6)
const TILE_GREENHOUSE_SPRINKLER := Vector2i(4, 6)
const TILE_GREENHOUSE_DECOR := Vector2i(5, 6)
const TILE_WILD_FLOWER_PATCH := Vector2i(6, 6)
const TILE_POND_STONE := Vector2i(7, 6)
const TILE_STARFRUIT_CROP_0 := Vector2i(0, 7)
const TILE_STARFRUIT_CROP_1 := Vector2i(1, 7)
const TILE_STARFRUIT_CROP_2 := Vector2i(2, 7)
const TILE_STARFRUIT_CROP_3 := Vector2i(3, 7)
const TILE_PATH_GRASS_HALF := Vector2i(4, 7)
const TILE_PATH_GRASS_CORNER := Vector2i(5, 7)
const TILE_SOIL_GRASS_BROKEN := Vector2i(6, 7)
const TILE_SNOW_BARE_EDGE := Vector2i(7, 7)
const TILE_WATER_GRASS_CORNER := Vector2i(0, 8)
const TILE_SOIL_LIGHT := Vector2i(1, 8)
const TILE_SOIL_DARK_VARIANT := Vector2i(2, 8)
const TILE_SOIL_SCUFFED := Vector2i(3, 8)
const TILE_TILLED_VARIANT := Vector2i(4, 8)
const TILE_WATERED_VARIANT := Vector2i(5, 8)
const SOIL_QUALITY_NORMAL := "normal"
const SOIL_QUALITY_FERTILIZED := "fertilized"
const SOIL_QUALITY_QUALITY := "quality"
const SOIL_QUALITY_TILES := {
	SOIL_QUALITY_FERTILIZED: TILE_FERTILIZED,
	SOIL_QUALITY_QUALITY: TILE_QUALITY_FERTILIZED,
}
const PLACED_ITEM_TILES := {
	"wood_fence": TILE_CRAFT_WOOD_FENCE,
	"stone_path": TILE_CRAFT_STONE_PATH,
	"simple_chest": TILE_CRAFT_SIMPLE_CHEST,
	"fiber_decor": TILE_CRAFT_FIBER_DECOR,
	"crab_pot": TILE_CRAB_POT,
	"reinforced_crab_pot": TILE_CRAB_POT,
}
const BLOCKING_PLACED_ITEMS := ["wood_fence", "simple_chest", "fiber_decor"]
const TILE_TRANSFORM_NONE := 0
const TILE_TRANSFORM_ROTATE_90 := TileSetAtlasSource.TRANSFORM_TRANSPOSE | TileSetAtlasSource.TRANSFORM_FLIP_H
const TILE_TRANSFORM_ROTATE_180 := TileSetAtlasSource.TRANSFORM_FLIP_H | TileSetAtlasSource.TRANSFORM_FLIP_V
const TILE_TRANSFORM_ROTATE_270 := TileSetAtlasSource.TRANSFORM_TRANSPOSE | TileSetAtlasSource.TRANSFORM_FLIP_V

const TILE_ATLAS_SIZE := Vector2i(8, 9)
const TILE_ATLAS_PATH := "res://assets/tiles/farm_tiles.png"
const PASTURE_GRASS_WINTER_SEASON_INDEX := 3
const PASTURE_GRASS_SPREAD_CHANCE := 24
const PASTURE_GRASS_MAX_SPREAD_PER_DAY := 6
const PASTURE_GRASS_MAX_DENSITY := 3
const PASTURE_GRASS_SPREAD_DIRECTIONS := [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
]

# 当前原型状态按格子坐标保存，表现层只从这里刷新。
var tilled_cells: Dictionary = {}
var planted_cells: Dictionary = {}
var watered_cells: Dictionary = {}
var soil_quality_cells: Dictionary = {}
var pasture_grass_cells: Dictionary = {}
var resource_points: Dictionary = {}
var placed_items: Dictionary = {}
var chest_storage: Dictionary = {}
var chest_names: Dictionary = {}
var dropped_items: Dictionary = {}
var bulletin_board_completed := false
var greenhouse_unlocked := false
var greenhouse_upgraded := false
var phase_two_greenhouse_exports := false
var phase_two_deep_mine := false
var phase_two_premium_animals := false

var tile_set_resource: TileSet
var ground_layer: TileMapLayer
var terrain_layer: TileMapLayer
var state_layer: TileMapLayer
var object_layer: TileMapLayer
var crop_layer: TileMapLayer
var placed_layer: TileMapLayer
var placement_preview_layer: TileMapLayer
var occlusion_layer: TileMapLayer
var collision_root: Node2D
var placed_collision_root: Node2D
var crab_pot_status_overlay: CrabPotStatusOverlay
var texture_breakup_overlay: FarmTextureBreakupOverlay
var tree_canopy_overlay: FarmTreeCanopyOverlay
var crop_animation_overlay: FarmCropAnimationOverlay
var seasonal_small_props_overlay: FarmSeasonalSmallPropsOverlay
var season_visual_overlay: SeasonVisualOverlay
var building_facade_overlay: FarmBuildingFacadeOverlay

func _ready() -> void:
	z_index = 0
	_setup_tile_layers()
	_setup_collision_root()
	_setup_placed_collision_root()
	_reset_resource_points()
	_build_tileset()
	_paint_static_map()
	_build_static_collisions()
	_refresh_dynamic_layers()

func till_cell(cell: Vector2i) -> bool:
	if not is_tillable_cell(cell):
		return false
	if tilled_cells.has(cell):
		return false

	tilled_cells[cell] = true
	_refresh_dynamic_layers()
	return true

func fertilize_cell(cell: Vector2i, soil_quality: String) -> bool:
	if not can_fertilize_cell(cell):
		return false

	# 肥料附着在已耕地上，播种后保留到收获，用于最终品质判定。
	soil_quality_cells[cell] = _normalize_soil_quality(soil_quality)
	_refresh_dynamic_layers()
	return true

func plant_seed(cell: Vector2i, crop_id := "turnip", growth_days := MAX_GROWTH_STAGE) -> bool:
	if not can_plant_seed(cell):
		return false

	planted_cells[cell] = {
		"crop_id": crop_id,
		"growth_stage": 0,
		"growth_days": maxi(growth_days, 1),
		# 照料天数用于收获品质判定：每天浇水并成功成长会累计 1 天。
		"care_days": 0,
	}
	_refresh_dynamic_layers()
	return true

func can_plant_pasture_grass(cell: Vector2i) -> bool:
	# 牧草占用普通草地，不需要锄地；它服务动物放牧，不进入普通作物成长/收获系统。
	return is_open_ground_cell(cell) and not pasture_grass_cells.has(cell)

func plant_pasture_grass(cell: Vector2i) -> bool:
	if not can_plant_pasture_grass(cell):
		return false
	pasture_grass_cells[cell] = 2
	_refresh_dynamic_layers()
	return true

func has_pasture_grass(cell: Vector2i) -> bool:
	return pasture_grass_cells.has(cell)

func get_pasture_grass_density(cell: Vector2i) -> int:
	return _normalize_pasture_grass_density(pasture_grass_cells.get(cell, 0))

func consume_pasture_grass(cell: Vector2i) -> bool:
	if not pasture_grass_cells.has(cell):
		return false
	pasture_grass_cells.erase(cell)
	_refresh_dynamic_layers()
	return true

func clear_pasture_grass(cell: Vector2i) -> bool:
	return consume_pasture_grass(cell)

func advance_pasture_grass_day(season_index: int, day_seed: int) -> Dictionary:
	var spread_cells: Array[Vector2i] = []
	var withered_cells: Array[Vector2i] = []
	_cleanup_pasture_grass_cells()

	if season_index == PASTURE_GRASS_WINTER_SEASON_INDEX:
		for cell: Vector2i in pasture_grass_cells.keys():
			withered_cells.append(cell)
		pasture_grass_cells.clear()
		if not withered_cells.is_empty():
			_refresh_dynamic_layers()
		return {
			"spread_cells": spread_cells,
			"withered_cells": withered_cells,
		}

	for cell: Vector2i in pasture_grass_cells.keys():
		# 现有牧草每天先恢复密度，再尝试向相邻空地扩散。
		pasture_grass_cells[cell] = mini(get_pasture_grass_density(cell) + 1, PASTURE_GRASS_MAX_DENSITY)
		if spread_cells.size() >= PASTURE_GRASS_MAX_SPREAD_PER_DAY:
			continue
		for direction_index in range(PASTURE_GRASS_SPREAD_DIRECTIONS.size()):
			if spread_cells.size() >= PASTURE_GRASS_MAX_SPREAD_PER_DAY:
				break
			var neighbor: Vector2i = cell + PASTURE_GRASS_SPREAD_DIRECTIONS[direction_index]
			if spread_cells.has(neighbor) or not can_plant_pasture_grass(neighbor):
				continue
			# 使用日期和格子坐标做确定性随机，保证同一天读档不会刷出不同扩散结果。
			if _pasture_grass_spread_roll(day_seed, cell, direction_index) < PASTURE_GRASS_SPREAD_CHANCE:
				spread_cells.append(neighbor)

	for cell: Vector2i in spread_cells:
		pasture_grass_cells[cell] = 1
	_refresh_dynamic_layers()

	return {
		"spread_cells": spread_cells,
		"withered_cells": withered_cells,
	}

# 浇水会标记作物，让它在下一次睡觉结算时成长。
func water_cell(cell: Vector2i) -> bool:
	if not can_water_cell(cell):
		return false
	if watered_cells.has(cell):
		return false

	watered_cells[cell] = true
	_refresh_dynamic_layers()
	return true

# 雨天会在当天开始时统一浇灌所有已种植且未枯萎的作物。
func auto_water_planted_crops() -> int:
	var watered_count := 0
	for cell: Vector2i in planted_cells.keys():
		if not can_water_cell(cell) or watered_cells.has(cell):
			continue
		watered_cells[cell] = true
		watered_count += 1
	if watered_count > 0:
		_refresh_dynamic_layers()
	return watered_count

func auto_water_greenhouse_crops() -> int:
	var watered_count := 0
	if not greenhouse_unlocked:
		return watered_count
	for cell: Vector2i in planted_cells.keys():
		if not is_greenhouse_plot_cell(cell) or not can_water_cell(cell) or watered_cells.has(cell):
			continue
		watered_cells[cell] = true
		watered_count += 1
	if watered_count > 0:
		_refresh_dynamic_layers()
	return watered_count

# 睡觉时处理季节枯萎和作物成长，并清空当天浇水状态。
func advance_day(growable_crop_ids: Array[String] = []) -> Array[Vector2i]:
	var withered_cells: Array[Vector2i] = []
	for cell: Vector2i in planted_cells.keys():
		var planted_crop: Dictionary = planted_cells[cell]
		var planted_crop_id := str(planted_crop.get("crop_id", "turnip"))
		var planted_growth_days := maxi(int(planted_crop.get("growth_days", MAX_GROWTH_STAGE)), 1)
		var planted_growth_stage := int(planted_crop.get("growth_stage", 0))
		if not is_greenhouse_plot_cell(cell) and not growable_crop_ids.has(planted_crop_id) and planted_growth_stage < planted_growth_days:
			planted_crop["is_withered"] = true
			planted_cells[cell] = planted_crop
			withered_cells.append(cell)

	for cell: Vector2i in watered_cells.keys():
		if not planted_cells.has(cell):
			continue

		var crop: Dictionary = planted_cells[cell]
		if bool(crop.get("is_withered", false)):
			continue
		var crop_id := str(crop.get("crop_id", "turnip"))
		if not is_greenhouse_plot_cell(cell) and not growable_crop_ids.is_empty() and not growable_crop_ids.has(crop_id):
			continue
		var growth_days := maxi(int(crop.get("growth_days", MAX_GROWTH_STAGE)), 1)
		crop["growth_stage"] = mini(int(crop.get("growth_stage", 0)) + 1, growth_days)
		crop["care_days"] = maxi(int(crop.get("care_days", 0)) + 1, 0)
		planted_cells[cell] = crop

	watered_cells.clear()
	_refresh_dynamic_layers()
	return withered_cells

func harvest_cell(cell: Vector2i) -> Dictionary:
	if not can_harvest_cell(cell):
		return {}

	var crop: Dictionary = planted_cells[cell]
	var crop_id := str(crop.get("crop_id", "turnip"))
	var result := {
		"crop_id": crop_id,
		"care_days": maxi(int(crop.get("care_days", 0)), 0),
		"growth_days": maxi(int(crop.get("growth_days", MAX_GROWTH_STAGE)), 1),
		"soil_quality": get_soil_quality(cell),
	}
	planted_cells.erase(cell)
	watered_cells.erase(cell)
	soil_quality_cells.erase(cell)
	_refresh_dynamic_layers()
	return result

func clear_withered_crop(cell: Vector2i) -> bool:
	if not is_withered_crop(cell):
		return false

	planted_cells.erase(cell)
	watered_cells.erase(cell)
	soil_quality_cells.erase(cell)
	_refresh_dynamic_layers()
	return true

# 将格子状态导出为适合 JSON 存档的数组。
func get_save_data() -> Dictionary:
	var planted_data: Array = []
	for cell: Vector2i in planted_cells.keys():
		var crop: Dictionary = planted_cells[cell]
		planted_data.append({
			"x": cell.x,
			"y": cell.y,
			"crop_id": crop.get("crop_id", "turnip"),
			"growth_stage": int(crop.get("growth_stage", 0)),
			"growth_days": int(crop.get("growth_days", MAX_GROWTH_STAGE)),
			"care_days": maxi(int(crop.get("care_days", 0)), 0),
			"is_withered": bool(crop.get("is_withered", false)),
		})

	var resource_data: Array = []
	for cell: Vector2i in resource_points.keys():
		resource_data.append({
			"x": cell.x,
			"y": cell.y,
			"type": str(resource_points[cell]),
		})

	var soil_quality_data: Array = []
	for cell: Vector2i in soil_quality_cells.keys():
		soil_quality_data.append({
			"x": cell.x,
			"y": cell.y,
			"quality": _normalize_soil_quality(str(soil_quality_cells[cell])),
		})

	var placed_data: Array = []
	for cell: Vector2i in placed_items.keys():
		var item_data := _get_placed_item_data(cell)
		var save_item := {
			"x": cell.x,
			"y": cell.y,
			"item_id": str(item_data.get("item_id", "")),
			"direction": str(item_data.get("direction", "down")),
		}
		var extra_data := _placed_item_extra_data(item_data)
		if not extra_data.is_empty():
			save_item["data"] = extra_data
		placed_data.append(save_item)

	var chest_data: Array = []
	for cell: Vector2i in placed_items.keys():
		if get_placed_item_id(cell) != "simple_chest":
			continue
		chest_data.append({
			"x": cell.x,
			"y": cell.y,
			"name": get_chest_name(cell),
			"items": _normalize_item_counts(chest_storage.get(_storage_key(cell), {})),
		})

	var dropped_data: Array = []
	for cell: Vector2i in dropped_items.keys():
		var drop: Dictionary = dropped_items[cell]
		dropped_data.append({
			"x": cell.x,
			"y": cell.y,
			"item_id": str(drop.get("item_id", "")),
			"amount": int(drop.get("amount", 1)),
		})

	var pasture_grass_data: Array = []
	for cell: Vector2i in pasture_grass_cells.keys():
		pasture_grass_data.append({
			"x": cell.x,
			"y": cell.y,
			"density": get_pasture_grass_density(cell),
		})

	return {
		"tilled_cells": _cells_to_save_array(tilled_cells.keys()),
		"watered_cells": _cells_to_save_array(watered_cells.keys()),
		"soil_quality_cells": soil_quality_data,
		"planted_cells": planted_data,
		"pasture_grass_cells": pasture_grass_data,
		"resource_points": resource_data,
		"placed_items": placed_data,
		"chests": chest_data,
		"dropped_items": dropped_data,
	}

# 从存档恢复格子状态，未知字段会被忽略。
func apply_save_data(data: Dictionary) -> void:
	tilled_cells.clear()
	planted_cells.clear()
	watered_cells.clear()
	soil_quality_cells.clear()
	pasture_grass_cells.clear()
	resource_points.clear()
	placed_items.clear()
	chest_storage.clear()
	chest_names.clear()
	dropped_items.clear()

	for raw_cell in data.get("tilled_cells", []):
		tilled_cells[_cell_from_save(raw_cell)] = true

	for raw_cell in data.get("watered_cells", []):
		watered_cells[_cell_from_save(raw_cell)] = true

	for raw_soil in data.get("soil_quality_cells", []):
		var soil_data: Dictionary = raw_soil
		var soil_cell := Vector2i(int(soil_data.get("x", 0)), int(soil_data.get("y", 0)))
		var soil_quality := _normalize_soil_quality(str(soil_data.get("quality", SOIL_QUALITY_NORMAL)))
		if soil_quality != SOIL_QUALITY_NORMAL:
			soil_quality_cells[soil_cell] = soil_quality

	for raw_crop in data.get("planted_cells", []):
		var crop_data: Dictionary = raw_crop
		var cell := Vector2i(int(crop_data.get("x", 0)), int(crop_data.get("y", 0)))
		planted_cells[cell] = {
			"crop_id": str(crop_data.get("crop_id", "turnip")),
			"growth_stage": int(crop_data.get("growth_stage", 0)),
			"growth_days": maxi(int(crop_data.get("growth_days", MAX_GROWTH_STAGE)), 1),
			"care_days": maxi(int(crop_data.get("care_days", 0)), 0),
			"is_withered": bool(crop_data.get("is_withered", false)),
		}

	for raw_grass in data.get("pasture_grass_cells", []):
		var grass_cell := _cell_from_save(raw_grass)
		if can_plant_pasture_grass(grass_cell):
			var grass_density := 2
			if typeof(raw_grass) == TYPE_DICTIONARY:
				grass_density = _normalize_pasture_grass_density((raw_grass as Dictionary).get("density", 2))
			pasture_grass_cells[grass_cell] = grass_density

	if data.has("resource_points"):
		for raw_point in data.get("resource_points", []):
			var point_data: Dictionary = raw_point
			var point_cell := Vector2i(int(point_data.get("x", 0)), int(point_data.get("y", 0)))
			resource_points[point_cell] = str(point_data.get("type", "weed"))
	else:
		_reset_resource_points()

	for raw_item in data.get("placed_items", []):
		var item_data: Dictionary = raw_item
		var item_cell := Vector2i(int(item_data.get("x", 0)), int(item_data.get("y", 0)))
		var item_id := str(item_data.get("item_id", ""))
		if PLACED_ITEM_TILES.has(item_id):
			var placed_item := {
				"item_id": item_id,
				"direction": _normalize_place_direction(str(item_data.get("direction", "down"))),
			}
			if typeof(item_data.get("data", {})) == TYPE_DICTIONARY:
				var extra_data: Dictionary = item_data.get("data", {})
				for key in extra_data.keys():
					placed_item[str(key)] = extra_data[key]
			placed_items[item_cell] = placed_item

	for raw_chest in data.get("chests", []):
		var chest_data: Dictionary = raw_chest
		var chest_cell := Vector2i(int(chest_data.get("x", 0)), int(chest_data.get("y", 0)))
		if get_placed_item_id(chest_cell) == "simple_chest":
			chest_storage[_storage_key(chest_cell)] = _normalize_item_counts(chest_data.get("items", {}))
			set_chest_name(chest_cell, str(chest_data.get("name", _default_chest_name(chest_cell))))

	for raw_drop in data.get("dropped_items", []):
		var drop_data: Dictionary = raw_drop
		var drop_cell := Vector2i(int(drop_data.get("x", 0)), int(drop_data.get("y", 0)))
		var item_id := str(drop_data.get("item_id", ""))
		var amount := int(drop_data.get("amount", 1))
		if not item_id.is_empty() and amount > 0:
			dropped_items[drop_cell] = {
				"item_id": item_id,
				"amount": amount,
			}

	_cleanup_pasture_grass_cells()
	_refresh_dynamic_layers()

func can_plant_seed(cell: Vector2i) -> bool:
	return tilled_cells.has(cell) and not planted_cells.has(cell)

func can_fertilize_cell(cell: Vector2i) -> bool:
	return tilled_cells.has(cell) and not planted_cells.has(cell) and not soil_quality_cells.has(cell)

func can_water_cell(cell: Vector2i) -> bool:
	return planted_cells.has(cell) and not is_withered_crop(cell)

func can_harvest_cell(cell: Vector2i) -> bool:
	if not planted_cells.has(cell):
		return false

	var crop: Dictionary = planted_cells[cell]
	if bool(crop.get("is_withered", false)):
		return false
	return int(crop.get("growth_stage", 0)) >= maxi(int(crop.get("growth_days", MAX_GROWTH_STAGE)), 1)

func get_crop_id(cell: Vector2i) -> String:
	if not planted_cells.has(cell):
		return ""

	var crop: Dictionary = planted_cells[cell]
	return str(crop.get("crop_id", "turnip"))

func get_crop_info(cell: Vector2i) -> Dictionary:
	if not planted_cells.has(cell):
		return {}

	var crop: Dictionary = planted_cells[cell]
	var growth_days := maxi(int(crop.get("growth_days", MAX_GROWTH_STAGE)), 1)
	var growth_stage := clampi(int(crop.get("growth_stage", 0)), 0, growth_days)
	return {
		"crop_id": str(crop.get("crop_id", "turnip")),
		"growth_stage": growth_stage,
		"growth_days": growth_days,
		"progress": float(growth_stage) / float(growth_days),
		"days_remaining": maxi(growth_days - growth_stage, 0),
		"is_watered": watered_cells.has(cell),
		"is_mature": growth_stage >= growth_days,
		"is_withered": bool(crop.get("is_withered", false)),
		"care_days": maxi(int(crop.get("care_days", 0)), 0),
		"soil_quality": get_soil_quality(cell),
	}

func get_soil_quality(cell: Vector2i) -> String:
	if not soil_quality_cells.has(cell):
		return SOIL_QUALITY_NORMAL
	return _normalize_soil_quality(str(soil_quality_cells[cell]))

# 给日历与季末提醒提供只读作物列表，避免主场景直接读取内部字典。
func get_planted_crop_infos() -> Array[Dictionary]:
	var crop_infos: Array[Dictionary] = []
	for cell: Vector2i in planted_cells.keys():
		var crop_info := get_crop_info(cell)
		if crop_info.is_empty():
			continue
		crop_info["cell"] = cell
		crop_infos.append(crop_info)
	return crop_infos

func is_sell_box_cell(cell: Vector2i) -> bool:
	return cell == SELL_BOX_CELL

func is_seed_shop_cell(cell: Vector2i) -> bool:
	return cell == SEED_SHOP_CELL

func is_bulletin_board_cell(cell: Vector2i) -> bool:
	return cell == BULLETIN_BOARD_CELL

func set_bulletin_board_completed(is_completed: bool) -> void:
	bulletin_board_completed = is_completed
	if object_layer != null:
		_paint_interactables()

func set_greenhouse_marker_visible(is_visible: bool) -> void:
	greenhouse_unlocked = is_visible
	if object_layer != null:
		_paint_interactables()
	if terrain_layer != null:
		_paint_farm_plot()

func set_greenhouse_upgraded(is_upgraded: bool) -> void:
	greenhouse_upgraded = is_upgraded
	if object_layer != null:
		_paint_interactables()
	if terrain_layer != null:
		_paint_farm_plot()

func set_community_phase_two_world_feedback(greenhouse_exports: bool, deep_mine: bool, premium_animals: bool) -> void:
	phase_two_greenhouse_exports = greenhouse_exports
	phase_two_deep_mine = deep_mine
	phase_two_premium_animals = premium_animals
	if object_layer != null:
		_paint_interactables()

func is_crafting_table_cell(cell: Vector2i) -> bool:
	return cell == CRAFTING_TABLE_CELL

func is_coop_cell(cell: Vector2i) -> bool:
	return cell == COOP_CELL

func is_barn_cell(cell: Vector2i) -> bool:
	return cell == BARN_CELL

func is_sleep_cell(cell: Vector2i) -> bool:
	# 睡觉交互已经迁到玩家小屋室内，室外旧睡觉标记不再作为可交互格。
	return false

func is_mine_entrance_cell(cell: Vector2i) -> bool:
	return cell == MINE_ENTRANCE_CELL

func is_mine_supply_cell(cell: Vector2i) -> bool:
	return cell == MINE_SUPPLY_CELL

func is_mine_worker_cell(cell: Vector2i) -> bool:
	return cell == MINE_WORKER_CELL

func is_greenhouse_marker_cell(cell: Vector2i) -> bool:
	return greenhouse_unlocked and cell == GREENHOUSE_MARKER_CELL

func is_greenhouse_plot_cell(cell: Vector2i) -> bool:
	return greenhouse_unlocked and _greenhouse_plot_rect().has_point(cell)

func greenhouse_plot_size() -> Vector2i:
	return _greenhouse_plot_rect().size

func _greenhouse_plot_rect() -> Rect2i:
	return GREENHOUSE_UPGRADED_RECT if greenhouse_upgraded else GREENHOUSE_RECT

func is_tillable_cell(cell: Vector2i) -> bool:
	return _is_crop_plot_cell(cell) and not has_resource_point(cell) and not has_placed_item(cell) and not has_pasture_grass(cell)

func _is_crop_plot_cell(cell: Vector2i) -> bool:
	return FARM_RECT.has_point(cell) or is_greenhouse_plot_cell(cell)

func is_open_ground_cell(cell: Vector2i) -> bool:
	# 给放牧、NPC 或后续简单寻路使用：只判断地图和静态/放置障碍，不改变任何地块状态。
	if not _is_inside_map(cell):
		return false
	if _is_static_blocked_cell(cell):
		return false
	if has_resource_point(cell):
		return false
	if has_placed_item(cell) and BLOCKING_PLACED_ITEMS.has(get_placed_item_id(cell)):
		return false
	if tilled_cells.has(cell) or watered_cells.has(cell) or planted_cells.has(cell):
		return false
	return true

func is_tilled_cell(cell: Vector2i) -> bool:
	return tilled_cells.has(cell)

func is_watered_cell(cell: Vector2i) -> bool:
	return watered_cells.has(cell)

func has_crop(cell: Vector2i) -> bool:
	return planted_cells.has(cell)

func is_withered_crop(cell: Vector2i) -> bool:
	if not planted_cells.has(cell):
		return false

	var crop: Dictionary = planted_cells[cell]
	return bool(crop.get("is_withered", false))

func has_resource_point(cell: Vector2i) -> bool:
	return resource_points.has(cell)

func has_placed_item(cell: Vector2i) -> bool:
	return placed_items.has(cell)

func get_placed_item_id(cell: Vector2i) -> String:
	return str(_get_placed_item_data(cell).get("item_id", ""))

func get_placed_item_direction(cell: Vector2i) -> String:
	return str(_get_placed_item_data(cell).get("direction", "down"))

func can_place_crafted_item(item_id: String, cell: Vector2i) -> bool:
	if not PLACED_ITEM_TILES.has(item_id):
		return false
	if not _is_inside_map(cell):
		return false
	if ["crab_pot", "reinforced_crab_pot"].has(item_id):
		return _can_place_crab_pot(cell)
	if _is_static_blocked_cell(cell):
		return false
	if has_resource_point(cell) or has_placed_item(cell) or has_pasture_grass(cell):
		return false
	if tilled_cells.has(cell) or watered_cells.has(cell) or planted_cells.has(cell):
		return false
	return true

func place_crafted_item(item_id: String, cell: Vector2i, direction := "down") -> bool:
	if not can_place_crafted_item(item_id, cell):
		return false

	placed_items[cell] = {
		"item_id": item_id,
		"direction": _normalize_place_direction(direction),
	}
	if item_id == "simple_chest":
		# 新放置的箱子立刻建立空储物字典，保证后续存档和 UI 查询都有稳定入口。
		chest_storage[_storage_key(cell)] = {}
		chest_names[_storage_key(cell)] = _default_chest_name(cell)
	if ["crab_pot", "reinforced_crab_pot"].has(item_id):
		var item_data: Dictionary = placed_items[cell]
		item_data["pot_type"] = "reinforced" if item_id == "reinforced_crab_pot" else "basic"
		placed_items[cell] = item_data
	_refresh_dynamic_layers()
	return true

func get_crab_pot_state(cell: Vector2i) -> Dictionary:
	if not ["crab_pot", "reinforced_crab_pot"].has(get_placed_item_id(cell)):
		return {}
	return _normalize_crab_pot_state(_get_placed_item_data(cell))

func set_crab_pot_state(cell: Vector2i, state: Dictionary) -> void:
	if not ["crab_pot", "reinforced_crab_pot"].has(get_placed_item_id(cell)):
		return
	var item_data := _get_placed_item_data(cell)
	var merged_state := state.duplicate()
	if not merged_state.has("pot_type"):
		merged_state["pot_type"] = str(item_data.get("pot_type", "reinforced" if get_placed_item_id(cell) == "reinforced_crab_pot" else "basic"))
	var normalized_state := _normalize_crab_pot_state(merged_state)
	item_data["baited"] = bool(normalized_state.get("baited", false))
	item_data["bait_id"] = str(normalized_state.get("bait_id", "fish_bait"))
	item_data["ready_item"] = str(normalized_state.get("ready_item", ""))
	item_data["ready_amount"] = maxi(int(normalized_state.get("ready_amount", 0)), 0)
	item_data["pot_type"] = str(normalized_state.get("pot_type", "basic"))
	placed_items[cell] = item_data
	_refresh_dynamic_layers()

func get_crab_pot_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in placed_items.keys():
		if ["crab_pot", "reinforced_crab_pot"].has(get_placed_item_id(cell)):
			cells.append(cell)
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if a.y == b.y:
			return a.x < b.x
		return a.y < b.y
	)
	return cells

func set_crab_pot_navigation_focus(cell: Vector2i, radius: int) -> void:
	if crab_pot_status_overlay != null and crab_pot_status_overlay.has_method("set_focus_cell"):
		crab_pot_status_overlay.set_focus_cell(cell, radius)

func clear_crab_pot_navigation_focus() -> void:
	if crab_pot_status_overlay != null and crab_pot_status_overlay.has_method("set_focus_cell"):
		crab_pot_status_overlay.set_focus_cell(Vector2i(-9999, -9999), 0)

func show_placement_preview(item_id: String, cell: Vector2i, direction: String, can_place: bool) -> void:
	if placement_preview_layer == null:
		return

	placement_preview_layer.clear()
	if not PLACED_ITEM_TILES.has(item_id):
		return

	placement_preview_layer.modulate = Color(0.45, 1.0, 0.45, 0.58) if can_place else Color(1.0, 0.35, 0.35, 0.58)
	placement_preview_layer.set_cell(cell, SOURCE_ID, PLACED_ITEM_TILES.get(item_id, TILE_CRAFT_SIMPLE_CHEST), _alternative_for_placed_item(cell, item_id, direction))

func clear_placement_preview() -> void:
	if placement_preview_layer != null:
		placement_preview_layer.clear()

func remove_placed_item(cell: Vector2i) -> String:
	if not placed_items.has(cell):
		return ""

	var item_id := get_placed_item_id(cell)
	placed_items.erase(cell)
	if item_id == "simple_chest":
		chest_storage.erase(_storage_key(cell))
		chest_names.erase(_storage_key(cell))
	_refresh_dynamic_layers()
	return item_id

func is_chest_empty(cell: Vector2i) -> bool:
	return _normalize_item_counts(chest_storage.get(_storage_key(cell), {})).is_empty()

func get_chest_items(cell: Vector2i) -> Dictionary:
	if get_placed_item_id(cell) != "simple_chest":
		return {}
	return _normalize_item_counts(chest_storage.get(_storage_key(cell), {}))

func get_chest_name(cell: Vector2i) -> String:
	if get_placed_item_id(cell) != "simple_chest":
		return ""
	var key := _storage_key(cell)
	var saved_name := str(chest_names.get(key, ""))
	if saved_name.strip_edges().is_empty():
		return _default_chest_name(cell)
	return saved_name

func set_chest_name(cell: Vector2i, next_name: String) -> void:
	if get_placed_item_id(cell) != "simple_chest":
		return

	var clean_name := next_name.strip_edges()
	if clean_name.is_empty():
		clean_name = _default_chest_name(cell)
	chest_names[_storage_key(cell)] = clean_name.substr(0, 18)

func get_chest_summaries() -> Array[Dictionary]:
	var summaries: Array[Dictionary] = []
	for cell: Vector2i in placed_items.keys():
		if get_placed_item_id(cell) != "simple_chest":
			continue

		var items := get_chest_items(cell)
		var total_count := 0
		for item_id in items.keys():
			total_count += int(items[item_id])
		summaries.append({
			"x": cell.x,
			"y": cell.y,
			"name": get_chest_name(cell),
			"total_count": total_count,
		})
	summaries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("y", 0)) == int(b.get("y", 0)):
			return int(a.get("x", 0)) < int(b.get("x", 0))
		return int(a.get("y", 0)) < int(b.get("y", 0))
	)
	return summaries

func add_chest_item(cell: Vector2i, item_id: String, amount: int) -> void:
	if get_placed_item_id(cell) != "simple_chest" or amount <= 0:
		return

	var key := _storage_key(cell)
	var items := _normalize_item_counts(chest_storage.get(key, {}))
	items[item_id] = int(items.get(item_id, 0)) + amount
	chest_storage[key] = items

func remove_chest_item(cell: Vector2i, item_id: String, amount: int) -> bool:
	if get_placed_item_id(cell) != "simple_chest" or amount <= 0:
		return false

	var key := _storage_key(cell)
	var items := _normalize_item_counts(chest_storage.get(key, {}))
	if int(items.get(item_id, 0)) < amount:
		return false

	items[item_id] = int(items.get(item_id, 0)) - amount
	if int(items[item_id]) <= 0:
		items.erase(item_id)
	chest_storage[key] = items
	return true

func get_resource_type(cell: Vector2i) -> String:
	return str(resource_points.get(cell, ""))

func clear_resource_point(cell: Vector2i) -> bool:
	if not resource_points.has(cell):
		return false
	resource_points.erase(cell)
	return true

func get_resource_points() -> Dictionary:
	return resource_points.duplicate()

func _cleanup_pasture_grass_cells() -> void:
	for cell: Vector2i in pasture_grass_cells.keys():
		if not _is_inside_map(cell) or _is_static_blocked_cell(cell) or has_resource_point(cell) or has_placed_item(cell) or tilled_cells.has(cell) or watered_cells.has(cell) or planted_cells.has(cell):
			pasture_grass_cells.erase(cell)

func _pasture_grass_spread_roll(day_seed: int, source_cell: Vector2i, direction_index: int) -> int:
	# 保持简单稳定的伪随机，不依赖全局 RandomNumberGenerator 状态。
	var seed_value := day_seed * 92821 + source_cell.x * 371 + source_cell.y * 719 + direction_index * 101
	return absi(int((seed_value * 1103515245 + 12345) % 100))

func _normalize_pasture_grass_density(raw_density: Variant) -> int:
	return clampi(int(raw_density), 1, PASTURE_GRASS_MAX_DENSITY)

func _pasture_grass_tile_for_density(density: int) -> Vector2i:
	match _normalize_pasture_grass_density(density):
		1:
			return TILE_PASTURE_GRASS_LIGHT
		2:
			return TILE_PASTURE_GRASS_MEDIUM
		_:
			return TILE_PASTURE_GRASS_DENSE

func add_dropped_item(cell: Vector2i, item_id: String, amount: int) -> Vector2i:
	if item_id.is_empty() or amount <= 0:
		return cell

	var target_cell := _find_drop_cell(cell)
	if dropped_items.has(target_cell) and str(dropped_items[target_cell].get("item_id", "")) == item_id:
		dropped_items[target_cell]["amount"] = int(dropped_items[target_cell].get("amount", 0)) + amount
	else:
		dropped_items[target_cell] = {
			"item_id": item_id,
			"amount": amount,
		}
	return target_cell

func has_dropped_item(cell: Vector2i) -> bool:
	return dropped_items.has(cell)

func get_dropped_item(cell: Vector2i) -> Dictionary:
	if not dropped_items.has(cell):
		return {}
	return dropped_items[cell].duplicate()

func remove_dropped_item(cell: Vector2i) -> void:
	dropped_items.erase(cell)

func get_dropped_items() -> Dictionary:
	return dropped_items.duplicate(true)

# 将世界坐标转换为当前节点管理的格子坐标。
func world_to_cell(world_position: Vector2) -> Vector2i:
	var local_position := to_local(world_position)
	return Vector2i(floori(local_position.x / TILE_SIZE), floori(local_position.y / TILE_SIZE))

# 返回格子中心点的世界坐标，常用于放置角色或对象。
func cell_to_world_center(cell: Vector2i) -> Vector2:
	return to_global(Vector2(cell) * TILE_SIZE + Vector2(TILE_SIZE, TILE_SIZE) * 0.5)

func _setup_tile_layers() -> void:
	ground_layer = _get_or_create_layer("GroundLayer", 0)
	terrain_layer = _get_or_create_layer("TerrainLayer", 1)
	season_visual_overlay = get_node_or_null("SeasonVisualOverlay") as SeasonVisualOverlay
	if season_visual_overlay == null:
		season_visual_overlay = SeasonVisualOverlay.new()
		season_visual_overlay.name = "SeasonVisualOverlay"
		add_child(season_visual_overlay)
	season_visual_overlay.z_index = 2
	state_layer = _get_or_create_layer("StateLayer", 2)
	texture_breakup_overlay = get_node_or_null("FarmTextureBreakupOverlay") as FarmTextureBreakupOverlay
	if texture_breakup_overlay == null:
		texture_breakup_overlay = FarmTextureBreakupOverlay.new()
		texture_breakup_overlay.name = "FarmTextureBreakupOverlay"
		add_child(texture_breakup_overlay)
	texture_breakup_overlay.z_index = 2
	texture_breakup_overlay.set_tile_size(TILE_SIZE)
	object_layer = _get_or_create_layer("ObjectLayer", 3)
	tree_canopy_overlay = get_node_or_null("FarmTreeCanopyOverlay") as FarmTreeCanopyOverlay
	if tree_canopy_overlay == null:
		tree_canopy_overlay = FarmTreeCanopyOverlay.new()
		tree_canopy_overlay.name = "FarmTreeCanopyOverlay"
		add_child(tree_canopy_overlay)
	tree_canopy_overlay.map = self
	tree_canopy_overlay.z_index = 4
	crop_layer = _get_or_create_layer("CropLayer", 4)
	crop_animation_overlay = get_node_or_null("FarmCropAnimationOverlay") as FarmCropAnimationOverlay
	if crop_animation_overlay == null:
		crop_animation_overlay = FarmCropAnimationOverlay.new()
		crop_animation_overlay.name = "FarmCropAnimationOverlay"
		add_child(crop_animation_overlay)
	crop_animation_overlay.map = self
	crop_animation_overlay.z_index = 4
	placed_layer = _get_or_create_layer("PlacedLayer", 5)
	seasonal_small_props_overlay = get_node_or_null("FarmSeasonalSmallPropsOverlay") as FarmSeasonalSmallPropsOverlay
	if seasonal_small_props_overlay == null:
		seasonal_small_props_overlay = FarmSeasonalSmallPropsOverlay.new()
		seasonal_small_props_overlay.name = "FarmSeasonalSmallPropsOverlay"
		add_child(seasonal_small_props_overlay)
	seasonal_small_props_overlay.map = self
	seasonal_small_props_overlay.z_index = 5
	building_facade_overlay = get_node_or_null("FarmBuildingFacadeOverlay") as FarmBuildingFacadeOverlay
	if building_facade_overlay == null:
		building_facade_overlay = FarmBuildingFacadeOverlay.new()
		building_facade_overlay.name = "FarmBuildingFacadeOverlay"
		add_child(building_facade_overlay)
	building_facade_overlay.z_index = 6
	placement_preview_layer = _get_or_create_layer("PlacementPreviewLayer", 29)
	placement_preview_layer.modulate = Color(1, 1, 1, 0.62)
	occlusion_layer = _get_or_create_layer("OcclusionLayer", 30)
	crab_pot_status_overlay = get_node_or_null("CrabPotStatusOverlay") as CrabPotStatusOverlay
	if crab_pot_status_overlay == null:
		crab_pot_status_overlay = CrabPotStatusOverlay.new()
		crab_pot_status_overlay.name = "CrabPotStatusOverlay"
		add_child(crab_pot_status_overlay)
	crab_pot_status_overlay.z_index = 28

func set_season_visuals(next_season_index: int) -> void:
	if season_visual_overlay == null:
		return
	season_visual_overlay.set_season(next_season_index, COLUMNS, ROWS, TILE_SIZE)
	if tree_canopy_overlay != null:
		tree_canopy_overlay.queue_redraw()
	if seasonal_small_props_overlay != null:
		seasonal_small_props_overlay.queue_redraw()

func uses_crop_animation_atlas() -> bool:
	return crop_animation_overlay != null and crop_animation_overlay.uses_texture()

func _setup_collision_root() -> void:
	collision_root = get_node_or_null("CollisionRoot") as Node2D
	if collision_root == null:
		collision_root = Node2D.new()
		collision_root.name = "CollisionRoot"
		add_child(collision_root)

func _setup_placed_collision_root() -> void:
	placed_collision_root = get_node_or_null("PlacedCollisionRoot") as Node2D
	if placed_collision_root == null:
		placed_collision_root = Node2D.new()
		placed_collision_root.name = "PlacedCollisionRoot"
		add_child(placed_collision_root)

func _get_or_create_layer(layer_name: String, layer_z_index: int) -> TileMapLayer:
	var layer := get_node_or_null(layer_name) as TileMapLayer
	if layer == null:
		layer = TileMapLayer.new()
		layer.name = layer_name
		add_child(layer)
	layer.z_index = layer_z_index
	return layer

func _build_tileset() -> void:
	var atlas_texture := _load_tile_atlas_texture()
	var atlas_source := TileSetAtlasSource.new()
	atlas_source.texture = atlas_texture
	atlas_source.texture_region_size = Vector2i(TILE_SIZE, TILE_SIZE)

	for y in range(TILE_ATLAS_SIZE.y):
		for x in range(TILE_ATLAS_SIZE.x):
			atlas_source.create_tile(Vector2i(x, y))

	tile_set_resource = TileSet.new()
	tile_set_resource.tile_size = Vector2i(TILE_SIZE, TILE_SIZE)
	tile_set_resource.add_source(atlas_source, SOURCE_ID)

	for layer in [ground_layer, terrain_layer, state_layer, object_layer, crop_layer, placed_layer, placement_preview_layer, occlusion_layer]:
		layer.tile_set = tile_set_resource

func _load_tile_atlas_texture() -> Texture2D:
	if ResourceLoader.exists(TILE_ATLAS_PATH):
		var texture := load(TILE_ATLAS_PATH) as Texture2D
		if texture != null and texture.get_size() == Vector2(TILE_ATLAS_SIZE * TILE_SIZE):
			var texture_image := texture.get_image()
			if texture_image != null:
				_paint_farm_core_art_pass(texture_image)
				_paint_bulletin_board_tile(texture_image, TILE_BULLETIN_BOARD, false)
				_paint_bulletin_board_tile(texture_image, TILE_BULLETIN_BOARD_DONE, true)
				_paint_mine_supply_crate_tile(texture_image, TILE_MINE_SUPPLY_CRATE)
				_paint_mine_worker_tile(texture_image, TILE_MINE_WORKER)
				_paint_coop_tile(texture_image, TILE_COOP)
				_paint_barn_tile(texture_image, TILE_BARN)
				_paint_pasture_grass_tile(texture_image, TILE_PASTURE_GRASS_LIGHT, 1)
				_paint_pasture_grass_tile(texture_image, TILE_PASTURE_GRASS_MEDIUM, 2)
				_paint_pasture_grass_tile(texture_image, TILE_PASTURE_GRASS_DENSE, 3)
				_paint_fishing_sign_tile(texture_image, TILE_FISHING_SIGN)
				_paint_crab_pot_tile(texture_image, TILE_CRAB_POT)
				_paint_wild_flower_patch_tile(texture_image, TILE_WILD_FLOWER_PATCH)
				_paint_pond_stone_tile(texture_image, TILE_POND_STONE)
				_paint_farm_variant_tiles(texture_image)
				return ImageTexture.create_from_image(texture_image)
			return texture
		var source_image := Image.load_from_file(ProjectSettings.globalize_path(TILE_ATLAS_PATH))
		if source_image != null and source_image.get_size() == TILE_ATLAS_SIZE * TILE_SIZE:
			_paint_farm_core_art_pass(source_image)
			_paint_bulletin_board_tile(source_image, TILE_BULLETIN_BOARD, false)
			_paint_bulletin_board_tile(source_image, TILE_BULLETIN_BOARD_DONE, true)
			_paint_mine_supply_crate_tile(source_image, TILE_MINE_SUPPLY_CRATE)
			_paint_mine_worker_tile(source_image, TILE_MINE_WORKER)
			_paint_coop_tile(source_image, TILE_COOP)
			_paint_barn_tile(source_image, TILE_BARN)
			_paint_pasture_grass_tile(source_image, TILE_PASTURE_GRASS_LIGHT, 1)
			_paint_pasture_grass_tile(source_image, TILE_PASTURE_GRASS_MEDIUM, 2)
			_paint_pasture_grass_tile(source_image, TILE_PASTURE_GRASS_DENSE, 3)
			_paint_fishing_sign_tile(source_image, TILE_FISHING_SIGN)
			_paint_crab_pot_tile(source_image, TILE_CRAB_POT)
			_paint_wild_flower_patch_tile(source_image, TILE_WILD_FLOWER_PATCH)
			_paint_pond_stone_tile(source_image, TILE_POND_STONE)
			_paint_farm_variant_tiles(source_image)
			return ImageTexture.create_from_image(source_image)

	var atlas_image := Image.create(
		TILE_ATLAS_SIZE.x * TILE_SIZE,
		TILE_ATLAS_SIZE.y * TILE_SIZE,
		false,
		Image.FORMAT_RGBA8
	)
	atlas_image.fill(Color(0, 0, 0, 0))
	_paint_atlas_tiles(atlas_image)
	return ImageTexture.create_from_image(atlas_image)

func _paint_static_map() -> void:
	for layer in [ground_layer, terrain_layer, state_layer, object_layer, crop_layer, placed_layer, placement_preview_layer, occlusion_layer]:
		layer.clear()

	_paint_ground()
	_paint_farm_plot()
	_paint_path()
	_paint_pond()
	_paint_house()
	_paint_interactables()
	_paint_fence()
	_sync_building_facade_overlay()

func _paint_ground() -> void:
	for y in range(ROWS):
		for x in range(COLUMNS):
			var tile := TILE_GRASS_A if (x + y) % 2 == 0 else TILE_GRASS_B
			ground_layer.set_cell(Vector2i(x, y), SOURCE_ID, tile)

func _paint_farm_plot() -> void:
	for y in range(FARM_RECT.position.y, FARM_RECT.end.y):
		for x in range(FARM_RECT.position.x, FARM_RECT.end.x):
			var cell := Vector2i(x, y)
			terrain_layer.set_cell(cell, SOURCE_ID, _farm_plot_base_tile(cell))
	_paint_farm_plot_edges(FARM_RECT)
	if greenhouse_unlocked:
		var greenhouse_rect := _greenhouse_plot_rect()
		for y in range(greenhouse_rect.position.y, greenhouse_rect.end.y):
			for x in range(greenhouse_rect.position.x, greenhouse_rect.end.x):
				var cell := Vector2i(x, y)
				terrain_layer.set_cell(cell, SOURCE_ID, _farm_plot_base_tile(cell))
		_paint_farm_plot_edges(greenhouse_rect)

func _farm_plot_base_tile(cell: Vector2i) -> Vector2i:
	var roll := absi(cell.x * 37 + cell.y * 61) % 17
	if roll == 0:
		return TILE_SOIL_SCUFFED
	if roll <= 2:
		return TILE_SOIL_LIGHT
	if roll == 15:
		return TILE_SOIL_DARK_VARIANT
	return TILE_SOIL if (cell.x + cell.y) % 2 == 0 else TILE_SOIL_DARK

func _paint_path() -> void:
	for x in range(COLUMNS):
		terrain_layer.set_cell(Vector2i(x, 18), SOURCE_ID, TILE_PATH)
	for y in range(ROWS):
		terrain_layer.set_cell(Vector2i(27, y), SOURCE_ID, TILE_PATH)
	for cell in TOWN_GATE_CELLS:
		terrain_layer.set_cell(cell, SOURCE_ID, TILE_PATH)
	for cell in [Vector2i(6, 18), Vector2i(12, 17), Vector2i(20, 19), Vector2i(26, 12), Vector2i(28, 5), Vector2i(28, 20)]:
		terrain_layer.set_cell(cell, SOURCE_ID, TILE_CRAFT_STONE_PATH)
	for cell in [Vector2i(5, 18), Vector2i(13, 18), Vector2i(26, 11), Vector2i(28, 13)]:
		terrain_layer.set_cell(cell, SOURCE_ID, TILE_WILD_FLOWER_PATCH)
	_paint_path_edges()

func _paint_pond() -> void:
	for y in range(13, 18):
		for x in range(30, 37):
			var edge := x == 30 or x == 36 or y == 13 or y == 17
			terrain_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_WATER_EDGE if edge else TILE_WATER)
	for cell in [Vector2i(29, 12), Vector2i(37, 12), Vector2i(29, 18), Vector2i(37, 18)]:
		terrain_layer.set_cell(cell, SOURCE_ID, TILE_WATER_GRASS_CORNER)
	for cell in [Vector2i(29, 13), Vector2i(31, 12), Vector2i(36, 12), Vector2i(37, 15), Vector2i(32, 18), Vector2i(35, 18)]:
		terrain_layer.set_cell(cell, SOURCE_ID, TILE_POND_STONE)

func _paint_farm_plot_edges(rect: Rect2i) -> void:
	for x in range(rect.position.x - 1, rect.end.x + 1):
		for y in [rect.position.y - 1, rect.end.y]:
			var cell := Vector2i(x, y)
			_set_farm_transition_cell(cell, _farm_soil_edge_tile(cell, rect))
	for y in range(rect.position.y, rect.end.y):
		for x in [rect.position.x - 1, rect.end.x]:
			var cell := Vector2i(x, y)
			_set_farm_transition_cell(cell, _farm_soil_edge_tile(cell, rect))

func _paint_path_edges() -> void:
	for x in range(COLUMNS):
		for y in [17, 19]:
			var cell := Vector2i(x, y)
			_set_farm_transition_cell(cell, _farm_path_edge_tile(cell))
	for y in range(ROWS):
		for x in [26, 28]:
			var cell := Vector2i(x, y)
			_set_farm_transition_cell(cell, _farm_path_edge_tile(cell))
	for cell in [Vector2i(7, 17), Vector2i(12, 16), Vector2i(20, 20), Vector2i(25, 12), Vector2i(29, 5), Vector2i(29, 20)]:
		_set_farm_transition_cell(cell, TILE_PATH_GRASS_CORNER)
	if _current_season_index() == PASTURE_GRASS_WINTER_SEASON_INDEX:
		for cell in [Vector2i(5, 17), Vector2i(14, 19), Vector2i(25, 10), Vector2i(29, 14), Vector2i(31, 12), Vector2i(36, 18)]:
			_set_farm_transition_cell(cell, TILE_SNOW_BARE_EDGE)

func _farm_soil_edge_tile(cell: Vector2i, rect: Rect2i) -> Vector2i:
	if (cell.x in [rect.position.x - 1, rect.end.x]) and (cell.y in [rect.position.y - 1, rect.end.y]):
		return TILE_PATH_GRASS_CORNER
	if absi(cell.x * 31 + cell.y * 17) % 5 == 0:
		return TILE_PATH_GRASS_HALF
	return TILE_SOIL_GRASS_BROKEN

func _farm_path_edge_tile(cell: Vector2i) -> Vector2i:
	var roll := absi(cell.x * 19 + cell.y * 23) % 9
	if roll in [0, 5]:
		return TILE_PATH_GRASS_CORNER
	if roll == 3:
		return TILE_SOIL_GRASS_BROKEN
	return TILE_PATH_GRASS_HALF

func _set_farm_transition_cell(cell: Vector2i, tile: Vector2i) -> void:
	if cell.x < 0 or cell.y < 0 or cell.x >= COLUMNS or cell.y >= ROWS:
		return
	if terrain_layer.get_cell_source_id(cell) != -1:
		return
	terrain_layer.set_cell(cell, SOURCE_ID, tile)

func _current_season_index() -> int:
	if season_visual_overlay != null:
		return int(season_visual_overlay.season_index)
	return 0

func _paint_house() -> void:
	for y in range(3, 8):
		for x in range(27, 33):
			object_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_HOUSE_WALL)
	for x in range(26, 34):
		# 屋顶属于遮挡层，玩家脚底走到屋檐附近时会被正确盖住。
		occlusion_layer.set_cell(Vector2i(x, 2), SOURCE_ID, TILE_HOUSE_ROOF)
	object_layer.set_cell(Vector2i(29, 6), SOURCE_ID, TILE_HOUSE_DOOR)
	object_layer.set_cell(Vector2i(30, 6), SOURCE_ID, TILE_HOUSE_DOOR)

func _paint_interactables() -> void:
	# 制作台暂用木箱风格瓦片，后续正式 TileSet 可直接替换为工作台图块。
	object_layer.set_cell(CRAFTING_TABLE_CELL, SOURCE_ID, TILE_SELL_BOX)
	object_layer.set_cell(BARN_CELL, SOURCE_ID, TILE_BARN)
	object_layer.set_cell(COOP_CELL, SOURCE_ID, TILE_COOP)
	object_layer.set_cell(SELL_BOX_CELL, SOURCE_ID, TILE_SELL_BOX)
	object_layer.set_cell(SEED_SHOP_CELL, SOURCE_ID, TILE_SEED_SHOP)
	object_layer.set_cell(BULLETIN_BOARD_CELL, SOURCE_ID, TILE_BULLETIN_BOARD_DONE if bulletin_board_completed else TILE_BULLETIN_BOARD)
	object_layer.set_cell(MINE_ENTRANCE_CELL, SOURCE_ID, TILE_MINE_ENTRANCE)
	object_layer.set_cell(MINE_SUPPLY_CELL, SOURCE_ID, TILE_MINE_SUPPLY_CRATE)
	object_layer.set_cell(MINE_WORKER_CELL, SOURCE_ID, TILE_MINE_WORKER)
	object_layer.set_cell(FARM_FISHING_SIGN_CELL, SOURCE_ID, TILE_FISHING_SIGN)
	if greenhouse_unlocked:
		_paint_greenhouse_structure()
		object_layer.set_cell(GREENHOUSE_MARKER_CELL, SOURCE_ID, TILE_GREENHOUSE_MARKER)
		if phase_two_greenhouse_exports:
			object_layer.set_cell(GREENHOUSE_MARKER_CELL + Vector2i(0, 1), SOURCE_ID, TILE_GREENHOUSE_DECOR)
	if phase_two_deep_mine:
		object_layer.set_cell(MINE_ENTRANCE_CELL + Vector2i(-1, 0), SOURCE_ID, TILE_MINE_SUPPLY_CRATE)
	if phase_two_premium_animals:
		object_layer.set_cell(BARN_CELL + Vector2i(-1, 0), SOURCE_ID, TILE_MINE_SUPPLY_CRATE)
		object_layer.set_cell(COOP_CELL + Vector2i(-1, 0), SOURCE_ID, TILE_MINE_SUPPLY_CRATE)
	_sync_building_facade_overlay()
	_paint_environment_decor()

func _sync_building_facade_overlay() -> void:
	if building_facade_overlay == null:
		return
	building_facade_overlay.set_state(TILE_SIZE, greenhouse_unlocked, greenhouse_upgraded, phase_two_premium_animals)

func _paint_environment_decor() -> void:
	for cell in [Vector2i(6, 3), Vector2i(12, 3), Vector2i(18, 3), Vector2i(34, 4), Vector2i(3, 10), Vector2i(36, 12), Vector2i(8, 20), Vector2i(21, 21)]:
		if object_layer.get_cell_source_id(cell) == -1:
			object_layer.set_cell(cell, SOURCE_ID, TILE_WILD_FLOWER_PATCH)
	for cell in [Vector2i(29, 13), Vector2i(37, 14), Vector2i(31, 18), Vector2i(36, 18)]:
		if object_layer.get_cell_source_id(cell) == -1:
			object_layer.set_cell(cell, SOURCE_ID, TILE_POND_STONE)

func _paint_greenhouse_structure() -> void:
	var greenhouse_rect := _greenhouse_plot_rect()
	var frame_rect := Rect2i(greenhouse_rect.position - Vector2i.ONE, greenhouse_rect.size + Vector2i(2, 2))
	for y in range(frame_rect.position.y, frame_rect.end.y):
		for x in range(frame_rect.position.x, frame_rect.end.x):
			var cell := Vector2i(x, y)
			if greenhouse_rect.has_point(cell):
				continue
			object_layer.set_cell(cell, SOURCE_ID, TILE_GREENHOUSE_GLASS)
	object_layer.set_cell(Vector2i(greenhouse_rect.position.x + greenhouse_rect.size.x / 2, greenhouse_rect.end.y), SOURCE_ID, TILE_GREENHOUSE_DOOR)
	if greenhouse_upgraded:
		object_layer.set_cell(greenhouse_rect.position + Vector2i(2, 1), SOURCE_ID, TILE_GREENHOUSE_SPRINKLER)
		object_layer.set_cell(greenhouse_rect.position + Vector2i(4, 0), SOURCE_ID, TILE_GREENHOUSE_DECOR)

func _paint_fence() -> void:
	for x in range(4, 26):
		_set_fence_cell(Vector2i(x, 4))
		_set_fence_cell(Vector2i(x, 17))
	for y in range(4, 18):
		_set_fence_cell(Vector2i(4, y))
		_set_fence_cell(Vector2i(25, y))

func _set_fence_cell(cell: Vector2i) -> void:
	if FENCE_GATE_CELLS.has(cell):
		return
	object_layer.set_cell(cell, SOURCE_ID, TILE_FENCE)

# 碰撞体与可视 TileMap 分离，后续换 TileSet 美术也不会影响碰撞规则。
func _build_static_collisions() -> void:
	for child in collision_root.get_children():
		child.queue_free()

	_add_map_bounds()
	_add_collision_rect_for_cells(_get_pond_cells(), "PondCollision")
	_add_collision_rect(Rect2i(26, 2, 8, 6), "HouseCollision")
	_add_collision_rect_for_cells(_get_fence_cells(), "FenceCollision")
	_add_collision_rect_for_cells([CRAFTING_TABLE_CELL], "CraftingTableCollision")
	_add_collision_rect_for_cells([BARN_CELL], "BarnCollision")
	_add_collision_rect_for_cells([COOP_CELL], "CoopCollision")
	_add_collision_rect_for_cells([SELL_BOX_CELL], "SellBoxCollision")
	_add_collision_rect_for_cells([SEED_SHOP_CELL], "SeedShopCollision")
	_add_collision_rect_for_cells([BULLETIN_BOARD_CELL], "BulletinBoardCollision")
	_add_collision_rect_for_cells([MINE_SUPPLY_CELL], "MineSupplyCollision")
	_add_collision_rect_for_cells([MINE_WORKER_CELL], "MineWorkerCollision")

func _add_map_bounds() -> void:
	var width := COLUMNS * TILE_SIZE
	var height := ROWS * TILE_SIZE
	var wall_thickness := TILE_SIZE
	_add_collision_shape(Rect2(Vector2(-wall_thickness, -wall_thickness), Vector2(width + wall_thickness * 2, wall_thickness)), "NorthBoundary")
	_add_collision_shape(Rect2(Vector2(-wall_thickness, height), Vector2(16 * TILE_SIZE + wall_thickness, wall_thickness)), "SouthBoundaryLeft")
	_add_collision_shape(Rect2(Vector2(18 * TILE_SIZE, height), Vector2(width - 18 * TILE_SIZE + wall_thickness, wall_thickness)), "SouthBoundaryRight")
	_add_collision_shape(Rect2(Vector2(-wall_thickness, 0), Vector2(wall_thickness, height)), "WestBoundary")
	_add_collision_shape(Rect2(Vector2(width, 0), Vector2(wall_thickness, height)), "EastBoundary")

func _add_collision_rect_for_cells(cells: Array, group_name: String) -> void:
	for index in range(cells.size()):
		var cell: Vector2i = cells[index]
		_add_collision_shape(Rect2(Vector2(cell * TILE_SIZE), Vector2(TILE_SIZE, TILE_SIZE)), "%s_%d" % [group_name, index])

func _add_collision_rect(rect: Rect2i, body_name: String) -> void:
	_add_collision_shape(Rect2(Vector2(rect.position * TILE_SIZE), Vector2(rect.size * TILE_SIZE)), body_name)

func _add_collision_shape(rect: Rect2, body_name: String) -> void:
	_add_collision_shape_to_root(collision_root, rect, body_name)

func _add_collision_shape_to_root(root: Node2D, rect: Rect2, body_name: String) -> void:
	var body := StaticBody2D.new()
	body.name = body_name
	body.collision_layer = 1
	body.collision_mask = 1

	var shape := RectangleShape2D.new()
	shape.size = rect.size

	var collision_shape := CollisionShape2D.new()
	collision_shape.shape = shape
	collision_shape.position = rect.position + rect.size * 0.5

	body.add_child(collision_shape)
	root.add_child(body)

func _get_pond_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(13, 18):
		for x in range(30, 37):
			cells.append(Vector2i(x, y))
	return cells

func _get_fence_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(4, 26):
		_append_fence_collision_cell(cells, Vector2i(x, 4))
		_append_fence_collision_cell(cells, Vector2i(x, 17))
	for y in range(4, 18):
		_append_fence_collision_cell(cells, Vector2i(4, y))
		_append_fence_collision_cell(cells, Vector2i(25, y))
	return cells

func _append_fence_collision_cell(cells: Array[Vector2i], cell: Vector2i) -> void:
	if FENCE_GATE_CELLS.has(cell):
		return
	cells.append(cell)

func _is_inside_map(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < COLUMNS and cell.y >= 0 and cell.y < ROWS

func _is_static_blocked_cell(cell: Vector2i) -> bool:
	if _get_pond_cells().has(cell):
		return true
	if _get_fence_cells().has(cell):
		return true
	if Rect2i(26, 2, 8, 6).has_point(cell):
		return true
	return is_sell_box_cell(cell) or is_seed_shop_cell(cell) or is_bulletin_board_cell(cell) or is_crafting_table_cell(cell) or is_barn_cell(cell) or is_coop_cell(cell) or is_sleep_cell(cell) or is_mine_supply_cell(cell) or is_mine_worker_cell(cell)

func is_fishing_sign_cell(cell: Vector2i) -> bool:
	return cell == FARM_FISHING_SIGN_CELL

func _refresh_dynamic_layers() -> void:
	if state_layer == null or crop_layer == null or placed_layer == null:
		return

	state_layer.clear()
	crop_layer.clear()
	placed_layer.clear()

	for cell: Vector2i in tilled_cells.keys():
		state_layer.set_cell(cell, SOURCE_ID, SOIL_QUALITY_TILES.get(get_soil_quality(cell), _tilled_soil_tile_for_cell(cell)))

	for cell: Vector2i in watered_cells.keys():
		state_layer.set_cell(cell, SOURCE_ID, _watered_soil_tile_for_cell(cell))

	for cell: Vector2i in planted_cells.keys():
		var crop: Dictionary = planted_cells[cell]
		if bool(crop.get("is_withered", false)):
			if not uses_crop_animation_atlas():
				crop_layer.set_cell(cell, SOURCE_ID, TILE_WITHERED_CROP)
			continue
		var crop_id := str(crop.get("crop_id", "turnip"))
		var growth_days := maxi(int(crop.get("growth_days", MAX_GROWTH_STAGE)), 1)
		var growth_stage := clampi(int(crop.get("growth_stage", 0)), 0, growth_days)
		var visual_stage := clampi(floori(float(growth_stage) / float(growth_days) * float(MAX_GROWTH_STAGE)), 0, MAX_GROWTH_STAGE)
		if not uses_crop_animation_atlas():
			crop_layer.set_cell(cell, SOURCE_ID, _crop_tile_for_stage(crop_id, visual_stage))

	for cell: Vector2i in pasture_grass_cells.keys():
		placed_layer.set_cell(cell, SOURCE_ID, _pasture_grass_tile_for_density(get_pasture_grass_density(cell)))

	for cell: Vector2i in placed_items.keys():
		var item_data := _get_placed_item_data(cell)
		var item_id := str(item_data.get("item_id", ""))
		var direction := str(item_data.get("direction", "down"))
		placed_layer.set_cell(cell, SOURCE_ID, PLACED_ITEM_TILES.get(item_id, TILE_SELL_BOX), _alternative_for_placed_item(cell, item_id, direction))

	_refresh_crab_pot_status_overlay()
	if seasonal_small_props_overlay != null:
		seasonal_small_props_overlay.queue_redraw()
	if crop_animation_overlay != null:
		crop_animation_overlay.queue_redraw()
	_refresh_placed_collisions()

func _tilled_soil_tile_for_cell(cell: Vector2i) -> Vector2i:
	return TILE_TILLED_VARIANT if absi(cell.x * 19 + cell.y * 43) % 4 == 0 else TILE_TILLED

func _watered_soil_tile_for_cell(cell: Vector2i) -> Vector2i:
	return TILE_WATERED_VARIANT if absi(cell.x * 23 + cell.y * 47) % 3 == 0 else TILE_WATERED

func _refresh_crab_pot_status_overlay() -> void:
	if crab_pot_status_overlay == null:
		return
	var states: Array[Dictionary] = []
	for cell: Vector2i in get_crab_pot_cells():
		var state := get_crab_pot_state(cell)
		states.append({
			"cell": cell,
			"ready": not str(state.get("ready_item", "")).is_empty() and int(state.get("ready_amount", 0)) > 0,
			"baited": bool(state.get("baited", false)),
		})
	crab_pot_status_overlay.set_crab_pot_states(states, TILE_SIZE)

func _refresh_placed_collisions() -> void:
	if placed_collision_root == null:
		return

	for child in placed_collision_root.get_children():
		child.queue_free()

	for cell: Vector2i in placed_items.keys():
		var item_id := get_placed_item_id(cell)
		if not BLOCKING_PLACED_ITEMS.has(item_id):
			continue
		_add_collision_shape_to_root(
			placed_collision_root,
			Rect2(Vector2(cell * TILE_SIZE), Vector2(TILE_SIZE, TILE_SIZE)),
			"Placed_%s_%d_%d" % [item_id, cell.x, cell.y]
		)

func _get_placed_item_data(cell: Vector2i) -> Dictionary:
	if not placed_items.has(cell):
		return {}

	var raw_item: Variant = placed_items[cell]
	if typeof(raw_item) == TYPE_DICTIONARY:
		return raw_item
	return {
		"item_id": str(raw_item),
		"direction": "down",
	}

func _placed_item_extra_data(item_data: Dictionary) -> Dictionary:
	var extra := {}
	for key in item_data.keys():
		var key_string := str(key)
		if ["item_id", "direction"].has(key_string):
			continue
		extra[key_string] = item_data[key]
	return extra

func _can_place_crab_pot(cell: Vector2i) -> bool:
	# 蟹笼直接放在水塘水格上，不生成碰撞；这样它是被动捕鱼点，不会堵住岸边通路。
	if not _get_pond_cells().has(cell):
		return false
	return not has_placed_item(cell) and not has_dropped_item(cell)

func _normalize_crab_pot_state(raw_state: Dictionary) -> Dictionary:
	var ready_item := str(raw_state.get("ready_item", ""))
	var ready_amount := maxi(int(raw_state.get("ready_amount", 0)), 0)
	if ready_item.is_empty():
		ready_amount = 0
	var bait_id := str(raw_state.get("bait_id", "fish_bait"))
	if bait_id.is_empty():
		bait_id = "fish_bait"
	var default_pot_type := "reinforced" if str(raw_state.get("item_id", "")) == "reinforced_crab_pot" else "basic"
	var pot_type := str(raw_state.get("pot_type", default_pot_type))
	if pot_type != "reinforced":
		pot_type = "basic"
	return {
		"pot_type": pot_type,
		"baited": bool(raw_state.get("baited", false)),
		"bait_id": bait_id,
		"ready_item": ready_item,
		"ready_amount": ready_amount,
	}

func _normalize_place_direction(direction: String) -> String:
	if ["down", "right", "up", "left"].has(direction):
		return direction
	return "down"

func _alternative_for_placed_item(cell: Vector2i, item_id: String, direction: String) -> int:
	if item_id == "wood_fence":
		return _fence_alternative(cell, direction)
	return _alternative_for_direction(direction)

func _alternative_for_direction(direction: String) -> int:
	match _normalize_place_direction(direction):
		"right":
			return TILE_TRANSFORM_ROTATE_90
		"up":
			return TILE_TRANSFORM_ROTATE_180
		"left":
			return TILE_TRANSFORM_ROTATE_270
		_:
			return TILE_TRANSFORM_NONE

func _fence_alternative(cell: Vector2i, fallback_direction: String) -> int:
	var horizontal := _has_same_placed_item(cell + Vector2i.LEFT, "wood_fence") or _has_same_placed_item(cell + Vector2i.RIGHT, "wood_fence")
	var vertical := _has_same_placed_item(cell + Vector2i.UP, "wood_fence") or _has_same_placed_item(cell + Vector2i.DOWN, "wood_fence")
	if vertical and not horizontal:
		return TILE_TRANSFORM_ROTATE_90
	if horizontal and not vertical:
		return TILE_TRANSFORM_NONE
	return _alternative_for_direction(fallback_direction)

func _has_same_placed_item(cell: Vector2i, item_id: String) -> bool:
	return has_placed_item(cell) and get_placed_item_id(cell) == item_id

func _storage_key(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x, cell.y]

func _default_chest_name(cell: Vector2i) -> String:
	return "箱子 %d,%d" % [cell.x, cell.y]

func _find_drop_cell(origin_cell: Vector2i) -> Vector2i:
	var offsets: Array[Vector2i] = [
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
		if not _is_inside_map(candidate):
			continue
		if not dropped_items.has(candidate):
			return candidate
	return origin_cell

func _cell_from_storage_key(key: String) -> Vector2i:
	var parts := key.split(",")
	if parts.size() < 2:
		return Vector2i.ZERO
	return Vector2i(int(parts[0]), int(parts[1]))

func _normalize_item_counts(raw_items: Variant) -> Dictionary:
	var normalized := {}
	if typeof(raw_items) != TYPE_DICTIONARY:
		return normalized

	# 箱子只保存正数数量，避免旧存档或异常 UI 操作留下无意义条目。
	var item_data: Dictionary = raw_items
	for key in item_data.keys():
		var count := maxi(int(item_data[key]), 0)
		if count > 0:
			normalized[str(key)] = count
	return normalized

func _normalize_soil_quality(soil_quality: String) -> String:
	if soil_quality == SOIL_QUALITY_FERTILIZED or soil_quality == SOIL_QUALITY_QUALITY:
		return soil_quality
	return SOIL_QUALITY_NORMAL

func _crop_tile_for_stage(crop_id: String, growth_stage: int) -> Vector2i:
	var stage := clampi(growth_stage, 0, MAX_GROWTH_STAGE)
	match crop_id:
		"potato":
			return [TILE_POTATO_CROP_0, TILE_POTATO_CROP_1, TILE_POTATO_CROP_2, TILE_POTATO_CROP_3][stage]
		"strawberry":
			return [TILE_STRAWBERRY_CROP_0, TILE_STRAWBERRY_CROP_1, TILE_STRAWBERRY_CROP_2, TILE_STRAWBERRY_CROP_3][stage]
		"starfruit":
			return [TILE_STARFRUIT_CROP_0, TILE_STARFRUIT_CROP_1, TILE_STARFRUIT_CROP_2, TILE_STARFRUIT_CROP_3][stage]
		_:
			return [TILE_TURNIP_CROP_0, TILE_TURNIP_CROP_1, TILE_TURNIP_CROP_2, TILE_TURNIP_CROP_3][stage]

func _paint_atlas_tiles(image: Image) -> void:
	_fill_tile(image, TILE_GRASS_A, Color("6fa755"))
	_draw_tile_dots(image, TILE_GRASS_A, Color("5d9147"), 5)
	_fill_tile(image, TILE_GRASS_B, Color("78b45e"))
	_draw_tile_dots(image, TILE_GRASS_B, Color("669d51"), 4)
	_fill_tile(image, TILE_SOIL, Color("9a673c"))
	_draw_tile_lines(image, TILE_SOIL, Color("80502e"))
	_fill_tile(image, TILE_SOIL_DARK, Color("7e5130"))
	_draw_tile_lines(image, TILE_SOIL_DARK, Color("6b4329"))
	_fill_tile(image, TILE_PATH, Color("c9a66b"))
	_draw_tile_dots(image, TILE_PATH, Color("a9844f"), 7)
	_paint_farm_water_tile(image, TILE_WATER, Color("4e9ad0"), Color("7cc9f2"))
	_paint_farm_water_tile(image, TILE_WATER_EDGE, Color("3f82b0"), Color("7cc9f2"))

	_paint_farm_soil_tile(image, TILE_TILLED, Color("5f3b24"), Color("b07a45"))
	_paint_farm_soil_tile(image, TILE_WATERED, Color("3f2f28"), Color("6f5c4d"))
	_fill_tile(image, TILE_FENCE, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_FENCE, Rect2i(12, 5, 8, 22), Color("6b462a"))
	_rect_in_tile(image, TILE_FENCE, Rect2i(6, 12, 20, 5), Color("8a5a35"))
	_fill_tile(image, TILE_HOUSE_WALL, Color("b66a4d"))
	_rect_in_tile(image, TILE_HOUSE_WALL, Rect2i(0, 0, 32, 4), Color("8f4e3d"))
	_fill_tile(image, TILE_HOUSE_ROOF, Color("6f3c2e"))
	_rect_in_tile(image, TILE_HOUSE_ROOF, Rect2i(0, 22, 32, 10), Color("593025"))
	_fill_tile(image, TILE_HOUSE_DOOR, Color("b66a4d"))
	_rect_in_tile(image, TILE_HOUSE_DOOR, Rect2i(7, 7, 18, 25), Color("51352a"))
	_fill_tile(image, TILE_SELL_BOX, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_SELL_BOX, Rect2i(5, 6, 22, 22), Color("8c5a2e"))
	_rect_in_tile(image, TILE_SELL_BOX, Rect2i(7, 8, 18, 4), Color("5d361c"))
	_fill_tile(image, TILE_SEED_SHOP, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_SEED_SHOP, Rect2i(4, 5, 24, 22), Color("e4d26a"))
	_rect_in_tile(image, TILE_SEED_SHOP, Rect2i(4, 21, 24, 4), Color("6b462a"))

	_fill_tile(image, TILE_SLEEP, Color("e6d3a4"))
	_rect_in_tile(image, TILE_SLEEP, Rect2i(4, 4, 24, 24), Color("7d5a36"))
	_rect_in_tile(image, TILE_SLEEP, Rect2i(8, 8, 16, 12), Color("f4f0dc"))
	_fill_tile(image, TILE_MINE_ENTRANCE, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_MINE_ENTRANCE, Rect2i(4, 8, 24, 19), Color("5b5145"))
	_rect_in_tile(image, TILE_MINE_ENTRANCE, Rect2i(8, 12, 16, 15), Color("1d1d20"))
	_rect_in_tile(image, TILE_MINE_ENTRANCE, Rect2i(6, 7, 20, 4), Color("8b7b67"))
	_rect_in_tile(image, TILE_MINE_ENTRANCE, Rect2i(13, 20, 6, 5), Color("0f1012"))
	for stage in range(4):
		_paint_crop_tile(image, _crop_tile_for_stage("turnip", stage), stage, "turnip")
		_paint_crop_tile(image, _crop_tile_for_stage("potato", stage), stage, "potato")
		_paint_crop_tile(image, _crop_tile_for_stage("strawberry", stage), stage, "strawberry")
		_paint_crop_tile(image, _crop_tile_for_stage("starfruit", stage), stage, "starfruit")
	_paint_withered_crop_tile(image, TILE_WITHERED_CROP)
	_paint_crafted_wood_fence_tile(image, TILE_CRAFT_WOOD_FENCE)
	_paint_crafted_stone_path_tile(image, TILE_CRAFT_STONE_PATH)
	_paint_crafted_simple_chest_tile(image, TILE_CRAFT_SIMPLE_CHEST)
	_paint_crafted_fiber_decor_tile(image, TILE_CRAFT_FIBER_DECOR)
	_paint_bulletin_board_tile(image, TILE_BULLETIN_BOARD, false)
	_paint_bulletin_board_tile(image, TILE_BULLETIN_BOARD_DONE, true)
	_paint_fertilized_soil_tile(image, TILE_FERTILIZED, false)
	_paint_fertilized_soil_tile(image, TILE_QUALITY_FERTILIZED, true)
	_paint_mine_supply_crate_tile(image, TILE_MINE_SUPPLY_CRATE)
	_paint_mine_worker_tile(image, TILE_MINE_WORKER)
	_paint_coop_tile(image, TILE_COOP)
	_paint_barn_tile(image, TILE_BARN)
	_paint_pasture_grass_tile(image, TILE_PASTURE_GRASS_LIGHT, 1)
	_paint_pasture_grass_tile(image, TILE_PASTURE_GRASS_MEDIUM, 2)
	_paint_pasture_grass_tile(image, TILE_PASTURE_GRASS_DENSE, 3)
	_paint_fishing_sign_tile(image, TILE_FISHING_SIGN)
	_paint_crab_pot_tile(image, TILE_CRAB_POT)
	_paint_greenhouse_marker_tile(image, TILE_GREENHOUSE_MARKER)
	_paint_greenhouse_glass_tile(image, TILE_GREENHOUSE_GLASS)
	_paint_greenhouse_door_tile(image, TILE_GREENHOUSE_DOOR)
	_paint_greenhouse_sprinkler_tile(image, TILE_GREENHOUSE_SPRINKLER)
	_paint_greenhouse_decor_tile(image, TILE_GREENHOUSE_DECOR)
	_paint_wild_flower_patch_tile(image, TILE_WILD_FLOWER_PATCH)
	_paint_pond_stone_tile(image, TILE_POND_STONE)
	_paint_farm_transition_tiles(image)
	_paint_farm_core_art_pass(image)

func _paint_farm_transition_tiles(image: Image) -> void:
	_fill_tile(image, TILE_PATH_GRASS_HALF, Color("6fa755"))
	_draw_tile_dots(image, TILE_PATH_GRASS_HALF, Color("568c46"), 7)
	_rect_in_tile(image, TILE_PATH_GRASS_HALF, Rect2i(0, 12, TILE_SIZE, 14), Color("c9a66b"))
	_rect_in_tile(image, TILE_PATH_GRASS_HALF, Rect2i(18, 25, 10, 3), Color("9c7a47"))
	_fill_tile(image, TILE_PATH_GRASS_CORNER, Color("6fa755"))
	_draw_tile_dots(image, TILE_PATH_GRASS_CORNER, Color("568c46"), 7)
	_rect_in_tile(image, TILE_PATH_GRASS_CORNER, Rect2i(14, 13, 18, 19), Color("c9a66b"))
	_rect_in_tile(image, TILE_PATH_GRASS_CORNER, Rect2i(20, 8, 12, 7), Color("c9a66b"))
	_rect_in_tile(image, TILE_PATH_GRASS_CORNER, Rect2i(13, 12, 3, 10), Color("8bc76c"))
	_fill_tile(image, TILE_SOIL_GRASS_BROKEN, Color("6fa755"))
	_draw_tile_dots(image, TILE_SOIL_GRASS_BROKEN, Color("568c46"), 7)
	for rect in [Rect2i(0, 17, 15, 9), Rect2i(13, 12, 13, 14), Rect2i(23, 19, 9, 8)]:
		_rect_in_tile(image, TILE_SOIL_GRASS_BROKEN, rect, Color("9a673c"))
		_rect_in_tile(image, TILE_SOIL_GRASS_BROKEN, Rect2i(rect.position + Vector2i(1, 1), rect.size - Vector2i(2, 2)), Color("80502e"))
	_fill_tile(image, TILE_SNOW_BARE_EDGE, Color("e8f2f6"))
	_draw_tile_dots(image, TILE_SNOW_BARE_EDGE, Color("c8d8de"), 8)
	_rect_in_tile(image, TILE_SNOW_BARE_EDGE, Rect2i(0, 19, TILE_SIZE, 13), Color("8a714a"))
	_rect_in_tile(image, TILE_SNOW_BARE_EDGE, Rect2i(0, 17, 15, 4), Color("f8fbff"))
	_rect_in_tile(image, TILE_SNOW_BARE_EDGE, Rect2i(18, 16, 11, 4), Color("f8fbff"))
	_fill_tile(image, TILE_WATER_GRASS_CORNER, Color("6fa755"))
	_draw_tile_dots(image, TILE_WATER_GRASS_CORNER, Color("568c46"), 7)
	_rect_in_tile(image, TILE_WATER_GRASS_CORNER, Rect2i(13, 15, 19, 17), Color("4e9ad0"))
	_rect_in_tile(image, TILE_WATER_GRASS_CORNER, Rect2i(18, 11, 14, 5), Color("4e9ad0"))
	_rect_in_tile(image, TILE_WATER_GRASS_CORNER, Rect2i(13, 14, 19, 2), Color("d8c27a"))

func _paint_farm_core_art_pass(image: Image) -> void:
	_rect_in_tile(image, TILE_GRASS_A, Rect2i(3, 25, 7, 2), Color("5c8f46"))
	_rect_in_tile(image, TILE_GRASS_A, Rect2i(21, 6, 5, 2), Color("82bf65"))
	_rect_in_tile(image, TILE_GRASS_B, Rect2i(8, 8, 6, 2), Color("8bc76c"))
	_rect_in_tile(image, TILE_GRASS_B, Rect2i(24, 22, 5, 2), Color("5f984c"))
	for point in [Vector2i(7, 9), Vector2i(17, 12), Vector2i(25, 21)]:
		_circle_in_tile(image, TILE_PATH, point, 2, Color("b89357"))
	_rect_in_tile(image, TILE_WATER_EDGE, Rect2i(0, 0, TILE_SIZE, 6), Color("88b36a"))
	_rect_in_tile(image, TILE_WATER_EDGE, Rect2i(2, 5, 10, 2), Color("d6bf79"))
	_rect_in_tile(image, TILE_WATER_EDGE, Rect2i(20, 4, 8, 2), Color("d6bf79"))
	_paint_house_detail_pass(image)
	_paint_shop_detail_pass(image)
	_paint_greenhouse_detail_pass(image)

func _paint_farm_soil_tile(image: Image, tile: Vector2i, base: Color, line: Color) -> void:
	_fill_tile(image, tile, base)
	for rect in [Rect2i(3, 7, 20, 1), Rect2i(8, 13, 17, 1), Rect2i(2, 21, 13, 1), Rect2i(17, 25, 11, 1)]:
		_rect_in_tile(image, tile, rect, line)
	for clod in [Rect2i(5, 9, 6, 3), Rect2i(18, 16, 8, 3), Rect2i(11, 24, 7, 2)]:
		_rect_in_tile(image, tile, clod, base.darkened(0.12))
		_rect_in_tile(image, tile, Rect2i(clod.position, Vector2i(clod.size.x, 1)), base.lightened(0.08))
	for point in [Vector2i(8, 11), Vector2i(23, 20), Vector2i(15, 28)]:
		_circle_in_tile(image, tile, point, 1, base.lightened(0.22))

func _paint_farm_water_tile(image: Image, tile: Vector2i, base: Color, wave: Color) -> void:
	_fill_tile(image, tile, base)
	_rect_in_tile(image, tile, Rect2i(0, 0, TILE_SIZE, 3), base.lightened(0.05))
	_rect_in_tile(image, tile, Rect2i(0, 27, TILE_SIZE, 5), base.darkened(0.07))
	for line in [Rect2i(4, 6, 10, 1), Rect2i(18, 10, 8, 1), Rect2i(7, 17, 14, 2), Rect2i(23, 22, 6, 1), Rect2i(3, 26, 9, 1)]:
		_rect_in_tile(image, tile, line, wave)
	for point in [Vector2i(15, 7), Vector2i(27, 11), Vector2i(12, 23), Vector2i(25, 26)]:
		image.set_pixel(tile.x * TILE_SIZE + point.x, tile.y * TILE_SIZE + point.y, wave.lightened(0.20))

func _paint_house_detail_pass(image: Image) -> void:
	_rect_in_tile(image, TILE_HOUSE_WALL, Rect2i(3, 7, 10, 9), Color("6f3f33"))
	_rect_in_tile(image, TILE_HOUSE_WALL, Rect2i(5, 9, 6, 5), Color("f0d88a"))
	_rect_in_tile(image, TILE_HOUSE_WALL, Rect2i(19, 8, 8, 7), Color("8f4e3d"))
	_rect_in_tile(image, TILE_HOUSE_WALL, Rect2i(0, 27, TILE_SIZE, 3), Color("7a4935"))
	for y in [5, 11, 17]:
		_rect_in_tile(image, TILE_HOUSE_ROOF, Rect2i(1, y, 30, 2), Color("8c4a39"))
	_rect_in_tile(image, TILE_HOUSE_ROOF, Rect2i(22, 4, 5, 12), Color("4f3028"))
	_rect_in_tile(image, TILE_HOUSE_ROOF, Rect2i(21, 2, 7, 3), Color("8b7b67"))
	_rect_in_tile(image, TILE_HOUSE_DOOR, Rect2i(10, 10, 12, 19), Color("704832"))
	_rect_in_tile(image, TILE_HOUSE_DOOR, Rect2i(19, 18, 3, 3), Color("d8b15f"))
	_rect_in_tile(image, TILE_HOUSE_DOOR, Rect2i(5, 29, 22, 3), Color("7c5a36"))

func _paint_shop_detail_pass(image: Image) -> void:
	_rect_in_tile(image, TILE_SEED_SHOP, Rect2i(3, 8, 26, 4), Color("8f4e3d"))
	_rect_in_tile(image, TILE_SEED_SHOP, Rect2i(7, 14, 7, 6), Color("7fbf8a"))
	_rect_in_tile(image, TILE_SEED_SHOP, Rect2i(17, 14, 8, 5), Color("f1d86a"))
	_rect_in_tile(image, TILE_SEED_SHOP, Rect2i(11, 22, 4, 3), Color("5d361c"))
	_rect_in_tile(image, TILE_SEED_SHOP, Rect2i(20, 22, 4, 3), Color("5d361c"))

func _paint_greenhouse_detail_pass(image: Image) -> void:
	_line_in_tile(image, TILE_GREENHOUSE_GLASS, Vector2i(6, 8), Vector2i(26, 26), Color(1.0, 1.0, 1.0, 0.55), 1)
	_line_in_tile(image, TILE_GREENHOUSE_GLASS, Vector2i(25, 8), Vector2i(8, 26), Color(0.38, 0.68, 0.66, 0.68), 1)
	_rect_in_tile(image, TILE_GREENHOUSE_DOOR, Rect2i(8, 26, 16, 2), Color("7fbf8a"))
	_circle_in_tile(image, TILE_GREENHOUSE_DECOR, Vector2i(25, 11), 3, Color("f8b8d4"))

func _paint_farm_variant_tiles(image: Image) -> void:
	_paint_farm_soil_tile(image, TILE_SOIL_LIGHT, Color("a06d40"), Color("835331"))
	_paint_farm_soil_tile(image, TILE_SOIL_DARK_VARIANT, Color("74492d"), Color("5d3924"))
	_paint_farm_soil_tile(image, TILE_SOIL_SCUFFED, Color("8d5d38"), Color("724729"))
	for patch in [Rect2i(4, 8, 8, 4), Rect2i(18, 14, 9, 3), Rect2i(9, 24, 14, 2)]:
		_rect_in_tile(image, TILE_SOIL_SCUFFED, patch, Color("b37a46"))
	for blade in [Vector2i(5, 27), Vector2i(23, 6), Vector2i(27, 25)]:
		_line_in_tile(image, TILE_SOIL_SCUFFED, blade, blade + Vector2i(2, -5), Color("568c46"), 1)
	_paint_farm_soil_tile(image, TILE_TILLED_VARIANT, Color("654026"), Color("c08a50"))
	_paint_farm_soil_tile(image, TILE_WATERED_VARIANT, Color("3e3029"), Color("736052"))

func _paint_fertilized_soil_tile(image: Image, tile: Vector2i, is_quality := false) -> void:
	_fill_tile(image, tile, Color("56341f") if is_quality else Color("5f3b24"))
	_draw_tile_lines(image, tile, Color("d9b35f") if is_quality else Color("9ec46a"))
	var dot_color := Color("f1d86a") if is_quality else Color("9ed56b")
	for point in [Vector2i(8, 10), Vector2i(20, 9), Vector2i(13, 20), Vector2i(25, 22)]:
		_circle_in_tile(image, tile, point, 2, dot_color)

func _paint_crafted_wood_fence_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(6, 9, 5, 19), Color("5e3c24"))
	_rect_in_tile(image, tile, Rect2i(21, 9, 5, 19), Color("5e3c24"))
	_rect_in_tile(image, tile, Rect2i(4, 14, 24, 5), Color("9a6338"))
	_rect_in_tile(image, tile, Rect2i(4, 22, 24, 4), Color("7d4e2d"))
	_rect_in_tile(image, tile, Rect2i(7, 7, 3, 3), Color("c58a55"))
	_rect_in_tile(image, tile, Rect2i(22, 7, 3, 3), Color("c58a55"))

func _paint_crafted_stone_path_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	var stones := [
		Rect2i(4, 10, 9, 7),
		Rect2i(14, 7, 10, 8),
		Rect2i(22, 16, 7, 8),
		Rect2i(8, 19, 11, 7),
	]
	for rect in stones:
		_rect_in_tile(image, tile, rect, Color("8e8a7d"))
		_rect_in_tile(image, tile, Rect2i(rect.position + Vector2i(1, 1), rect.size - Vector2i(2, 2)), Color("b9b39e"))

func _paint_crafted_simple_chest_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 10, 22, 16), Color("4a2b18"))
	_rect_in_tile(image, tile, Rect2i(7, 8, 18, 18), Color("9b6232"))
	_rect_in_tile(image, tile, Rect2i(7, 13, 18, 3), Color("c08445"))
	_rect_in_tile(image, tile, Rect2i(14, 13, 4, 6), Color("d7b15b"))
	_rect_in_tile(image, tile, Rect2i(8, 24, 16, 2), Color("5b331b"))

func _paint_crafted_fiber_decor_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(14, 14, 4, 13), Color("6f4a2f"))
	_circle_in_tile(image, tile, Vector2i(16, 11), 6, Color("6fb05a"))
	_circle_in_tile(image, tile, Vector2i(10, 17), 5, Color("82c96b"))
	_circle_in_tile(image, tile, Vector2i(22, 17), 5, Color("5b9f4a"))
	_rect_in_tile(image, tile, Rect2i(9, 26, 14, 2), Color("3f6f34"))

func _paint_crab_pot_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	# 蟹笼是放在水中的被动捕鱼点，图块强调木框和蓝色浮标，避免和箱子混淆。
	_rect_in_tile(image, tile, Rect2i(4, 11, 24, 15), Color("4a2d1f"))
	_rect_in_tile(image, tile, Rect2i(6, 8, 20, 18), Color("9a6338"))
	_rect_in_tile(image, tile, Rect2i(8, 11, 16, 12), Color("5f3b24"))
	for x in [10, 16, 22]:
		_line_in_tile(image, tile, Vector2i(x, 8), Vector2i(x, 26), Color("d0a15c"), 2)
	for y in [13, 20]:
		_line_in_tile(image, tile, Vector2i(6, y), Vector2i(26, y), Color("d0a15c"), 2)
	_circle_in_tile(image, tile, Vector2i(16, 5), 4, Color("6fb5ff"))
	_rect_in_tile(image, tile, Rect2i(14, 3, 4, 4), Color("ffffff"))
	_rect_in_tile(image, tile, Rect2i(7, 26, 18, 2), Color("2d1c14"))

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

func _paint_bulletin_board_tile(image: Image, tile: Vector2i, is_completed := false) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(6, 8, 20, 15), Color("7a4a27"))
	_rect_in_tile(image, tile, Rect2i(8, 10, 16, 11), Color("c99b58"))
	_rect_in_tile(image, tile, Rect2i(10, 12, 5, 7), Color("f0e1ad"))
	_rect_in_tile(image, tile, Rect2i(17, 12, 5, 7), Color("e8d28b"))
	if is_completed:
		_line_in_tile(image, tile, Vector2i(11, 16), Vector2i(15, 20), Color("74d680"), 3)
		_line_in_tile(image, tile, Vector2i(15, 20), Vector2i(23, 11), Color("74d680"), 3)
	_rect_in_tile(image, tile, Rect2i(13, 23, 6, 8), Color("5d361c"))

func _paint_mine_supply_crate_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 13, 24, 14), Color("4a2d1f"))
	_rect_in_tile(image, tile, Rect2i(6, 9, 20, 18), Color("9a6338"))
	_rect_in_tile(image, tile, Rect2i(6, 13, 20, 3), Color("c68a4b"))
	_rect_in_tile(image, tile, Rect2i(9, 9, 3, 18), Color("5b3925"))
	_rect_in_tile(image, tile, Rect2i(20, 9, 3, 18), Color("5b3925"))
	_rect_in_tile(image, tile, Rect2i(13, 15, 6, 7), Color("d7b15b"))
	_rect_in_tile(image, tile, Rect2i(14, 16, 4, 5), Color("7c5a36"))
	_circle_in_tile(image, tile, Vector2i(24, 8), 4, Color("e35b45"))
	_rect_in_tile(image, tile, Rect2i(23, 5, 2, 6), Color("f1d86a"))
	_rect_in_tile(image, tile, Rect2i(21, 7, 6, 2), Color("f1d86a"))
	_rect_in_tile(image, tile, Rect2i(7, 26, 18, 2), Color("2d1c14"))

func _paint_mine_worker_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(10, 8, 12, 4), Color("d8b15f"))
	_rect_in_tile(image, tile, Rect2i(8, 12, 16, 4), Color("a8742d"))
	_rect_in_tile(image, tile, Rect2i(11, 15, 10, 7), Color("d7a279"))
	_rect_in_tile(image, tile, Rect2i(13, 18, 2, 2), Color("2d1f18"))
	_rect_in_tile(image, tile, Rect2i(18, 18, 2, 2), Color("2d1f18"))
	_rect_in_tile(image, tile, Rect2i(12, 22, 9, 2), Color("7b3f2a"))
	_rect_in_tile(image, tile, Rect2i(10, 24, 12, 6), Color("4d6f86"))
	_rect_in_tile(image, tile, Rect2i(8, 25, 4, 5), Color("d7a279"))
	_rect_in_tile(image, tile, Rect2i(21, 25, 4, 5), Color("d7a279"))
	_rect_in_tile(image, tile, Rect2i(10, 30, 5, 2), Color("322319"))
	_rect_in_tile(image, tile, Rect2i(18, 30, 5, 2), Color("322319"))
	_line_in_tile(image, tile, Vector2i(23, 24), Vector2i(29, 15), Color("6f5637"), 2)
	_rect_in_tile(image, tile, Rect2i(27, 12, 3, 5), Color("b8b2a3"))

func _paint_coop_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 12, 22, 15), Color("8c5a32"))
	_rect_in_tile(image, tile, Rect2i(3, 9, 26, 6), Color("b65a3a"))
	_rect_in_tile(image, tile, Rect2i(11, 17, 10, 10), Color("4a2b1b"))
	_rect_in_tile(image, tile, Rect2i(7, 18, 3, 3), Color("f0d97a"))
	_rect_in_tile(image, tile, Rect2i(22, 18, 3, 3), Color("f0d97a"))
	_circle_in_tile(image, tile, Vector2i(24, 25), 3, Color("f3e6c4"))

func _paint_barn_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	# 牛棚使用更宽的屋顶、草料窗和大门，和鸡舍一眼区分开。
	_rect_in_tile(image, tile, Rect2i(3, 11, 26, 17), Color("7b4c2a"))
	_rect_in_tile(image, tile, Rect2i(1, 7, 30, 7), Color("8f3f32"))
	_rect_in_tile(image, tile, Rect2i(5, 14, 22, 3), Color("b67a42"))
	_rect_in_tile(image, tile, Rect2i(10, 17, 12, 11), Color("3d291d"))
	_rect_in_tile(image, tile, Rect2i(12, 19, 8, 9), Color("5a3824"))
	_rect_in_tile(image, tile, Rect2i(6, 18, 4, 4), Color("d8b15f"))
	_rect_in_tile(image, tile, Rect2i(22, 18, 4, 4), Color("d8b15f"))
	_line_in_tile(image, tile, Vector2i(11, 18), Vector2i(21, 28), Color("8f6a45"), 2)
	_line_in_tile(image, tile, Vector2i(21, 18), Vector2i(11, 28), Color("8f6a45"), 2)

func _paint_fishing_sign_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(14, 18, 4, 10), Color("5a3a22"))
	_rect_in_tile(image, tile, Rect2i(5, 7, 22, 13), Color("ead28a"))
	_rect_in_tile(image, tile, Rect2i(7, 9, 18, 9), Color("5f8fb5"))
	_rect_in_tile(image, tile, Rect2i(10, 12, 8, 3), Color("f6f0c4"))
	_rect_in_tile(image, tile, Rect2i(18, 10, 3, 3), Color("f6f0c4"))
	_rect_in_tile(image, tile, Rect2i(20, 13, 2, 2), Color("f6f0c4"))

func _paint_greenhouse_marker_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(14, 19, 4, 10), Color("5a3a22"))
	_rect_in_tile(image, tile, Rect2i(5, 7, 22, 14), Color("d7b15b"))
	_rect_in_tile(image, tile, Rect2i(7, 9, 18, 10), Color("7fbf8a"))
	_line_in_tile(image, tile, Vector2i(8, 18), Vector2i(24, 10), Color("e8f5d8"), 2)
	_rect_in_tile(image, tile, Rect2i(11, 12, 10, 5), Color("3f7c34"))
	_circle_in_tile(image, tile, Vector2i(22, 9), 3, Color("f1d86a"))

func _paint_greenhouse_glass_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(2, 6, 28, 22), Color(0.55, 0.86, 0.84, 0.62))
	_rect_in_tile(image, tile, Rect2i(2, 6, 28, 3), Color("d8f6ef"))
	_rect_in_tile(image, tile, Rect2i(2, 25, 28, 3), Color("7fbf8a"))
	_line_in_tile(image, tile, Vector2i(6, 25), Vector2i(24, 7), Color("f5fff8"), 2)
	_line_in_tile(image, tile, Vector2i(16, 7), Vector2i(16, 27), Color(0.38, 0.68, 0.66, 0.9), 1)

func _paint_greenhouse_door_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(6, 5, 20, 25), Color(0.45, 0.78, 0.74, 0.72))
	_rect_in_tile(image, tile, Rect2i(8, 8, 16, 20), Color("d8f6ef"))
	_rect_in_tile(image, tile, Rect2i(14, 8, 2, 20), Color("5a8d86"))
	_rect_in_tile(image, tile, Rect2i(17, 18, 3, 3), Color("d7b15b"))
	_rect_in_tile(image, tile, Rect2i(4, 28, 24, 3), Color("5a3a22"))

func _paint_greenhouse_sprinkler_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_circle_in_tile(image, tile, Vector2i(16, 16), 5, Color("b8b2a3"))
	_rect_in_tile(image, tile, Rect2i(14, 16, 4, 11), Color("6e7f83"))
	for end_point in [Vector2i(7, 9), Vector2i(25, 9), Vector2i(6, 22), Vector2i(26, 22)]:
		_line_in_tile(image, tile, Vector2i(16, 16), end_point, Color(0.55, 0.86, 1.0, 0.72), 2)
	_circle_in_tile(image, tile, Vector2i(16, 16), 2, Color("f5fff8"))

func _paint_greenhouse_decor_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 21, 22, 5), Color("6f4a2f"))
	_rect_in_tile(image, tile, Rect2i(8, 14, 16, 8), Color("9b6232"))
	_circle_in_tile(image, tile, Vector2i(11, 13), 4, Color("86cc6b"))
	_circle_in_tile(image, tile, Vector2i(17, 11), 5, Color("7fbf8a"))
	_circle_in_tile(image, tile, Vector2i(22, 14), 4, Color("f1d86a"))
	_rect_in_tile(image, tile, Rect2i(10, 17, 14, 3), Color("3f7c34"))

func _paint_wild_flower_patch_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	for blade in [Vector2i(8, 26), Vector2i(14, 24), Vector2i(20, 26), Vector2i(25, 23)]:
		_line_in_tile(image, tile, blade, blade + Vector2i(0, -8), Color("4f8a43"), 2)
	for point in [Vector2i(8, 16), Vector2i(14, 14), Vector2i(20, 16), Vector2i(25, 13)]:
		_circle_in_tile(image, tile, point, 2, Color("f7b6d2"))
		_circle_in_tile(image, tile, point + Vector2i(1, 1), 1, Color("fff0a8"))
	_rect_in_tile(image, tile, Rect2i(5, 27, 23, 2), Color("3f7c34"))

func _paint_pond_stone_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(5, 18, 21, 8), Color("6f7a7a"))
	_rect_in_tile(image, tile, Rect2i(8, 14, 15, 7), Color("9ca8a6"))
	_rect_in_tile(image, tile, Rect2i(11, 12, 8, 4), Color("c0c8c2"))
	_circle_in_tile(image, tile, Vector2i(24, 24), 3, Color("5f9f4f"))
	_line_in_tile(image, tile, Vector2i(7, 27), Vector2i(25, 27), Color("4e9ad0"), 2)

func _paint_crop_tile(image: Image, tile: Vector2i, growth_stage: int, crop_id := "turnip") -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	var height := 8 + growth_stage * 3
	_rect_in_tile(image, tile, Rect2i(15, 18 - height, 3, height + 6), Color("3f7f38"))
	_circle_in_tile(image, tile, Vector2i(11, 14 - growth_stage), 4 + growth_stage, Color("77c65d"))
	_circle_in_tile(image, tile, Vector2i(21, 12 - growth_stage), 4 + growth_stage, Color("6abf59"))
	if growth_stage >= MAX_GROWTH_STAGE:
		match crop_id:
			"potato":
				_circle_in_tile(image, tile, Vector2i(12, 21), 5, Color("b98b53"))
				_circle_in_tile(image, tile, Vector2i(20, 20), 5, Color("d0a96a"))
				_rect_in_tile(image, tile, Rect2i(9, 24, 15, 2), Color("7c5a36"))
			"strawberry":
				for berry_center in [Vector2i(10, 16), Vector2i(17, 13), Vector2i(23, 17)]:
					_circle_in_tile(image, tile, berry_center, 3, Color("d94f5f"))
					_rect_in_tile(image, tile, Rect2i(berry_center + Vector2i(-1, -4), Vector2i(2, 2)), Color("f1d86a"))
			"starfruit":
				for point in [Vector2i(16, 9), Vector2i(19, 15), Vector2i(25, 16), Vector2i(20, 20), Vector2i(22, 27), Vector2i(16, 23), Vector2i(10, 27), Vector2i(12, 20), Vector2i(7, 16), Vector2i(13, 15)]:
					_circle_in_tile(image, tile, point, 3, Color("f3d04f"))
				_circle_in_tile(image, tile, Vector2i(16, 18), 5, Color("fff08a"))
			_:
				_circle_in_tile(image, tile, Vector2i(16, 18), 6, Color("d986df"))
				_circle_in_tile(image, tile, Vector2i(16, 21), 4, Color("f3eef4"))

func _paint_withered_crop_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(15, 12, 3, 16), Color("5b4630"))
	_line_in_tile(image, tile, Vector2i(16, 21), Vector2i(7, 14), Color("6f5637"), 3)
	_line_in_tile(image, tile, Vector2i(16, 20), Vector2i(25, 13), Color("7a603d"), 3)
	_line_in_tile(image, tile, Vector2i(16, 16), Vector2i(10, 8), Color("8a714a"), 2)
	_line_in_tile(image, tile, Vector2i(16, 16), Vector2i(22, 8), Color("8a714a"), 2)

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

func _line_in_tile(image: Image, tile: Vector2i, from_point: Vector2i, to_point: Vector2i, color: Color, width := 1) -> void:
	var origin := tile * TILE_SIZE
	var from := origin + from_point
	var to := origin + to_point
	var steps := maxi(absi(to.x - from.x), absi(to.y - from.y))
	for index in range(steps + 1):
		var t := float(index) / float(maxi(steps, 1))
		var point := Vector2i(roundi(lerpf(from.x, to.x, t)), roundi(lerpf(from.y, to.y, t)))
		image.fill_rect(Rect2i(point - Vector2i(width / 2, width / 2), Vector2i(width, width)), color)

func _draw_tile_lines(image: Image, tile: Vector2i, color: Color) -> void:
	for y in [8, 16, 24]:
		_rect_in_tile(image, tile, Rect2i(4, y, 24, 1), color)

func _draw_tile_dots(image: Image, tile: Vector2i, color: Color, step: int) -> void:
	for y in range(4, TILE_SIZE, step):
		for x in range((y / step) % step, TILE_SIZE, step * 2):
			image.set_pixel(tile.x * TILE_SIZE + x, tile.y * TILE_SIZE + y, color)

func _cells_to_save_array(cells: Array) -> Array:
	var result: Array = []
	for cell: Vector2i in cells:
		result.append({
			"x": cell.x,
			"y": cell.y,
		})
	return result

func _cell_from_save(data: Variant) -> Vector2i:
	var cell_data: Dictionary = data
	return Vector2i(int(cell_data.get("x", 0)), int(cell_data.get("y", 0)))

func _reset_resource_points() -> void:
	resource_points.clear()
	for point: Dictionary in DEFAULT_RESOURCE_POINTS:
		var cell: Vector2i = point.get("cell", Vector2i.ZERO)
		resource_points[cell] = str(point.get("type", "weed"))
