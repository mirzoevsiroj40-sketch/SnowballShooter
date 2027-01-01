extends SceneTree

const GameSettings = preload("res://scripts/game_settings.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings := GameSettings.new()
	settings.quality = "very_low"
	settings.fps_limit = 30
	settings.shadows = true
	settings.auto_done = true
	settings.save_to_disk()
	if change_scene_to_file("res://scenes/main.tscn") != OK:
		_fail("Could not open the main scene.")
		return
	var scene: Node = null
	for _frame in range(90):
		await process_frame
		if current_scene != null:
			scene = current_scene
			break
	if scene == null:
		_fail("Main scene did not become current.")
		return
	var hud := scene.get_node_or_null("HUD")
	if hud == null:
		_fail("HUD is missing.")
		return
	hud.set("game_settings", settings)
	scene.call("apply_runtime_settings")
	await process_frame
	var viewport := root.get_viewport()
	if viewport.scaling_3d_scale > 0.60:
		_fail("Very Low did not lower the render scale.")
		return
	var sun := scene.get("sun_light") as DirectionalLight3D
	if sun != null and sun.shadow_enabled:
		_fail("Very Low left shadows enabled.")
		return
	settings.quality = "ultra"
	settings.fps_limit = 60
	scene.call("apply_runtime_settings")
	await process_frame
	if viewport.scaling_3d_scale < 0.99:
		_fail("Ultra did not restore full render scale.")
		return
	if sun != null and sun.directional_shadow_max_distance < 50.0:
		_fail("Ultra shadow distance is too short.")
		return
	hud.call("show_settings_screen")
	await process_frame
	for node_name in ["QualityVeryLow", "QualityLow", "QualityMedium", "QualityHigh", "QualityUltra", "QualityAuto", "Fps30", "Fps60", "DynResButton", "FpsCounterButton"]:
		if hud.find_child(node_name, true, false) == null:
			_fail("Graphics settings are missing %s." % node_name)
			return
	print("PHASE6_PRESETS_OK")
	quit(0)


func _fail(text: String) -> void:
	print("FAIL %s" % text)
	quit(1)
