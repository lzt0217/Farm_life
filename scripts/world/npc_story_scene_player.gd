class_name NpcStoryScenePlayer
extends Node2D

signal finished(event_id: String)

const LINE_DURATION := 3.2
const BUBBLE_SIZE := Vector2(292, 106)

var active := false
var event_data := {}
var actors := {}
var language := "zh"
var line_index := 0
var line_time := 0.0

func start_event(next_event: Dictionary, next_actors: Dictionary, stage_positions: Dictionary, next_language: String) -> void:
	event_data = next_event.duplicate(true)
	actors = next_actors
	language = next_language
	line_index = 0
	line_time = 0.0
	active = not (event_data.get("lines", []) as Array).is_empty()
	visible = active
	for npc_id in stage_positions.keys():
		var actor: Node2D = actors.get(npc_id, null) as Node2D
		if actor == null:
			continue
		actor.visible = true
		actor.set("is_indoors", false)
		actor.global_position = Vector2(stage_positions[npc_id])
		actor.set("target_position", actor.global_position)
		actor.set("velocity", Vector2.ZERO)
		actor.queue_redraw()
	_apply_line_emotions()
	queue_redraw()

func advance_line() -> void:
	if not active:
		return
	line_index += 1
	line_time = 0.0
	if line_index >= (event_data.get("lines", []) as Array).size():
		_finish()
	else:
		_apply_line_emotions()
		queue_redraw()

func _apply_line_emotions() -> void:
	var lines: Array = event_data.get("lines", [])
	var speaker_id := ""
	var emotion := ""
	if line_index >= 0 and line_index < lines.size():
		var line: Dictionary = lines[line_index]
		speaker_id = str(line.get("speaker", ""))
		emotion = str(line.get("emotion", ""))
	for npc_id in actors.keys():
		var actor: Node = actors[npc_id]
		if actor != null and actor.has_method("set_story_emotion"):
			actor.set_story_emotion(emotion if str(npc_id) == speaker_id else "")

func _process(delta: float) -> void:
	if not active:
		return
	line_time += delta
	if line_time >= LINE_DURATION:
		advance_line()

func _draw() -> void:
	if not active:
		return
	var lines: Array = event_data.get("lines", [])
	if line_index < 0 or line_index >= lines.size():
		return
	var line: Dictionary = lines[line_index]
	var speaker_id := str(line.get("speaker", ""))
	var actor: Node2D = actors.get(speaker_id, null) as Node2D
	if actor == null:
		return
	var anchor := to_local(actor.global_position) + Vector2(0, -72)
	var bubble := Rect2(anchor - Vector2(BUBBLE_SIZE.x * 0.5, BUBBLE_SIZE.y), BUBBLE_SIZE)
	_draw_bubble(bubble, anchor)
	var speaker_name := str(line.get("speaker_name_zh" if language == "zh" else "speaker_name_en", actor.get("npc_name")))
	var title := str(event_data.get("title_zh" if language == "zh" else "title_en", ""))
	var dialogue := str(line.get("zh" if language == "zh" else "en", ""))
	draw_string(ThemeDB.fallback_font, bubble.position + Vector2(12, 20), "%s  ·  %s" % [speaker_name, title], HORIZONTAL_ALIGNMENT_LEFT, bubble.size.x - 24, 14, Color("f1d86a"))
	draw_multiline_string(ThemeDB.fallback_font, bubble.position + Vector2(12, 42), dialogue, HORIZONTAL_ALIGNMENT_LEFT, bubble.size.x - 24, 15, 3, Color("f7f1df"))
	var progress_text := "%d/%d" % [line_index + 1, lines.size()]
	draw_string(ThemeDB.fallback_font, bubble.end - Vector2(42, 9), progress_text, HORIZONTAL_ALIGNMENT_RIGHT, 30, 11, Color("c9c2b2"))

func _draw_bubble(rect: Rect2, anchor: Vector2) -> void:
	draw_style_box(_bubble_style(), rect)
	var tail := PackedVector2Array([
		Vector2(anchor.x - 8, rect.end.y - 1),
		Vector2(anchor.x + 8, rect.end.y - 1),
		anchor + Vector2(0, 13),
	])
	draw_colored_polygon(tail, Color("292721"))
	draw_polyline(PackedVector2Array([tail[0], tail[2], tail[1]]), Color("e0c574"), 2.0)

func _bubble_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.10, 0.09, 0.94)
	style.border_color = Color("e0c574")
	style.set_border_width_all(2)
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	return style

func _finish() -> void:
	var event_id := str(event_data.get("id", ""))
	active = false
	for actor in actors.values():
		if actor != null and actor.has_method("set_story_emotion"):
			actor.set_story_emotion("")
	visible = false
	queue_redraw()
	finished.emit(event_id)
