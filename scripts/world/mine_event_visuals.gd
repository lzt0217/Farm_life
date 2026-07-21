class_name MineEventVisuals
extends Node2D

# 矿洞事件视觉层：绘制安全房、宝箱房、矿脉房的房间光效和入口提示牌。
var tile_size := 32
var room_size := Vector2i(18, 12)
var event_type := ""

func set_event_type(next_event_type: String) -> void:
	event_type = next_event_type
	queue_redraw()

func _draw() -> void:
	if event_type.is_empty():
		return
	_draw_room_light()
	_draw_entry_sign()

func _draw_room_light() -> void:
	var room_rect := Rect2(Vector2(tile_size, tile_size), Vector2(room_size - Vector2i(2, 2)) * tile_size)
	var color := _event_color()
	draw_rect(room_rect, Color(color.r, color.g, color.b, 0.10), true)
	draw_rect(room_rect.grow(-tile_size * 0.5), Color(color.r, color.g, color.b, 0.08), true)
	for radius in [92.0, 132.0, 172.0]:
		draw_circle(room_rect.get_center(), radius, Color(color.r, color.g, color.b, 0.055))

func _draw_entry_sign() -> void:
	var sign_rect := Rect2(Vector2(6 * tile_size, 1 * tile_size + 4), Vector2(6 * tile_size, 20))
	var color := _event_color()
	draw_rect(sign_rect, Color(0.08, 0.07, 0.05, 0.92), true)
	draw_rect(sign_rect, color, false, 2.0)
	draw_line(sign_rect.position + Vector2(12, sign_rect.size.y), sign_rect.position + Vector2(12, sign_rect.size.y + 10), color, 2.0)
	draw_line(sign_rect.position + Vector2(sign_rect.size.x - 12, sign_rect.size.y), sign_rect.position + Vector2(sign_rect.size.x - 12, sign_rect.size.y + 10), color, 2.0)
	draw_string(ThemeDB.fallback_font, sign_rect.position + Vector2(0, 15), _event_label(), HORIZONTAL_ALIGNMENT_CENTER, sign_rect.size.x, 13, color)

func _event_color() -> Color:
	match event_type:
		"safe":
			return Color("7bd88f")
		"treasure":
			return Color("f1d86a")
		"vein":
			return Color("78b7f2")
		_:
			return Color.WHITE

func _event_label() -> String:
	match event_type:
		"safe":
			return "SAFE"
		"treasure":
			return "CHEST"
		"vein":
			return "VEIN"
		_:
			return ""
