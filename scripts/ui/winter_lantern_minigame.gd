class_name WinterLanternMinigame
extends Control

signal finished(score: int)
signal cancelled

const GAME_DURATION := 26.0
const PLAY_SIZE := Vector2(760, 460)
const LANTERN_COUNT := 8
const WRONG_TIME_PENALTY := 1.5

const LANTERN_COLORS := [
	Color("efc45b"),
	Color("d86962"),
	Color("58a9a0"),
	Color("d988b4"),
	Color("709bd1"),
	Color("80aa62"),
	Color("df8c45"),
	Color("9a82c4"),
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
var progress := 0
var selected_lantern := 0
var sequence: Array[int] = []
var lit_lanterns: Array[bool] = []
var lantern_rects: Array[Rect2] = []
var mistake_lantern := -1
var mistake_flash := 0.0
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
	progress = 0
	selected_lantern = 0
	mistake_lantern = -1
	mistake_flash = 0.0
	correct_count = 0
	wrong_count = 0
	used_keyboard = false
	used_mouse = false
	end_reason = ""
	sequence = _build_sequence(seed_value)
	lit_lanterns.clear()
	lit_lanterns.resize(LANTERN_COUNT)
	lit_lanterns.fill(false)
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
		selected_lantern = wrapi(selected_lantern - 1, 0, LANTERN_COUNT)
		queue_redraw()
		return true
	if event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		used_keyboard = true
		selected_lantern = wrapi(selected_lantern + 1, 0, LANTERN_COUNT)
		queue_redraw()
		return true
	if event.is_action_pressed("use_tool") or event.is_action_pressed("ui_accept"):
		used_keyboard = true
		_select_lantern(selected_lantern)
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
	mistake_flash = maxf(mistake_flash - delta, 0.0)
	if mistake_flash <= 0.0:
		mistake_lantern = -1
	if time_left <= 0.0:
		end_reason = "timeout"
		_finish_game()
		return
	queue_redraw()

func _build_sequence(seed_value: int) -> Array[int]:
	var result: Array[int] = []
	var available: Array[int] = []
	for index in range(LANTERN_COUNT):
		available.append(index)
	var rng := RandomNumberGenerator.new()
	rng.seed = maxi(absi(seed_value), 1)
	while not available.is_empty():
		var selected_index := rng.randi_range(0, available.size() - 1)
		result.append(available[selected_index])
		available.remove_at(selected_index)
	return result

func _select_lantern(lantern_index: int) -> void:
	if not running or lantern_index < 0 or lantern_index >= LANTERN_COUNT or progress >= sequence.size():
		return
	selected_lantern = lantern_index
	if sequence[progress] == lantern_index:
		correct_count += 1
		lit_lanterns[lantern_index] = true
		progress += 1
		streak += 1
		score += 2 + (1 if streak % 4 == 0 else 0)
		if progress >= sequence.size():
			end_reason = "all_lanterns_lit"
			_finish_game()
			return
		selected_lantern = sequence[progress]
	else:
		wrong_count += 1
		streak = 0
		score = maxi(score - 1, 0)
		time_left = maxf(time_left - WRONG_TIME_PENALTY, 0.0)
		mistake_lantern = lantern_index
		mistake_flash = 0.42
	queue_redraw()

func get_playtest_result() -> Dictionary:
	return {
		"score": score,
		"duration_seconds": minf(elapsed, GAME_DURATION),
		"input_method": _input_method(),
		"attempts": correct_count + wrong_count,
		"correct_actions": correct_count,
		"mistakes": wrong_count,
		"objective_completed": end_reason == "all_lanterns_lit",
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
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.015, 0.025, 0.045, 0.9))
	var play_rect := _play_rect()
	draw_rect(play_rect, Color("172a3b"))
	draw_rect(Rect2(play_rect.position + Vector2(0, 68), Vector2(play_rect.size.x, 150)), Color("263d50"))
	draw_rect(Rect2(play_rect.position + Vector2(0, 218), Vector2(play_rect.size.x, play_rect.size.y - 218)), Color("354957"))
	draw_rect(play_rect, Color("d8e7e8"), false, 3.0 * contrast_scale)
	_draw_header(play_rect)
	_draw_sequence(play_rect)
	_draw_lantern_line(play_rect)
	_draw_snow(play_rect)

func _draw_header(play_rect: Rect2) -> void:
	var text_color := Color("f5e8b4")
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(22, 38), _text("冬灯点灯", "Winter Lantern Order"), HORIZONTAL_ALIGNMENT_LEFT, 300, roundi(24 * font_scale), text_color)
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(play_rect.size.x - 330, 36), _text("得分 %d" % score, "Score %d" % score), HORIZONTAL_ALIGNMENT_RIGHT, 105, roundi(18 * font_scale), text_color)
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(play_rect.size.x - 220, 36), "%d/%d" % [progress, LANTERN_COUNT], HORIZONTAL_ALIGNMENT_RIGHT, 75, roundi(18 * font_scale), text_color)
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(play_rect.size.x - 120, 36), "%02d" % ceili(time_left), HORIZONTAL_ALIGNMENT_RIGHT, 48, roundi(18 * font_scale), text_color)
	var close_rect := _close_rect(play_rect)
	draw_circle(close_rect.get_center(), 14.0, Color("6a4339"))
	draw_string(ThemeDB.fallback_font, close_rect.position + Vector2(3, 21), "X", HORIZONTAL_ALIGNMENT_CENTER, close_rect.size.x - 6, 17, Color.WHITE)

func _draw_sequence(play_rect: Rect2) -> void:
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(24, 102), _text("点灯顺序", "Lighting order"), HORIZONTAL_ALIGNMENT_LEFT, 112, roundi(16 * font_scale), Color("d8e7e8"))
	var start := play_rect.position + Vector2(151, 91)
	for index in range(sequence.size()):
		var lantern_index := sequence[index]
		var rect := Rect2(start + Vector2(index * 66, -20), Vector2(52, 58))
		var completed := index < progress
		var active := index == progress
		var background := Color("162631") if not completed else Color("335542")
		draw_rect(rect, background)
		draw_rect(rect, Color("f5e8b4") if active else Color("6f8794"), false, 3.0 if active else 1.0)
		_draw_lantern_symbol(rect.get_center(), lantern_index, LANTERN_COLORS[lantern_index], 9.0)
		if completed:
			draw_line(rect.position + Vector2(11, 42), rect.position + Vector2(20, 49), Color("d4efb3"), 2.0)
			draw_line(rect.position + Vector2(20, 49), rect.position + Vector2(39, 34), Color("d4efb3"), 2.0)

func _draw_lantern_line(play_rect: Rect2) -> void:
	lantern_rects.clear()
	var left := play_rect.position + Vector2(52, 247)
	var right := play_rect.position + Vector2(play_rect.size.x - 52, 247)
	draw_line(left, right, Color("8f7258"), 3.0)
	for index in range(LANTERN_COUNT):
		var ratio := float(index) / float(LANTERN_COUNT - 1)
		var top := left.lerp(right, ratio) + Vector2(0, 8 + sin(ratio * PI) * 25.0)
		var rect := Rect2(top + Vector2(-31, -10), Vector2(62, 116))
		lantern_rects.append(rect)
		_draw_lantern(top, index, rect)

func _draw_lantern(top: Vector2, lantern_index: int, hit_rect: Rect2) -> void:
	var color: Color = LANTERN_COLORS[lantern_index]
	var lit := lit_lanterns.size() > lantern_index and lit_lanterns[lantern_index]
	var selected := selected_lantern == lantern_index
	var mistake := mistake_lantern == lantern_index and mistake_flash > 0.0
	var center := top + Vector2(0, 44)
	if lit:
		draw_circle(center, 34.0 + sin(elapsed * 3.0 + lantern_index) * 2.0, Color(color, 0.2))
	draw_line(top, top + Vector2(0, 15), Color("aa8a68"), 2.0)
	var body_rect := Rect2(center + Vector2(-18, -22), Vector2(36, 46))
	draw_rect(body_rect, color if lit else color.darkened(0.42))
	draw_rect(Rect2(body_rect.position + Vector2(-3, 4), Vector2(42, 4)), Color("dbc79c"))
	draw_rect(Rect2(body_rect.position + Vector2(-3, 36), Vector2(42, 4)), Color("dbc79c"))
	draw_rect(body_rect, Color("f8e7b0") if selected else Color("8ba0a8"), false, 3.0 if selected else 1.0)
	_draw_lantern_symbol(center + Vector2(0, 2), lantern_index, Color("fff4d0") if lit else Color("c4d1cf"), 10.0)
	draw_line(center + Vector2(0, 24), center + Vector2(0, 34), Color("dbc79c"), 2.0)
	if mistake:
		draw_rect(hit_rect, Color("ef6b67"), false, 4.0)

func _draw_lantern_symbol(center: Vector2, symbol_index: int, color: Color, size: float) -> void:
	match symbol_index:
		0:
			draw_circle(center, size * 0.62, color)
		1:
			draw_colored_polygon(PackedVector2Array([center + Vector2(0, -size), center + Vector2(size, 0), center + Vector2(0, size), center + Vector2(-size, 0)]), color)
		2:
			draw_line(center + Vector2(-size, 0), center + Vector2(size, 0), color, 3.0)
			draw_line(center + Vector2(0, -size), center + Vector2(0, size), color, 3.0)
		3:
			for offset in [-5.0, 0.0, 5.0]:
				draw_line(center + Vector2(-size, offset), center + Vector2(size, offset), color, 2.0)
		4:
			draw_colored_polygon(PackedVector2Array([center + Vector2(0, -size), center + Vector2(size, size * 0.8), center + Vector2(-size, size * 0.8)]), color)
		5:
			draw_rect(Rect2(center - Vector2.ONE * size * 0.72, Vector2.ONE * size * 1.44), color, false, 3.0)
		6:
			draw_line(center - Vector2.ONE * size * 0.72, center + Vector2.ONE * size * 0.72, color, 3.0)
			draw_line(center + Vector2(-size * 0.72, size * 0.72), center + Vector2(size * 0.72, -size * 0.72), color, 3.0)
		_:
			for angle in [0.0, PI * 0.25, PI * 0.5, PI * 0.75]:
				var direction := Vector2(cos(angle), sin(angle)) * size
				draw_line(center - direction, center + direction, color, 2.0)

func _draw_snow(play_rect: Rect2) -> void:
	for index in range(18):
		var x := play_rect.position.x + 18.0 + fmod(float(index * 73), play_rect.size.x - 36.0)
		var y := play_rect.position.y + 225.0 + fmod(float(index * 41) + elapsed * (5.0 + index % 3), play_rect.size.y - 240.0)
		draw_circle(Vector2(x, y), 1.5 if index % 3 else 2.0, Color(0.88, 0.95, 1.0, 0.55))

func _gui_input(event: InputEvent) -> void:
	if not running:
		return
	if event is InputEventMouseMotion:
		used_mouse = true
		for index in range(lantern_rects.size()):
			if lantern_rects[index].has_point((event as InputEventMouseMotion).position):
				selected_lantern = index
				queue_redraw()
				break
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		used_mouse = true
		var mouse_position := (event as InputEventMouseButton).position
		if _close_rect(_play_rect()).has_point(mouse_position):
			cancel_game()
		else:
			for index in range(lantern_rects.size()):
				if lantern_rects[index].has_point(mouse_position):
					_select_lantern(index)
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
