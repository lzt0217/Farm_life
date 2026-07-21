class_name TownMap
extends Node2D

class CrabPotStatusOverlay extends Node2D:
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

class CommunityHallOverlay extends Node2D:
	var completed_ids := {}
	var tile_size := 32
	var hall_rect := Rect2i(0, 0, 1, 1)
	var door_cell := Vector2i.ZERO
	var pulse_time := 0.0

	func _process(delta: float) -> void:
		if not visible:
			return
		pulse_time = fmod(pulse_time + delta, TAU)
		queue_redraw()

	func set_progress(next_completed_ids: Dictionary, next_tile_size: int, next_hall_rect: Rect2i, next_door_cell: Vector2i) -> void:
		completed_ids = next_completed_ids.duplicate(true)
		tile_size = next_tile_size
		hall_rect = next_hall_rect
		door_cell = next_door_cell
		visible = true
		queue_redraw()

	func _draw() -> void:
		var completed_count := completed_ids.size()
		var origin := Vector2(hall_rect.position) * tile_size
		var size := Vector2(hall_rect.size) * tile_size
		var pulse := 0.5 + 0.5 * sin(pulse_time * 2.2)
		if completed_count > 0:
			draw_rect(Rect2(origin + Vector2(5, -tile_size + 7), Vector2(size.x - 10, 4)), Color(1.0, 0.82, 0.34, 0.16 + 0.12 * pulse))
			draw_circle(Vector2(door_cell) * tile_size + Vector2(tile_size * 0.5, tile_size * 0.35), 9.0 + pulse * 2.0, Color(1.0, 0.84, 0.38, 0.20 + completed_count * 0.025))
		var bundle_order := ["agriculture", "minerals", "fish", "animals", "cooking", "social"]
		for index in range(bundle_order.size()):
			var bundle_id := str(bundle_order[index])
			var is_lit := bool(completed_ids.get(bundle_id, false))
			var marker_pos := origin + Vector2(12 + index * 20, size.y + 6)
			var color := _bundle_color(bundle_id)
			color.a = 0.88 if is_lit else 0.30
			draw_circle(marker_pos, 4.0 if is_lit else 3.0, color)
			if is_lit:
				draw_arc(marker_pos, 7.0 + pulse * 2.0, 0.0, TAU, 18, Color(color.r, color.g, color.b, 0.22), 1.2, true)
		if completed_count >= bundle_order.size():
			for index in range(4):
				var sparkle := origin + Vector2(12 + index * 38, -18 + sin(pulse_time * 3.0 + index) * 2.0)
				draw_line(sparkle + Vector2(-3, 0), sparkle + Vector2(3, 0), Color(1.0, 0.88, 0.42, 0.78), 1.2)
				draw_line(sparkle + Vector2(0, -3), sparkle + Vector2(0, 3), Color(1.0, 0.88, 0.42, 0.78), 1.2)

	func _bundle_color(bundle_id: String) -> Color:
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

class FestivalVisualOverlay extends Node2D:
	var season_index := 0
	var active := false
	var claimed := false
	var tile_size := 32
	var pulse_time := 0.0

	func _process(delta: float) -> void:
		if not visible:
			return
		pulse_time = fmod(pulse_time + delta, TAU)
		queue_redraw()

	func set_festival(next_season_index: int, next_active: bool, next_claimed: bool, next_tile_size: int) -> void:
		season_index = clampi(next_season_index, 0, 3)
		active = next_active
		claimed = next_claimed
		tile_size = next_tile_size
		visible = active
		queue_redraw()

	func _draw() -> void:
		if not active:
			return
		_draw_entry_arch()
		_draw_banner_line()
		_draw_main_stall(Vector2i(13, 10))
		_draw_activity_table(Vector2i(18, 10))
		_draw_season_props()

	func _draw_entry_arch() -> void:
		var left := Vector2(12 * tile_size + 8, 13 * tile_size)
		var right := Vector2(21 * tile_size + 24, 13 * tile_size)
		var colors := _festival_colors()
		draw_rect(Rect2(left, Vector2(6, 54)), Color("6f472d"))
		draw_rect(Rect2(right, Vector2(6, 54)), Color("6f472d"))
		draw_line(left + Vector2(3, 0), right + Vector2(3, 0), Color("6f472d"), 5.0)
		for index in range(7):
			var point := left.lerp(right, float(index) / 6.0) + Vector2(3, 0)
			draw_circle(point, 5.0, colors[index % colors.size()])

	func _draw_banner_line() -> void:
		var left := Vector2(12 * tile_size + 8, 8 * tile_size + 4)
		var right := Vector2(21 * tile_size - 8, 8 * tile_size + 4)
		draw_line(left, right, Color("6b4932"), 2.0)
		var colors := _festival_colors()
		for index in range(9):
			var point := left.lerp(right, float(index) / 8.0)
			var bob := sin(pulse_time * 1.5 + index * 0.7) * 1.5
			var flag := PackedVector2Array([point + Vector2(-5, bob), point + Vector2(5, bob), point + Vector2(0, 8 + bob)])
			draw_polygon(flag, PackedColorArray([colors[index % colors.size()]]))

	func _draw_main_stall(cell: Vector2i) -> void:
		var origin := Vector2(cell) * tile_size
		var colors := _festival_colors()
		draw_rect(Rect2(origin + Vector2(2, 20), Vector2(92, 36)), Color("6f472d"))
		draw_rect(Rect2(origin, Vector2(96, 18)), colors[0])
		for index in range(6):
			draw_rect(Rect2(origin + Vector2(index * 16, 2), Vector2(16, 14)), colors[index % colors.size()])
		draw_rect(Rect2(origin + Vector2(8, 29), Vector2(80, 7)), Color("d9b878"))
		if claimed:
			draw_circle(origin + Vector2(48, 31), 7.0, Color("f1d86a"))
			draw_line(origin + Vector2(44, 31), origin + Vector2(47, 35), Color("4a3428"), 2.0)
			draw_line(origin + Vector2(47, 35), origin + Vector2(53, 27), Color("4a3428"), 2.0)

	func _draw_activity_table(cell: Vector2i) -> void:
		var origin := Vector2(cell) * tile_size
		draw_rect(Rect2(origin + Vector2(5, 26), Vector2(58, 8)), Color("6f472d"))
		draw_rect(Rect2(origin + Vector2(9, 34), Vector2(5, 20)), Color("4a3428"))
		draw_rect(Rect2(origin + Vector2(53, 34), Vector2(5, 20)), Color("4a3428"))
		var accent := _festival_colors()[1]
		for index in range(3):
			var prop_center := origin + Vector2(18 + index * 15, 22)
			if season_index == 1:
				draw_arc(prop_center, 6.0, 0.0, TAU, 16, accent.lightened(float(index) * 0.08), 2.0)
				draw_line(prop_center + Vector2(0, 6), prop_center + Vector2(0, 14), Color("6f472d"), 2.0)
			elif season_index == 2:
				draw_rect(Rect2(prop_center + Vector2(-6, -4), Vector2(12, 9)), accent.lightened(float(index) * 0.08))
				draw_line(prop_center + Vector2(-5, -5), prop_center + Vector2(5, -5), Color("6f472d"), 2.0)
			elif season_index == 3:
				draw_line(prop_center + Vector2(0, -7), prop_center + Vector2(0, -2), Color("b99a72"), 1.5)
				draw_rect(Rect2(prop_center + Vector2(-5, -2), Vector2(10, 12)), accent.lightened(float(index) * 0.08))
				draw_circle(prop_center + Vector2(0, 4), 3.0, Color(1.0, 0.86, 0.45, 0.65))
			else:
				draw_circle(prop_center, 6.0, accent.lightened(float(index) * 0.08))

	func _draw_season_props() -> void:
		var pulse := 0.5 + 0.5 * sin(pulse_time * 2.4)
		match season_index:
			0:
				for cell in [Vector2i(12, 12), Vector2i(21, 12), Vector2i(17, 9)]:
					var center := Vector2(cell) * tile_size + Vector2(16, 20)
					draw_rect(Rect2(center + Vector2(-8, 3), Vector2(16, 5)), Color("7a4c2a"))
					for offset in [-5, 0, 5]:
						draw_circle(center + Vector2(offset, 0), 3.0, Color("f6a7c5"))
			1:
				for cell in [Vector2i(12, 12), Vector2i(21, 12)]:
					var center := Vector2(cell) * tile_size + Vector2(16, 16)
					draw_line(center + Vector2(0, -16), center + Vector2(0, 12), Color("6f472d"), 2.0)
					draw_circle(center + Vector2(0, -17), 9.0, Color(1.0, 0.72, 0.22, 0.55 + pulse * 0.2))
			2:
				for cell in [Vector2i(12, 12), Vector2i(21, 12), Vector2i(20, 9)]:
					var center := Vector2(cell) * tile_size + Vector2(16, 20)
					draw_circle(center, 9.0, Color("d66a2e"))
					draw_line(center + Vector2(0, -9), center + Vector2(2, -14), Color("49723c"), 2.0)
			_:
				for cell in [Vector2i(12, 12), Vector2i(21, 12), Vector2i(17, 9)]:
					var center := Vector2(cell) * tile_size + Vector2(16, 16)
					draw_line(center + Vector2(0, -12), center + Vector2(0, 10), Color("6f472d"), 2.0)
					draw_circle(center + Vector2(0, -13), 7.0, Color(1.0, 0.82, 0.32, 0.48 + pulse * 0.32))

	func _festival_colors() -> Array[Color]:
		match season_index:
			0:
				return [Color("79b85a"), Color("f3a9c4"), Color("f1d86a")]
			1:
				return [Color("2d9eb3"), Color("f2c14e"), Color("f07745")]
			2:
				return [Color("c85d2d"), Color("e9a13b"), Color("7d8f4e")]
			_:
				return [Color("477a91"), Color("d4e8ef"), Color("e9b84e")]

# 第一版小镇地图只负责空间和视觉：广场、公告牌占位、几栋建筑外观和返回农场入口。
class SeasonVisualOverlay extends Node2D:
	var season_index := 0
	var columns := 32
	var rows := 20
	var tile_size := 32

	func set_season(next_season_index: int, next_columns: int, next_rows: int, next_tile_size: int) -> void:
		season_index = clampi(next_season_index, 0, 3)
		columns = next_columns
		rows = next_rows
		tile_size = next_tile_size
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, Vector2(columns * tile_size, rows * tile_size)), _season_tint())
		_draw_season_content_layers()
		_draw_square_decor()
		for cell in _season_decor_cells():
			_draw_decor_cell(cell)

	func _season_tint() -> Color:
		match season_index:
			0:
				return Color(0.76, 1.0, 0.74, 0.045)
			1:
				return Color(1.0, 0.84, 0.36, 0.050)
			2:
				return Color(1.0, 0.50, 0.20, 0.070)
			_:
				return Color(0.82, 0.93, 1.0, 0.120)

	func _season_decor_cells() -> Array:
		match season_index:
			0:
				return [Vector2i(12, 8), Vector2i(18, 8), Vector2i(10, 11), Vector2i(20, 11), Vector2i(26, 8)]
			1:
				return [Vector2i(8, 6), Vector2i(12, 9), Vector2i(18, 9), Vector2i(27, 11), Vector2i(9, 15)]
			2:
				return [Vector2i(12, 8), Vector2i(18, 8), Vector2i(13, 11), Vector2i(20, 10), Vector2i(25, 15)]
			_:
				return [Vector2i(13, 8), Vector2i(17, 8), Vector2i(12, 11), Vector2i(19, 11), Vector2i(24, 7), Vector2i(9, 15)]

	func _draw_square_decor() -> void:
		var y := 9 * tile_size + 6
		var start_x := 12 * tile_size + 6
		for index in range(7):
			var pos := Vector2(start_x + index * 24, y + sin(float(index)) * 2.0)
			match season_index:
				0:
					draw_circle(pos, 2.3, Color("f7b6d2"))
				1:
					draw_rect(Rect2(pos - Vector2(4, 2), Vector2(8, 4)), Color(1.0, 0.78, 0.24, 0.55))
				2:
					draw_circle(pos, 2.7, Color(0.95, 0.48, 0.18, 0.65))
				_:
					draw_circle(pos, 2.5, Color(0.92, 0.97, 1.0, 0.72))

	func _draw_decor_cell(cell: Vector2i) -> void:
		var origin := Vector2(cell * tile_size)
		match season_index:
			0:
				draw_circle(origin + Vector2(12, 12), 2.0, Color("f8c2dc"))
				draw_circle(origin + Vector2(18, 16), 2.1, Color("fff0a8"))
			1:
				draw_circle(origin + Vector2(11, 13), 2.0, Color(1.0, 0.88, 0.24, 0.62))
				draw_circle(origin + Vector2(21, 20), 1.8, Color(1.0, 0.72, 0.20, 0.48))
			2:
				draw_circle(origin + Vector2(10, 11), 2.8, Color(0.86, 0.30, 0.14, 0.68))
				draw_circle(origin + Vector2(20, 18), 2.2, Color(0.98, 0.62, 0.22, 0.60))
			_:
				draw_circle(origin + Vector2(10, 11), 2.1, Color(1.0, 1.0, 1.0, 0.72))
				draw_circle(origin + Vector2(18, 17), 2.5, Color(0.88, 0.96, 1.0, 0.64))

	func _draw_season_content_layers() -> void:
		match season_index:
			0:
				_draw_spring_planters()
			1:
				_draw_summer_square_light()
			2:
				_draw_fall_square_leaves()
			_:
				_draw_winter_square_edges()

	func _draw_spring_planters() -> void:
		for cell in [Vector2i(12, 7), Vector2i(18, 7), Vector2i(12, 12), Vector2i(20, 12)]:
			var origin := Vector2(cell * tile_size)
			draw_rect(Rect2(origin + Vector2(7, 21), Vector2(18, 4)), Color("7a4c2a", 0.55))
			for offset in [Vector2(9, 18), Vector2(15, 16), Vector2(22, 18)]:
				draw_circle(origin + offset, 2.0, Color("f8b8d4", 0.78))
				draw_circle(origin + offset + Vector2(1, 0), 1.0, Color("fff0a8", 0.70))

	func _draw_summer_square_light() -> void:
		for cell in [Vector2i(10, 8), Vector2i(17, 9), Vector2i(25, 11)]:
			var origin := Vector2(cell * tile_size)
			_draw_butterfly(origin + Vector2(16, 13), Color("fff06a", 0.64))
		for cell in [Vector2i(13, 9), Vector2i(16, 9), Vector2i(19, 9)]:
			var origin := Vector2(cell * tile_size)
			draw_line(origin + Vector2(3, 9), origin + Vector2(28, 8), Color(1.0, 0.92, 0.50, 0.20), 1.5)

	func _draw_fall_square_leaves() -> void:
		for cell in [Vector2i(11, 8), Vector2i(18, 8), Vector2i(13, 12), Vector2i(21, 11), Vector2i(25, 15)]:
			var origin := Vector2(cell * tile_size)
			draw_circle(origin + Vector2(10, 15), 2.8, Color("c9823a", 0.66))
			draw_circle(origin + Vector2(17, 20), 2.3, Color("b8612c", 0.58))
			draw_line(origin + Vector2(20, 13), origin + Vector2(26, 16), Color("d68a2d", 0.56), 1.8)

	func _draw_winter_square_edges() -> void:
		for cell in [Vector2i(12, 8), Vector2i(18, 8), Vector2i(12, 12), Vector2i(20, 12), Vector2i(24, 7)]:
			var origin := Vector2(cell * tile_size)
			draw_line(origin + Vector2(5, 8), origin + Vector2(26, 9), Color(0.92, 0.98, 1.0, 0.46), 2.0)
			draw_circle(origin + Vector2(12, 18), 2.4, Color(1.0, 1.0, 1.0, 0.62))
		for cell in [Vector2i(14, 9), Vector2i(18, 9)]:
			var origin := Vector2(cell * tile_size)
			draw_circle(origin + Vector2(16, 13), 4.0, Color("fff0a8", 0.18))

	func _draw_butterfly(center: Vector2, color: Color) -> void:
		draw_circle(center + Vector2(-3, -1), 2.4, color)
		draw_circle(center + Vector2(3, -1), 2.4, color)
		draw_line(center + Vector2(0, -3), center + Vector2(0, 4), Color(0.30, 0.24, 0.15, color.a), 1.0)

class TownBuildingFacadeOverlay extends Node2D:
	var tile_size := 32
	var hall_completed_count := 0
	var phase_two_rare_fish_records := false

	func set_state(next_tile_size: int, next_hall_completed_count: int, next_phase_two_rare_fish_records: bool) -> void:
		tile_size = next_tile_size
		hall_completed_count = clampi(next_hall_completed_count, 0, 6)
		phase_two_rare_fish_records = next_phase_two_rare_fish_records
		queue_redraw()

	func _draw() -> void:
		_draw_hall(Rect2i(13, 3, 5, 4))
		_draw_shop(Rect2i(20, 3, 5, 4), Color("7fbf8a"), "seed_shop")
		_draw_shop(Rect2i(7, 11, 5, 4), Color("d98bd8"), "clinic")
		_draw_shop(Rect2i(22, 12, 5, 4), Color("f0d879"), "home")
		_draw_tackle_stall(Vector2i(9, 7))

	func _rect(rect: Rect2i) -> Rect2:
		return Rect2(Vector2(rect.position * tile_size), Vector2(rect.size * tile_size))

	func _draw_hall(rect_i: Rect2i) -> void:
		var rect := _rect(rect_i).grow_individual(8, 20, 8, 0)
		_draw_ground_wear(rect, 18.0)
		_draw_shadow(rect)
		var roof := PackedVector2Array([
			rect.position + Vector2(0, 58),
			rect.position + Vector2(rect.size.x * 0.5, 4),
			rect.position + Vector2(rect.size.x, 58),
			rect.position + Vector2(rect.size.x - 14, 78),
			rect.position + Vector2(14, 78),
		])
		draw_polygon(roof, PackedColorArray([Color("6f3c2e")]))
		draw_polyline(roof + PackedVector2Array([roof[0]]), Color("4a2d24"), 2.0, true)
		_draw_hall_cupola(rect.position + Vector2(rect.size.x * 0.5, 2))
		var body := Rect2(rect.position + Vector2(18, 76), Vector2(rect.size.x - 36, rect.size.y - 78))
		_draw_foundation(body, 8.0)
		draw_rect(body, Color("b66a4d"))
		draw_rect(body, Color("6f3f33"), false, 2.0)
		_draw_wall_planks(body, Color("8f4e3d", 0.30))
		_draw_window(body.position + Vector2(20, 20), Color("f0d88a"), Vector2(24, 18))
		_draw_window(body.position + Vector2(body.size.x - 44, 20), Color("f0d88a"), Vector2(24, 18))
		_draw_door(body.position + Vector2(body.size.x * 0.5 - 18, body.size.y - 48), Vector2(36, 48), Color("704832"))
		draw_rect(Rect2(body.position + Vector2(body.size.x * 0.5 - 34, 6), Vector2(68, 13)), Color("d7b15b"))
		_draw_hall_restoration_details(body)
		_draw_front_steps(body.position + Vector2(body.size.x * 0.5 - 30, body.size.y - 6), 60)
		_draw_lamp_post(body.position + Vector2(6, body.size.y - 42))
		_draw_lamp_post(body.position + Vector2(body.size.x - 14, body.size.y - 42))
		_draw_hall_entry_sign(body.position + Vector2(body.size.x * 0.5 - 38, body.size.y - 66))
		_draw_flower_bed(body.position + Vector2(18, body.size.y - 18), 40, Color("f8b8d4"))
		_draw_flower_bed(body.position + Vector2(body.size.x - 58, body.size.y - 18), 40, Color("fff0a8"))
		_draw_notice_crate(body.position + Vector2(body.size.x * 0.5 + 36, body.size.y - 27))
		_draw_restoration_toolrack(body.position + Vector2(9, body.size.y - 28))
		_draw_hall_paver_detail(body.position + Vector2(body.size.x * 0.5 - 55, body.size.y + 12))
		_draw_town_banner_posts(body.position + Vector2(body.size.x * 0.5 - 76, body.size.y - 54), hall_completed_count >= 3)
		_draw_small_stones(body.position + Vector2(body.size.x * 0.5 - 50, body.size.y + 18), 5)

	func _draw_shop(rect_i: Rect2i, awning_color: Color, shop_role: String) -> void:
		var rect := _rect(rect_i)
		_draw_ground_wear(rect, 10.0)
		_draw_shadow(rect)
		_draw_foundation(Rect2(rect.position + Vector2(8, 42), Vector2(rect.size.x - 16, rect.size.y - 44)), 6.0)
		draw_rect(Rect2(rect.position + Vector2(8, 42), Vector2(rect.size.x - 16, rect.size.y - 44)), Color("b66a4d"))
		var roof := PackedVector2Array([
			rect.position + Vector2(2, 42),
			rect.position + Vector2(rect.size.x * 0.5, 10),
			rect.position + Vector2(rect.size.x - 2, 42),
			rect.position + Vector2(rect.size.x - 10, 55),
			rect.position + Vector2(10, 55),
		])
		draw_polygon(roof, PackedColorArray([Color("6f3c2e")]))
		draw_polyline(roof + PackedVector2Array([roof[0]]), Color("4a2d24"), 1.6, true)
		_draw_shop_roof_identity(rect, shop_role, awning_color)
		if shop_role == "home":
			draw_rect(Rect2(rect.position + Vector2(43, 58), Vector2(rect.size.x - 86, 7)), Color("8f6a45"))
			draw_rect(Rect2(rect.position + Vector2(48, 65), Vector2(rect.size.x - 96, 4)), Color("d3b780"))
		else:
			for index in range(4):
				draw_rect(Rect2(rect.position + Vector2(15 + index * 25, 58), Vector2(20, 12)), awning_color if index % 2 == 0 else Color("f6f0c4"))
		_draw_shop_sign(rect.position + Vector2(rect.size.x * 0.5 - 28, 71), awning_color, shop_role)
		_draw_window(rect.position + Vector2(24, 76), Color("f0d88a"))
		_draw_window(rect.position + Vector2(rect.size.x - 48, 76), Color("f0d88a"))
		_draw_door(rect.position + Vector2(rect.size.x * 0.5 - 15, rect.size.y - 45), Vector2(30, 42), Color("704832"))
		_draw_door_mat(rect.position + Vector2(rect.size.x * 0.5 - 20, rect.size.y - 5), 40)
		_draw_planter(rect.position + Vector2(13, rect.size.y - 22), awning_color)
		_draw_planter(rect.position + Vector2(rect.size.x - 31, rect.size.y - 22), Color("fff0a8"))
		_draw_side_barrel(rect.position + Vector2(rect.size.x - 18, rect.size.y - 29))
		if shop_role != "home":
			_draw_shop_side_crates(rect.position + Vector2(8, rect.size.y - 30), awning_color)
		_draw_shop_identity_props(rect.position + Vector2(rect.size.x * 0.5 - 45, rect.size.y - 27), awning_color, shop_role)
		_draw_shop_entry_props(rect, shop_role, awning_color)
		_draw_small_stones(rect.position + Vector2(rect.size.x * 0.5 - 28, rect.size.y + 7), 3)

	func _draw_tackle_stall(cell: Vector2i) -> void:
		var rect := Rect2(Vector2(cell * tile_size), Vector2(tile_size * 3, tile_size * 2))
		_draw_ground_wear(rect, 4.0)
		_draw_shadow(rect)
		draw_rect(Rect2(rect.position + Vector2(7, 27), Vector2(rect.size.x - 14, 34)), Color("7a4c27"))
		draw_rect(Rect2(rect.position + Vector2(4, 12), Vector2(rect.size.x - 8, 18)), Color("2f7f9a"))
		for index in range(4):
			draw_rect(Rect2(rect.position + Vector2(8 + index * 21, 14), Vector2(15, 13)), Color("f6f0c4") if index % 2 == 0 else Color("7fd0d8"))
		draw_rect(Rect2(rect.position + Vector2(14, 40), Vector2(rect.size.x - 28, 6)), Color("d3b780"))
		draw_circle(rect.position + Vector2(rect.size.x - 18, 37), 5.0, Color("7fd0d8"))
		draw_line(rect.position + Vector2(rect.size.x - 16, 27), rect.position + Vector2(rect.size.x - 16, 49), Color("e8d28b"), 2.0)
		_draw_tackle_flag(rect.position + Vector2(10, -1))
		_draw_hook_line(rect.position + Vector2(rect.size.x - 14, 22))
		_draw_fish_basket(rect.position + Vector2(8, 47))
		_draw_bucket(rect.position + Vector2(rect.size.x - 30, 48))
		_draw_rod_rack(rect.position + Vector2(rect.size.x - 42, 20))
		_draw_rope_coil(rect.position + Vector2(rect.size.x - 54, 48))
		_draw_tackle_shop_sign(rect.position + Vector2(24, 31))
		_draw_net_frame(rect.position + Vector2(rect.size.x - 14, 42))
		_draw_bobber_string(rect.position + Vector2(14, 34))
		_draw_drying_net(rect.position + Vector2(rect.size.x - 66, 13))
		if phase_two_rare_fish_records:
			_draw_rare_fish_plaque(rect.position + Vector2(34, 45))

	func _draw_shadow(rect: Rect2) -> void:
		draw_rect(Rect2(rect.position + Vector2(5, rect.size.y - 8), Vector2(rect.size.x - 10, 9)), Color(0.05, 0.04, 0.03, 0.20))

	func _draw_ground_wear(rect: Rect2, padding: float) -> void:
		var wear := Rect2(rect.position + Vector2(padding, rect.size.y - 16), Vector2(rect.size.x - padding * 2.0, 28))
		draw_rect(wear, Color(0.58, 0.43, 0.24, 0.22))
		for index in range(6):
			var x := wear.position.x + 6.0 + fmod(float(index) * 21.0, maxf(wear.size.x - 14.0, 1.0))
			var y := wear.position.y + 6.0 + fmod(float(index) * 9.0, 15.0)
			draw_line(Vector2(x, y), Vector2(x + 12.0, y - 1.0), Color(0.82, 0.66, 0.40, 0.32), 1.0)

	func _draw_foundation(rect: Rect2, height: float) -> void:
		var foundation := Rect2(rect.position + Vector2(6, rect.size.y - height), Vector2(rect.size.x - 12, height + 3.0))
		draw_rect(foundation, Color("707a74"))
		for x in range(0, int(foundation.size.x), 18):
			var start := foundation.position + Vector2(x, 1)
			draw_rect(Rect2(start, Vector2(15, 4)), Color("aab3ad"))
			draw_line(start + Vector2(0, 5), start + Vector2(15, 5), Color("505852"), 1.0)

	func _draw_wall_planks(rect: Rect2, color: Color) -> void:
		for y in range(14, int(rect.size.y) - 18, 18):
			draw_line(rect.position + Vector2(9, y), rect.position + Vector2(rect.size.x - 9, y + 1), color, 1.0)
		for x in range(34, int(rect.size.x) - 24, 44):
			draw_line(rect.position + Vector2(x, 9), rect.position + Vector2(x + 1, rect.size.y - 18), Color("7a4935", 0.16), 1.0)

	func _draw_window(position: Vector2, color: Color, size := Vector2(20, 16)) -> void:
		draw_rect(Rect2(position, size), Color("6f3f33"))
		draw_rect(Rect2(position + Vector2(3, 3), size - Vector2(6, 6)), color)
		draw_line(position + Vector2(size.x * 0.5, 2), position + Vector2(size.x * 0.5, size.y - 2), Color("6f3f33"), 1.0)

	func _draw_door(position: Vector2, size: Vector2, color: Color) -> void:
		draw_rect(Rect2(position, size), Color("3d291d"))
		draw_rect(Rect2(position + Vector2(3, 3), size - Vector2(6, 3)), color)
		draw_circle(position + Vector2(size.x - 8, size.y * 0.55), 2.0, Color("d8b15f"))

	func _draw_hall_restoration_details(body: Rect2) -> void:
		if hall_completed_count <= 0:
			_draw_crack(body.position + Vector2(20, 13))
			_draw_crack(body.position + Vector2(body.size.x - 36, 46))
			_draw_boarded_window(body.position + Vector2(18, 22))
			_draw_boarded_window(body.position + Vector2(body.size.x - 46, 22))
			draw_rect(Rect2(body.position + Vector2(body.size.x * 0.5 + 24, body.size.y - 41), Vector2(18, 4)), Color("5a3a22"))
			return
		if hall_completed_count >= 2:
			draw_rect(Rect2(body.position + Vector2(body.size.x * 0.5 - 42, 4), Vector2(84, 18)), Color("8f6a45"))
			draw_rect(Rect2(body.position + Vector2(body.size.x * 0.5 - 37, 7), Vector2(74, 12)), Color("d7b15b"))
			for x in [-26, -9, 9, 26]:
				draw_circle(body.position + Vector2(body.size.x * 0.5 + x, 13), 2.0, Color("f1d86a"))
		if hall_completed_count >= 4:
			_draw_banner(body.position + Vector2(10, 8), Color("8ed06c"))
			_draw_banner(body.position + Vector2(body.size.x - 24, 8), Color("68c7df"))
		if hall_completed_count >= 6:
			for index in range(5):
				var sparkle := body.position + Vector2(22 + index * 24, body.size.y - 18 + sin(float(index)) * 2.0)
				draw_line(sparkle + Vector2(-3, 0), sparkle + Vector2(3, 0), Color("f1d86a"), 1.2)
				draw_line(sparkle + Vector2(0, -3), sparkle + Vector2(0, 3), Color("f1d86a"), 1.2)

	func _draw_crack(position: Vector2) -> void:
		draw_line(position, position + Vector2(7, 9), Color("4a2d24"), 1.3)
		draw_line(position + Vector2(7, 9), position + Vector2(3, 18), Color("4a2d24"), 1.3)
		draw_line(position + Vector2(7, 9), position + Vector2(13, 14), Color("4a2d24"), 1.0)

	func _draw_boarded_window(position: Vector2) -> void:
		draw_rect(Rect2(position, Vector2(28, 18)), Color(0.16, 0.12, 0.09, 0.42))
		draw_line(position + Vector2(2, 5), position + Vector2(26, 14), Color("6b462a"), 3.0)
		draw_line(position + Vector2(3, 15), position + Vector2(25, 4), Color("8f6a45"), 2.0)

	func _draw_banner(position: Vector2, color: Color) -> void:
		draw_rect(Rect2(position, Vector2(10, 30)), color)
		draw_polygon(PackedVector2Array([position + Vector2(0, 30), position + Vector2(5, 24), position + Vector2(10, 30)]), PackedColorArray([color.darkened(0.15)]))
		draw_rect(Rect2(position + Vector2(2, 4), Vector2(6, 3)), Color("f6f0c4"))

	func _draw_front_steps(position: Vector2, width: float) -> void:
		draw_rect(Rect2(position + Vector2(6, 0), Vector2(width - 12, 5)), Color("aab3ad"))
		draw_rect(Rect2(position + Vector2(0, 6), Vector2(width, 5)), Color("838c88"))
		draw_rect(Rect2(position + Vector2(-6, 12), Vector2(width + 12, 5)), Color("6f7a75"))

	func _draw_lamp_post(position: Vector2) -> void:
		draw_line(position + Vector2(5, 10), position + Vector2(5, 34), Color("4a3526"), 2.0)
		draw_rect(Rect2(position + Vector2(1, 31), Vector2(8, 4)), Color("4a3526"))
		draw_circle(position + Vector2(5, 7), 5.0, Color("f0d88a"))
		draw_circle(position + Vector2(5, 7), 7.0, Color(1.0, 0.78, 0.35, 0.18))

	func _draw_flower_bed(position: Vector2, width: float, flower_color: Color) -> void:
		draw_rect(Rect2(position + Vector2(0, 7), Vector2(width, 7)), Color("6f4a2f"))
		draw_rect(Rect2(position + Vector2(2, 5), Vector2(width - 4, 4)), Color("9b6232"))
		for index in range(4):
			var flower_position := position + Vector2(7 + index * (width - 14) / 3.0, 4)
			draw_line(flower_position + Vector2(0, 3), flower_position + Vector2(0, 8), Color("4f8a43"), 1.0)
			draw_circle(flower_position, 2.6, flower_color)

	func _draw_door_mat(position: Vector2, width: float) -> void:
		draw_rect(Rect2(position, Vector2(width, 8)), Color("6f4a2f"))
		draw_line(position + Vector2(4, 3), position + Vector2(width - 4, 3), Color("d3b780"), 1.0)
		draw_line(position + Vector2(2, 9), position + Vector2(width - 3, 17), Color(0.58, 0.43, 0.24, 0.36), 2.0)

	func _draw_planter(position: Vector2, flower_color: Color) -> void:
		draw_rect(Rect2(position + Vector2(0, 8), Vector2(18, 7)), Color("6f4a2f"))
		draw_rect(Rect2(position + Vector2(2, 6), Vector2(14, 4)), Color("9b6232"))
		for offset in [Vector2(4, 4), Vector2(9, 2), Vector2(14, 4)]:
			draw_line(position + offset + Vector2(0, 3), position + offset + Vector2(0, 8), Color("4f8a43"), 1.0)
			draw_circle(position + offset, 2.3, flower_color)

	func _draw_fish_basket(position: Vector2) -> void:
		draw_rect(Rect2(position + Vector2(1, 4), Vector2(20, 12)), Color("8f6a45"))
		draw_rect(Rect2(position + Vector2(3, 6), Vector2(16, 8)), Color("5f3c25"))
		draw_arc(position + Vector2(11, 5), 8.0, PI, TAU, 8, Color("d3b780"), 1.3)
		draw_circle(position + Vector2(8, 10), 2.0, Color("7fd0d8"))
		draw_circle(position + Vector2(14, 11), 2.0, Color("f6f0c4"))

	func _draw_bucket(position: Vector2) -> void:
		draw_rect(Rect2(position + Vector2(2, 4), Vector2(14, 13)), Color("6f7a88"))
		draw_rect(Rect2(position + Vector2(1, 3), Vector2(16, 4)), Color("aab3ad"))
		draw_arc(position + Vector2(9, 5), 8.0, PI, TAU, 8, Color("d3b780"), 1.2)
		draw_rect(Rect2(position + Vector2(4, 7), Vector2(10, 4)), Color("7fd0d8"))

	func _draw_rod_rack(position: Vector2) -> void:
		draw_line(position + Vector2(4, 3), position + Vector2(4, 31), Color("6b462a"), 2.0)
		draw_line(position + Vector2(20, 5), position + Vector2(20, 31), Color("6b462a"), 2.0)
		draw_line(position + Vector2(2, 12), position + Vector2(22, 12), Color("8f6a45"), 1.6)
		for index in range(3):
			var x := 7 + index * 5
			draw_line(position + Vector2(x, 2), position + Vector2(x + 10, 28), Color("e8d28b"), 1.2)
			draw_circle(position + Vector2(x + 10, 28), 1.5, Color("7fd0d8"))

	func _draw_tackle_flag(position: Vector2) -> void:
		draw_line(position + Vector2(0, 3), position + Vector2(0, 36), Color("5a3a22"), 2.0)
		draw_polygon(PackedVector2Array([position + Vector2(1, 4), position + Vector2(24, 8), position + Vector2(1, 17)]), PackedColorArray([Color("2f7f9a")]))
		draw_circle(position + Vector2(10, 10), 3.0, Color("f6f0c4"))
		draw_rect(Rect2(position + Vector2(14, 9), Vector2(6, 2)), Color("f6f0c4"))

	func _draw_hook_line(position: Vector2) -> void:
		draw_line(position, position + Vector2(0, 22), Color("d8e6e8"), 1.0)
		draw_arc(position + Vector2(0, 25), 4.5, 0.1, PI * 1.35, 10, Color("b8c0cc"), 1.2)
		draw_circle(position + Vector2(-1, 15), 2.0, Color("f6f0c4"))

	func _draw_rare_fish_plaque(position: Vector2) -> void:
		draw_rect(Rect2(position, Vector2(22, 12)), Color("4a2d24"))
		draw_rect(Rect2(position + Vector2(2, 2), Vector2(18, 8)), Color("d7b15b"))
		draw_circle(position + Vector2(8, 6), 2.6, Color("68c7df"))
		draw_rect(Rect2(position + Vector2(11, 5), Vector2(6, 2)), Color("68c7df"))

	func _draw_notice_crate(position: Vector2) -> void:
		draw_rect(Rect2(position, Vector2(22, 15)), Color("6b462a"))
		draw_rect(Rect2(position + Vector2(2, 2), Vector2(18, 11)), Color("9b6232"))
		draw_rect(Rect2(position + Vector2(5, -8), Vector2(12, 8)), Color("d3b780"))
		draw_line(position + Vector2(7, -5), position + Vector2(15, -5), Color("6f4a2f"), 1.0)

	func _draw_side_barrel(position: Vector2) -> void:
		draw_rect(Rect2(position + Vector2(3, 2), Vector2(14, 18)), Color("7a4c27"))
		draw_rect(Rect2(position + Vector2(1, 5), Vector2(18, 4)), Color("a8742d"))
		draw_rect(Rect2(position + Vector2(1, 14), Vector2(18, 3)), Color("5a3a22"))

	func _draw_rope_coil(position: Vector2) -> void:
		for radius in [8.0, 5.0, 2.5]:
			draw_arc(position + Vector2(9, 9), radius, 0.0, TAU, 18, Color("d3b780"), 1.4, true)
		draw_line(position + Vector2(15, 12), position + Vector2(24, 17), Color("d3b780"), 1.2)

	func _draw_small_stones(position: Vector2, count: int) -> void:
		for index in range(count):
			var offset := Vector2(index * 8, (index % 2) * 5)
			draw_circle(position + offset, 2.1, Color("7b8588", 0.82))
			draw_circle(position + offset + Vector2(-1, -1), 1.0, Color("c8d0c8", 0.72))

	func _draw_hall_entry_sign(position: Vector2) -> void:
		draw_rect(Rect2(position + Vector2(35, 11), Vector2(5, 22)), Color("5a3a22"))
		draw_rect(Rect2(position, Vector2(76, 15)), Color("5a3a22"))
		draw_rect(Rect2(position + Vector2(3, 2), Vector2(70, 11)), Color("d3b780"))
		draw_circle(position + Vector2(14, 8), 3.0, Color("f1d86a"))
		draw_rect(Rect2(position + Vector2(24, 7), Vector2(34, 2)), Color("704832"))
		draw_rect(Rect2(position + Vector2(62, 5), Vector2(6, 6)), Color("8ed06c" if hall_completed_count >= 3 else "8f6a45"))

	func _draw_restoration_toolrack(position: Vector2) -> void:
		draw_rect(Rect2(position, Vector2(26, 15)), Color("6b462a"))
		draw_rect(Rect2(position + Vector2(2, 2), Vector2(22, 11)), Color("9b6232"))
		draw_line(position + Vector2(5, -3), position + Vector2(5, 14), Color("c8c2b0"), 1.2)
		draw_line(position + Vector2(13, -2), position + Vector2(18, 13), Color("d8b15f"), 1.2)
		draw_rect(Rect2(position + Vector2(2, 14), Vector2(22, 4)), Color("5a3a22"))

	func _draw_hall_paver_detail(position: Vector2) -> void:
		for index in range(5):
			var origin := position + Vector2(index * 22, (index % 2) * 5)
			draw_rect(Rect2(origin, Vector2(16, 5)), Color("8f8f82", 0.42))
			draw_line(origin + Vector2(2, 5), origin + Vector2(15, 5), Color("5f665f", 0.35), 1.0)

	func _draw_hall_cupola(apex: Vector2) -> void:
		var tower := Rect2(apex + Vector2(-14, -20), Vector2(28, 24))
		draw_rect(tower, Color("b66a4d"))
		draw_rect(tower, Color("4a2d24"), false, 1.6)
		var cap := PackedVector2Array([
			apex + Vector2(-19, -20),
			apex + Vector2(0, -34),
			apex + Vector2(19, -20),
		])
		draw_polygon(cap, PackedColorArray([Color("6f3c2e")]))
		draw_polyline(cap, Color("4a2d24"), 1.5)
		draw_circle(apex + Vector2(0, -9), 7.0, Color("d7b15b"))
		draw_circle(apex + Vector2(0, -9), 5.0, Color("f6f0c4"))
		draw_line(apex + Vector2(0, -9), apex + Vector2(0, -13), Color("704832"), 1.2)
		draw_line(apex + Vector2(0, -9), apex + Vector2(4, -7), Color("704832"), 1.2)
		draw_circle(apex + Vector2(0, -35), 2.2, Color("d7b15b"))

	func _draw_town_banner_posts(position: Vector2, restored: bool) -> void:
		var colors := [Color("8ed06c"), Color("68c7df"), Color("f1d86a")] if restored else [Color("8f6a45"), Color("8f6a45"), Color("8f6a45")]
		for index in range(3):
			var origin := position + Vector2(index * 76, 0)
			draw_line(origin + Vector2(0, 8), origin + Vector2(0, 42), Color("5a3a22"), 1.7)
			var banner_color: Color = colors[index]
			draw_polygon(PackedVector2Array([origin + Vector2(2, 10), origin + Vector2(25, 15), origin + Vector2(2, 24)]), PackedColorArray([banner_color]))
			draw_circle(origin + Vector2(0, 7), 2.2, Color("d3b780"))

	func _draw_shop_sign(position: Vector2, awning_color: Color, shop_role: String) -> void:
		draw_rect(Rect2(position, Vector2(56, 13)), Color("5a3a22"))
		draw_rect(Rect2(position + Vector2(3, 2), Vector2(50, 9)), Color("d3b780"))
		match shop_role:
			"seed_shop":
				draw_circle(position + Vector2(11, 7), 3.0, Color("7fbf8a"))
				draw_line(position + Vector2(11, 9), position + Vector2(15, 4), Color("4f8a43"), 1.2)
			"clinic":
				draw_rect(Rect2(position + Vector2(8, 3), Vector2(5, 8)), Color("f6f0c4"))
				draw_rect(Rect2(position + Vector2(6, 5), Vector2(9, 4)), awning_color)
			"home":
				draw_polygon(PackedVector2Array([position + Vector2(6, 8), position + Vector2(11, 3), position + Vector2(16, 8)]), PackedColorArray([Color("8f4e3d")]))
				draw_rect(Rect2(position + Vector2(8, 8), Vector2(6, 3)), Color("f0d88a"))
			_:
				draw_circle(position + Vector2(12, 7), 3.0, awning_color)
		draw_rect(Rect2(position + Vector2(21, 6), Vector2(24, 2)), Color("704832"))

	func _draw_shop_side_crates(position: Vector2, color: Color) -> void:
		draw_rect(Rect2(position, Vector2(17, 14)), Color("6b462a"))
		draw_rect(Rect2(position + Vector2(2, 2), Vector2(13, 10)), Color("9b6232"))
		draw_circle(position + Vector2(9, -3), 2.5, color)
		draw_rect(Rect2(position + Vector2(21, 6), Vector2(16, 8)), Color("d8b15f"))
		draw_line(position + Vector2(23, 9), position + Vector2(35, 9), Color("8f6a45"), 1.0)

	func _draw_shop_identity_props(position: Vector2, color: Color, shop_role: String) -> void:
		draw_rect(Rect2(position + Vector2(0, 9), Vector2(38, 6)), Color("6b462a"))
		draw_rect(Rect2(position + Vector2(3, 4), Vector2(32, 7)), Color("d3b780"))
		if shop_role == "seed_shop":
			for index in range(4):
				draw_circle(position + Vector2(7 + index * 8, 6), 2.0, [Color("7fbf8a"), Color("f1d86a"), Color("f8b8d4"), Color("86cc6b")][index])
		elif shop_role == "clinic":
			draw_rect(Rect2(position + Vector2(6, 2), Vector2(8, 9)), Color("d98bd8"))
			draw_circle(position + Vector2(23, 6), 3.0, Color("f8b8d4"))
			draw_rect(Rect2(position + Vector2(28, 5), Vector2(5, 2)), Color("704832"))
		else:
			draw_rect(Rect2(position + Vector2(5, 5), Vector2(10, 5)), Color("f3e6c4"))
			draw_circle(position + Vector2(22, 7), 2.6, Color("d8b15f"))
			draw_rect(Rect2(position + Vector2(28, 4), Vector2(6, 7)), Color("8f6a45"))

	func _draw_shop_roof_identity(rect: Rect2, shop_role: String, accent: Color) -> void:
		match shop_role:
			"seed_shop":
				var dormer := Rect2(rect.position + Vector2(rect.size.x * 0.5 - 18, 20), Vector2(36, 25))
				draw_rect(dormer, Color("a95d45"))
				draw_rect(dormer, Color("4a2d24"), false, 1.4)
				draw_circle(dormer.position + Vector2(18, 12), 5.0, Color("d3b780"))
				draw_line(dormer.position + Vector2(18, 16), dormer.position + Vector2(22, 8), Color("4f8a43"), 1.5)
			"clinic":
				var round_window := rect.position + Vector2(rect.size.x * 0.5, 29)
				draw_circle(round_window, 10.0, Color("4a2d24"))
				draw_circle(round_window, 7.0, Color("f0d88a"))
				draw_rect(Rect2(round_window + Vector2(-2, -6), Vector2(4, 12)), accent)
				draw_rect(Rect2(round_window + Vector2(-6, -2), Vector2(12, 4)), accent)
			"home":
				draw_rect(Rect2(rect.position + Vector2(rect.size.x - 39, 9), Vector2(16, 29)), Color("8f4e3d"))
				draw_rect(Rect2(rect.position + Vector2(rect.size.x - 42, 7), Vector2(22, 7)), Color("4a2d24"))
				draw_rect(Rect2(rect.position + Vector2(26, 27), Vector2(18, 13)), Color("a95d45"))
				draw_rect(Rect2(rect.position + Vector2(31, 31), Vector2(8, 7)), Color("f0d88a"))

	func _draw_shop_entry_props(rect: Rect2, shop_role: String, accent: Color) -> void:
		match shop_role:
			"seed_shop":
				_draw_planter(rect.position + Vector2(rect.size.x - 52, rect.size.y - 31), Color("86cc6b"))
				draw_rect(Rect2(rect.position + Vector2(18, rect.size.y - 40), Vector2(14, 12)), Color("d8b15f"))
			"clinic":
				for index in range(3):
					var pot := rect.position + Vector2(12 + index * 13, rect.size.y - 26)
					draw_rect(Rect2(pot, Vector2(9, 7)), Color("8f6a45"))
					draw_circle(pot + Vector2(4, -2), 3.2, Color("86cc6b" if index != 1 else "d98bd8"))
			"home":
				draw_rect(Rect2(rect.position + Vector2(16, rect.size.y - 20), Vector2(36, 5)), Color("8f6a45"))
				draw_rect(Rect2(rect.position + Vector2(20, rect.size.y - 28), Vector2(4, 13)), Color("6b462a"))
				draw_rect(Rect2(rect.position + Vector2(44, rect.size.y - 28), Vector2(4, 13)), Color("6b462a"))
				draw_rect(Rect2(rect.position + Vector2(rect.size.x - 24, rect.size.y - 32), Vector2(13, 16)), Color("704832"))

	func _draw_tackle_shop_sign(position: Vector2) -> void:
		draw_rect(Rect2(position, Vector2(44, 12)), Color("5a3a22"))
		draw_rect(Rect2(position + Vector2(2, 2), Vector2(40, 8)), Color("d3b780"))
		draw_line(position + Vector2(8, 7), position + Vector2(18, 5), Color("2f7f9a"), 2.0)
		draw_circle(position + Vector2(20, 6), 2.0, Color("7fd0d8"))
		draw_rect(Rect2(position + Vector2(27, 6), Vector2(9, 2)), Color("704832"))

	func _draw_net_frame(position: Vector2) -> void:
		draw_line(position, position + Vector2(17, -18), Color("d8b15f"), 1.3)
		draw_arc(position + Vector2(19, -20), 7.0, 0.0, TAU, 14, Color("d8e6e8"), 1.2, true)
		draw_line(position + Vector2(14, -24), position + Vector2(23, -16), Color("d8e6e8"), 1.0)
		draw_line(position + Vector2(23, -24), position + Vector2(14, -16), Color("d8e6e8"), 1.0)

	func _draw_bobber_string(position: Vector2) -> void:
		draw_line(position, position + Vector2(54, -4), Color("d8e6e8", 0.82), 1.0)
		for index in range(4):
			var center := position + Vector2(8 + index * 13, -1 - (index % 2))
			draw_circle(center, 3.0, Color("f6f0c4"))
			draw_circle(center + Vector2(0, 2), 2.4, Color("d9554f"))

	func _draw_drying_net(position: Vector2) -> void:
		draw_rect(Rect2(position, Vector2(28, 20)), Color("5a3a22", 0.55), false, 1.3)
		for x in range(6, 27, 7):
			draw_line(position + Vector2(x, 1), position + Vector2(x, 19), Color("d8e6e8", 0.45), 1.0)
		for y in range(5, 20, 5):
			draw_line(position + Vector2(1, y), position + Vector2(27, y), Color("d8e6e8", 0.45), 1.0)
		draw_circle(position + Vector2(10, 12), 2.0, Color("68c7df"))

const TILE_SIZE := 32
const COLUMNS := 32
const ROWS := 20
const SOURCE_ID := 0
const TILE_GRASS := Vector2i(0, 0)
const TILE_PATH := Vector2i(1, 0)
const TILE_WATER := Vector2i(2, 0)
const TILE_WALL := Vector2i(3, 0)
const TILE_ROOF := Vector2i(4, 0)
const TILE_DOOR := Vector2i(5, 0)
const TILE_BOARD := Vector2i(6, 0)
const TILE_FLOWER := Vector2i(7, 0)
const TILE_FISHING_SIGN := Vector2i(8, 0)
const TILE_TACKLE_STALL := Vector2i(9, 0)
const TILE_RIVER_WATER := Vector2i(10, 0)
const TILE_BEACH_WATER := Vector2i(11, 0)
const TILE_CRAB_POT := Vector2i(12, 0)
const TILE_HEDGE := Vector2i(13, 0)
const TILE_STONE := Vector2i(14, 0)
const TILE_ATLAS_SIZE := Vector2i(15, 1)

const FARM_EXIT_CELL := Vector2i(15, 19)
const FARM_SPAWN_CELL := Vector2i(15, 17)
const BOARD_CELL := Vector2i(15, 8)
const COMMUNITY_HALL_RECT := Rect2i(13, 3, 5, 4)
const COMMUNITY_HALL_DOOR_CELL := Vector2i(15, 6)
const FISHING_SIGN_CELL := Vector2i(8, 5)
const RIVER_SIGN_CELL := Vector2i(27, 9)
const BEACH_SIGN_CELL := Vector2i(10, 16)
const FOREST_GATE_CELL := Vector2i(30, 10)
const TACKLE_STALL_CELL := Vector2i(9, 7)
const FESTIVAL_MAIN_STALL_RECT := Rect2i(13, 10, 3, 2)
const FESTIVAL_ACTIVITY_TABLE_RECT := Rect2i(18, 10, 2, 2)
const POND_RECT := Rect2i(2, 2, 6, 4)
const RIVER_RECT := Rect2i(29, 2, 2, 16)
const BEACH_RECT := Rect2i(2, 16, 8, 3)

@onready var ground_layer: TileMapLayer = $GroundLayer
@onready var object_layer: TileMapLayer = $ObjectLayer
@onready var collision_root: Node2D = $CollisionRoot

var tile_set_resource: TileSet
var crab_pots: Dictionary = {}
var crab_pot_status_overlay: CrabPotStatusOverlay
var community_hall_overlay: CommunityHallOverlay
var building_facade_overlay: TownBuildingFacadeOverlay
var season_visual_overlay: SeasonVisualOverlay
var festival_visual_overlay: FestivalVisualOverlay
var phase_two_rare_fish_records := false
var festival_world_active := false

func _ready() -> void:
	_build_tileset()
	_ensure_season_visual_overlay()
	_ensure_festival_visual_overlay()
	_ensure_crab_pot_status_overlay()
	_ensure_community_hall_overlay()
	_ensure_building_facade_overlay()
	_paint_map()
	_build_collisions()
	visible = false

func show_map() -> void:
	visible = true

func hide_map() -> void:
	visible = false

func world_to_cell(world_position: Vector2) -> Vector2i:
	var local_position := to_local(world_position)
	return Vector2i(floori(local_position.x / TILE_SIZE), floori(local_position.y / TILE_SIZE))

func cell_to_world_center(cell: Vector2i) -> Vector2:
	return to_global(Vector2(cell) * TILE_SIZE + Vector2(TILE_SIZE, TILE_SIZE) * 0.5)

func spawn_cell() -> Vector2i:
	return FARM_SPAWN_CELL

func is_farm_exit_cell(cell: Vector2i) -> bool:
	return cell == FARM_EXIT_CELL or cell == FARM_SPAWN_CELL

func is_notice_board_cell(cell: Vector2i) -> bool:
	return cell == BOARD_CELL

func is_community_hall_door_cell(cell: Vector2i) -> bool:
	return cell == COMMUNITY_HALL_DOOR_CELL

func is_tackle_stall_cell(cell: Vector2i) -> bool:
	return cell == TACKLE_STALL_CELL

func is_festival_main_stall_cell(cell: Vector2i) -> bool:
	return festival_world_active and FESTIVAL_MAIN_STALL_RECT.has_point(cell)

func is_festival_activity_table_cell(cell: Vector2i) -> bool:
	return festival_world_active and FESTIVAL_ACTIVITY_TABLE_RECT.has_point(cell)

func set_community_hall_progress(completed_ids: Dictionary) -> void:
	_ensure_community_hall_overlay()
	community_hall_overlay.set_progress(completed_ids, TILE_SIZE, COMMUNITY_HALL_RECT, COMMUNITY_HALL_DOOR_CELL)
	_sync_building_facade_overlay(completed_ids.size())

func set_community_phase_two_tackle_feedback(rare_fish_records: bool) -> void:
	phase_two_rare_fish_records = rare_fish_records
	if object_layer != null:
		_paint_static_objects()
		_refresh_crab_pot_layer()
	_sync_building_facade_overlay()

func set_season_visuals(next_season_index: int) -> void:
	_ensure_season_visual_overlay()
	season_visual_overlay.set_season(next_season_index, COLUMNS, ROWS, TILE_SIZE)

func set_festival_visuals(season_index: int, active: bool, claimed: bool) -> void:
	_ensure_festival_visual_overlay()
	festival_visual_overlay.set_festival(season_index, active, claimed, TILE_SIZE)
	if festival_world_active != active:
		festival_world_active = active
		_build_collisions()

func is_fishing_sign_cell(cell: Vector2i) -> bool:
	return [FISHING_SIGN_CELL, RIVER_SIGN_CELL, BEACH_SIGN_CELL].has(cell)

func is_pond_cell(cell: Vector2i) -> bool:
	return POND_RECT.has_point(cell)

func is_river_cell(cell: Vector2i) -> bool:
	return RIVER_RECT.has_point(cell)

func is_beach_cell(cell: Vector2i) -> bool:
	return BEACH_RECT.has_point(cell)

func can_place_crab_pot(cell: Vector2i) -> bool:
	return (is_pond_cell(cell) or is_river_cell(cell) or is_beach_cell(cell)) and not crab_pots.has(cell)

func place_crab_pot(cell: Vector2i, item_id := "crab_pot") -> bool:
	if not can_place_crab_pot(cell):
		return false
	var pot_type := "reinforced" if item_id == "reinforced_crab_pot" else "basic"
	crab_pots[cell] = _normalize_crab_pot_state({"pot_type": pot_type})
	_refresh_crab_pot_layer()
	return true

func has_crab_pot(cell: Vector2i) -> bool:
	return crab_pots.has(cell)

func get_crab_pot_state(cell: Vector2i) -> Dictionary:
	if not crab_pots.has(cell):
		return {}
	return _normalize_crab_pot_state(crab_pots[cell])

func set_crab_pot_state(cell: Vector2i, state: Dictionary) -> void:
	if not crab_pots.has(cell):
		return
	var merged_state := state.duplicate()
	if not merged_state.has("pot_type"):
		var current_state: Dictionary = crab_pots.get(cell, {})
		merged_state["pot_type"] = str(current_state.get("pot_type", "basic"))
	crab_pots[cell] = _normalize_crab_pot_state(merged_state)
	_refresh_crab_pot_status_overlay()

func get_crab_pot_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in crab_pots.keys():
		cells.append(cell)
	cells.sort()
	return cells

func set_crab_pot_navigation_focus(cell: Vector2i, radius: int) -> void:
	if crab_pot_status_overlay != null and crab_pot_status_overlay.has_method("set_focus_cell"):
		crab_pot_status_overlay.set_focus_cell(cell, radius)

func clear_crab_pot_navigation_focus() -> void:
	if crab_pot_status_overlay != null and crab_pot_status_overlay.has_method("set_focus_cell"):
		crab_pot_status_overlay.set_focus_cell(Vector2i(-9999, -9999), 0)

func get_save_data() -> Dictionary:
	var crab_pot_data: Array = []
	for cell: Vector2i in get_crab_pot_cells():
		var state := get_crab_pot_state(cell)
		crab_pot_data.append({
			"x": cell.x,
			"y": cell.y,
			"pot_type": str(state.get("pot_type", "basic")),
			"baited": bool(state.get("baited", false)),
			"bait_id": str(state.get("bait_id", "fish_bait")),
			"ready_item": str(state.get("ready_item", "")),
			"ready_amount": int(state.get("ready_amount", 0)),
		})
	return {"crab_pots": crab_pot_data}

func apply_save_data(data: Dictionary) -> void:
	crab_pots.clear()
	for raw_pot in data.get("crab_pots", []):
		if typeof(raw_pot) != TYPE_DICTIONARY:
			continue
		var pot_data: Dictionary = raw_pot
		var cell := Vector2i(int(pot_data.get("x", 0)), int(pot_data.get("y", 0)))
		if is_pond_cell(cell) or is_river_cell(cell) or is_beach_cell(cell):
			crab_pots[cell] = _normalize_crab_pot_state(pot_data)
	_refresh_crab_pot_layer()

func _build_tileset() -> void:
	var image := Image.create(TILE_ATLAS_SIZE.x * TILE_SIZE, TILE_ATLAS_SIZE.y * TILE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	_fill_tile(image, TILE_GRASS, Color("78b45e"))
	_draw_tile_dots(image, TILE_GRASS, Color("669d51"))
	_fill_tile(image, TILE_PATH, Color("c9a66b"))
	_draw_tile_dots(image, TILE_PATH, Color("a9844f"))
	_paint_pond_water_tile(image, TILE_WATER)
	_paint_river_water_tile(image, TILE_RIVER_WATER)
	_paint_beach_water_tile(image, TILE_BEACH_WATER)
	_paint_town_wall_tile(image, TILE_WALL)
	_paint_town_roof_tile(image, TILE_ROOF)
	_paint_town_door_tile(image, TILE_DOOR)
	_fill_tile(image, TILE_BOARD, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_BOARD, Rect2i(5, 8, 22, 15), Color("5a3a22"))
	_rect_in_tile(image, TILE_BOARD, Rect2i(8, 11, 16, 3), Color("f1d86a"))
	_rect_in_tile(image, TILE_BOARD, Rect2i(8, 17, 16, 2), Color("f1d86a"))
	_fill_tile(image, TILE_FLOWER, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_FLOWER, Rect2i(14, 14, 4, 12), Color("4f8a43"))
	_rect_in_tile(image, TILE_FLOWER, Rect2i(10, 8, 12, 8), Color("d86b8c"))
	_fill_tile(image, TILE_HEDGE, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_HEDGE, Rect2i(2, 16, 28, 10), Color("3f7f46"))
	_rect_in_tile(image, TILE_HEDGE, Rect2i(5, 10, 22, 10), Color("579a51"))
	_rect_in_tile(image, TILE_HEDGE, Rect2i(9, 8, 4, 4), Color("f7b6d2"))
	_rect_in_tile(image, TILE_HEDGE, Rect2i(21, 11, 3, 3), Color("fff0a8"))
	_fill_tile(image, TILE_STONE, Color(0, 0, 0, 0))
	_rect_in_tile(image, TILE_STONE, Rect2i(7, 15, 18, 9), Color("7b8588"))
	_rect_in_tile(image, TILE_STONE, Rect2i(10, 12, 11, 5), Color("a7b0ae"))
	_paint_fishing_sign_tile(image, TILE_FISHING_SIGN)
	_paint_tackle_stall_tile(image, TILE_TACKLE_STALL)
	_paint_crab_pot_tile(image, TILE_CRAB_POT)

	var texture := ImageTexture.create_from_image(image)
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

func _paint_map() -> void:
	ground_layer.clear()
	object_layer.clear()
	for y in range(ROWS):
		for x in range(COLUMNS):
			ground_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_GRASS)
	for x in range(2, COLUMNS - 2):
		ground_layer.set_cell(Vector2i(x, 10), SOURCE_ID, TILE_PATH)
	for y in range(3, ROWS):
		ground_layer.set_cell(Vector2i(15, y), SOURCE_ID, TILE_PATH)
	for cell in [
		Vector2i(15, 7), Vector2i(15, 8), Vector2i(15, 9),
		Vector2i(22, 7), Vector2i(22, 8), Vector2i(22, 9),
		Vector2i(9, 15), Vector2i(9, 16),
		Vector2i(24, 16), Vector2i(24, 17),
		Vector2i(10, 9), Vector2i(11, 9),
	]:
		ground_layer.set_cell(cell, SOURCE_ID, TILE_PATH)
	for cell in [Vector2i(11, 10), Vector2i(18, 10), Vector2i(14, 7), Vector2i(16, 12), Vector2i(24, 10), Vector2i(15, 16)]:
		ground_layer.set_cell(cell, SOURCE_ID, TILE_STONE)
	for y in range(POND_RECT.position.y, POND_RECT.end.y):
		for x in range(POND_RECT.position.x, POND_RECT.end.x):
			ground_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_WATER)
	for y in range(RIVER_RECT.position.y, RIVER_RECT.end.y):
		for x in range(RIVER_RECT.position.x, RIVER_RECT.end.x):
			ground_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_RIVER_WATER)
	for y in range(BEACH_RECT.position.y, BEACH_RECT.end.y):
		for x in range(BEACH_RECT.position.x, BEACH_RECT.end.x):
			ground_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_BEACH_WATER)
	_paint_natural_edges()
	_paint_static_objects()
	_refresh_crab_pot_layer()

func _paint_building(rect: Rect2i) -> void:
	for y in range(rect.position.y, rect.position.y + rect.size.y):
		for x in range(rect.position.x, rect.position.x + rect.size.x):
			object_layer.set_cell(Vector2i(x, y), SOURCE_ID, TILE_WALL)
	for x in range(rect.position.x - 1, rect.position.x + rect.size.x + 1):
		object_layer.set_cell(Vector2i(x, rect.position.y - 1), SOURCE_ID, TILE_ROOF)
	object_layer.set_cell(Vector2i(rect.position.x + rect.size.x / 2, rect.position.y + rect.size.y - 1), SOURCE_ID, TILE_DOOR)
	if rect == COMMUNITY_HALL_RECT:
		for x in range(rect.position.x, rect.end.x):
			object_layer.set_cell(Vector2i(x, rect.position.y - 2), SOURCE_ID, TILE_ROOF)
		object_layer.set_cell(rect.position + Vector2i(1, rect.size.y - 2), SOURCE_ID, TILE_BOARD)

func _build_collisions() -> void:
	for child in collision_root.get_children():
		child.queue_free()
	_add_map_bounds()
	_add_collision_rect(POND_RECT, "TownPond")
	_add_collision_rect(RIVER_RECT, "TownRiver")
	_add_collision_rect(BEACH_RECT, "TownBeach")
	_add_collision_rect(COMMUNITY_HALL_RECT, "CommunityHall")
	_add_collision_rect(Rect2i(20, 3, 5, 4), "TownShop")
	_add_collision_rect(Rect2i(7, 11, 5, 4), "TownClinic")
	_add_collision_rect(Rect2i(22, 12, 5, 4), "TownHouse")
	_add_collision_rect_for_cells([BOARD_CELL], "TownBoard")
	_add_collision_rect_for_cells([TACKLE_STALL_CELL], "TackleStall")
	if festival_world_active:
		_add_collision_rect(FESTIVAL_MAIN_STALL_RECT, "FestivalMainStall")
		_add_collision_rect(FESTIVAL_ACTIVITY_TABLE_RECT, "FestivalActivityTable")

func _add_map_bounds() -> void:
	var width := COLUMNS * TILE_SIZE
	var height := ROWS * TILE_SIZE
	_add_collision_shape(Rect2(Vector2(-TILE_SIZE, -TILE_SIZE), Vector2(width + TILE_SIZE * 2, TILE_SIZE)), "TownNorth")
	_add_collision_shape(Rect2(Vector2(-TILE_SIZE, height), Vector2(width + TILE_SIZE * 2, TILE_SIZE)), "TownSouth")
	_add_collision_shape(Rect2(Vector2(-TILE_SIZE, 0), Vector2(TILE_SIZE, height)), "TownWest")
	_add_collision_shape(Rect2(Vector2(width, 0), Vector2(TILE_SIZE, height)), "TownEast")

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

func _fill_tile(image: Image, tile: Vector2i, color: Color) -> void:
	image.fill_rect(Rect2i(tile * TILE_SIZE, Vector2i(TILE_SIZE, TILE_SIZE)), color)

func _rect_in_tile(image: Image, tile: Vector2i, rect: Rect2i, color: Color) -> void:
	image.fill_rect(Rect2i(tile * TILE_SIZE + rect.position, rect.size), color)

func _paint_town_wall_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("b66a4d"))
	_rect_in_tile(image, tile, Rect2i(0, 0, TILE_SIZE, 4), Color("8f4e3d"))
	_rect_in_tile(image, tile, Rect2i(4, 8, 9, 8), Color("6f3f33"))
	_rect_in_tile(image, tile, Rect2i(6, 10, 5, 4), Color("f0d88a"))
	_rect_in_tile(image, tile, Rect2i(19, 9, 8, 7), Color("8f4e3d"))
	_rect_in_tile(image, tile, Rect2i(0, 27, TILE_SIZE, 3), Color("7a4935"))

func _paint_town_roof_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("6f3c2e"))
	_rect_in_tile(image, tile, Rect2i(0, 22, TILE_SIZE, 10), Color("593025"))
	for y in [5, 11, 17]:
		_rect_in_tile(image, tile, Rect2i(1, y, 30, 2), Color("8c4a39"))
	_rect_in_tile(image, tile, Rect2i(22, 4, 5, 12), Color("4f3028"))
	_rect_in_tile(image, tile, Rect2i(21, 2, 7, 3), Color("8b7b67"))

func _paint_town_door_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("b66a4d"))
	_rect_in_tile(image, tile, Rect2i(7, 7, 18, 25), Color("51352a"))
	_rect_in_tile(image, tile, Rect2i(10, 10, 12, 19), Color("704832"))
	_rect_in_tile(image, tile, Rect2i(19, 18, 3, 3), Color("d8b15f"))
	_rect_in_tile(image, tile, Rect2i(5, 29, 22, 3), Color("7c5a36"))

func _draw_tile_dots(image: Image, tile: Vector2i, color: Color) -> void:
	for y in range(4, TILE_SIZE, 8):
		for x in range((y / 8) % 8, TILE_SIZE, 16):
			image.set_pixel(tile.x * TILE_SIZE + x, tile.y * TILE_SIZE + y, color)

func _paint_pond_water_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("4e9ad0"))
	# 池塘水面使用短横波纹，表现相对平静的钓点。
	for y in [8, 17, 25]:
		_rect_in_tile(image, tile, Rect2i(5, y, 9, 2), Color("7cc9f2"))
		_rect_in_tile(image, tile, Rect2i(18, y + 2, 8, 1), Color("a8def6"))

func _paint_river_water_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("3f8ec4"))
	# 河流用纵向流线，让窄长水道一眼能和池塘区分。
	for x in [7, 16, 25]:
		_rect_in_tile(image, tile, Rect2i(x, 2, 2, 28), Color("7fd3f4"))
	for y in [6, 18]:
		_rect_in_tile(image, tile, Rect2i(11, y, 10, 1), Color("b8ebff"))

func _paint_beach_water_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color("71c8d5"))
	# 浅滩叠一层沙色和白色浪线，作为后续真正海边地图的占位表现。
	_rect_in_tile(image, tile, Rect2i(0, 22, TILE_SIZE, 10), Color("d8c27a"))
	for y in [7, 14, 21]:
		_rect_in_tile(image, tile, Rect2i(3, y, 12, 2), Color("e8fbff"))
		_rect_in_tile(image, tile, Rect2i(18, y + 1, 10, 1), Color("b5edf1"))

func _paint_fishing_sign_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(14, 18, 4, 10), Color("5a3a22"))
	_rect_in_tile(image, tile, Rect2i(5, 7, 22, 13), Color("ead28a"))
	_rect_in_tile(image, tile, Rect2i(7, 9, 18, 9), Color("5f8fb5"))
	_rect_in_tile(image, tile, Rect2i(10, 12, 8, 3), Color("f6f0c4"))
	_rect_in_tile(image, tile, Rect2i(18, 10, 3, 3), Color("f6f0c4"))
	_rect_in_tile(image, tile, Rect2i(20, 13, 2, 2), Color("f6f0c4"))

func _paint_tackle_stall_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(4, 12, 24, 15), Color("7a4c27"))
	_rect_in_tile(image, tile, Rect2i(3, 8, 26, 7), Color("2f7f9a"))
	_rect_in_tile(image, tile, Rect2i(7, 9, 4, 5), Color("f6f0c4"))
	_rect_in_tile(image, tile, Rect2i(15, 9, 4, 5), Color("f6f0c4"))
	_rect_in_tile(image, tile, Rect2i(23, 9, 4, 5), Color("f6f0c4"))
	_rect_in_tile(image, tile, Rect2i(6, 17, 20, 3), Color("d3b780"))
	_rect_in_tile(image, tile, Rect2i(9, 22, 4, 3), Color("7fd0d8"))
	_rect_in_tile(image, tile, Rect2i(18, 20, 5, 5), Color("5f8fb5"))
	_rect_in_tile(image, tile, Rect2i(5, 27, 22, 2), Color("4a2c1a"))
	_rect_in_tile(image, tile, Rect2i(25, 15, 2, 8), Color("e8d28b"))
	_rect_in_tile(image, tile, Rect2i(24, 22, 4, 2), Color("e8d28b"))

func _paint_crab_pot_tile(image: Image, tile: Vector2i) -> void:
	_fill_tile(image, tile, Color(0, 0, 0, 0))
	_rect_in_tile(image, tile, Rect2i(8, 12, 16, 13), Color("6b4a2f"))
	_rect_in_tile(image, tile, Rect2i(10, 10, 12, 3), Color("9b6a3c"))
	_rect_in_tile(image, tile, Rect2i(9, 15, 14, 2), Color("d0a15a"))
	_rect_in_tile(image, tile, Rect2i(9, 20, 14, 2), Color("d0a15a"))
	_rect_in_tile(image, tile, Rect2i(12, 13, 2, 11), Color("3a2a1d"))
	_rect_in_tile(image, tile, Rect2i(18, 13, 2, 11), Color("3a2a1d"))
	_draw_image_line(image, tile * TILE_SIZE + Vector2i(8, 12), tile * TILE_SIZE + Vector2i(24, 25), Color("2f2117"))
	_draw_image_line(image, tile * TILE_SIZE + Vector2i(24, 12), tile * TILE_SIZE + Vector2i(8, 25), Color("2f2117"))

func _ensure_crab_pot_status_overlay() -> void:
	crab_pot_status_overlay = get_node_or_null("CrabPotStatusOverlay") as CrabPotStatusOverlay
	if crab_pot_status_overlay == null:
		crab_pot_status_overlay = CrabPotStatusOverlay.new()
		crab_pot_status_overlay.name = "CrabPotStatusOverlay"
		add_child(crab_pot_status_overlay)
	crab_pot_status_overlay.z_index = 28

func _ensure_season_visual_overlay() -> void:
	season_visual_overlay = get_node_or_null("SeasonVisualOverlay") as SeasonVisualOverlay
	if season_visual_overlay == null:
		season_visual_overlay = SeasonVisualOverlay.new()
		season_visual_overlay.name = "SeasonVisualOverlay"
		add_child(season_visual_overlay)
	season_visual_overlay.z_index = 2

func _ensure_festival_visual_overlay() -> void:
	festival_visual_overlay = get_node_or_null("FestivalVisualOverlay") as FestivalVisualOverlay
	if festival_visual_overlay == null:
		festival_visual_overlay = FestivalVisualOverlay.new()
		festival_visual_overlay.name = "FestivalVisualOverlay"
		add_child(festival_visual_overlay)
	festival_visual_overlay.z_index = 20

func _ensure_community_hall_overlay() -> void:
	community_hall_overlay = get_node_or_null("CommunityHallOverlay") as CommunityHallOverlay
	if community_hall_overlay == null:
		community_hall_overlay = CommunityHallOverlay.new()
		community_hall_overlay.name = "CommunityHallOverlay"
		add_child(community_hall_overlay)
	community_hall_overlay.z_index = 24

func _ensure_building_facade_overlay() -> void:
	building_facade_overlay = get_node_or_null("TownBuildingFacadeOverlay") as TownBuildingFacadeOverlay
	if building_facade_overlay == null:
		building_facade_overlay = TownBuildingFacadeOverlay.new()
		building_facade_overlay.name = "TownBuildingFacadeOverlay"
		add_child(building_facade_overlay)
	building_facade_overlay.z_index = 6
	_sync_building_facade_overlay()

func _sync_building_facade_overlay(completed_count := -1) -> void:
	if building_facade_overlay == null:
		return
	var hall_count := completed_count
	if hall_count < 0 and community_hall_overlay != null:
		hall_count = community_hall_overlay.completed_ids.size()
	if hall_count < 0:
		hall_count = 0
	building_facade_overlay.set_state(TILE_SIZE, hall_count, phase_two_rare_fish_records)

func _refresh_crab_pot_layer() -> void:
	if object_layer == null:
		return
	_paint_static_objects()
	for cell: Vector2i in crab_pots.keys():
		object_layer.set_cell(cell, SOURCE_ID, TILE_CRAB_POT)
	_refresh_crab_pot_status_overlay()

func _paint_static_objects() -> void:
	object_layer.clear()
	_paint_building(COMMUNITY_HALL_RECT)
	_paint_building(Rect2i(20, 3, 5, 4))
	_paint_building(Rect2i(7, 11, 5, 4))
	_paint_building(Rect2i(22, 12, 5, 4))
	object_layer.set_cell(BOARD_CELL, SOURCE_ID, TILE_BOARD)
	object_layer.set_cell(FISHING_SIGN_CELL, SOURCE_ID, TILE_FISHING_SIGN)
	object_layer.set_cell(RIVER_SIGN_CELL, SOURCE_ID, TILE_FISHING_SIGN)
	object_layer.set_cell(BEACH_SIGN_CELL, SOURCE_ID, TILE_FISHING_SIGN)
	object_layer.set_cell(FOREST_GATE_CELL, SOURCE_ID, TILE_FISHING_SIGN)
	object_layer.set_cell(TACKLE_STALL_CELL, SOURCE_ID, TILE_TACKLE_STALL)
	if phase_two_rare_fish_records:
		object_layer.set_cell(TACKLE_STALL_CELL + Vector2i(1, 0), SOURCE_ID, TILE_FISHING_SIGN)
	for cell in [Vector2i(12, 9), Vector2i(18, 9), Vector2i(6, 15), Vector2i(26, 9), Vector2i(4, 7), Vector2i(28, 14)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_FLOWER)
	for cell in [Vector2i(1, 7), Vector2i(3, 7), Vector2i(28, 5), Vector2i(28, 7), Vector2i(3, 14), Vector2i(20, 17)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_HEDGE)
	for cell in [Vector2i(9, 3), Vector2i(26, 16), Vector2i(18, 13)]:
		object_layer.set_cell(cell, SOURCE_ID, TILE_STONE)

func _paint_natural_edges() -> void:
	for x in range(0, COLUMNS):
		if x % 3 == 0:
			ground_layer.set_cell(Vector2i(x, 0), SOURCE_ID, TILE_GRASS)
		if x % 5 == 0:
			ground_layer.set_cell(Vector2i(x, ROWS - 1), SOURCE_ID, TILE_GRASS)
	for y in range(0, ROWS):
		if y % 4 == 0:
			ground_layer.set_cell(Vector2i(0, y), SOURCE_ID, TILE_GRASS)
			ground_layer.set_cell(Vector2i(COLUMNS - 1, y), SOURCE_ID, TILE_GRASS)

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

func _draw_image_line(image: Image, from_point: Vector2i, to_point: Vector2i, color: Color) -> void:
	var steps: int = maxi(absi(to_point.x - from_point.x), absi(to_point.y - from_point.y))
	if steps <= 0:
		image.set_pixelv(from_point, color)
		return
	for index in range(steps + 1):
		var t := float(index) / float(steps)
		var point := Vector2i(roundi(lerpf(from_point.x, to_point.x, t)), roundi(lerpf(from_point.y, to_point.y, t)))
		if Rect2i(Vector2i.ZERO, image.get_size()).has_point(point):
			image.set_pixelv(point, color)
