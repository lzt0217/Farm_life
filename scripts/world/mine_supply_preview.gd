class_name MineSupplyPreview
extends Node2D

# 矿洞补给预览层：用于显示炸弹范围、后续也可以复用给梯子或投掷道具。
var tile_size := 32
var preview_cells: Array[Vector2i] = []
var preview_kind := ""

func set_preview(cells: Array[Vector2i], kind: String) -> void:
	preview_cells = cells.duplicate()
	preview_kind = kind
	queue_redraw()

func clear_preview() -> void:
	if preview_cells.is_empty() and preview_kind.is_empty():
		return
	preview_cells.clear()
	preview_kind = ""
	queue_redraw()

func _draw() -> void:
	if preview_cells.is_empty():
		return
	var fill_color := Color(0.90, 0.32, 0.20, 0.32) if preview_kind == "bomb" else Color(0.95, 0.82, 0.30, 0.26)
	var border_color := Color(1.0, 0.74, 0.28, 0.92)
	for cell in preview_cells:
		var rect := Rect2(Vector2(cell) * tile_size + Vector2(2, 2), Vector2(tile_size - 4, tile_size - 4))
		draw_rect(rect, fill_color)
		draw_rect(rect, border_color, false, 2.0)
