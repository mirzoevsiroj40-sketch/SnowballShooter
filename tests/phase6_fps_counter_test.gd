extends SceneTree

const GameSettings = preload("res://scripts/game_settings.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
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
	var settings: RefCounted = hud.get("game_settings")
	if settings == null:
		settings = GameSettings.new()
		hud.set("game_settings", settings)
	settings.show_fps = true
	settings.show_fps_details = true
	scene.call("start_tdm")
	for _frame in range(8):
		await process_frame
	hud.call("_refresh_fps_counter_visibility")
	hud.call("_update_fps_counter", 1.0)
	var counter := hud.find_child("FpsCounter", true, false) as Label
	var kill_row := hud.get("kill_row") as Control
	var scoreboard := hud.get("tdm_panel") as Control
	if counter == null or not counter.visible:
		_fail("FPS counter is not visible when enabled in a match.")
		return
	if kill_row != null and counter.get_global_rect().intersects(kill_row.get_global_rect()):
		_fail("FPS counter overlaps the kill counter.")
		return
	if scoreboard != null and scoreboard.visible and counter.get_global_rect().intersects(scoreboard.get_global_rect()):
		_fail("FPS counter overlaps the scoreboard.")
		return
	if counter.position.y <= kill_row.position.y:
		_fail("FPS counter is not under the kill counter.")
		return
	var engine_fps := int(round(Engine.get_frames_per_second()))
	if not counter.text.begins_with("FPS %d" % engine_fps):
		_fail("FPS counter did not read Engine.get_frames_per_second.")
		return
	var refresh := float(hud.get("_fps_refresh"))
	if refresh < 0.45 or refresh > 0.55:
		_fail("FPS counter does not refresh about twice per second.")
		return
	print("PHASE6_FPS_COUNTER_OK")
	quit(0)


func _fail(text: String) -> void:
	print("FAIL %s" % text)
	quit(1)
