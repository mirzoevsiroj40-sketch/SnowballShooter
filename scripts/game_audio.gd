extends Node

const THROW_PATH := "res://assets/audio/throw_whoosh.wav"
const HIT_PATH := "res://assets/audio/hit_thud.wav"
const STING_PATH := "res://assets/audio/multi_kill.wav"
const SETTINGS_PATH := "user://snowball_shooter_settings.cfg"

var throw_player: AudioStreamPlayer
var hit_player: AudioStreamPlayer
var sting_player: AudioStreamPlayer
var sfx_volume := 0.85


func _exit_tree() -> void:
	for player in [throw_player, hit_player, sting_player]:
		if player != null:
			player.stop()
			player.stream = null


func _ready() -> void:
	add_to_group("game_audio")
	throw_player = _make_player(THROW_PATH, 4)
	hit_player = _make_player(HIT_PATH, 4)
	sting_player = _make_player(STING_PATH, 2)
	_load_volume()
	_apply_volume()


func play_throw() -> void:
	_play(throw_player, randf_range(0.96, 1.05))


func play_hit() -> void:
	_play(hit_player, randf_range(0.94, 1.06))


func play_stinger() -> void:
	_play(sting_player, 1.0)


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_apply_volume()
	_save_volume()


func _make_player(path: String, polyphony: int) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(path) as AudioStream
	player.max_polyphony = polyphony
	player.bus = "Master"
	add_child(player)
	return player


func _play(player: AudioStreamPlayer, pitch: float) -> void:
	if player == null or player.stream == null or sfx_volume <= 0.001:
		return
	player.pitch_scale = pitch
	player.play()


func _apply_volume() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus < 0:
		return
	if sfx_volume <= 0.001:
		AudioServer.set_bus_mute(bus, true)
	else:
		AudioServer.set_bus_mute(bus, false)
		AudioServer.set_bus_volume_linear(bus, sfx_volume)


func _load_volume() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		sfx_volume = clampf(float(config.get_value("audio", "sfx_volume", 0.85)), 0.0, 1.0)


func _save_volume() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.save(SETTINGS_PATH)
