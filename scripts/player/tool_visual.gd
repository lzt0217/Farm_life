class_name ToolVisual
extends Node2D

# ToolVisual 管理独立工具动画，优先使用 SpriteFrames，缺资源时保留绘制兜底。
const OUTLINE_COLOR := Color("262626")
const TOOL_COLOR := Color("c9a66b")
const TOOL_ACTION_DURATION := 0.24
const TOOL_SPRITE_FRAMES_PATH := "res://assets/characters/tool_actions_sprite_frames.tres"

@onready var action_sprite: AnimatedSprite2D = $ToolActionSprite

var action_tool := ""
var facing_direction := Vector2.DOWN
var animation_direction := "down"
var action_time := 0.0
var action_duration := TOOL_ACTION_DURATION

func _ready() -> void:
	visible = false
	_setup_tool_sprite_frames()
	if action_sprite.sprite_frames != null:
		action_sprite.visible = false
	set_process(false)

func play(tool_id: String, direction: Vector2) -> void:
	action_tool = tool_id
	facing_direction = direction
	animation_direction = _direction_name(direction)
	action_time = 0.0
	visible = true
	set_process(true)
	_play_sprite_animation()
	queue_redraw()

func stop() -> void:
	action_tool = ""
	action_time = 0.0
	visible = false
	if action_sprite != null:
		action_sprite.stop()
		action_sprite.visible = false
	set_process(false)
	queue_redraw()

func is_playing() -> bool:
	return visible and not action_tool.is_empty()

func _process(delta: float) -> void:
	action_time += delta
	if action_time >= action_duration:
		stop()
		return
	queue_redraw()

func _draw() -> void:
	if action_sprite != null and action_sprite.visible:
		return

	match action_tool:
		"hoe":
			_draw_hoe_action()
		"seed":
			_draw_seed_action()
		"water":
			_draw_water_action()
		"harvest":
			_draw_harvest_action()
		"axe":
			_draw_axe_action()
		"pickaxe":
			_draw_pickaxe_action()
		"scythe":
			_draw_scythe_action()

func _setup_tool_sprite_frames() -> void:
	if action_sprite.sprite_frames == null and ResourceLoader.exists(TOOL_SPRITE_FRAMES_PATH):
		action_sprite.sprite_frames = load(TOOL_SPRITE_FRAMES_PATH) as SpriteFrames
	action_sprite.centered = true
	action_sprite.position = Vector2.ZERO

func _play_sprite_animation() -> void:
	if action_sprite == null or action_sprite.sprite_frames == null:
		return

	var animation_name := "%s_%s" % [action_tool, animation_direction]
	if not action_sprite.sprite_frames.has_animation(animation_name):
		action_sprite.visible = false
		queue_redraw()
		return

	action_sprite.visible = true
	action_sprite.play(animation_name)

func _draw_hoe_action() -> void:
	var start := _tool_hand_position()
	var end := start + facing_direction * (16.0 + _progress() * 10.0)
	draw_line(start, end, OUTLINE_COLOR, 5.0)
	draw_line(start, end, Color("8a5a35"), 3.0)
	draw_line(end, end + Vector2(-facing_direction.y, facing_direction.x) * 9.0, Color("b8b8a8"), 4.0)

func _draw_seed_action() -> void:
	var seed_center := _tool_hand_position() + facing_direction * (10.0 + _progress() * 8.0)
	draw_circle(seed_center, 4.0, OUTLINE_COLOR)
	draw_circle(seed_center, 2.5, Color("7b4c2a"))

func _draw_water_action() -> void:
	var can_center := _tool_hand_position() + facing_direction * 8.0
	draw_rect(Rect2(can_center + Vector2(-8, -5), Vector2(16, 11)), OUTLINE_COLOR)
	draw_rect(Rect2(can_center + Vector2(-6, -3), Vector2(12, 8)), Color("4e9ad0"))
	for index in range(3):
		var drop := can_center + facing_direction * (14.0 + index * 5.0 + _progress() * 4.0)
		draw_circle(drop, 2.0, Color("7cc9f2"))

func _draw_harvest_action() -> void:
	var start := _tool_hand_position()
	var side := Vector2(-facing_direction.y, facing_direction.x)
	var end := start + facing_direction * 13.0 + side * (8.0 - _progress() * 16.0)
	draw_line(start, end, OUTLINE_COLOR, 5.0)
	draw_line(start, end, TOOL_COLOR, 3.0)
	draw_circle(end, 4.0, Color("d7ec5c"))

func _draw_axe_action() -> void:
	var start := _tool_hand_position()
	var end := start + facing_direction * (15.0 + _progress() * 12.0)
	var side := Vector2(-facing_direction.y, facing_direction.x)
	draw_line(start, end, OUTLINE_COLOR, 5.0)
	draw_line(start, end, Color("8a5a35"), 3.0)
	draw_line(end - side * 6.0, end + side * 8.0, Color("b8b8a8"), 6.0)

func _draw_pickaxe_action() -> void:
	var start := _tool_hand_position()
	var end := start + facing_direction * (16.0 + _progress() * 10.0)
	var side := Vector2(-facing_direction.y, facing_direction.x)
	draw_line(start, end, OUTLINE_COLOR, 5.0)
	draw_line(start, end, Color("8a5a35"), 3.0)
	draw_line(end - side * 11.0, end + side * 11.0, Color("b8b8a8"), 4.0)

func _draw_scythe_action() -> void:
	var start := _tool_hand_position()
	var side := Vector2(-facing_direction.y, facing_direction.x)
	var swing := side * lerpf(12.0, -12.0, _progress())
	var end := start + facing_direction * 13.0 + swing
	draw_line(start, end, OUTLINE_COLOR, 5.0)
	draw_line(start, end, Color("8a5a35"), 3.0)
	draw_arc(end, 10.0, -1.7, 1.7, 12, Color("d8d8c8"), 3.0)

func _tool_hand_position() -> Vector2:
	match animation_direction:
		"up":
			return Vector2(0, -11)
		"left":
			return Vector2(-13, -3)
		"right":
			return Vector2(13, -3)
		_:
			return Vector2(0, 8)

func _progress() -> float:
	return clampf(action_time / action_duration, 0.0, 1.0)

func _direction_name(direction: Vector2) -> String:
	if direction == Vector2.UP:
		return "up"
	if direction == Vector2.LEFT:
		return "left"
	if direction == Vector2.RIGHT:
		return "right"
	return "down"
