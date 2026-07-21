class_name SummerRingTossMinigame
extends Control

signal finished(score: int)
signal cancelled

const GAME_DURATION := 28.0
const PLAY_SIZE := Vector2(680, 430)
const AIM_SPEED := 360.0
const THROW_DURATION := 0.52
const STARTING_RINGS := 8

var language := "zh"
var font_scale := 1.0
var contrast_scale := 1.0
var colorblind_mode := 0
var running := false
var time_left := 0.0
var elapsed := 0.0
var score := 0
var rings_left := 0
var aim_x := 0.0
var throw_progress := -1.0
var throw_start := Vector2.ZERO
var throw_end := Vector2.ZERO
var throws_attempted := 0
var direct_hits := 0
var edge_hits := 0
var misses := 0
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

func start_game(next_language: String) -> void:
	language = next_language
	time_left = GAME_DURATION
	elapsed = 0.0
	score = 0
	rings_left = STARTING_RINGS
	throw_progress = -1.0
	throws_attempted = 0
	direct_hits = 0
	edge_hits = 0
	misses = 0
	used_keyboard = false
	used_mouse = false
	end_reason = ""
	var play_rect := _play_rect()
	aim_x = play_rect.get_center().x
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
	if event.is_action_pressed("use_tool") or event.is_action_pressed("ui_accept"):
		used_keyboard = true
		_throw_ring()
		return true
	return false

func debug_finish(next_score: int) -> void:
	score = maxi(next_score, 0)
	end_reason = "debug"
	_finish_game()

func _process(delta: float) -> void:
	if not running:
		return
	var play_rect := _play_rect()
	var direction := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	if not is_zero_approx(direction):
		used_keyboard = true
	aim_x = clampf(aim_x + direction * AIM_SPEED * delta, play_rect.position.x + 28.0, play_rect.end.x - 28.0)
	elapsed += delta
	time_left = maxf(time_left - delta, 0.0)
	if throw_progress >= 0.0:
		throw_progress += delta / THROW_DURATION
		if throw_progress >= 1.0:
			_resolve_throw()
	if time_left <= 0.0:
		end_reason = "timeout"
		_finish_game()
		return
	queue_redraw()

func _throw_ring() -> void:
	if not running or rings_left <= 0 or throw_progress >= 0.0:
		return
	var play_rect := _play_rect()
	throw_start = Vector2(aim_x, play_rect.end.y - 54.0)
	throw_end = Vector2(aim_x, play_rect.position.y + play_rect.size.y * 0.49)
	throw_progress = 0.0
	queue_redraw()

func _resolve_throw() -> void:
	var best_distance := INF
	var best_value := 0
	for target in _target_data(_play_rect()):
		var distance := throw_end.distance_to(target.get("position", Vector2.ZERO))
		if distance < best_distance:
			best_distance = distance
			best_value = int(target.get("value", 1))
	throws_attempted += 1
	if best_distance <= 20.0:
		direct_hits += 1
		score += best_value
	elif best_distance <= 38.0:
		edge_hits += 1
		score += 1
	else:
		misses += 1
	rings_left -= 1
	throw_progress = -1.0
	if rings_left <= 0:
		end_reason = "all_rings_thrown"
		_finish_game()

func get_playtest_result() -> Dictionary:
	return {
		"score": score,
		"duration_seconds": minf(elapsed, GAME_DURATION),
		"input_method": _input_method(),
		"attempts": throws_attempted,
		"correct_actions": direct_hits + edge_hits,
		"mistakes": misses,
		"objective_completed": end_reason == "all_rings_thrown",
		"end_reason": end_reason,
		"direct_hits": direct_hits,
		"edge_hits": edge_hits,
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
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.02, 0.04, 0.06, 0.88))
	var play_rect := _play_rect()
	draw_rect(play_rect, Color("183c4a"))
	draw_rect(Rect2(play_rect.position + Vector2(0, play_rect.size.y * 0.58), Vector2(play_rect.size.x, play_rect.size.y * 0.42)), Color("245b59"))
	draw_rect(play_rect, Color("f0c968"), false, 3.0)
	_draw_lantern_line(play_rect)
	for target in _target_data(play_rect):
		_draw_target(target)
	_draw_aim_marker(play_rect)
	if throw_progress >= 0.0:
		_draw_flying_ring()
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(22, 35), _text("夏夜投环", "Summer Ring Toss"), HORIZONTAL_ALIGNMENT_LEFT, 300, roundi(24 * font_scale), Color("f6e3a3"))
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(play_rect.size.x - 325, 33), _text("得分 %d" % score, "Score %d" % score), HORIZONTAL_ALIGNMENT_RIGHT, 110, roundi(18 * font_scale), Color("f6e3a3"))
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(play_rect.size.x - 210, 33), _text("环 %d" % rings_left, "Rings %d" % rings_left), HORIZONTAL_ALIGNMENT_RIGHT, 85, roundi(18 * font_scale), Color("f6e3a3"))
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(play_rect.size.x - 105, 33), "%02d" % ceili(time_left), HORIZONTAL_ALIGNMENT_RIGHT, 48, roundi(18 * font_scale), Color("f6e3a3"))
	var close_rect := _close_rect(play_rect)
	draw_circle(close_rect.get_center(), 14.0, Color("6a4339"))
	draw_string(ThemeDB.fallback_font, close_rect.position + Vector2(3, 21), "X", HORIZONTAL_ALIGNMENT_CENTER, close_rect.size.x - 6, 17, Color.WHITE)

func _draw_lantern_line(play_rect: Rect2) -> void:
	var left := play_rect.position + Vector2(34, 72)
	var right := play_rect.position + Vector2(play_rect.size.x - 34, 72)
	draw_line(left, right, Color("a67a55"), 2.0)
	for index in range(8):
		var position := left.lerp(right, float(index) / 7.0) + Vector2(0, 8 + sin(elapsed * 2.0 + index) * 2.0)
		draw_rect(Rect2(position + Vector2(-5, -4), Vector2(10, 13)), Color("efb84b"))
		draw_circle(position + Vector2(0, 2), 3.0, Color(1.0, 0.86, 0.45, 0.55))

func _target_data(play_rect: Rect2) -> Array[Dictionary]:
	var data: Array[Dictionary] = []
	var ratios := [0.28, 0.50, 0.72]
	var values := [3, 2, 3]
	for index in range(3):
		var x := play_rect.position.x + play_rect.size.x * float(ratios[index]) + sin(elapsed * (0.85 + index * 0.17) + index * 1.7) * (18.0 + index * 4.0)
		var y := play_rect.position.y + play_rect.size.y * 0.49
		data.append({"position": Vector2(x, y), "value": int(values[index]), "index": index})
	return data

func _draw_target(target: Dictionary) -> void:
	var position: Vector2 = target.get("position", Vector2.ZERO)
	var value := int(target.get("value", 1))
	draw_line(position + Vector2(0, 8), position + Vector2(0, 82), Color("8a5c3d"), 5.0)
	draw_circle(position, 18.0, Color("e6cf89"))
	draw_circle(position, 11.0, Color("2f7780"))
	draw_circle(position, 5.0, Color("f0c968"))
	draw_string(ThemeDB.fallback_font, position + Vector2(-7, 5), str(value), HORIZONTAL_ALIGNMENT_CENTER, 14, 13, Color("3b3027"))

func _draw_aim_marker(play_rect: Rect2) -> void:
	var landing := Vector2(aim_x, play_rect.position.y + play_rect.size.y * 0.49)
	draw_arc(landing, 24.0, 0.0, TAU, 28, Color(0.96, 0.93, 0.66, 0.72), 2.0)
	draw_line(Vector2(aim_x, play_rect.end.y - 34), landing + Vector2(0, 28), Color(0.84, 0.90, 0.74, 0.20), 1.0)
	for index in range(rings_left):
		draw_arc(play_rect.position + Vector2(30 + index * 18, play_rect.size.y - 28), 6.0, 0.0, TAU, 16, Color("f6e3a3"), 2.0)

func _draw_flying_ring() -> void:
	var progress := clampf(throw_progress, 0.0, 1.0)
	var position := throw_start.lerp(throw_end, progress)
	position.y -= sin(progress * PI) * 88.0
	var radius := lerpf(12.0, 20.0, progress)
	draw_arc(position, radius, 0.0, TAU, 28, Color("f8e7aa"), 4.0)

func _gui_input(event: InputEvent) -> void:
	if not running:
		return
	if event is InputEventMouseMotion:
		used_mouse = true
		var play_rect := _play_rect()
		aim_x = clampf((event as InputEventMouseMotion).position.x, play_rect.position.x + 28.0, play_rect.end.x - 28.0)
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		used_mouse = true
		if _close_rect(_play_rect()).has_point((event as InputEventMouseButton).position):
			cancel_game()
		else:
			_throw_ring()
		accept_event()

func _play_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	var size := Vector2(minf(PLAY_SIZE.x, viewport_size.x - 32.0), minf(PLAY_SIZE.y, viewport_size.y - 32.0))
	return Rect2((viewport_size - size) * 0.5, size)

func _close_rect(play_rect: Rect2) -> Rect2:
	return Rect2(play_rect.end - Vector2(42, play_rect.size.y - 12), Vector2(30, 30))

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en
