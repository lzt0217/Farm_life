class_name NpcActor
extends CharacterBody2D

# 第一版 NPC 使用程序化绘制，后续可以替换成 AnimatedSprite2D/SpriteFrames。
const WALK_SPEED := 70.0
const ARRIVE_DISTANCE := 3.0
const OUTLINE_COLOR := Color("262626")

var npc_name := "Mira"
var npc_id := "mira"
var current_cell := Vector2i.ZERO
var target_position := Vector2.ZERO
var schedule_label := ""
var is_indoors := false
var facing_direction := Vector2.DOWN
var body_color := Color("b85c6a")
var accent_color := Color("f1d86a")
var skin_color := Color("e6b07a")
var hair_color := Color("4b2f24")
var season_index := 0
var festival_outfit := false
var story_emotion := ""

func _ready() -> void:
	y_sort_enabled = true
	target_position = global_position
	queue_redraw()

func setup(next_name: String, start_cell: Vector2i, start_position: Vector2) -> void:
	npc_name = next_name
	current_cell = start_cell
	global_position = start_position
	target_position = start_position
	visible = true
	queue_redraw()

func set_identity(next_npc_id: String) -> void:
	npc_id = next_npc_id
	queue_redraw()

func set_visual_context(next_season_index: int, next_festival_outfit: bool) -> void:
	if season_index == next_season_index and festival_outfit == next_festival_outfit:
		return
	season_index = next_season_index
	festival_outfit = next_festival_outfit
	queue_redraw()

func set_story_emotion(emotion: String) -> void:
	story_emotion = emotion
	queue_redraw()

func set_palette(next_body_color: Color, next_accent_color: Color, next_hair_color: Color, next_skin_color := Color("e6b07a")) -> void:
	body_color = next_body_color
	# 不同 NPC 先用程序化配色区分，后续可替换为 SpriteFrames。
	body_color = next_body_color
	accent_color = next_accent_color
	hair_color = next_hair_color
	skin_color = next_skin_color
	queue_redraw()

func set_target_cell(cell: Vector2i, world_position: Vector2, label: String, indoors := false) -> void:
	current_cell = cell
	target_position = world_position
	schedule_label = label
	is_indoors = indoors
	visible = not is_indoors
	queue_redraw()

func get_schedule_label() -> String:
	return schedule_label

func _physics_process(_delta: float) -> void:
	if is_indoors:
		velocity = Vector2.ZERO
		return

	var offset := target_position - global_position
	if offset.length() <= ARRIVE_DISTANCE:
		velocity = Vector2.ZERO
		global_position = target_position
		queue_redraw()
		return

	facing_direction = _cardinal_direction(offset)
	velocity = offset.normalized() * WALK_SPEED
	move_and_slide()
	queue_redraw()

func _draw() -> void:
	if is_indoors:
		return

	var step_offset := sin(Time.get_ticks_msec() / 120.0) * 1.5 * _walk_bob_scale() if velocity.length() > 1.0 else 0.0
	var body_width := _body_width()
	var body_height := _body_height()
	_draw_pixel_shadow()
	_draw_pixel_legs(step_offset)
	_draw_back_silhouette(step_offset, body_width, body_height)
	_draw_pixel_body(step_offset, body_width, body_height)
	_draw_pixel_arms(step_offset, body_width, body_height)
	_draw_outfit_detail(step_offset, body_width, body_height)
	draw_circle(Vector2(0, -39 + step_offset), _head_radius() + 2.0, OUTLINE_COLOR)
	draw_circle(Vector2(0, -39 + step_offset), _head_radius(), skin_color)
	_draw_hair(step_offset)
	_draw_face(step_offset)
	_draw_identity_prop(step_offset, body_width, body_height)

func _draw_pixel_shadow() -> void:
	draw_set_transform(Vector2(0, -4), 0.0, Vector2(1.9, 0.52))
	draw_circle(Vector2.ZERO, 6.4, Color(0, 0, 0, 0.24))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_pixel_body(step_offset: float, body_width: float, body_height: float) -> void:
	var top := -29 + step_offset
	draw_rect(Rect2(Vector2(-body_width * 0.5 - 3, top - 1), Vector2(body_width + 6, body_height + 5)), OUTLINE_COLOR)
	draw_rect(Rect2(Vector2(-body_width * 0.5 - 1, top), Vector2(body_width + 2, 4)), _shade(body_color, 1.10))
	draw_rect(Rect2(Vector2(-body_width * 0.5, top + 3), Vector2(body_width, body_height - 2)), body_color)
	draw_rect(Rect2(Vector2(-body_width * 0.5, top + body_height - 3), Vector2(body_width, 3)), _shade(body_color, 0.72))
	match _npc_style_id():
		"mira":
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 2, top + body_height - 1), Vector2(body_width + 4, 4)), OUTLINE_COLOR)
			draw_rect(Rect2(Vector2(-body_width * 0.5, top + body_height), Vector2(body_width, 2)), _shade(body_color, 0.88))
		"toma":
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 4, top + 3), Vector2(4, 8)), OUTLINE_COLOR)
			draw_rect(Rect2(Vector2(body_width * 0.5, top + 3), Vector2(4, 8)), OUTLINE_COLOR)
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 3, top + 4), Vector2(3, 6)), _shade(body_color, 0.70))
			draw_rect(Rect2(Vector2(body_width * 0.5, top + 4), Vector2(3, 6)), _shade(body_color, 0.70))
		"orin":
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 2, top + 2), Vector2(4, body_height)), _shade(body_color, 0.62))
			draw_rect(Rect2(Vector2(body_width * 0.5 - 2, top + 2), Vector2(4, body_height)), _shade(body_color, 0.72))
		"finn":
			draw_rect(Rect2(Vector2(-body_width * 0.5 + 1, top + body_height - 6), Vector2(body_width - 2, 5)), Color("315c6f"))
			draw_rect(Rect2(Vector2(-2, top + 5), Vector2(4, body_height - 6)), Color("d9e5d7"))

func _draw_pixel_arms(step_offset: float, body_width: float, body_height: float) -> void:
	var top := -25 + step_offset
	var arm_swing := _arm_swing_scale()
	var left_bob := arm_swing if velocity.length() > 1.0 and step_offset > 0.0 else 0.0
	var right_bob := arm_swing if velocity.length() > 1.0 and step_offset < 0.0 else 0.0
	var sleeve := _shade(body_color, 0.80)
	draw_rect(Rect2(Vector2(-body_width * 0.5 - 6, top + left_bob), Vector2(5, body_height - 5)), OUTLINE_COLOR)
	draw_rect(Rect2(Vector2(body_width * 0.5 + 1, top + right_bob), Vector2(5, body_height - 5)), OUTLINE_COLOR)
	draw_rect(Rect2(Vector2(-body_width * 0.5 - 4, top + left_bob + 1), Vector2(3, body_height - 8)), sleeve)
	draw_rect(Rect2(Vector2(body_width * 0.5 + 1, top + right_bob + 1), Vector2(3, body_height - 8)), sleeve)
	draw_rect(Rect2(Vector2(-body_width * 0.5 - 4, top + body_height - 8 + left_bob), Vector2(3, 3)), skin_color)
	draw_rect(Rect2(Vector2(body_width * 0.5 + 1, top + body_height - 8 + right_bob), Vector2(3, 3)), skin_color)

func _draw_pixel_legs(step_offset: float) -> void:
	var shoe_color := _shoe_color()
	var step_size := _leg_step_scale()
	var left_step := step_size if velocity.length() > 1.0 and step_offset > 0.0 else 0.0
	var right_step := step_size if velocity.length() > 1.0 and step_offset < 0.0 else 0.0
	var leg_color := _leg_color()
	draw_rect(Rect2(Vector2(-9, -11 + left_step), Vector2(7, 12)), OUTLINE_COLOR)
	draw_rect(Rect2(Vector2(2, -11 + right_step), Vector2(7, 12)), OUTLINE_COLOR)
	draw_rect(Rect2(Vector2(-7, -10 + left_step), Vector2(4, 8)), leg_color)
	draw_rect(Rect2(Vector2(3, -10 + right_step), Vector2(4, 8)), leg_color)
	var shoe_width := 8.0 if _npc_style_id() == "toma" else 6.0
	draw_rect(Rect2(Vector2(-8, -3 + left_step), Vector2(shoe_width, 4)), shoe_color)
	draw_rect(Rect2(Vector2(2, -3 + right_step), Vector2(shoe_width, 4)), shoe_color)

func _draw_back_silhouette(step_offset: float, body_width: float, body_height: float) -> void:
	var top := -29 + step_offset
	match _npc_style_id():
		"lina":
			draw_rect(Rect2(Vector2(6, -40 + step_offset), Vector2(7, 24)), OUTLINE_COLOR)
			draw_rect(Rect2(Vector2(7, -39 + step_offset), Vector2(5, 22)), hair_color)
			draw_circle(Vector2(11, -21 + step_offset), 3.0, hair_color)
		"orin":
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 4, top + 4), Vector2(body_width + 8, body_height + 1)), OUTLINE_COLOR)
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 2, top + 5), Vector2(body_width + 4, body_height - 1)), _shade(body_color, 0.78))
		"finn":
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 3, top + 6), Vector2(body_width + 6, 3)), Color("24465a"))
		_:
			pass

func _draw_identity_prop(step_offset: float, body_width: float, body_height: float) -> void:
	var top := -28 + step_offset
	match _npc_style_id():
		"mira":
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 7, top + 5), Vector2(5, 7)), Color("6b462a"))
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 6, top + 6), Vector2(3, 5)), Color("d7b15b"))
			draw_rect(Rect2(Vector2(body_width * 0.5 + 4, top + 2), Vector2(3, 8)), Color("f1d86a"))
			draw_circle(Vector2(body_width * 0.5 + 5, top + 1), 2.0, Color("f7a3b8"))
		"toma":
			draw_rect(Rect2(Vector2(body_width * 0.5 + 5, top + 8), Vector2(3, 16)), Color("5f5547"))
			draw_rect(Rect2(Vector2(body_width * 0.5 + 2, top + 7), Vector2(9, 4)), Color("8f9998"))
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 9, top + 10), Vector2(7, 4)), Color("9a7752"))
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 8, top + 11), Vector2(5, 2)), Color("c9a66b"))
		"lina":
			draw_line(Vector2(-body_width * 0.5 - 8, top + 3), Vector2(-body_width * 0.5 - 4, top + 17), Color("6a4a2a"), 1.5)
			draw_circle(Vector2(-body_width * 0.5 - 8, top + 3), 2.2, Color("9ed36a"))
			draw_circle(Vector2(-body_width * 0.5 - 10, top + 7), 1.4, Color("f4a3b7"))
		"orin":
			draw_rect(Rect2(Vector2(body_width * 0.5 + 4, top + 6), Vector2(3, 17)), Color("6b5138"))
			draw_circle(Vector2(body_width * 0.5 + 5, top + 5), 2.4, Color("a07a48"))
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 5, top + 4), Vector2(4, 6)), Color("d8d0b8"))
		"finn":
			draw_line(Vector2(body_width * 0.5 + 5, top + 1), Vector2(body_width * 0.5 + 8, top + 21), Color("d9e5d7"), 1.2)
			draw_circle(Vector2(body_width * 0.5 + 8, top + 23), 1.6, Color("7fd0d8"))
			draw_circle(Vector2(-body_width * 0.5 - 5, top + 11), 2.3, Color("d9e5d7"))
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 6, top + 13), Vector2(3, 4)), Color("7fd0d8"))

func _npc_style_id() -> String:
	if npc_id in ["mira", "toma", "lina", "orin", "finn"]:
		return npc_id
	var normalized := npc_name.to_lower()
	if normalized.contains("mira") or normalized.contains("米"):
		return "mira"
	if normalized.contains("toma") or normalized.contains("托"):
		return "toma"
	if normalized.contains("lina") or normalized.contains("莉"):
		return "lina"
	if normalized.contains("orin") or normalized.contains("奥"):
		return "orin"
	if normalized.contains("finn") or normalized.contains("芬"):
		return "finn"
	return "default"

func _body_width() -> float:
	match _npc_style_id():
		"toma":
			return 17.0
		"mira":
			return 13.0
		"lina":
			return 12.0
		"orin":
			return 15.0
		"finn":
			return 13.0
		_:
			return 12.0

func _body_height() -> float:
	match _npc_style_id():
		"mira":
			return 18.5
		"orin":
			return 20.0
		"finn":
			return 17.0
		_:
			return 18.0

func _head_radius() -> float:
	match _npc_style_id():
		"toma":
			return 8.5
		"mira":
			return 8.2
		"finn":
			return 7.5
		_:
			return 8.0

func _walk_bob_scale() -> float:
	match _npc_style_id():
		"toma":
			return 0.85
		"lina":
			return 1.15
		"orin":
			return 0.65
		"finn":
			return 1.08
		_:
			return 1.0

func _arm_swing_scale() -> float:
	match _npc_style_id():
		"toma":
			return 0.7
		"orin":
			return 0.45
		"finn":
			return 1.25
		_:
			return 1.0

func _leg_step_scale() -> float:
	match _npc_style_id():
		"toma":
			return 0.8
		"lina":
			return 1.25
		"orin":
			return 0.55
		"finn":
			return 1.15
		_:
			return 1.0

func _draw_outfit_detail(step_offset: float, body_width: float, body_height: float) -> void:
	var top := -28 + step_offset
	match _npc_style_id():
		"mira":
			draw_rect(Rect2(Vector2(-body_width * 0.5 + 2, top + 3), Vector2(body_width - 4, 4)), accent_color)
			draw_rect(Rect2(Vector2(-2, top + 8), Vector2(4, body_height - 8)), Color("f1d86a"))
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 2, top + body_height - 2), Vector2(body_width + 4, 3)), _shade(body_color, 0.72))
			draw_circle(Vector2(body_width * 0.5 + 2, top + 9), 2.0, accent_color)
			draw_rect(Rect2(Vector2(-body_width * 0.5 + 1, top + 7), Vector2(3, body_height - 10)), Color("f7d789"))
			draw_rect(Rect2(Vector2(body_width * 0.5 - 4, top + 7), Vector2(3, body_height - 10)), Color("f7d789"))
		"toma":
			draw_rect(Rect2(Vector2(-body_width * 0.5, top + 4), Vector2(body_width, 5)), accent_color)
			draw_rect(Rect2(Vector2(-body_width * 0.5 + 2, top + 12), Vector2(body_width - 4, 3)), Color("8b7b67"))
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 3, top + 6), Vector2(3, 8)), _shade(body_color, 0.62))
			draw_rect(Rect2(Vector2(body_width * 0.5, top + 6), Vector2(3, 8)), _shade(body_color, 0.62))
		"lina":
			draw_rect(Rect2(Vector2(-body_width * 0.5 + 1, top + 4), Vector2(body_width - 2, 4)), accent_color)
			draw_line(Vector2(-4, top + 11), Vector2(4, top + 16), Color("f0d88a"), 1.4)
			draw_rect(Rect2(Vector2(body_width * 0.5 - 1, top + 10), Vector2(5, 6)), Color("6a4a2a"))
			draw_circle(Vector2(body_width * 0.5 + 2, top + 11), 1.1, Color("9ed36a"))
		"orin":
			draw_rect(Rect2(Vector2(-body_width * 0.5 + 1, top + 2), Vector2(body_width - 2, body_height - 2)), Color(body_color.r * 0.85, body_color.g * 0.85, body_color.b * 0.85, 1.0))
			draw_rect(Rect2(Vector2(-body_width * 0.5 + 3, top + 5), Vector2(body_width - 6, 4)), accent_color)
			draw_line(Vector2(-1, top + 2), Vector2(-1, top + body_height), _shade(body_color, 0.55), 1.0)
			draw_rect(Rect2(Vector2(-body_width * 0.5 - 2, top + 12), Vector2(4, 4)), Color("6b5138"))
		"finn":
			draw_rect(Rect2(Vector2(-body_width * 0.5 + 1, top + 5), Vector2(body_width - 2, 4)), accent_color)
			draw_line(Vector2(-5, top + 3), Vector2(5, top + 15), Color("7fd0d8"), 1.4)
			draw_line(Vector2(5, top + 2), Vector2(8, top + 13), Color("d9e5d7"), 1.0)
			draw_circle(Vector2(8, top + 15), 1.3, Color("d9e5d7"))
			draw_rect(Rect2(Vector2(-body_width * 0.5 + 2, top + 10), Vector2(body_width - 4, 2)), Color("24465a"))
		_:
			draw_rect(Rect2(Vector2(-4, -24 + step_offset), Vector2(8, 10)), accent_color)
	_draw_seasonal_outfit(step_offset, body_width, body_height)

func _draw_hair(step_offset: float) -> void:
	match _npc_style_id():
		"mira":
			draw_arc(Vector2(0, -42 + step_offset), 8.0, PI, TAU, 12, hair_color, 4.0)
			draw_rect(Rect2(Vector2(-8, -45 + step_offset), Vector2(16, 5)), hair_color)
			draw_circle(Vector2(-8, -38 + step_offset), 3.0, hair_color)
			draw_circle(Vector2(8, -38 + step_offset), 2.2, hair_color)
			draw_rect(Rect2(Vector2(-4, -49 + step_offset), Vector2(8, 3)), Color("f1d86a"))
			draw_circle(Vector2(0, -48 + step_offset), 1.7, Color("f7a3b8"))
		"toma":
			draw_rect(Rect2(Vector2(-9, -45 + step_offset), Vector2(18, 5)), hair_color)
			draw_rect(Rect2(Vector2(-6, -49 + step_offset), Vector2(12, 5)), Color("d8b15f"))
			draw_rect(Rect2(Vector2(-9, -44 + step_offset), Vector2(18, 2)), Color("8a5a35"))
		"lina":
			draw_arc(Vector2(0, -42 + step_offset), 8.0, PI, TAU, 12, hair_color, 4.0)
			draw_rect(Rect2(Vector2(-8, -45 + step_offset), Vector2(16, 5)), hair_color)
			draw_rect(Rect2(Vector2(5, -39 + step_offset), Vector2(5, 14)), hair_color)
			draw_circle(Vector2(8, -38 + step_offset), 3.5, Color("d86b8c"))
			draw_line(Vector2(6, -42 + step_offset), Vector2(11, -47 + step_offset), Color("f7b6d2"), 1.2)
		"orin":
			draw_arc(Vector2(0, -42 + step_offset), 8.0, PI, TAU, 10, hair_color, 3.5)
			draw_rect(Rect2(Vector2(-8, -45 + step_offset), Vector2(16, 4)), hair_color)
			draw_rect(Rect2(Vector2(-6, -36 + step_offset), Vector2(12, 2)), Color("d8d0b8"))
		"finn":
			draw_rect(Rect2(Vector2(-8, -45 + step_offset), Vector2(16, 5)), hair_color)
			draw_rect(Rect2(Vector2(-9, -48 + step_offset), Vector2(18, 3)), Color("2f7f9a"))
			draw_rect(Rect2(Vector2(-6, -51 + step_offset), Vector2(12, 3)), Color("2f7f9a"))
			draw_rect(Rect2(Vector2(5, -44 + step_offset), Vector2(5, 3)), Color("7fd0d8"))
			draw_line(Vector2(-10, -47 + step_offset), Vector2(10, -47 + step_offset), Color("7fd0d8"), 1.0)
		_:
			draw_arc(Vector2(0, -42 + step_offset), 8.0, PI, TAU, 10, hair_color, 4.0)
			draw_rect(Rect2(Vector2(-8, -45 + step_offset), Vector2(16, 5)), hair_color)

func _draw_face(step_offset: float) -> void:
	if facing_direction == Vector2.UP:
		return
	var eye_y := -39 + step_offset
	var mouth_y := -34 + step_offset
	draw_circle(Vector2(-3, eye_y), 1.2, OUTLINE_COLOR)
	draw_circle(Vector2(3, eye_y), 1.2, OUTLINE_COLOR)
	if story_emotion == "worried":
		draw_line(Vector2(-5, eye_y - 4), Vector2(-1, eye_y - 3), OUTLINE_COLOR, 1.0)
		draw_line(Vector2(1, eye_y - 3), Vector2(5, eye_y - 4), OUTLINE_COLOR, 1.0)
		draw_arc(Vector2(0, mouth_y + 2), 3.0, PI + 0.3, TAU - 0.3, 8, Color("8c4a4a"), 1.0)
		return
	if story_emotion == "focused":
		draw_line(Vector2(-5, eye_y - 3), Vector2(-1, eye_y - 4), OUTLINE_COLOR, 1.0)
		draw_line(Vector2(1, eye_y - 4), Vector2(5, eye_y - 3), OUTLINE_COLOR, 1.0)
		draw_line(Vector2(-3, mouth_y), Vector2(3, mouth_y), Color("8c4a4a"), 1.0)
		return
	if ["happy", "warm", "proud"].has(story_emotion):
		draw_arc(Vector2(0, mouth_y - 2), 3.2, 0.25, PI - 0.25, 8, Color("8c4a4a"), 1.0)
		return
	if _npc_style_id() == "orin":
		draw_line(Vector2(-3, mouth_y), Vector2(3, mouth_y - 1), Color("8c4a4a"), 1.0)
	elif _npc_style_id() == "finn":
		draw_line(Vector2(-3, mouth_y - 1), Vector2(3, mouth_y - 1), Color("8c4a4a"), 1.0)
		draw_circle(Vector2(5, eye_y - 1), 1.0, Color("7fd0d8"))
	else:
		draw_line(Vector2(-3, mouth_y), Vector2(3, mouth_y), Color("8c4a4a"), 1.0)

func _draw_seasonal_outfit(step_offset: float, body_width: float, body_height: float) -> void:
	var top := -28 + step_offset
	if season_index == 3:
		var winter_trim := _winter_trim_color()
		draw_rect(Rect2(Vector2(-body_width * 0.5 - 1, top + 2), Vector2(body_width + 2, 3)), winter_trim)
		draw_rect(Rect2(Vector2(-2, top + 4), Vector2(4, body_height * 0.55)), winter_trim)
		match _npc_style_id():
			"mira":
				draw_rect(Rect2(Vector2(-body_width * 0.5 - 2, top + 5), Vector2(body_width + 4, 4)), Color("d86b8c"))
			"toma":
				draw_rect(Rect2(Vector2(-body_width * 0.5 - 5, top + 13), Vector2(5, 4)), winter_trim)
				draw_rect(Rect2(Vector2(body_width * 0.5, top + 13), Vector2(5, 4)), winter_trim)
			"lina":
				draw_line(Vector2(-body_width * 0.5 + 2, top + 4), Vector2(body_width * 0.5 - 2, top + 15), Color("9ed36a"), 1.8)
			"orin":
				draw_rect(Rect2(Vector2(body_width * 0.5 - 1, top + 4), Vector2(4, body_height - 2)), Color("b8d4df"))
			"finn":
				draw_rect(Rect2(Vector2(-body_width * 0.5, top + 9), Vector2(body_width, 3)), Color("7fd0d8"))
	elif season_index == 2:
		draw_circle(Vector2(-body_width * 0.5 + 2, top + 5), 1.5, Color("d98a3a"))
	elif season_index == 0:
		draw_circle(Vector2(body_width * 0.5 - 2, top + 5), 1.2, Color("f4a3b7"))
	if festival_outfit:
		draw_circle(Vector2(0, top + 6), 2.2, Color("ffe27a"))
		draw_line(Vector2(-2, top + 8), Vector2(-5, top + 12), Color("e25b5b"), 1.1)
		draw_line(Vector2(2, top + 8), Vector2(5, top + 12), Color("5ba7e2"), 1.1)
		draw_rect(Rect2(Vector2(-body_width * 0.5 + 1, top + 1), Vector2(body_width - 2, 2)), Color("ffe27a"))

func _shade(color: Color, factor: float) -> Color:
	return Color(color.r * factor, color.g * factor, color.b * factor, color.a)

func _shoe_color() -> Color:
	match _npc_style_id():
		"toma":
			return Color("5f5547")
		"finn":
			return Color("24465a")
		"orin":
			return Color("4a3526")
		_:
			return Color("38404a")

func _leg_color() -> Color:
	match _npc_style_id():
		"mira":
			return Color("503647")
		"toma":
			return Color("33363a")
		"lina":
			return Color("4a5b36")
		"orin":
			return Color("4a3526")
		"finn":
			return Color("24465a")
		_:
			return Color("38404a")

func _winter_trim_color() -> Color:
	match _npc_style_id():
		"mira":
			return Color("f0d8df")
		"toma":
			return Color("d6e0e4")
		"lina":
			return Color("dcebd4")
		"orin":
			return Color("d8d0b8")
		"finn":
			return Color("cfe8ef")
		_:
			return Color("dfe9ef")

func _cardinal_direction(direction: Vector2) -> Vector2:
	if absf(direction.x) > absf(direction.y):
		return Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if direction.y > 0.0 else Vector2.UP
