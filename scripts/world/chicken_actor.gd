class_name ChickenActor
extends Node2D

# 小鸡节点只负责可视化和脚底排序；心情、喂食和抚摸规则由 FarmScene 统一保存。
const OUTLINE_COLOR := Color("2b241d")
const BODY_COLOR := Color("f2df9b")
const WING_COLOR := Color("e4c86f")
const COMB_COLOR := Color("d95b48")
const HAPPY_COLOR := Color("f4cc5c")
const SAD_COLOR := Color("8da0b5")
const MOVE_SPEED := 86.0
const IDLE_FRAME_TIME := 0.25
const ANIMAL_ATLAS_PATH := "res://assets/animals/animals_v1.png"
const ANIMAL_FRAME_SIZE := Vector2i(48, 48)
const ANIMAL_TYPES := ["chicken", "duck", "cow", "goat", "sheep"]

var chicken_index := 0
var cell := Vector2i.ZERO
var mood := 60
var is_fed := false
var is_petted := false
var animal_type := "chicken"
var activity_state := "home"
var target_position := Vector2.ZERO
var animation_time := 0.0
var facing_left := false
var is_moving := false
var animal_sprite: Sprite2D

func setup(next_index: int, next_cell: Vector2i, next_mood: int, next_is_fed: bool, next_is_petted: bool, next_animal_type := "chicken", next_activity_state := "home") -> void:
	chicken_index = next_index
	cell = next_cell
	mood = clampi(next_mood, 0, 100)
	is_fed = next_is_fed
	is_petted = next_is_petted
	animal_type = next_animal_type
	activity_state = next_activity_state
	name = "%s_%d" % [animal_type.capitalize(), chicken_index + 1]
	y_sort_enabled = true
	_sync_animal_sprite(0)
	queue_redraw()

func _ready() -> void:
	_setup_animal_sprite()

func uses_atlas() -> bool:
	return animal_sprite != null and animal_sprite.texture != null

func set_target_position(next_position: Vector2, snap := false) -> void:
	target_position = next_position
	if snap or global_position == Vector2.ZERO:
		global_position = target_position

func _process(delta: float) -> void:
	animation_time = fmod(animation_time + delta, 12.0)
	if target_position == Vector2.ZERO:
		is_moving = false
		queue_redraw()
		return
	if global_position.distance_to(target_position) <= 1.0:
		global_position = target_position
		is_moving = false
		queue_redraw()
		return
	is_moving = true
	facing_left = target_position.x < global_position.x
	global_position = global_position.move_toward(target_position, MOVE_SPEED * delta)
	queue_redraw()

func _draw() -> void:
	var fps := 6.0 if is_moving else 4.0
	var frame := int(floor(animation_time * fps + float(chicken_index))) % 4
	var bob_frames := [0.0, -1.0, 0.0, 1.0]
	var bob: float = bob_frames[frame]
	draw_set_transform(Vector2(0, -2), 0.0, Vector2(1.7, 0.55))
	draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_activity_badge(bob)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0) if facing_left else Vector2.ONE)
	var pecking := not is_moving and animal_type in ["chicken", "duck"] and int(floor(animation_time + float(chicken_index) * 0.7)) % 6 == 0 and frame >= 2
	if uses_atlas():
		_draw_animal_status(bob)
		_sync_animal_sprite(frame)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return

	if animal_type == "duck":
		_draw_duck(bob, pecking)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if animal_type == "cow":
		_draw_cow(bob)
		_draw_large_animal_motion(frame)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if animal_type == "goat":
		_draw_goat(bob)
		_draw_large_animal_motion(frame)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if animal_type == "sheep":
		_draw_sheep(bob)
		_draw_large_animal_motion(frame)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	_draw_chicken(bob, pecking)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _setup_animal_sprite() -> void:
	if not ResourceLoader.exists(ANIMAL_ATLAS_PATH):
		return
	var texture := load(ANIMAL_ATLAS_PATH) as Texture2D
	if texture == null:
		return
	animal_sprite = Sprite2D.new()
	animal_sprite.name = "AnimalAtlasSprite"
	animal_sprite.texture = texture
	animal_sprite.region_enabled = true
	animal_sprite.region_rect = Rect2(Vector2.ZERO, Vector2(ANIMAL_FRAME_SIZE))
	animal_sprite.centered = true
	animal_sprite.position = Vector2(0, -24)
	animal_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	animal_sprite.show_behind_parent = true
	add_child(animal_sprite)

func _sync_animal_sprite(frame: int) -> void:
	if not uses_atlas():
		return
	var row := ANIMAL_TYPES.find(animal_type)
	if row < 0:
		animal_sprite.visible = false
		return
	animal_sprite.visible = true
	animal_sprite.region_rect = Rect2(Vector2(frame * ANIMAL_FRAME_SIZE.x, row * ANIMAL_FRAME_SIZE.y), Vector2(ANIMAL_FRAME_SIZE))
	animal_sprite.flip_h = facing_left

func _draw_activity_badge(bob: float) -> void:
	match activity_state:
		"pasture":
			draw_circle(Vector2(-14, -34 + bob), 2.6, Color("83d66a"))
		"returning":
			draw_polygon(PackedVector2Array([Vector2(-16, -34 + bob), Vector2(-10, -37 + bob), Vector2(-10, -31 + bob)]), PackedColorArray([Color("d6b46a")]))
		"inside":
			draw_rect(Rect2(Vector2(-17, -37 + bob), Vector2(6, 6)), Color("8f7a5b"))
		_:
			pass

func _draw_animal_status(bob: float) -> void:
	var center := Vector2(2, -40 + bob) if animal_type in ["cow", "goat", "sheep"] else Vector2(0, -35 + bob)
	if is_petted:
		draw_circle(center + Vector2(-10, 0), 3.0, Color("f08ab2"))
		draw_circle(center + Vector2(10, 0), 3.0, Color("f08ab2"))
	elif is_fed:
		draw_circle(center, 2.5, HAPPY_COLOR)
	elif mood < 30:
		draw_circle(center, 2.5, SAD_COLOR)

# 动物节点只负责外观表现；真实心情、喂食和抚摸数据都由 FarmScene 保存。
func _draw_chicken(bob: float, pecking := false) -> void:
	var head_drop := 7.0 if pecking else 0.0
	draw_circle(Vector2(0, -13 + bob), 10.0, OUTLINE_COLOR)
	draw_circle(Vector2(0, -13 + bob), 8.0, BODY_COLOR)
	draw_circle(Vector2(-5, -12 + bob), 4.0, WING_COLOR)
	draw_circle(Vector2(3, -22 + bob + head_drop), 6.0, OUTLINE_COLOR)
	draw_circle(Vector2(3, -22 + bob + head_drop), 4.5, BODY_COLOR)
	draw_circle(Vector2(0, -29 + bob + head_drop), 2.0, COMB_COLOR)
	draw_circle(Vector2(4, -30 + bob + head_drop), 2.0, COMB_COLOR)
	draw_polygon(PackedVector2Array([Vector2(8, -22 + bob + head_drop), Vector2(13, -20 + bob + head_drop), Vector2(8, -18 + bob + head_drop)]), PackedColorArray([Color("e09a3b")]))
	draw_circle(Vector2(5, -23 + bob + head_drop), 1.2, OUTLINE_COLOR)
	draw_line(Vector2(-4, -4 + bob), Vector2(-4, 0 + bob), OUTLINE_COLOR, 2.0)
	draw_line(Vector2(4, -4 + bob), Vector2(4, 0 + bob), OUTLINE_COLOR, 2.0)

	if is_petted:
		draw_circle(Vector2(-10, -31 + bob), 3.0, Color("f08ab2"))
		draw_circle(Vector2(10, -31 + bob), 3.0, Color("f08ab2"))
	elif is_fed:
		draw_circle(Vector2(0, -35 + bob), 2.5, HAPPY_COLOR)
	elif mood < 30:
		draw_circle(Vector2(0, -35 + bob), 2.5, SAD_COLOR)

func _draw_duck(bob: float, pecking := false) -> void:
	var duck_body := Color("d8edf2")
	var duck_wing := Color("a9d4df")
	var bill := Color("e6a33f")
	var head_drop := 7.0 if pecking else 0.0
	draw_circle(Vector2(0, -12 + bob), 10.0, OUTLINE_COLOR)
	draw_circle(Vector2(0, -12 + bob), 8.0, duck_body)
	draw_circle(Vector2(-5, -11 + bob), 4.0, duck_wing)
	draw_circle(Vector2(4, -21 + bob + head_drop), 6.0, OUTLINE_COLOR)
	draw_circle(Vector2(4, -21 + bob + head_drop), 4.5, duck_body)
	draw_polygon(PackedVector2Array([Vector2(8, -21 + bob + head_drop), Vector2(15, -19 + bob + head_drop), Vector2(8, -17 + bob + head_drop)]), PackedColorArray([bill]))
	draw_circle(Vector2(5, -23 + bob + head_drop), 1.2, OUTLINE_COLOR)
	draw_line(Vector2(-4, -4 + bob), Vector2(-4, 0 + bob), OUTLINE_COLOR, 2.0)
	draw_line(Vector2(4, -4 + bob), Vector2(4, 0 + bob), OUTLINE_COLOR, 2.0)
	if is_petted:
		draw_circle(Vector2(-10, -31 + bob), 3.0, Color("f08ab2"))
		draw_circle(Vector2(10, -31 + bob), 3.0, Color("f08ab2"))
	elif is_fed:
		draw_circle(Vector2(0, -35 + bob), 2.5, HAPPY_COLOR)
	elif mood < 30:
		draw_circle(Vector2(0, -35 + bob), 2.5, SAD_COLOR)

func _draw_large_animal_motion(frame: int) -> void:
	var tail_y := -20.0 + float([-2, 0, 2, 0][frame])
	draw_line(Vector2(-9, -20), Vector2(-16, tail_y), OUTLINE_COLOR, 2.0)
	if is_moving:
		var step := -2.0 if frame % 2 == 0 else 2.0
		draw_line(Vector2(-7, -1), Vector2(-7 + step, 2), OUTLINE_COLOR, 2.0)

func _draw_cow(bob: float) -> void:
	var cow_body := Color("f4efe4")
	var cow_spot := Color("5a4034")
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(2.1, 0.7))
	draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.16))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2(0, -14 + bob), 12.0, OUTLINE_COLOR)
	draw_circle(Vector2(0, -14 + bob), 10.0, cow_body)
	draw_circle(Vector2(-5, -13 + bob), 4.0, cow_spot)
	draw_circle(Vector2(5, -17 + bob), 3.0, cow_spot)
	draw_circle(Vector2(5, -25 + bob), 7.0, OUTLINE_COLOR)
	draw_circle(Vector2(5, -25 + bob), 5.5, cow_body)
	draw_polygon(PackedVector2Array([Vector2(0, -31 + bob), Vector2(-5, -36 + bob), Vector2(-2, -28 + bob)]), PackedColorArray([Color("d3b780")]))
	draw_polygon(PackedVector2Array([Vector2(8, -31 + bob), Vector2(13, -36 + bob), Vector2(10, -28 + bob)]), PackedColorArray([Color("d3b780")]))
	draw_circle(Vector2(7, -26 + bob), 1.2, OUTLINE_COLOR)
	draw_circle(Vector2(8, -21 + bob), 3.0, Color("d9a0a0"))
	draw_line(Vector2(-6, -4 + bob), Vector2(-6, 1 + bob), OUTLINE_COLOR, 2.0)
	draw_line(Vector2(4, -4 + bob), Vector2(4, 1 + bob), OUTLINE_COLOR, 2.0)
	if is_petted:
		draw_circle(Vector2(-12, -35 + bob), 3.0, Color("f08ab2"))
		draw_circle(Vector2(14, -35 + bob), 3.0, Color("f08ab2"))
	elif is_fed:
		draw_circle(Vector2(2, -40 + bob), 2.5, HAPPY_COLOR)
	elif mood < 30:
		draw_circle(Vector2(2, -40 + bob), 2.5, SAD_COLOR)

func _draw_goat(bob: float) -> void:
	var goat_body := Color("d9d0bb")
	var goat_face := Color("b8aa8f")
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.9, 0.65))
	draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.16))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2(-1, -14 + bob), 11.0, OUTLINE_COLOR)
	draw_circle(Vector2(-1, -14 + bob), 9.0, goat_body)
	draw_circle(Vector2(6, -25 + bob), 6.5, OUTLINE_COLOR)
	draw_circle(Vector2(6, -25 + bob), 5.0, goat_face)
	draw_polygon(PackedVector2Array([Vector2(1, -31 + bob), Vector2(-3, -39 + bob), Vector2(4, -32 + bob)]), PackedColorArray([Color("d8c37a")]))
	draw_polygon(PackedVector2Array([Vector2(10, -31 + bob), Vector2(16, -39 + bob), Vector2(13, -31 + bob)]), PackedColorArray([Color("d8c37a")]))
	draw_line(Vector2(7, -20 + bob), Vector2(7, -16 + bob), OUTLINE_COLOR, 2.0)
	draw_circle(Vector2(8, -26 + bob), 1.1, OUTLINE_COLOR)
	draw_line(Vector2(-7, -4 + bob), Vector2(-7, 1 + bob), OUTLINE_COLOR, 2.0)
	draw_line(Vector2(4, -4 + bob), Vector2(4, 1 + bob), OUTLINE_COLOR, 2.0)
	if is_petted:
		draw_circle(Vector2(-12, -35 + bob), 3.0, Color("f08ab2"))
		draw_circle(Vector2(14, -35 + bob), 3.0, Color("f08ab2"))
	elif is_fed:
		draw_circle(Vector2(2, -40 + bob), 2.5, HAPPY_COLOR)
	elif mood < 30:
		draw_circle(Vector2(2, -40 + bob), 2.5, SAD_COLOR)

func _draw_sheep(bob: float) -> void:
	var wool := Color("f2eee4")
	var face := Color("6f5b4a")
	draw_set_transform(Vector2(0, -1), 0.0, Vector2(1.9, 0.65))
	draw_circle(Vector2.ZERO, 6.0, Color(0, 0, 0, 0.16))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for offset in [Vector2(-8, -14), Vector2(-2, -18), Vector2(5, -15), Vector2(-3, -10), Vector2(4, -9)]:
		draw_circle(offset + Vector2(0, bob), 7.0, OUTLINE_COLOR)
		draw_circle(offset + Vector2(0, bob), 5.5, wool)
	draw_circle(Vector2(7, -24 + bob), 6.0, OUTLINE_COLOR)
	draw_circle(Vector2(7, -24 + bob), 4.7, face)
	draw_circle(Vector2(8, -25 + bob), 1.1, Color("17120e"))
	draw_line(Vector2(-7, -4 + bob), Vector2(-7, 1 + bob), OUTLINE_COLOR, 2.0)
	draw_line(Vector2(4, -4 + bob), Vector2(4, 1 + bob), OUTLINE_COLOR, 2.0)
	if is_petted:
		draw_circle(Vector2(-12, -35 + bob), 3.0, Color("f08ab2"))
		draw_circle(Vector2(14, -35 + bob), 3.0, Color("f08ab2"))
	elif is_fed:
		draw_circle(Vector2(2, -40 + bob), 2.5, HAPPY_COLOR)
	elif mood < 30:
		draw_circle(Vector2(2, -40 + bob), 2.5, SAD_COLOR)
