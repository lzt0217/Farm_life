class_name SpringPetalsMinigame
extends Control

signal finished(score: int)
signal cancelled

const GAME_DURATION := 18.0
const BASKET_SPEED := 390.0
const SPAWN_INTERVAL := 0.48
const PLAY_SIZE := Vector2(680, 430)
const BASKET_SIZE := Vector2(76, 24)

var language := "zh"
var time_left := 0.0
var elapsed := 0.0
var score := 0
var basket_x := 0.0
var spawn_timer := 0.0
var petals: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var running := false
var font_scale := 1.0
var contrast_scale := 1.0
var colorblind_mode := 0
var spawned_count := 0
var caught_normal := 0
var caught_golden := 0
var missed_count := 0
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
	spawn_timer = 0.15
	petals.clear()
	spawned_count = 0
	caught_normal = 0
	caught_golden = 0
	missed_count = 0
	used_keyboard = false
	used_mouse = false
	end_reason = ""
	rng.seed = seed_value
	var play_rect := _play_rect()
	basket_x = play_rect.get_center().x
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
	petals.clear()
	end_reason = "cancelled"
	cancelled.emit()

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
	basket_x = clampf(basket_x + direction * BASKET_SPEED * delta, play_rect.position.x + BASKET_SIZE.x * 0.5, play_rect.end.x - BASKET_SIZE.x * 0.5)
	elapsed += delta
	spawn_timer -= delta
	if spawn_timer <= 0.0:
		_spawn_petal(play_rect)
		spawn_timer += SPAWN_INTERVAL
	_update_petals(delta, play_rect)
	time_left = maxf(time_left - delta, 0.0)
	if time_left <= 0.0:
		end_reason = "timer_complete"
		_finish_game()
		return
	queue_redraw()

func _spawn_petal(play_rect: Rect2) -> void:
	var golden := rng.randf() < 0.12
	spawned_count += 1
	petals.append({
		"position": Vector2(rng.randf_range(play_rect.position.x + 18.0, play_rect.end.x - 18.0), play_rect.position.y + 26.0),
		"speed": rng.randf_range(125.0, 205.0),
		"drift": rng.randf_range(-24.0, 24.0),
		"phase": rng.randf_range(0.0, TAU),
		"golden": golden,
	})

func _update_petals(delta: float, play_rect: Rect2) -> void:
	var basket_rect := _basket_rect(play_rect)
	for index in range(petals.size() - 1, -1, -1):
		var petal: Dictionary = petals[index]
		var position: Vector2 = petal.get("position", Vector2.ZERO)
		position.y += float(petal.get("speed", 150.0)) * delta
		position.x += (float(petal.get("drift", 0.0)) + sin(Time.get_ticks_msec() * 0.004 + float(petal.get("phase", 0.0))) * 18.0) * delta
		petal["position"] = position
		petals[index] = petal
		if basket_rect.grow(5.0).has_point(position):
			if bool(petal.get("golden", false)):
				caught_golden += 1
				score += 3
			else:
				caught_normal += 1
				score += 1
			petals.remove_at(index)
		elif position.y > play_rect.end.y + 12.0:
			missed_count += 1
			petals.remove_at(index)

func get_playtest_result() -> Dictionary:
	return {
		"score": score,
		"duration_seconds": minf(elapsed, GAME_DURATION),
		"input_method": _input_method(),
		"attempts": spawned_count,
		"correct_actions": caught_normal + caught_golden,
		"mistakes": missed_count,
		"objective_completed": end_reason == "timer_complete",
		"end_reason": end_reason,
		"golden_actions": caught_golden,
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
	petals.clear()
	finished.emit(score)

func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0.05, 0.06, 0.05, 0.86))
	var play_rect := _play_rect()
	draw_rect(play_rect, Color("8bc889"))
	draw_rect(Rect2(play_rect.position, Vector2(play_rect.size.x, 86)), Color("92cdd0"))
	draw_rect(Rect2(play_rect.position + Vector2(0, play_rect.size.y - 66), Vector2(play_rect.size.x, 66)), Color("4f8a58"))
	draw_rect(play_rect, Color("f1d6a1"), false, 3.0)
	for index in range(8):
		var flower_center := play_rect.position + Vector2(34 + index * 86, play_rect.size.y - 31 + sin(float(index)) * 5)
		draw_circle(flower_center, 5.0, Color("f5a6c5"))
		draw_circle(flower_center + Vector2(0, 1), 2.0, Color("f4d75f"))
	for petal in petals:
		_draw_petal(petal)
	_draw_basket(_basket_rect(play_rect))
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(22, 35), _text("春芽接花", "Spring Petal Catch"), HORIZONTAL_ALIGNMENT_LEFT, 300, roundi(24 * font_scale), Color("3e3025"))
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(play_rect.size.x - 205, 33), _text("花瓣 %d" % score, "Petals %d" % score), HORIZONTAL_ALIGNMENT_RIGHT, 105, roundi(18 * font_scale), Color("3e3025"))
	draw_string(ThemeDB.fallback_font, play_rect.position + Vector2(play_rect.size.x - 105, 33), "%02d" % ceili(time_left), HORIZONTAL_ALIGNMENT_RIGHT, 48, roundi(18 * font_scale), Color("3e3025"))
	var close_rect := _close_rect(play_rect)
	draw_circle(close_rect.get_center(), 14.0, Color("694b3a"))
	draw_string(ThemeDB.fallback_font, close_rect.position + Vector2(3, 21), "X", HORIZONTAL_ALIGNMENT_CENTER, close_rect.size.x - 6, 17, Color.WHITE)

func _draw_petal(petal: Dictionary) -> void:
	var position: Vector2 = petal.get("position", Vector2.ZERO)
	var color := Color("f4c246") if bool(petal.get("golden", false)) else Color("f5a6c5")
	draw_circle(position + Vector2(-3, 0), 4.0, color)
	draw_circle(position + Vector2(3, 0), 4.0, color.lightened(0.08))
	draw_circle(position, 2.0, Color("fff0c2"))

func _draw_basket(rect: Rect2) -> void:
	draw_rect(rect, Color("9a6038"))
	draw_rect(Rect2(rect.position + Vector2(5, 5), rect.size - Vector2(10, 10)), Color("d39a57"))
	for index in range(4):
		var x := rect.position.x + 13 + index * 17
		draw_line(Vector2(x, rect.position.y + 4), Vector2(x, rect.end.y - 4), Color("73452f"), 2.0)
	draw_arc(rect.get_center() + Vector2(0, -8), 25.0, PI, TAU, 24, Color("73452f"), 3.0)

func _gui_input(event: InputEvent) -> void:
	if not running:
		return
	if event is InputEventMouseMotion:
		used_mouse = true
		var play_rect := _play_rect()
		basket_x = clampf((event as InputEventMouseMotion).position.x, play_rect.position.x + BASKET_SIZE.x * 0.5, play_rect.end.x - BASKET_SIZE.x * 0.5)
		accept_event()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		used_mouse = true
		if _close_rect(_play_rect()).has_point((event as InputEventMouseButton).position):
			cancel_game()
		accept_event()

func _play_rect() -> Rect2:
	var viewport_size := get_viewport_rect().size
	var size := Vector2(minf(PLAY_SIZE.x, viewport_size.x - 32.0), minf(PLAY_SIZE.y, viewport_size.y - 32.0))
	return Rect2((viewport_size - size) * 0.5, size)

func _basket_rect(play_rect: Rect2) -> Rect2:
	return Rect2(Vector2(basket_x - BASKET_SIZE.x * 0.5, play_rect.end.y - 48.0), BASKET_SIZE)

func _close_rect(play_rect: Rect2) -> Rect2:
	return Rect2(play_rect.end - Vector2(42, play_rect.size.y - 12), Vector2(30, 30))

func _text(zh: String, en: String) -> String:
	return zh if language == "zh" else en
