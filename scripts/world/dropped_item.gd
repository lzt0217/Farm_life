class_name DroppedItem
extends Node2D

# 地上掉落物只负责显示；拾取、存档和容量判断由场景数据处理。
const BOB_SPEED := 4.0
const BOB_HEIGHT := 3.0

var item_id := ""
var amount := 1
var label := ""
var base_y := 0.0
var time := 0.0

func setup(next_item_id: String, next_amount: int, next_label: String) -> void:
	item_id = next_item_id
	amount = next_amount
	label = next_label
	queue_redraw()

func _ready() -> void:
	y_sort_enabled = true
	base_y = position.y
	set_process(true)

func _process(delta: float) -> void:
	time += delta
	position.y = base_y + sin(time * BOB_SPEED) * BOB_HEIGHT
	queue_redraw()

func _draw() -> void:
	var color := _item_color()
	draw_circle(Vector2(0, -13), 9, Color(0, 0, 0, 0.30))
	draw_circle(Vector2(0, -16), 8, color)
	draw_circle(Vector2(-3, -19), 2, Color(1, 1, 1, 0.45))
	if amount > 1:
		draw_string(ThemeDB.fallback_font, Vector2(7, -6), "x%d" % amount, HORIZONTAL_ALIGNMENT_LEFT, 34, 12, Color.WHITE)

func _item_color() -> Color:
	match item_id:
		"turnip_seeds":
			return Color("d6c45c")
		"potato_seeds":
			return Color("b58b55")
		"strawberry_seeds":
			return Color("e7c85a")
		"inventory_turnips":
			return Color("c86ad8")
		"inventory_potatoes":
			return Color("c89657")
		"inventory_strawberries":
			return Color("d94f5f")
		"wood", "wood_fence", "simple_chest":
			return Color("9b6232")
		"stone", "stone_path":
			return Color("a8a8a0")
		"fiber", "fiber_decor":
			return Color("6fb05a")
		"copper_ore":
			return Color("c97948")
		"iron_ore":
			return Color("9aa3ad")
		"gemstone":
			return Color("69c8e8")
		_:
			return Color("f1d86a")
