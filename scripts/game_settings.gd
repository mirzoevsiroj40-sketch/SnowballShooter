extends RefCounted

const PATH := "user://snowball_shooter_settings.cfg"
const BotDifficulty = preload("res://scripts/bot_difficulty.gd")

const HUD_IDS := ["joystick", "throw", "run", "menu", "scoreboard", "buy", "scorebtn", "chatbtn"]

var camera_sensitivity := 1.5
var aim_assist := true
var joystick_floating := true
var god_mode := false
var master_volume := 0.9
var sfx_volume := 0.85
var music_volume := 0.7
var quality := "auto"
var resolved_quality := "medium"
var auto_done := false
var shadows := true
var fps_limit := 60
var dynamic_resolution := true
var show_fps := false
var show_fps_details := false
var bot_difficulty := BotDifficulty.NORMAL
var team_size := 4
var hud_opacity := 1.0
var hud_layout := {}
var nickname := "Игрок"
var nickname_chosen := false
var server_url := ""


func _init() -> void:
	reset_hud_layout()
	load_from_disk()


func reset_hud_layout() -> void:
	hud_layout = {
		"joystick": {"x": 0.12, "y": 0.72, "scale": 1.0},
		"throw": {"x": 0.88, "y": 0.70, "scale": 1.0},
		"run": {"x": 0.74, "y": 0.78, "scale": 1.0},
		"menu": {"x": 0.94, "y": 0.10, "scale": 1.0},
		"scoreboard": {"x": 0.50, "y": 0.14, "scale": 1.0},
		"buy": {"x": 0.70, "y": 0.10, "scale": 1.0},
		"scorebtn": {"x": 0.77, "y": 0.10, "scale": 1.0},
		"chatbtn": {"x": 0.84, "y": 0.10, "scale": 1.0},
	}
	hud_opacity = 1.0


func load_from_disk() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	camera_sensitivity = clampf(float(config.get_value("controls", "camera_sensitivity", camera_sensitivity)), 0.5, 3.0)
	aim_assist = bool(config.get_value("controls", "aim_assist", aim_assist))
	joystick_floating = bool(config.get_value("controls", "joystick_floating", joystick_floating))
	god_mode = bool(config.get_value("controls", "god_mode", false))
	master_volume = clampf(float(config.get_value("audio", "master_volume", master_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value("audio", "sfx_volume", sfx_volume)), 0.0, 1.0)
	music_volume = clampf(float(config.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	quality = String(config.get_value("graphics", "quality", quality))
	if quality != "very_low" and quality != "low" and quality != "medium" and quality != "high" and quality != "ultra" and quality != "auto":
		quality = "auto"
	resolved_quality = String(config.get_value("graphics", "resolved_quality", resolved_quality))
	if resolved_quality != "very_low" and resolved_quality != "low" and resolved_quality != "medium" and resolved_quality != "high" and resolved_quality != "ultra":
		resolved_quality = "medium"
	auto_done = bool(config.get_value("graphics", "auto_done", auto_done))
	shadows = bool(config.get_value("graphics", "shadows", shadows))
	fps_limit = int(config.get_value("graphics", "fps_limit", fps_limit))
	if fps_limit != 30 and fps_limit != 60 and fps_limit != 90 and fps_limit != 120:
		fps_limit = 60
	dynamic_resolution = bool(config.get_value("graphics", "dynamic_resolution", dynamic_resolution))
	show_fps = bool(config.get_value("graphics", "show_fps", show_fps))
	show_fps_details = bool(config.get_value("graphics", "show_fps_details", show_fps_details))
	bot_difficulty = BotDifficulty.normalize(String(config.get_value("game", "bot_difficulty", bot_difficulty)))
	team_size = clampi(int(config.get_value("game", "team_size", team_size)), 1, 5)
	nickname = String(config.get_value("game", "nickname", nickname)).strip_edges()
	nickname_chosen = bool(config.get_value("game", "nickname_chosen", false))
	if nickname.is_empty():
		nickname = "Игрок"
	server_url = String(config.get_value("network", "server_url", server_url)).strip_edges()
	hud_opacity = clampf(float(config.get_value("hud", "opacity", hud_opacity)), 0.25, 1.0)
	for id in HUD_IDS:
		var key := "layout_%s" % id
		if config.has_section_key("hud", key):
			var stored: Variant = config.get_value("hud", key)
			if stored is Dictionary:
				hud_layout[id] = stored


func save_to_disk() -> void:
	var config := ConfigFile.new()
	config.load(PATH)
	config.set_value("controls", "camera_sensitivity", camera_sensitivity)
	config.set_value("controls", "aim_assist", aim_assist)
	config.set_value("controls", "joystick_floating", joystick_floating)
	config.set_value("controls", "god_mode", god_mode)
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "sfx_volume", sfx_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("graphics", "quality", quality)
	config.set_value("graphics", "resolved_quality", resolved_quality)
	config.set_value("graphics", "auto_done", auto_done)
	config.set_value("graphics", "shadows", shadows)
	config.set_value("graphics", "fps_limit", fps_limit)
	config.set_value("graphics", "dynamic_resolution", dynamic_resolution)
	config.set_value("graphics", "show_fps", show_fps)
	config.set_value("graphics", "show_fps_details", show_fps_details)
	config.set_value("game", "bot_difficulty", bot_difficulty)
	config.set_value("game", "team_size", team_size)
	config.set_value("game", "nickname", nickname)
	config.set_value("game", "nickname_chosen", nickname_chosen)
	config.set_value("network", "server_url", server_url)
	config.set_value("hud", "opacity", hud_opacity)
	for id in HUD_IDS:
		config.set_value("hud", "layout_%s" % id, hud_layout.get(id, {}))
	config.save(PATH)


func hud_entry(id: String) -> Dictionary:
	var entry: Variant = hud_layout.get(id, {})
	if entry is Dictionary:
		return entry
	return {"x": 0.5, "y": 0.5, "scale": 1.0}
