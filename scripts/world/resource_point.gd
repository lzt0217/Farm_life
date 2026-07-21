class_name ResourcePoint
extends StaticBody2D

# 单个可清理资源点，节点原点是脚底，方便和玩家共用 Y 排序。
const TREE_COLOR := Color("3f7f38")
const TREE_DARK := Color("2d5d32")
const TRUNK_COLOR := Color("6b462a")
const STONE_COLOR := Color("8d9290")
const STONE_DARK := Color("5e6665")
const COPPER_COLOR := Color("c77a3d")
const IRON_COLOR := Color("b8c6c8")
const GEM_COLOR := Color("6fd3e8")
const WEED_COLOR := Color("6abf59")
const OUTLINE_COLOR := Color("262626")

var cell := Vector2i.ZERO
var resource_type := "weed"
var durability := 1
var max_durability := 1
var season_index := 0

func setup(next_cell: Vector2i, next_type: String, next_durability := 1, next_max_durability := 1) -> void:
	cell = next_cell
	resource_type = next_type
	durability = maxi(next_durability, 0)
	max_durability = maxi(next_max_durability, 1)
	name = "Resource_%s_%d_%d" % [resource_type, cell.x, cell.y]
	y_sort_enabled = true
	collision_layer = 1
	collision_mask = 1
	_setup_collision_shape()
	queue_redraw()

func set_visual_context(next_season_index: int) -> void:
	var normalized := clampi(next_season_index, 0, 3)
	if season_index == normalized:
		return
	season_index = normalized
	queue_redraw()

func _setup_collision_shape() -> void:
	var collision_shape := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape == null:
		collision_shape = CollisionShape2D.new()
		collision_shape.name = "CollisionShape2D"
		add_child(collision_shape)

	var shape := CapsuleShape2D.new()
	match resource_type:
		"tree":
			shape.radius = 9.0
			shape.height = 24.0
			collision_shape.position = Vector2(0, -12)
		"stone", "copper", "iron", "gem":
			shape.radius = 9.0
			shape.height = 16.0
			collision_shape.position = Vector2(0, -8)
		_:
			shape.radius = 7.0
			shape.height = 12.0
			collision_shape.position = Vector2(0, -6)
	collision_shape.shape = shape

func _draw() -> void:
	match resource_type:
		"tree":
			_draw_tree()
		"stone", "copper", "iron", "gem":
			_draw_stone()
		_:
			_draw_weed()

func _draw_tree() -> void:
	var palette := _tree_palette()
	draw_rect(Rect2(Vector2(-10, -5), Vector2(20, 4)), Color(0.05, 0.06, 0.04, 0.28))
	draw_rect(Rect2(Vector2(-6, -30), Vector2(12, 28)), OUTLINE_COLOR)
	draw_rect(Rect2(Vector2(-4, -28), Vector2(8, 26)), palette.trunk)
	draw_rect(Rect2(Vector2(1, -26), Vector2(2, 20)), palette.trunk.lightened(0.18))
	draw_circle(Vector2(0, -46), 22.0, OUTLINE_COLOR)
	draw_circle(Vector2(-13, -44), 16.0, palette.leaf_dark)
	draw_circle(Vector2(13, -44), 16.0, palette.leaf_dark.lightened(0.08))
	draw_circle(Vector2(0, -60), 16.0, palette.leaf_mid)
	draw_circle(Vector2(0, -36), 17.0, palette.leaf_mid.darkened(0.04))
	draw_circle(Vector2(-6, -52), 12.0, palette.leaf_mid.lightened(0.08))
	draw_circle(Vector2(8, -54), 10.0, palette.leaf_mid.lightened(0.12))
	draw_rect(Rect2(Vector2(-12, -54), Vector2(4, 3)), palette.highlight)
	draw_rect(Rect2(Vector2(6, -65), Vector2(4, 3)), palette.highlight)
	draw_rect(Rect2(Vector2(14, -43), Vector2(3, 3)), palette.highlight)
	if season_index == 3:
		for point in [Vector2(-11, -56), Vector2(5, -66), Vector2(14, -45), Vector2(-3, -36)]:
			draw_circle(point, 2.5, Color("edf6ff", 0.80))

func _draw_stone() -> void:
	var points := PackedVector2Array([
		Vector2(-16, -7),
		Vector2(-10, -20),
		Vector2(7, -23),
		Vector2(18, -12),
		Vector2(13, 0),
		Vector2(-11, 1),
	])
	draw_colored_polygon(points, OUTLINE_COLOR)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-13, -9),
		Vector2(-7, -17),
		Vector2(6, -19),
		Vector2(14, -11),
		Vector2(9, -3),
		Vector2(-8, -2),
	]), STONE_COLOR)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-7, -17),
		Vector2(6, -19),
		Vector2(11, -13),
		Vector2(2, -12),
	]), STONE_COLOR.lightened(0.24))
	draw_line(Vector2(-11, -8), Vector2(-3, -3), STONE_DARK, 2.0)
	draw_line(Vector2(8, -17), Vector2(13, -10), STONE_DARK, 1.6)
	var vein_color := STONE_DARK
	match resource_type:
		"copper":
			vein_color = COPPER_COLOR
		"iron":
			vein_color = IRON_COLOR
		"gem":
			vein_color = GEM_COLOR
	draw_line(Vector2(-5, -16), Vector2(6, -5), vein_color, 3.0)
	if resource_type != "stone":
		draw_circle(Vector2(4, -12), 3.0, vein_color)
	if durability < max_durability:
		var ratio := clampf(float(durability) / float(max_durability), 0.0, 1.0)
		draw_rect(Rect2(Vector2(-12, 4), Vector2(24, 4)), OUTLINE_COLOR)
		draw_rect(Rect2(Vector2(-10, 5), Vector2(20 * ratio, 2)), Color("f0d36a"))
		draw_line(Vector2(-9, -6), Vector2(-2, -13), OUTLINE_COLOR, 2.0)
		draw_line(Vector2(1, -4), Vector2(8, -10), OUTLINE_COLOR, 2.0)

func _draw_weed() -> void:
	var palette := _weed_palette()
	draw_rect(Rect2(Vector2(-13, -2), Vector2(26, 3)), Color(0.05, 0.08, 0.04, 0.25))
	for offset in [-11, -6, -1, 4, 9]:
		var height := 14 + int(abs(offset) % 5)
		draw_line(Vector2(offset, 0), Vector2(offset - 4, -height), OUTLINE_COLOR, 4.0)
		draw_line(Vector2(offset, 0), Vector2(offset - 4, -height), palette.primary, 2.0)
		draw_line(Vector2(offset, 0), Vector2(offset + 5, -height + 3), OUTLINE_COLOR, 4.0)
		draw_line(Vector2(offset, 0), Vector2(offset + 5, -height + 3), palette.secondary, 2.0)
	for point in [Vector2(-8, -15), Vector2(2, -18), Vector2(10, -13)]:
		draw_circle(point, 2.0, palette.highlight)

func _tree_palette() -> Dictionary:
	match season_index:
		1:
			return {"leaf_dark": Color("2f6c36"), "leaf_mid": Color("4e9a43"), "highlight": Color("9bd765"), "trunk": TRUNK_COLOR}
		2:
			return {"leaf_dark": Color("73552e"), "leaf_mid": Color("b37a34"), "highlight": Color("e1b35b"), "trunk": Color("644129")}
		3:
			return {"leaf_dark": Color("294b45"), "leaf_mid": Color("477064"), "highlight": Color("cfe5f4"), "trunk": Color("4f392b")}
		_:
			return {"leaf_dark": TREE_DARK, "leaf_mid": TREE_COLOR, "highlight": TREE_COLOR.lightened(0.24), "trunk": TRUNK_COLOR}

func _weed_palette() -> Dictionary:
	match season_index:
		1:
			return {"primary": Color("79bd55"), "secondary": Color("4f8d3e"), "highlight": Color("e6d96a")}
		2:
			return {"primary": Color("9c7a3d"), "secondary": Color("73552e"), "highlight": Color("e2a94f")}
		3:
			return {"primary": Color("6f8177"), "secondary": Color("405e55"), "highlight": Color("edf6ff")}
		_:
			return {"primary": WEED_COLOR, "secondary": Color("3f7f38"), "highlight": Color("8fd46b")}
