class_name HotbarUI
extends Control

# 快捷栏只负责显示槽位状态；具体工具逻辑仍由 FarmScene 处理。
const SLOT_SIZE := 64.0
const SLOT_GAP := 10.0
const SLOT_COUNT := 7

const PANEL_COLOR := Color(0.08, 0.09, 0.08, 0.72)
const SLOT_COLOR := Color("d3b780")
const SLOT_BORDER := Color("5d3b22")
const SELECTED_COLOR := Color("f1d86a")
const TEXT_COLOR := Color("2d2418")

var selected_index := 0
var language := "zh"
var seed_label := ""
var seed_count := 0

var items := [
	{"zh": "锄头", "en": "Hoe", "action": "select_slot_1", "key": "1"},
	{"zh": "种子", "en": "Seed", "action": "select_slot_2", "key": "2"},
	{"zh": "水壶", "en": "Water", "action": "select_slot_3", "key": "3"},
	{"zh": "收获", "en": "Harvest", "action": "select_slot_4", "key": "4"},
	{"zh": "斧头", "en": "Axe", "action": "select_slot_5", "key": "5"},
	{"zh": "镐子", "en": "Pick", "action": "select_slot_6", "key": "6"},
	{"zh": "镰刀", "en": "Scythe", "action": "select_slot_7", "key": "7"},
]

func _ready() -> void:
	custom_minimum_size = Vector2(_bar_width(), SLOT_SIZE + 24.0)
	queue_redraw()

func set_selected_index(index: int) -> void:
	selected_index = clampi(index, 0, SLOT_COUNT - 1)
	queue_redraw()

func set_language(next_language: String) -> void:
	language = next_language
	queue_redraw()

func set_action_key_labels(key_labels: Dictionary) -> void:
	for item in items:
		var action := str(item.get("action", ""))
		if key_labels.has(action):
			item["key"] = str(key_labels[action])
	queue_redraw()

func set_seed_selection(next_label: String, next_count: int) -> void:
	seed_label = next_label
	seed_count = next_count
	queue_redraw()

func get_selected_label() -> String:
	var item: Dictionary = items[selected_index]
	if selected_index == 1 and not seed_label.is_empty():
		return seed_label
	return str(item.get(language, item.get("en", "")))

func _draw() -> void:
	var panel_rect := Rect2(Vector2.ZERO, custom_minimum_size)
	draw_rect(panel_rect, PANEL_COLOR)

	for index in range(SLOT_COUNT):
		_draw_slot(index)

func _draw_slot(index: int) -> void:
	var x := index * (SLOT_SIZE + SLOT_GAP)
	var rect := Rect2(Vector2(x, 0.0), Vector2(SLOT_SIZE, SLOT_SIZE))
	var border_color := SELECTED_COLOR if index == selected_index else SLOT_BORDER
	var item: Dictionary = items[index]
	var label := seed_label if index == 1 and not seed_label.is_empty() else str(item.get(language, item.get("en", "")))
	var key := str(item.get("key", ""))

	draw_rect(rect, SLOT_COLOR)
	draw_rect(rect, border_color, false, 4.0)
	_draw_icon(index, rect)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(6, 14), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT_COLOR)
	if index == 1:
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(32, 58), "x%d" % seed_count, HORIZONTAL_ALIGNMENT_RIGHT, 26, 13, TEXT_COLOR)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(6, SLOT_SIZE + 16), label, HORIZONTAL_ALIGNMENT_LEFT, SLOT_SIZE, 14, Color.WHITE)

func _draw_icon(index: int, rect: Rect2) -> void:
	var center := rect.get_center()

	match index:
		0:
			_draw_hoe_icon(center)
		1:
			_draw_seed_icon(center)
		2:
			_draw_watering_icon(center)
		3:
			_draw_harvest_icon(center)
		4:
			_draw_axe_icon(center)
		5:
			_draw_pickaxe_icon(center)
		6:
			_draw_scythe_icon(center)

func _draw_hoe_icon(center: Vector2) -> void:
	draw_line(center + Vector2(-12, 14), center + Vector2(10, -12), Color("6b462a"), 5.0)
	draw_line(center + Vector2(5, -16), center + Vector2(20, -10), Color("b8b8a8"), 4.0)

func _draw_seed_icon(center: Vector2) -> void:
	draw_circle(center + Vector2(-5, 4), 8.0, Color("7b4c2a"))
	draw_circle(center + Vector2(7, -6), 7.0, Color("6abf59"))
	draw_line(center + Vector2(0, 10), center + Vector2(0, -12), Color("3f7f38"), 3.0)

func _draw_watering_icon(center: Vector2) -> void:
	draw_rect(Rect2(center + Vector2(-14, -7), Vector2(22, 17)), Color("4e9ad0"))
	draw_rect(Rect2(center + Vector2(-14, -7), Vector2(22, 17)), Color("1e4f75"), false, 2.0)
	draw_line(center + Vector2(8, -2), center + Vector2(22, -10), Color("1e4f75"), 4.0)
	for offset in [0, 6, 12]:
		draw_circle(center + Vector2(22 + offset, -10 + offset * 0.2), 2.0, Color("7cc9f2"))

func _draw_harvest_icon(center: Vector2) -> void:
	draw_circle(center + Vector2(-7, 2), 8.0, Color("d7ec5c"))
	draw_circle(center + Vector2(7, -3), 8.0, Color("d7ec5c"))
	draw_line(center + Vector2(-14, 14), center + Vector2(14, -14), Color("4f9d46"), 3.0)

func _draw_axe_icon(center: Vector2) -> void:
	draw_line(center + Vector2(-12, 14), center + Vector2(10, -12), Color("6b462a"), 5.0)
	draw_polygon(PackedVector2Array([
		center + Vector2(7, -18),
		center + Vector2(22, -11),
		center + Vector2(15, 0),
		center + Vector2(3, -6),
	]), PackedColorArray([Color("b8b8a8")]))
	draw_polyline(PackedVector2Array([
		center + Vector2(7, -18),
		center + Vector2(22, -11),
		center + Vector2(15, 0),
		center + Vector2(3, -6),
		center + Vector2(7, -18),
	]), Color("5e6665"), 2.0)

func _draw_pickaxe_icon(center: Vector2) -> void:
	draw_line(center + Vector2(-12, 14), center + Vector2(10, -12), Color("6b462a"), 5.0)
	draw_line(center + Vector2(-10, -15), center + Vector2(22, -5), Color("5e6665"), 5.0)
	draw_line(center + Vector2(-10, -15), center + Vector2(22, -5), Color("b8b8a8"), 3.0)

func _draw_scythe_icon(center: Vector2) -> void:
	draw_line(center + Vector2(-13, 14), center + Vector2(10, -12), Color("6b462a"), 4.0)
	draw_arc(center + Vector2(10, -9), 17.0, -2.6, 0.3, 18, Color("5e6665"), 6.0)
	draw_arc(center + Vector2(10, -9), 17.0, -2.6, 0.3, 18, Color("d8d8c8"), 3.0)

func _bar_width() -> float:
	return SLOT_COUNT * SLOT_SIZE + (SLOT_COUNT - 1) * SLOT_GAP
