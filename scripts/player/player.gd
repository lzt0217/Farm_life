extends CharacterBody2D

# 玩家负责输入、移动和动画状态；工具表现拆到 ToolVisual 子节点。
signal use_tool_requested(world_position: Vector2, facing_direction: Vector2)
signal plant_seed_requested(world_position: Vector2, facing_direction: Vector2)
signal water_crop_requested(world_position: Vector2, facing_direction: Vector2)
signal sleep_requested
signal harvest_requested(world_position: Vector2, facing_direction: Vector2)
signal deposit_requested(world_position: Vector2, facing_direction: Vector2)
signal buy_seed_requested(world_position: Vector2, facing_direction: Vector2)
signal save_requested
signal load_requested
signal language_toggle_requested
signal active_tool_requested(world_position: Vector2, facing_direction: Vector2)
signal active_tool_released(world_position: Vector2, facing_direction: Vector2)
signal eat_food_requested

class PlayerPixelOverlay extends Node2D:
	const OUTLINE := Color("262626")
	var owner_player: CharacterBody2D

	func _process(_delta: float) -> void:
		if owner_player != null:
			queue_redraw()

	func _draw() -> void:
		if owner_player == null:
			return
		var facing: Vector2 = owner_player.facing_direction
		var moving := owner_player.velocity.length() > 1.0
		var step_offset := sin(Time.get_ticks_msec() / 120.0) * 1.4 if moving else 0.0
		_draw_shadow()
		_draw_legs(step_offset, moving)
		_draw_body(step_offset)
		_draw_arms(step_offset, moving)
		_draw_head(step_offset, facing)
		_draw_pack(step_offset)

	func _draw_shadow() -> void:
		draw_set_transform(Vector2(0, -4), 0.0, Vector2(1.9, 0.52))
		draw_circle(Vector2.ZERO, 6.4, Color(0, 0, 0, 0.24))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	func _draw_body(step_offset: float) -> void:
		var top := -29 + step_offset
		draw_rect(Rect2(Vector2(-9, top - 1), Vector2(18, 23)), OUTLINE)
		draw_rect(Rect2(Vector2(-7, top), Vector2(14, 5)), Color("5f8fc8"))
		draw_rect(Rect2(Vector2(-7, top + 4), Vector2(14, 16)), Color("3d6ea6"))
		draw_rect(Rect2(Vector2(-7, top + 17), Vector2(14, 4)), Color("2f527c"))
		draw_rect(Rect2(Vector2(-2, top + 5), Vector2(4, 15)), Color("d7b15b"))

	func _draw_arms(step_offset: float, moving: bool) -> void:
		var left_bob := 1.0 if moving and step_offset > 0.0 else 0.0
		var right_bob := 1.0 if moving and step_offset < 0.0 else 0.0
		draw_rect(Rect2(Vector2(-14, -25 + step_offset + left_bob), Vector2(5, 18)), OUTLINE)
		draw_rect(Rect2(Vector2(9, -25 + step_offset + right_bob), Vector2(5, 18)), OUTLINE)
		draw_rect(Rect2(Vector2(-12, -24 + step_offset + left_bob), Vector2(3, 13)), Color("315b8a"))
		draw_rect(Rect2(Vector2(9, -24 + step_offset + right_bob), Vector2(3, 13)), Color("315b8a"))
		draw_rect(Rect2(Vector2(-12, -12 + step_offset + left_bob), Vector2(3, 4)), Color("f0c27b"))
		draw_rect(Rect2(Vector2(9, -12 + step_offset + right_bob), Vector2(3, 4)), Color("f0c27b"))

	func _draw_legs(step_offset: float, moving: bool) -> void:
		var left_step := 1.0 if moving and step_offset > 0.0 else 0.0
		var right_step := 1.0 if moving and step_offset < 0.0 else 0.0
		draw_rect(Rect2(Vector2(-9, -11 + left_step), Vector2(7, 12)), OUTLINE)
		draw_rect(Rect2(Vector2(2, -11 + right_step), Vector2(7, 12)), OUTLINE)
		draw_rect(Rect2(Vector2(-7, -10 + left_step), Vector2(4, 8)), Color("38404a"))
		draw_rect(Rect2(Vector2(3, -10 + right_step), Vector2(4, 8)), Color("38404a"))
		draw_rect(Rect2(Vector2(-8, -3 + left_step), Vector2(6, 4)), Color("2b3037"))
		draw_rect(Rect2(Vector2(2, -3 + right_step), Vector2(6, 4)), Color("2b3037"))

	func _draw_head(step_offset: float, facing: Vector2) -> void:
		var center := Vector2(0, -39 + step_offset)
		draw_circle(center, 10.0, OUTLINE)
		draw_circle(center, 7.8, Color("f0c27b"))
		_draw_hair(center)
		if facing != Vector2.UP:
			draw_circle(center + Vector2(-3, 0), 1.2, OUTLINE)
			draw_circle(center + Vector2(3, 0), 1.2, OUTLINE)
			draw_line(center + Vector2(-3, 5), center + Vector2(3, 5), Color("8c4a4a"), 1.0)
		else:
			draw_rect(Rect2(center + Vector2(-7, -7), Vector2(14, 5)), Color("5b3925"))

	func _draw_hair(center: Vector2) -> void:
		draw_rect(Rect2(center + Vector2(-8, -9), Vector2(16, 5)), Color("5b3925"))
		draw_rect(Rect2(center + Vector2(-6, -12), Vector2(12, 4)), Color("6d452c"))
		draw_circle(center + Vector2(-7, -2), 2.8, Color("5b3925"))
		draw_circle(center + Vector2(7, -2), 2.2, Color("5b3925"))

	func _draw_pack(step_offset: float) -> void:
		draw_rect(Rect2(Vector2(8, -26 + step_offset), Vector2(6, 12)), OUTLINE)
		draw_rect(Rect2(Vector2(9, -25 + step_offset), Vector2(4, 10)), Color("9b6232"))
		draw_rect(Rect2(Vector2(10, -22 + step_offset), Vector2(2, 2)), Color("d7b15b"))

@export var speed := 150.0

const PLAYER_SPRITE_PATH := "res://assets/characters/player_v1.png"
const PLAYER_SPRITE_FRAMES_PATH := "res://assets/characters/player_sprite_frames.tres"
const PLAYER_FRAME_SIZE := Vector2i(32, 48)
const PLAYER_VISUAL_OFFSET := Vector2(0, -24)
const TOOL_VISUAL_OFFSET := Vector2(0, -24)
const TOOL_ACTION_DURATION := 0.24

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var tool_visual: ToolVisual = $ToolVisual
@onready var foot_point: Marker2D = $FootPoint
@onready var interaction_origin: Marker2D = $InteractionOrigin

var facing_direction := Vector2.DOWN
var input_enabled := true
var fishing_cast_charging := false
var animation_state := "idle"
var animation_direction := "down"
var action_time := 0.0
var pixel_overlay: PlayerPixelOverlay

func _ready() -> void:
	_apply_foot_based_offsets()
	_setup_sprite_frames()
	_setup_pixel_overlay()
	_play_current_animation()

func _physics_process(delta: float) -> void:
	if _is_tool_action_playing():
		velocity = Vector2.ZERO
		_update_tool_action(delta)
		move_and_slide()
		return

	if not input_enabled or fishing_cast_charging:
		velocity = Vector2.ZERO
		_update_animation(Vector2.ZERO)
		move_and_slide()
		return

	var direction := _get_move_direction()
	velocity = direction * speed
	move_and_slide()

	if direction != Vector2.ZERO:
		# 保留最近一次四方向朝向，用于格子交互。
		facing_direction = _get_cardinal_direction(direction)
	_update_animation(direction)

func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled or _is_tool_action_playing():
		return

	if event.is_action_pressed("use_tool"):
		active_tool_requested.emit(get_foot_world_position(), facing_direction)
		get_viewport().set_input_as_handled()
	elif event.is_action_released("use_tool"):
		active_tool_released.emit(get_foot_world_position(), facing_direction)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("plant_seed"):
		plant_seed_requested.emit(get_foot_world_position(), facing_direction)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("water_crop"):
		water_crop_requested.emit(get_foot_world_position(), facing_direction)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("harvest_crop"):
		harvest_requested.emit(get_foot_world_position(), facing_direction)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("deposit_sell_box"):
		deposit_requested.emit(get_foot_world_position(), facing_direction)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("buy_seed"):
		buy_seed_requested.emit(get_foot_world_position(), facing_direction)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("save_game"):
		save_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("load_game"):
		load_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_language"):
		language_toggle_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("eat_food"):
		eat_food_requested.emit()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("sleep_next_day"):
		sleep_requested.emit()
		get_viewport().set_input_as_handled()

# 同时支持方向键和 WASD 移动，实际按键可在设置里改。
func _get_move_direction() -> Vector2:
	var direction := Vector2.ZERO
	direction.x = Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	direction.y = Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	return direction.normalized()

# 将移动方向压成四方向，保证工具只作用于相邻一格。
func _get_cardinal_direction(direction: Vector2) -> Vector2:
	if absf(direction.x) > absf(direction.y):
		return Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if direction.y > 0.0 else Vector2.UP

func _update_animation(direction: Vector2) -> void:
	var next_state := "walk" if direction != Vector2.ZERO else "idle"
	var next_direction := _direction_name(facing_direction)
	if next_state == animation_state and next_direction == animation_direction:
		return

	animation_state = next_state
	animation_direction = next_direction
	_play_current_animation()

func play_tool_action(tool_id: String) -> void:
	animation_state = "use_tool"
	animation_direction = _direction_name(facing_direction)
	action_time = 0.0
	velocity = Vector2.ZERO
	_play_current_animation()
	tool_visual.play(tool_id, facing_direction)

# 玩家节点原点代表脚底，格子交互和 Y 排序都使用这个稳定位置。
func get_foot_world_position() -> Vector2:
	if foot_point == null:
		return global_position
	return foot_point.global_position

func _apply_foot_based_offsets() -> void:
	animated_sprite.centered = true
	animated_sprite.position = PLAYER_VISUAL_OFFSET
	animated_sprite.visible = _has_required_sprite_frames(animated_sprite.sprite_frames)
	tool_visual.position = TOOL_VISUAL_OFFSET
	tool_visual.z_index = 2
	if foot_point != null:
		foot_point.position = Vector2.ZERO
	if interaction_origin != null:
		interaction_origin.position = Vector2(0, -16)

func _setup_pixel_overlay() -> void:
	pixel_overlay = get_node_or_null("PlayerPixelOverlay") as PlayerPixelOverlay
	if pixel_overlay == null:
		pixel_overlay = PlayerPixelOverlay.new()
		pixel_overlay.name = "PlayerPixelOverlay"
		add_child(pixel_overlay)
	pixel_overlay.owner_player = self
	pixel_overlay.z_index = 1
	pixel_overlay.visible = not animated_sprite.visible
	pixel_overlay.set_process(pixel_overlay.visible)

func _update_tool_action(delta: float) -> void:
	action_time += delta
	_update_tool_body_pose()
	if action_time >= TOOL_ACTION_DURATION:
		animation_state = "idle"
		action_time = 0.0
		_reset_player_body_pose()
		_play_current_animation()

func _is_tool_action_playing() -> bool:
	return animation_state == "use_tool"

func _play_current_animation() -> void:
	var animation_name := "%s_%s" % [animation_state if animation_state != "use_tool" else "idle", animation_direction]
	if animated_sprite.sprite_frames != null and animated_sprite.sprite_frames.has_animation(animation_name):
		animated_sprite.play(animation_name)
	if animation_state != "use_tool":
		_reset_player_body_pose()

func _update_tool_body_pose() -> void:
	if animated_sprite == null or not animated_sprite.visible:
		return
	var progress := clampf(action_time / TOOL_ACTION_DURATION, 0.0, 1.0)
	var reach := int(round(sin(progress * PI) * 3.0))
	animated_sprite.position = PLAYER_VISUAL_OFFSET + Vector2(roundi(facing_direction.x * reach), roundi(facing_direction.y * reach))

func _reset_player_body_pose() -> void:
	if animated_sprite != null:
		animated_sprite.position = PLAYER_VISUAL_OFFSET

func _setup_sprite_frames() -> void:
	if _has_required_sprite_frames(animated_sprite.sprite_frames):
		_apply_foot_based_offsets()
		return

	var resource_frames := _load_player_sprite_frames()
	if _has_required_sprite_frames(resource_frames):
		animated_sprite.sprite_frames = resource_frames
		_apply_foot_based_offsets()
		return

	var texture := _load_player_texture()
	if texture == null:
		texture = _generate_fallback_player_texture()

	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	for direction in ["down", "up", "left", "right"]:
		_add_animation_frames(frames, texture, "idle_%s" % direction, direction, [0], 1.0, false)
		_add_animation_frames(frames, texture, "walk_%s" % direction, direction, [1, 2], 6.0, true)
	animated_sprite.sprite_frames = frames
	_apply_foot_based_offsets()

func _has_required_sprite_frames(frames: SpriteFrames) -> bool:
	return frames != null and frames.has_animation("idle_down") and frames.has_animation("walk_down")

func _load_player_sprite_frames() -> SpriteFrames:
	if ResourceLoader.exists(PLAYER_SPRITE_FRAMES_PATH):
		return load(PLAYER_SPRITE_FRAMES_PATH) as SpriteFrames
	return null

func _load_player_texture() -> Texture2D:
	if ResourceLoader.exists(PLAYER_SPRITE_PATH):
		return load(PLAYER_SPRITE_PATH) as Texture2D
	return null

func _add_animation_frames(frames: SpriteFrames, texture: Texture2D, animation_name: String, direction: String, columns: Array, fps: float, loop: bool) -> void:
	frames.add_animation(animation_name)
	frames.set_animation_speed(animation_name, fps)
	frames.set_animation_loop(animation_name, loop)
	var row := _row_for_direction(direction)
	for column in columns:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(Vector2(column * PLAYER_FRAME_SIZE.x, row * PLAYER_FRAME_SIZE.y), Vector2(PLAYER_FRAME_SIZE))
		frames.add_frame(animation_name, atlas)

func _row_for_direction(direction: String) -> int:
	match direction:
		"up":
			return 1
		"left":
			return 2
		"right":
			return 3
		_:
			return 0

func _direction_name(direction: Vector2) -> String:
	if direction == Vector2.UP:
		return "up"
	if direction == Vector2.LEFT:
		return "left"
	if direction == Vector2.RIGHT:
		return "right"
	return "down"

func _generate_fallback_player_texture() -> Texture2D:
	var image := Image.create(PLAYER_FRAME_SIZE.x * 3, PLAYER_FRAME_SIZE.y * 4, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for row in range(4):
		for column in range(3):
			_paint_fallback_frame(image, Vector2i(column, row))
	return ImageTexture.create_from_image(image)

func _paint_fallback_frame(image: Image, frame: Vector2i) -> void:
	var origin := frame * PLAYER_FRAME_SIZE
	_rect(image, origin + Vector2i(9, 30), Vector2i(5, 12), Color("38404a"))
	_rect(image, origin + Vector2i(18, 30), Vector2i(5, 12), Color("38404a"))
	_rect(image, origin + Vector2i(8, 21), Vector2i(16, 16), Color("262626"))
	_rect(image, origin + Vector2i(10, 23), Vector2i(12, 12), Color("3d6ea6"))
	_circle(image, origin + Vector2i(16, 14), 9, Color("262626"))
	_circle(image, origin + Vector2i(16, 14), 7, Color("f0c27b"))
	_rect(image, origin + Vector2i(9, 6), Vector2i(14, 5), Color("5b3925"))

func _rect(image: Image, position: Vector2i, size: Vector2i, color: Color) -> void:
	image.fill_rect(Rect2i(position, size), color)

func _circle(image: Image, center: Vector2i, radius: int, color: Color) -> void:
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			if x < 0 or x >= image.get_width() or y < 0 or y >= image.get_height():
				continue
			if Vector2i(x, y).distance_squared_to(center) <= radius * radius:
				image.set_pixel(x, y, color)

func set_input_enabled(enabled: bool) -> void:
	input_enabled = enabled
	if not input_enabled:
		velocity = Vector2.ZERO

func set_fishing_cast_charging(enabled: bool) -> void:
	# 蓄力抛竿期间锁住移动，但保留输入事件以便松开按键完成抛竿。
	fishing_cast_charging = enabled
	if fishing_cast_charging:
		velocity = Vector2.ZERO
		_update_animation(Vector2.ZERO)
