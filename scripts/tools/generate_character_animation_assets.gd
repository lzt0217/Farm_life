extends SceneTree

# 生成可被美术逐像素覆盖的角色 v1 帧表；运行时只读取 PNG，不做动态贴图生成。
const OUTPUT_PATH := "res://assets/characters/player_v1.png"
const ANIMAL_OUTPUT_PATH := "res://assets/animals/animals_v1.png"
const CROP_OUTPUT_PATH := "res://assets/crops/crops_v1.png"
const FRAME_SIZE := Vector2i(32, 48)
const ANIMAL_FRAME_SIZE := Vector2i(48, 48)
const CROP_FRAME_SIZE := Vector2i(32, 32)
const DIRECTIONS := ["down", "up", "left", "right"]
const ANIMAL_TYPES := ["chicken", "duck", "cow", "goat", "sheep"]
const CROP_TYPES := ["turnip", "potato", "strawberry", "tomato", "pumpkin", "snow_yam", "starfruit"]

const OUTLINE := Color("262626")
const SKIN := Color("f0c27b")
const SKIN_SHADOW := Color("c58a55")
const HAIR := Color("5b3925")
const HAIR_LIGHT := Color("754a2e")
const SHIRT := Color("3d6ea6")
const SHIRT_LIGHT := Color("5f8fc8")
const SHIRT_DARK := Color("2f527c")
const TROUSERS := Color("38404a")
const BOOTS := Color("24292f")
const PACK := Color("9b6232")
const PACK_LIGHT := Color("d7b15b")

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ANIMAL_OUTPUT_PATH.get_base_dir()))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CROP_OUTPUT_PATH.get_base_dir()))
	var image := Image.create(FRAME_SIZE.x * 3, FRAME_SIZE.y * 4, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for row in range(DIRECTIONS.size()):
		for column in range(3):
			_paint_frame(image, Vector2i(column * FRAME_SIZE.x, row * FRAME_SIZE.y), DIRECTIONS[row], column)
	var errors := [image.save_png(OUTPUT_PATH), _generate_animal_atlas(), _generate_crop_atlas()]
	if errors.any(func(error: int) -> bool: return error != OK):
		push_error("Could not write %s" % OUTPUT_PATH)
		quit(1)
		return
	print("Animation atlases written: player, animals, crops")
	quit(0)

func _generate_animal_atlas() -> Error:
	var image := Image.create(ANIMAL_FRAME_SIZE.x * 4, ANIMAL_FRAME_SIZE.y * ANIMAL_TYPES.size(), false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for row in range(ANIMAL_TYPES.size()):
		for frame in range(4):
			_paint_animal_frame(image, Vector2i(frame * ANIMAL_FRAME_SIZE.x, row * ANIMAL_FRAME_SIZE.y), ANIMAL_TYPES[row], frame)
	return image.save_png(ANIMAL_OUTPUT_PATH)

func _generate_crop_atlas() -> Error:
	var row_count := CROP_TYPES.size() * 4 + 1
	var image := Image.create(CROP_FRAME_SIZE.x * 4, CROP_FRAME_SIZE.y * row_count, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for crop_index in range(CROP_TYPES.size()):
		for stage in range(4):
			var row := crop_index * 4 + stage
			for frame in range(4):
				_paint_crop_frame(image, Vector2i(frame * CROP_FRAME_SIZE.x, row * CROP_FRAME_SIZE.y), CROP_TYPES[crop_index], stage, frame)
	for frame in range(4):
		_paint_withered_crop_frame(image, Vector2i(frame * CROP_FRAME_SIZE.x, (row_count - 1) * CROP_FRAME_SIZE.y), frame)
	return image.save_png(CROP_OUTPUT_PATH)

func _paint_animal_frame(image: Image, origin: Vector2i, animal_type: String, frame: int) -> void:
	var bob: int = [0, -1, 0, 1][frame]
	var step: int = [-1, 0, 1, 0][frame]
	if animal_type == "cow":
		_paint_large_animal(image, origin, bob, step, Color("f4efe4"), Color("5a4034"), Color("d9a0a0"), true)
		return
	if animal_type == "goat":
		_paint_large_animal(image, origin, bob, step, Color("d9d0bb"), Color("b8aa8f"), Color("d8c37a"), false)
		return
	if animal_type == "sheep":
		_paint_sheep(image, origin, bob, step)
		return
	var body := Color("f2df9b") if animal_type == "chicken" else Color("d8edf2")
	var wing := Color("e4c86f") if animal_type == "chicken" else Color("a9d4df")
	var bill := Color("e09a3b") if animal_type == "chicken" else Color("e6a33f")
	var peck := 5 if frame == 2 else (2 if frame == 3 else 0)
	_circle(image, origin + Vector2i(22, 29 + bob), 12, OUTLINE)
	_circle(image, origin + Vector2i(22, 29 + bob), 10, body)
	_circle(image, origin + Vector2i(15, 30 + bob), 5, wing)
	_circle(image, origin + Vector2i(28, 18 + bob + peck), 7, OUTLINE)
	_circle(image, origin + Vector2i(28, 18 + bob + peck), 5, body)
	if animal_type == "chicken":
		_circle(image, origin + Vector2i(25, 10 + bob + peck), 2, Color("d95b48"))
		_circle(image, origin + Vector2i(30, 9 + bob + peck), 2, Color("d95b48"))
	_circle(image, origin + Vector2i(31, 18 + bob + peck), 1, OUTLINE)
	_fill(image, origin + Vector2i(34, 17 + bob + peck), Vector2i(6, 3), bill)
	_fill(image, origin + Vector2i(14, 39 + step), Vector2i(3, 6), OUTLINE)
	_fill(image, origin + Vector2i(27, 39 - step), Vector2i(3, 6), OUTLINE)

func _paint_large_animal(image: Image, origin: Vector2i, bob: int, step: int, body: Color, face: Color, nose: Color, has_spots: bool) -> void:
	_circle(image, origin + Vector2i(20, 29 + bob), 13, OUTLINE)
	_circle(image, origin + Vector2i(20, 29 + bob), 11, body)
	if has_spots:
		_circle(image, origin + Vector2i(14, 26 + bob), 4, face)
		_circle(image, origin + Vector2i(25, 32 + bob), 3, face)
	_circle(image, origin + Vector2i(33, 17 + bob), 8, OUTLINE)
	_circle(image, origin + Vector2i(33, 17 + bob), 6, body)
	_circle(image, origin + Vector2i(35, 22 + bob), 3, nose)
	_circle(image, origin + Vector2i(35, 14 + bob), 1, OUTLINE)
	_fill(image, origin + Vector2i(25, 6 + bob), Vector2i(4, 7), face)
	_fill(image, origin + Vector2i(38, 6 + bob), Vector2i(4, 7), face)
	_fill(image, origin + Vector2i(11, 40 + step), Vector2i(4, 6), OUTLINE)
	_fill(image, origin + Vector2i(27, 40 - step), Vector2i(4, 6), OUTLINE)
	_line(image, origin + Vector2i(8, 22 + bob), origin + Vector2i(2, 18 + bob + step), OUTLINE, 2)

func _paint_sheep(image: Image, origin: Vector2i, bob: int, step: int) -> void:
	var wool := Color("f2eee4")
	var face := Color("6f5b4a")
	for offset in [Vector2i(11, 24), Vector2i(18, 20), Vector2i(26, 23), Vector2i(16, 30), Vector2i(24, 30)]:
		_circle(image, origin + offset + Vector2i(0, bob), 8, OUTLINE)
		_circle(image, origin + offset + Vector2i(0, bob), 6, wool)
	_circle(image, origin + Vector2i(34, 18 + bob), 7, OUTLINE)
	_circle(image, origin + Vector2i(34, 18 + bob), 5, face)
	_circle(image, origin + Vector2i(35, 17 + bob), 1, Color("17120e"))
	_fill(image, origin + Vector2i(12, 40 + step), Vector2i(4, 6), OUTLINE)
	_fill(image, origin + Vector2i(27, 40 - step), Vector2i(4, 6), OUTLINE)

func _paint_crop_frame(image: Image, origin: Vector2i, crop_id: String, stage: int, frame: int) -> void:
	var sway: int = [-1, 0, 1, 0][frame] if stage > 0 else 0
	if stage == 0:
		_fill(image, origin + Vector2i(15, 24), Vector2i(2, 5), Color("315f36"))
		_line(image, origin + Vector2i(16, 25), origin + Vector2i(11, 21), Color("75b65e"), 2)
		_line(image, origin + Vector2i(16, 24), origin + Vector2i(21, 21), Color("5c9b4c"), 2)
		return
	var top_y := 20 - stage * 4
	_line(image, origin + Vector2i(16, 27), origin + Vector2i(16 + sway, top_y), Color("315f36"), 2)
	_line(image, origin + Vector2i(16 + sway, top_y + 4), origin + Vector2i(8 + sway, top_y + 1), Color("5c9b4c"), 2)
	_line(image, origin + Vector2i(16 + sway, top_y + 5), origin + Vector2i(24 + sway, top_y + 2), Color("75b65e"), 2)
	if stage < 3:
		return
	match crop_id:
		"potato":
			_circle(image, origin + Vector2i(12 + sway, 24), 4, Color("b98b53"))
			_circle(image, origin + Vector2i(20 + sway, 23), 4, Color("d0a96a"))
		"strawberry":
			for point in [Vector2i(10, 18), Vector2i(17, 15), Vector2i(23, 19)]:
				_circle(image, origin + point + Vector2i(sway, 0), 3, Color("d94f5f"))
				_fill(image, origin + point + Vector2i(-1 + sway, -4), Vector2i(2, 2), Color("f1d86a"))
		"tomato":
			for point in [Vector2i(11, 20), Vector2i(19, 16), Vector2i(23, 22)]:
				_circle(image, origin + point + Vector2i(sway, 0), 4, Color("d96545"))
				_fill(image, origin + point + Vector2i(-2 + sway, -5), Vector2i(4, 2), Color("5c9b4c"))
		"pumpkin":
			_circle(image, origin + Vector2i(16 + sway, 21), 8, Color("d88943"))
			_line(image, origin + Vector2i(13 + sway, 15), origin + Vector2i(13 + sway, 27), Color("a95f36"), 1)
			_line(image, origin + Vector2i(19 + sway, 14), origin + Vector2i(19 + sway, 28), Color("a95f36"), 1)
			_fill(image, origin + Vector2i(15 + sway, 11), Vector2i(3, 4), Color("5c9b4c"))
		"snow_yam":
			_circle(image, origin + Vector2i(12 + sway, 24), 4, Color("cfe5f4"))
			_circle(image, origin + Vector2i(21 + sway, 23), 5, Color("edf6ff"))
		"starfruit":
			for point in [Vector2i(16, 11), Vector2i(22, 17), Vector2i(20, 24), Vector2i(12, 24), Vector2i(10, 17)]:
				_circle(image, origin + point + Vector2i(sway, 0), 3, Color("f3d04f"))
			_circle(image, origin + Vector2i(16 + sway, 18), 4, Color("fff08a"))
		_:
			_circle(image, origin + Vector2i(16 + sway, 19), 6, Color("d986df"))
			_circle(image, origin + Vector2i(16 + sway, 22), 4, Color("f3eef4"))

func _paint_withered_crop_frame(image: Image, origin: Vector2i, frame: int) -> void:
	var sway: int = [-1, 0, 1, 0][frame]
	_fill(image, origin + Vector2i(15, 12), Vector2i(3, 16), Color("5b4630"))
	_line(image, origin + Vector2i(16, 21), origin + Vector2i(7 + sway, 14), Color("6f5637"), 3)
	_line(image, origin + Vector2i(16, 20), origin + Vector2i(25 + sway, 13), Color("7a603d"), 3)
	_line(image, origin + Vector2i(16, 16), origin + Vector2i(10 + sway, 8), Color("8a714a"), 2)
	_line(image, origin + Vector2i(16, 16), origin + Vector2i(22 + sway, 8), Color("8a714a"), 2)

func _paint_frame(image: Image, origin: Vector2i, direction: String, frame: int) -> void:
	var left_step := 0 if frame == 0 else (-2 if frame == 1 else 2)
	var right_step := 0 if frame == 0 else (2 if frame == 1 else -2)
	var body_bob := 0 if frame == 0 else 1
	_paint_shadow(image, origin)
	_paint_legs(image, origin, direction, left_step, right_step)
	_paint_body(image, origin, body_bob)
	_paint_arms(image, origin, direction, left_step, right_step, body_bob)
	_paint_head(image, origin, direction, body_bob)
	_paint_pack(image, origin, direction, body_bob)

func _paint_shadow(image: Image, origin: Vector2i) -> void:
	_fill(image, origin + Vector2i(9, 45), Vector2i(14, 2), Color(0.05, 0.04, 0.03, 0.22))
	_fill(image, origin + Vector2i(12, 44), Vector2i(8, 1), Color(0.05, 0.04, 0.03, 0.16))

func _paint_legs(image: Image, origin: Vector2i, direction: String, left_step: int, right_step: int) -> void:
	if direction in ["left", "right"]:
		var front_x := 10 + (-1 if direction == "left" else 1)
		_fill(image, origin + Vector2i(14, 35 + right_step / 2), Vector2i(7, 10), OUTLINE)
		_fill(image, origin + Vector2i(front_x, 35 + left_step / 2), Vector2i(7, 11), OUTLINE)
		_fill(image, origin + Vector2i(16, 36 + right_step / 2), Vector2i(4, 7), TROUSERS.darkened(0.12))
		_fill(image, origin + Vector2i(front_x + 1, 36 + left_step / 2), Vector2i(4, 8), TROUSERS)
		_fill(image, origin + Vector2i(front_x, 43 + left_step / 2), Vector2i(7, 3), BOOTS)
		return
	_fill(image, origin + Vector2i(8, 34 + left_step / 2), Vector2i(7, 12), OUTLINE)
	_fill(image, origin + Vector2i(17, 34 + right_step / 2), Vector2i(7, 12), OUTLINE)
	_fill(image, origin + Vector2i(10, 35 + left_step / 2), Vector2i(4, 8), TROUSERS)
	_fill(image, origin + Vector2i(19, 35 + right_step / 2), Vector2i(4, 8), TROUSERS)
	_fill(image, origin + Vector2i(9, 43 + left_step / 2), Vector2i(6, 3), BOOTS)
	_fill(image, origin + Vector2i(18, 43 + right_step / 2), Vector2i(6, 3), BOOTS)

func _paint_body(image: Image, origin: Vector2i, bob: int) -> void:
	_fill(image, origin + Vector2i(8, 20 + bob), Vector2i(16, 18), OUTLINE)
	_fill(image, origin + Vector2i(10, 21 + bob), Vector2i(12, 15), SHIRT)
	_fill(image, origin + Vector2i(10, 21 + bob), Vector2i(12, 4), SHIRT_LIGHT)
	_fill(image, origin + Vector2i(10, 33 + bob), Vector2i(12, 3), SHIRT_DARK)
	_fill(image, origin + Vector2i(15, 25 + bob), Vector2i(3, 10), PACK_LIGHT)

func _paint_arms(image: Image, origin: Vector2i, direction: String, left_step: int, right_step: int, bob: int) -> void:
	var left_y := bob + (1 if left_step > 0 else 0)
	var right_y := bob + (1 if right_step > 0 else 0)
	if direction == "left":
		_fill_arm(image, origin + Vector2i(5, 22 + left_y), true)
		_fill_arm(image, origin + Vector2i(22, 23 + right_y), false)
	elif direction == "right":
		_fill_arm(image, origin + Vector2i(22, 22 + right_y), false)
		_fill_arm(image, origin + Vector2i(5, 23 + left_y), true)
	else:
		_fill_arm(image, origin + Vector2i(5, 22 + left_y), true)
		_fill_arm(image, origin + Vector2i(22, 22 + right_y), false)

func _fill_arm(image: Image, position: Vector2i, is_left: bool) -> void:
	_fill(image, position, Vector2i(5, 14), OUTLINE)
	_fill(image, position + Vector2i(2 if is_left else 0, 1), Vector2i(3, 9), SHIRT_DARK)
	_fill(image, position + Vector2i(2 if is_left else 0, 10), Vector2i(3, 3), SKIN)

func _paint_head(image: Image, origin: Vector2i, direction: String, bob: int) -> void:
	_circle(image, origin + Vector2i(16, 12 + bob), 10, OUTLINE)
	_circle(image, origin + Vector2i(16, 12 + bob), 8, SKIN)
	_fill(image, origin + Vector2i(8, 4 + bob), Vector2i(16, 5), HAIR)
	_fill(image, origin + Vector2i(11, 1 + bob), Vector2i(11, 4), HAIR_LIGHT)
	if direction == "up":
		_fill(image, origin + Vector2i(9, 7 + bob), Vector2i(14, 8), HAIR)
		_fill(image, origin + Vector2i(10, 14 + bob), Vector2i(12, 4), HAIR_LIGHT)
		return
	if direction == "left":
		_fill(image, origin + Vector2i(8, 7 + bob), Vector2i(4, 10), HAIR)
		_fill(image, origin + Vector2i(10, 10 + bob), Vector2i(2, 2), OUTLINE)
		_set_pixel(image, origin + Vector2i(7, 13 + bob), SKIN_SHADOW)
		return
	if direction == "right":
		_fill(image, origin + Vector2i(20, 7 + bob), Vector2i(4, 10), HAIR)
		_fill(image, origin + Vector2i(20, 10 + bob), Vector2i(2, 2), OUTLINE)
		_set_pixel(image, origin + Vector2i(24, 13 + bob), SKIN_SHADOW)
		return
	_fill(image, origin + Vector2i(9, 7 + bob), Vector2i(3, 8), HAIR)
	_fill(image, origin + Vector2i(20, 7 + bob), Vector2i(3, 8), HAIR)
	_fill(image, origin + Vector2i(11, 11 + bob), Vector2i(2, 2), OUTLINE)
	_fill(image, origin + Vector2i(19, 11 + bob), Vector2i(2, 2), OUTLINE)
	_fill(image, origin + Vector2i(14, 17 + bob), Vector2i(5, 1), Color("8c4a4a"))

func _paint_pack(image: Image, origin: Vector2i, direction: String, bob: int) -> void:
	if direction == "down":
		_fill(image, origin + Vector2i(23, 24 + bob), Vector2i(4, 10), OUTLINE)
		_fill(image, origin + Vector2i(24, 25 + bob), Vector2i(3, 8), PACK)
		return
	if direction == "up":
		_fill(image, origin + Vector2i(11, 22 + bob), Vector2i(10, 13), OUTLINE)
		_fill(image, origin + Vector2i(12, 23 + bob), Vector2i(8, 11), PACK)
		_fill(image, origin + Vector2i(14, 25 + bob), Vector2i(4, 2), PACK_LIGHT)
		return
	var x := 20 if direction == "left" else 8
	_fill(image, origin + Vector2i(x, 24 + bob), Vector2i(5, 10), OUTLINE)
	_fill(image, origin + Vector2i(x + 1, 25 + bob), Vector2i(3, 8), PACK)

func _fill(image: Image, position: Vector2i, size: Vector2i, color: Color) -> void:
	image.fill_rect(Rect2i(position, size), color)

func _set_pixel(image: Image, position: Vector2i, color: Color) -> void:
	if position.x >= 0 and position.x < image.get_width() and position.y >= 0 and position.y < image.get_height():
		image.set_pixelv(position, color)

func _circle(image: Image, center: Vector2i, radius: int, color: Color) -> void:
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			if Vector2i(x, y).distance_squared_to(center) <= radius * radius:
				_set_pixel(image, Vector2i(x, y), color)

func _line(image: Image, from_point: Vector2i, to_point: Vector2i, color: Color, width := 1) -> void:
	var steps := maxi(absi(to_point.x - from_point.x), absi(to_point.y - from_point.y))
	for index in range(steps + 1):
		var ratio := float(index) / float(maxi(steps, 1))
		var point := Vector2i(roundi(lerpf(from_point.x, to_point.x, ratio)), roundi(lerpf(from_point.y, to_point.y, ratio)))
		image.fill_rect(Rect2i(point - Vector2i(width / 2, width / 2), Vector2i(width, width)), color)
