class_name OutdoorAmbientAudio
extends Node

const MIX_RATE := 22050.0
const MODE_NONE := ""
const MODE_FOREST := "forest"
const MODE_BEACH := "beach"

var audio_player: AudioStreamPlayer
var generator: AudioStreamGenerator
var noise_seed := 24681357
var phase_a := 0.0
var phase_b := 0.0
var mode := MODE_NONE
var season_index := 0
var volume_scale := 1.0

func _ready() -> void:
	_setup_audio()
	set_process(true)

func _exit_tree() -> void:
	if audio_player != null:
		audio_player.stop()
		audio_player.stream = null

func set_ambient(next_mode: String, next_season_index: int) -> void:
	mode = next_mode if [MODE_FOREST, MODE_BEACH].has(next_mode) else MODE_NONE
	season_index = clampi(next_season_index, 0, 3)
	_update_playback_state()

func set_volume_scale(next_volume_scale: float) -> void:
	volume_scale = clampf(next_volume_scale, 0.0, 1.0)
	if audio_player != null:
		audio_player.volume_db = linear_to_db(maxf(volume_scale, 0.0001)) - _base_volume_db()
	_update_playback_state()

func _process(_delta: float) -> void:
	if mode == MODE_NONE:
		return
	_fill_ambient_audio()

func _setup_audio() -> void:
	if DisplayServer.get_name() == "headless":
		return
	generator = AudioStreamGenerator.new()
	generator.mix_rate = MIX_RATE
	generator.buffer_length = 0.35
	audio_player = AudioStreamPlayer.new()
	audio_player.stream = generator
	audio_player.volume_db = -_base_volume_db()
	add_child(audio_player)

func _update_playback_state() -> void:
	if audio_player == null:
		return
	if mode == MODE_NONE or volume_scale <= 0.0:
		if audio_player.playing:
			audio_player.stop()
		return
	if not audio_player.playing:
		audio_player.play()

func _fill_ambient_audio() -> void:
	if audio_player == null or generator == null or volume_scale <= 0.0:
		return
	if not audio_player.playing:
		audio_player.play()
	var playback := audio_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var frames_to_push := playback.get_frames_available()
	for frame in range(frames_to_push):
		var sample := _forest_sample() if mode == MODE_FOREST else _beach_sample()
		if season_index == 3:
			sample *= 0.62
			sample += _winter_air_sample()
		playback.push_frame(Vector2(sample, sample))

func _forest_sample() -> float:
	phase_a = fmod(phase_a + TAU * 0.34 / MIX_RATE, TAU)
	phase_b = fmod(phase_b + TAU * 1.12 / MIX_RATE, TAU)
	var wind := _smoothed_noise() * 0.018 + sin(phase_a) * 0.010
	var stream := _next_noise_sample() * 0.034
	var ripple := sin(phase_b) * 0.008
	return clampf(wind + stream + ripple, -0.10, 0.10)

func _beach_sample() -> float:
	phase_a = fmod(phase_a + TAU * 0.18 / MIX_RATE, TAU)
	phase_b = fmod(phase_b + TAU * 0.53 / MIX_RATE, TAU)
	var swell := (sin(phase_a) * 0.5 + sin(phase_b) * 0.5 + 1.0) * 0.5
	var surf := _next_noise_sample() * (0.022 + swell * 0.045)
	var foam := _smoothed_noise() * 0.016
	return clampf(surf + foam, -0.12, 0.12)

func _winter_air_sample() -> float:
	phase_b = fmod(phase_b + TAU * 0.07 / MIX_RATE, TAU)
	return sin(phase_b) * 0.006 + _smoothed_noise() * 0.007

func _smoothed_noise() -> float:
	return (_next_noise_sample() + _next_noise_sample() + _next_noise_sample()) / 3.0

func _next_noise_sample() -> float:
	noise_seed = int((noise_seed * 1103515245 + 12345) & 0x7fffffff)
	return (float(noise_seed % 2000) / 1000.0) - 1.0

func _base_volume_db() -> float:
	return 30.0
