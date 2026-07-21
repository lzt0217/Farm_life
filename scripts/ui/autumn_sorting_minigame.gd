class_name AutumnSortingMinigame
extends Control

signal finished(score: int)
signal cancelled

const GAME_DURATION := 32.0
const PLAY_SIZE := Vector2(760, 470)
const ITEM_COUNT := 12

const BIN_DEFINITIONS := [
	{"id": "crop", "zh": "普通作物", "en": "Crops", "color": Color("d69a4a")},
	{"id": "quality_crop", "zh": "优质作物", "en": "Quality", "color": Color("e3ca63")},
	{"id": "food", "zh": "料理", "en": "Dishes", "color": Color("c96f55")},
	{"id": "supply", "zh": "物资", "en": "Supplies", "color": Color("7795a3")},
]

const ITEM_DEFINITIONS := [
	{"zh": "萝卜", "en": "Turnip", "bin": 0, "quality": 0, "color": Color("eee4d0"), "kind": "root"},
	{"zh": "南瓜", "en": "Pumpkin", "bin": 0, "quality": 0, "color": Color("d97932"), "kind": "round"},
	{"zh": "番茄", "en": "Tomato", "bin": 0, "quality": 0, "color": Color("d9534f"), "kind": "round"},
	{"zh": "银星土豆", "en": "Silver Potato", "bin": 1, "quality": 1, "color": Color("c8a56a"), "kind": "root"},
	{"zh": "金星草莓", "en": "Gold Strawberry", "bin": 1, "quality": 2, "color": Color("d84d65"), "kind": "berry"},
	{"zh": "金星南瓜", "en": "Gold Pumpkin", "bin": 1, "quality": 2, "color": Color("e68a31"), "kind": "round"},
	{"zh": "南瓜汤", "en": "Pumpkin Soup", "bin": 2, "quality": 0, "color": Color("df8a45"), "kind": "bowl"},
	{"zh": "莓果挞", "en": "Berry Tart", "bin": 2, "quality": 0, "color": Color("b95368"), "kind": "dish"},
	{"zh": "根菜炖汤", "en": "Root Stew", "bin": 2, "quality": 0, "color": Color("a96e46"), "kind": "bowl"},
	{"zh": "木材", "en": "Wood", "bin": 3, "quality": 0, "color": Color("8a5c3d"), "kind": "supply"},
	{"zh": "石料", "en": "Stone", "bin": 3, "quality": 0, "color": Color("879096"), "kind": "stone"},
	{"zh": "纤维", "en": "Fiber", "bin": 3, "quality": 0, "color": Color("5f954f"), "kind": "fiber"},
]

var language := "zh"
var font_scale := 1.0
var contrast_scale := 1.0
var colorblind_mode := 0
var running := false
var time_left := 0.0
var elapsed := 0.0
var score := 0
var streak := 0
var processed := 0
var selected_bin := 0
var sequence_offset := 0
var bin_rects: Array[Rect2] = []
var correct_count := 0
var wrong_count := 0
var used_keyboard := false
var used_mouse := false
var end_reason := ""

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_process(false)

func set_language(next_language: String) -> void:
	language = next_language
	queue_redraw()

func set_accessibility_preferences(next_font_scale: float, next_contrast_scale := 1.0, next_colorblind_mode := 0) -> void:
	font_scale = clampf(next_font_scale, 0.85, 1.25)
	contrast_scale = clampf(next_contrast_scale, 0.9, 1.4)
	colorblind_mode = clampi(next_colorblind_mode, 0, 2)
	queue_redraw()

func start_game(next_language: String, seed_value: int) -> void:
	language = next_language
	time_left = GAME_DURATION
	elapsed = 0.0
	score = 0
	streak = 0
	processed = 0
	selected_bin = 0
	sequence_offset = absi(seed_value) % ITEM_DEFINITIONS.size()
	correct_count = 0
	wrong_count = 0
	used_keyboard = false
	used_mouse = false
	end_reason = ""
	running = true
	visible = true
	set_process(true)
	queue_redraw()

func cancel_game() -> void:
	if not running:
		return
	running = false
	visible = false
	set_process(false)
	end_reason = "cancelled"
	cancelled.emit()

func handle_key_event(event: InputEvent) -> bool:
	if not running or not event.is_pressed() or event.is_echo():
		return false
	if event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		used_keyboard = true
		selected_bin = wrapi(selected_bin - 1, 0, BIN_DEFINITIONS.size())
		queue_redraw()
		return true
	if event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		used_keyboard = true
		selected_bin = wrapi(selected_bin + 1, 0, BIN_DEFINITIONS.size())
		queue_redraw()
		return true
	if event.is_action_pressed("use_tool") or event.is_action_pressed("ui_accept"):
		used_keyboard = true
		_submit_to_bin(selected_bin)
		return true
	return false

func debug_finish(next_score: int) -> void:
	score = maxi(next_score, 0)
	end_reason = "debug"
	_finish_game()

func _process(delta: float) -> void:
	if not running:
		return
	elapsed += delta
	time_left = maxf(time_left - delta, 0.0)
	if time_left <= 0.0:
		end_reason = "timeout"
		_finish_game()
		return
	queue_redraw()

func _current_item() -> Dictionary:
	if processed >= ITEM_COUNT:
		return {}
	var index := (sequence_offset + processed * 5) % ITEM_DEFINITIONS.size()
	return (ITEM_DEFINITIONS[index] as Dictionary)

func _submit_to_bin(bin_index: int) -> void:
	if not running or bin_index < 0 or bin_index >= BIN_DEFINITIONS.size():
		return
	var item := _current_item()
	if item.is_empty():
		_finish_game()
		return
	selected_bin = bin_index
	if int(item.get("bin", -1)) == bin_index:
		correct_count += 1
		streak += 1
		score += 2 + (1 if streak % 3 == 0 else 0)
	else:
		wrong_count += 1
		streak = 0
		score = maxi(score - 1, 0)
	processed += 1
	if processed >= ITEM_COUNT:
		end_reason = "all_items_sorted"
		_finish_game()
	else:
		queue_redraw()

func get_playtest_result() -> Dictionary:
	return {
		"score": score,
		"duration_seconds": minf(elapsed, GAME_DURATION),
		"input_method": _input_method(),
		"attempts": processed,
		"correct_actions": correct_count,
		"mistakes": wrong_count,
		"objective_completed": end_reason == "all_items_sorted",
		"end_reason": end_reason,
	}

func _input_method() -> String:
	if used_keyboard and used_mouse:
		return "mixed"
	if used_mouse:
		return "mouse"
	if used_keyboard:
		return "keyboard"
	return "none"

func _finish_game() -> void:
	if not running:
		return
	running = false
	visible = false
	set_process(false)
	finished.emit(score)

func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.04, 0.025, 0.02, 0.88))
	var play_rect := _play_rect()
	draw_rect(play_rect, Color("4d3028"))
	draw_rect(Rect2(play_rect.position + Vector2(0, 72), Vector2(play_rect.size.x, 222)), Color("7a4b31"))
	draw_rect(Rect2(play_rect.position + Vector2(0, 294), Vector2(play_rect.size.x, play_rect.size.y - 294)), Color("3d4930"))
	draw_rect(play_rect, Color("e5b85a"), false, 3.0)
	_draw_header(play_rect)
	_draw_conveyor(play_rect)
	_draw_bins(play_rect)

func _draw_header(play_rect: Rect2) -> void:
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(22, 38), _text("秋收分拣", "Harvest Sorting"), HORIZONTAL_ALIGNMENT_LEFT, 280, roundi(24 * font_scale), Color("f6dda0"))
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(play_rect.size.x - 350, 36), _text("得分 %d" % score, "Score %d" % score), HORIZONTAL_ALIGNMENT_RIGHT, 110, roundi(18 * font_scale), Color("f6dda0"))
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(play_rect.size.x - 235, 36), _text("连击 %d" % streak, "Streak %d" % streak), HORIZONTAL_ALIGNMENT_RIGHT, 110, roundi(18 * font_scale), Color("f6dda0"))
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(play_rect.size.x - 120, 36), "%d/%d" % [processed, ITEM_COUNT], HORIZONTAL_ALIGNMENT_RIGHT, 62, roundi(18 * font_scale), Color("f6dda0"))
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(play_rect.size.x - 104, 62), "%02d" % ceili(time_left), HORIZONTAL_ALIGNMENT_RIGHT, 48, roundi(16 * font_scale), Color("f6dda0"))
	var close_rect := _close_rect(play_rect)
	draw_circle(close_rect.get_center(), 14.0, Color("6a4339"))
	draw_string(ThemeDB.fallback_font, close_rect.position + Vector2(3, 21), "X", HORIZONTAL_ALIGNMENT_CENTER, close_rect.size.x - 6, 17, Color.WHITE)

func _draw_conveyor(play_rect: Rect2) -> void:
	var belt_rect := Rect2(play_rect.position + Vector2(92, 112), Vector2(play_rect.size.x - 184, 108))
	draw_rect(belt_rect, Color("3c3834"))
	draw_rect(belt_rect, Color("c48b4e"), false, 3.0)
	for index in range(10):
		var roller_x := belt_rect.position.x + 22 + index * (belt_rect.size.x - 44) / 9.0
		draw_circle(Vector2(roller_x, belt_rect.end.y - 15), 7.0, Color("82766c"))
	var item := _current_item()
	if item.is_empty():
		return
	var center := belt_rect.get_center() + Vector2(0, -10)
	_draw_item_icon(center, item)
	draw_string(ThemeDB.fallback_font, center + Vector2(-95, 55), str(item.get("zh" if language == "zh" else "en", "")), HORIZONTAL_ALIGNMENT_CENTER, 190, roundi(19 * font_scale), Color("fff0c4"))
	var quality := int(item.get("quality", 0))
	for index in range(quality):
		_draw_quality_star(center + Vector2(-10 + index * 20, 74), Color("f4d45b") if quality >= 2 else Color("d7e0e4"))

func _draw_bins(play_rect: Rect2) -> void:
	bin_rects.clear()
	var gap := 12.0
	var margin := 24.0
	var width := (play_rect.size.x - margin * 2.0 - gap * 3.0) / 4.0
	for index in range(BIN_DEFINITIONS.size()):
		var rect := Rect2(play_rect.position + Vector2(margin + index * (width + gap), 326), Vector2(width, 112))
		bin_rects.append(rect)
		var definition: Dictionary = BIN_DEFINITIONS[index]
		var color: Color = definition.get("color", Color.WHITE)
		draw_rect(rect, color.darkened(0.38))
		draw_rect(Rect2(rect.position + Vector2(5, 12), rect.size - Vector2(10, 18)), color.darkened(0.16))
		draw_rect(rect, Color("ffe39a") if selected_bin == index else color.lightened(0.12), false, 3.0 if selected_bin == index else 1.5)
		draw_string(ThemeDB.fallback_font, rect.position + Vector2(8, 30), str(definition.get("zh" if language == "zh" else "en", "")), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 16, roundi(16 * font_scale), Color("fff4d2"))
		_draw_bin_symbol(rect.get_center() + Vector2(0, 20), index, color)

func _draw_item_icon(center: Vector2, item: Dictionary) -> void:
	var color: Color = item.get("color", Color.WHITE)
	match str(item.get("kind", "round")):
		"root":
			draw_circle(center, 18.0, color)
			draw_line(center + Vector2(0, -17), center + Vector2(8, -28), Color("6f9a54"), 4.0)
		"berry":
			for offset in [Vector2(-10, 2), Vector2(0, -5), Vector2(10, 2)]: draw_circle(center + offset, 10.0, color)
		"bowl":
			draw_arc(center, 23.0, 0.0, PI, 24, Color("ead9b0"), 5.0)
			draw_circle(center + Vector2(0, 4), 17.0, color)
		"dish":
			draw_circle(center, 24.0, Color("ead9b0"))
			draw_circle(center, 16.0, color)
		"supply":
			draw_rect(Rect2(center + Vector2(-24, -9), Vector2(48, 18)), color)
			for x in [-12, 0, 12]: draw_line(center + Vector2(x, -8), center + Vector2(x, 8), color.darkened(0.25), 2.0)
		"stone":
			var points := PackedVector2Array([center + Vector2(-22, 10), center + Vector2(-14, -15), center + Vector2(8, -21), center + Vector2(23, -4), center + Vector2(16, 17), center + Vector2(-8, 20)])
			draw_colored_polygon(points, color)
		"fiber":
			for offset in [-10, 0, 10]: draw_line(center + Vector2(offset, 18), center + Vector2(offset * 0.4, -20), color, 5.0)
		_:
			draw_circle(center, 21.0, color)
			draw_line(center + Vector2(0, -20), center + Vector2(5, -29), Color("5f8b4a"), 4.0)

func _draw_quality_star(center: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for index in range(10):
		var radius := 7.0 if index % 2 == 0 else 3.2
		var angle := -PI * 0.5 + index * PI / 5.0
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	draw_colored_polygon(points, color)

func _draw_bin_symbol(center: Vector2, bin_index: int, color: Color) -> void:
	match bin_index:
		0:
			draw_circle(center, 12.0, color.lightened(0.2))
		1:
			draw_circle(center, 12.0, color.lightened(0.2))
			_draw_quality_star(center + Vector2(15, -13), Color("fff0a0"))
		2:
			draw_arc(center, 15.0, 0.0, PI, 20, Color("fff0cf"), 4.0)
		3:
			draw_rect(Rect2(center + Vector2(-14, -10), Vector2(28, 20)), color.lightened(0.2))

func _gui_input(event: InputEvent) -> void:
	if not running:
		return
	if event is InputEventMouseMotion:
		used_mouse = true
		for index in range(bin_rects.size()):
			if bin_rects[index].has_point((event as InputEventMouseMotion).position):
				selected_bin = index
				queue_redraw()
				break
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		used_mouse = true
		var mouse_position := (event as InputEventMouseButton).position
		if _close_rect(_play_rect()).has_point(mouse_position):
			cancel_game()
		else:
			for index in range(bin_rects.size()):
				if bin_rects[index].has_point(mouse_position):
					_submit_to_bin(index)
					break
		accept_event()

func _play_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	var size := Vector2(minf(PLAY_SIZE.x, viewport_size.x - 32.0), minf(PLAY_SIZE.y, viewport_size.y - 32.0))
	return Rect2((viewport_size - size) * 0.5, size)

func _close_rect(play_rect: Rect2) -> Rect2:
	return Rect2(play_rect.end - Vector2(42, play_rect.size.y - 12), Vector2(30, 30))

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en
