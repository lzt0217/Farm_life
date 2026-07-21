class_name MineEnemy
extends StaticBody2D

# 矿洞敌人是轻量原型节点：状态由 FarmScene 保存，这里负责显示、碰撞、血条、受击闪烁和攻击预警。
const SLIME_COLOR := Color("65c46f")
const SLIME_DARK := Color("2f7d46")
const BAT_COLOR := Color("4f5263")
const BAT_DARK := Color("262936")
const HIT_SLIME_COLOR := Color("a8f08f")
const HIT_BAT_COLOR := Color("9aa0c8")
const OUTLINE_COLOR := Color("191a1d")
const HIT_FLASH_COLOR := Color(1.0, 0.86, 0.58, 0.62)
const HP_BAR_BACK := Color("2d1b1b")
const HP_BAR_FILL := Color("df5a4c")
const WARNING_COLOR := Color(1.0, 0.22, 0.16, 0.34)
const WARNING_OUTLINE := Color(1.0, 0.45, 0.22, 0.82)

var cell := Vector2i.ZERO
var enemy_type := "slime"
var hp := 1
var max_hp := 1
var attack_warning := false
var hit_flash := false

func setup(next_cell: Vector2i, next_type: String, next_hp := 1, next_max_hp := 1, next_attack_warning := false, next_hit_flash := false) -> void:
	cell = next_cell
	enemy_type = next_type if ["slime", "bat"].has(next_type) else "slime"
	max_hp = maxi(next_max_hp, 1)
	hp = clampi(next_hp, 0, max_hp)
	attack_warning = next_attack_warning
	hit_flash = next_hit_flash
	name = "MineEnemy_%s_%d_%d" % [enemy_type, cell.x, cell.y]
	y_sort_enabled = true
	collision_layer = 1
	collision_mask = 1
	_setup_collision_shape()
	queue_redraw()

func _setup_collision_shape() -> void:
	var collision_shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape == null:
		collision_shape = CollisionShape2D.new()
		collision_shape.name = "CollisionShape2D"
		add_child(collision_shape)

	var shape := CapsuleShape2D.new()
	shape.radius = 8.0
	shape.height = 16.0
	collision_shape.position = Vector2(0, -8)
	collision_shape.shape = shape

func _draw() -> void:
	if attack_warning:
		_draw_attack_warning()
	if hit_flash:
		_draw_hit_flash()
	if enemy_type == "bat":
		_draw_bat()
	else:
		_draw_slime()
	_draw_hp_bar()

func _draw_attack_warning() -> void:
	draw_circle(Vector2.ZERO, 20.0, WARNING_COLOR)
	draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 28, WARNING_OUTLINE, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(-4, -34), "!", HORIZONTAL_ALIGNMENT_CENTER, 8, 18, WARNING_OUTLINE)

func _draw_hit_flash() -> void:
	draw_circle(Vector2(0, -12), 19.0, HIT_FLASH_COLOR)

func _draw_slime() -> void:
	var body_color := HIT_SLIME_COLOR if hit_flash else SLIME_COLOR
	draw_circle(Vector2(0, -10), 15.0, OUTLINE_COLOR)
	draw_circle(Vector2(0, -10), 12.0, body_color)
	draw_rect(Rect2(Vector2(-12, -10), Vector2(24, 11)), body_color)
	draw_rect(Rect2(Vector2(-10, -7), Vector2(20, 7)), SLIME_DARK)
	draw_circle(Vector2(-5, -13), 2.0, OUTLINE_COLOR)
	draw_circle(Vector2(5, -13), 2.0, OUTLINE_COLOR)

func _draw_bat() -> void:
	var body_color := HIT_BAT_COLOR if hit_flash else BAT_COLOR
	draw_polygon(PackedVector2Array([
		Vector2(-20, -12),
		Vector2(-7, -19),
		Vector2(-5, -9),
		Vector2(0, -15),
		Vector2(5, -9),
		Vector2(7, -19),
		Vector2(20, -12),
		Vector2(7, -4),
		Vector2(0, -8),
		Vector2(-7, -4),
	]), PackedColorArray([OUTLINE_COLOR]))
	draw_circle(Vector2(0, -11), 7.0, body_color)
	draw_circle(Vector2(-10, -10), 8.0, BAT_DARK)
	draw_circle(Vector2(10, -10), 8.0, BAT_DARK)
	draw_circle(Vector2(-2, -12), 1.5, Color("f1d86a"))
	draw_circle(Vector2(2, -12), 1.5, Color("f1d86a"))

func _draw_hp_bar() -> void:
	if max_hp <= 1:
		return
	var bar_rect := Rect2(Vector2(-12, -31), Vector2(24, 4))
	var fill_width := 24.0 * clampf(float(hp) / float(max_hp), 0.0, 1.0)
	draw_rect(bar_rect.grow(1.0), OUTLINE_COLOR)
	draw_rect(bar_rect, HP_BAR_BACK)
	draw_rect(Rect2(bar_rect.position, Vector2(fill_width, bar_rect.size.y)), HP_BAR_FILL)
