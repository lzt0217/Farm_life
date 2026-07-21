class_name WeatherEffects
extends Control

# 天气表现层只处理屏幕效果和环境音，具体天气规则仍由主场景控制。
const DROP_COUNT := 120
const RAIN_COLOR := Color(0.64, 0.78, 1.0, 0.36)
const OVERLAY_COLOR := Color(0.08, 0.12, 0.18, 0.24)
const MIX_RATE := 22050.0

var is_raining := false
var drops: Array[Dictionary] = []
var splashes: Array[Dictionary] = []
var audio_player: AudioStreamPlayer
var generator: AudioStreamGenerator
var noise_seed := 1234567
var volume_scale := 1.0
var rain_darkness_scale := 1.0
var rain_density_scale := 1.0
var reduce_motion := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_setup_raindrops()
	_setup_audio()
	set_process(true)

func _exit_tree() -> void:
	if audio_player != null:
		audio_player.stop()
		audio_player.stream = null

func set_raining(next_is_raining: bool) -> void:
	if is_raining == next_is_raining:
		return
	is_raining = next_is_raining
	visible = is_raining
	if audio_player != null:
		if is_raining and not audio_player.playing:
			audio_player.play()
		elif not is_raining:
			audio_player.stop()
	queue_redraw()

func _process(delta: float) -> void:
	if not is_raining:
		return
	_update_raindrops(delta)
	_fill_rain_audio()
	queue_redraw()

func _draw() -> void:
	if not is_raining:
		return
	var overlay_color := OVERLAY_COLOR
	overlay_color.a = clampf(OVERLAY_COLOR.a * rain_darkness_scale, 0.0, 0.6)
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), overlay_color)
	for drop in drops:
		var position: Vector2 = drop.get("position", Vector2.ZERO)
		var length := float(drop.get("length", 18.0))
		var width := float(drop.get("width", 1.0))
		draw_line(position, position + Vector2(-5.0, length), RAIN_COLOR, width)
	for splash in splashes:
		var center: Vector2 = splash.get("position", Vector2.ZERO)
		var life := float(splash.get("life", 0.0))
		var alpha := clampf(life / 0.22, 0.0, 1.0) * 0.32
		draw_arc(center, 2.0 + (1.0 - alpha) * 3.0, PI, TAU, 8, Color(0.70, 0.86, 1.0, alpha), 1.0)

func _setup_raindrops() -> void:
	drops.clear()
	var size := get_viewport_rect().size
	var drop_count := maxi(int(round(float(DROP_COUNT) * rain_density_scale)), 1)
	for index in range(drop_count):
		drops.append({
			"position": Vector2(_rand_range(0.0, maxf(size.x, 1.0)), _rand_range(0.0, maxf(size.y, 1.0))),
			"speed": _rand_range(420.0, 780.0),
			"length": _rand_range(12.0, 24.0),
			"width": _rand_range(0.8, 1.6),
		})

func _update_raindrops(delta: float) -> void:
	var size := get_viewport_rect().size
	for index in range(splashes.size() - 1, -1, -1):
		var splash: Dictionary = splashes[index]
		splash["life"] = float(splash.get("life", 0.0)) - delta
		if float(splash["life"]) <= 0.0:
			splashes.remove_at(index)
		else:
			splashes[index] = splash
	for index in range(drops.size()):
		var drop := drops[index]
		var position: Vector2 = drop.get("position", Vector2.ZERO)
		var speed := float(drop.get("speed", 520.0))
		if reduce_motion:
			speed *= 0.45
		position += Vector2(-120.0, speed) * delta
		if position.y > size.y + 32.0 or position.x < -32.0:
			if not reduce_motion and index % 8 == 0 and position.y > size.y:
				splashes.append({"position": Vector2(clampf(position.x, 8.0, size.x - 8.0), size.y - 6.0), "life": 0.22})
			position = Vector2(_rand_range(0.0, maxf(size.x, 1.0)) + 32.0, _rand_range(-80.0, -8.0))
		drop["position"] = position
		drops[index] = drop

func _setup_audio() -> void:
	# 无头检查没有音频设备，跳过生成器能让自动验证更干净。
	if DisplayServer.get_name() == "headless":
		return

	generator = AudioStreamGenerator.new()
	generator.mix_rate = MIX_RATE
	generator.buffer_length = 0.25
	audio_player = AudioStreamPlayer.new()
	audio_player.stream = generator
	audio_player.volume_db = -25.0
	add_child(audio_player)

func set_volume_scale(next_volume_scale: float) -> void:
	volume_scale = clampf(next_volume_scale, 0.0, 1.0)
	if audio_player != null:
		audio_player.volume_db = linear_to_db(maxf(volume_scale, 0.0001)) - 25.0

# 画面偏好只影响表现层：雨天暗度调遮罩透明度，雨丝密度调实际雨滴数量。
func set_visual_preferences(darkness_scale: float, density_scale: float) -> void:
	rain_darkness_scale = clampf(darkness_scale, 0.0, 1.5)
	rain_density_scale = clampf(density_scale, 0.25, 1.5)
	_setup_raindrops()
	queue_redraw()

func set_accessibility_preferences(next_reduce_motion: bool) -> void:
	reduce_motion = next_reduce_motion
	queue_redraw()

func _fill_rain_audio() -> void:
	if audio_player == null or generator == null:
		return
	if volume_scale <= 0.0:
		return
	if not audio_player.playing:
		audio_player.play()

	var playback := audio_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return

	var frames_to_push := playback.get_frames_available()
	for frame in range(frames_to_push):
		var noise := _next_noise_sample()
		var soft_hiss := noise * 0.055
		var drip := 0.0
		if frame % 173 == 0:
			drip = _next_noise_sample() * 0.12
		var sample := clampf(soft_hiss + drip, -0.18, 0.18)
		playback.push_frame(Vector2(sample, sample))

func _next_noise_sample() -> float:
	noise_seed = int((noise_seed * 1103515245 + 12345) & 0x7fffffff)
	return (float(noise_seed % 2000) / 1000.0) - 1.0

func _rand_range(min_value: float, max_value: float) -> float:
	return lerpf(min_value, max_value, (_next_noise_sample() + 1.0) * 0.5)
