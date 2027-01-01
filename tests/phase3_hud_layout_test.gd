extends SceneTree

const GameSettings = preload("res://scripts/game_settings.gd")

var failed := 0

const PHASE1_SIZES := {
	"throw": Vector2(112, 112),
	"run": Vector2(92, 78),
	"menu": Vector2(70, 64),
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings := GameSettings.new()
	settings.reset_hud_layout()
	settings.save_to_disk()
	for size in [Vector2i(844, 390), Vector2i(915, 412)]:
		await _check_size(size)
	if failed > 0:
		print("PHASE3_HUD_LAYOUT_FAIL %d" % failed)
		quit(1)
		return
	print("PHASE3_HUD_LAYOUT_OK")
	quit(0)


func _check_size(size: Vector2i) -> void:
	DisplayServer.window_set_size(size)
	root.size = size
	change_scene_to_file("res://scenes/main.tscn")
	for _frame in 10:
		await process_frame
	var scene := current_scene
	if scene == null:
		_fail("main scene missing at %s" % size)
		return
	var hud: Node = scene.get("hud")
	if hud == null:
		_fail("hud missing at %s" % size)
		return
	_force_default_layout(hud)
	for mode in ["waves", "tdm", "rounds", "online"]:
		match mode:
			"waves":
				scene.call("start_waves")
			"tdm":
				scene.call("start_tdm")
			"rounds":
				scene.call("start_rounds")
			"online":
				scene.call("start_online_match")
				hud.call("set_mode", "rounds")
		for _frame in 6:
			await process_frame
		var phase3: Variant = hud.get("phase3_ui")
		if phase3 != null and phase3.has_method("hide_overlays"):
			phase3.call("hide_overlays")
		if hud.has_method("_refresh_round_buttons"):
			hud.call("_refresh_round_buttons", true)
		_force_default_layout(hud)
		await process_frame
		_check_mode(hud, mode, size)
	if current_scene != null:
		current_scene.free()
	await process_frame


func _force_default_layout(hud: Node) -> void:
	var settings: Variant = hud.get("game_settings")
	if settings != null:
		settings.reset_hud_layout()
	if hud.has_method("_apply_safe_area"):
		hud.call("_apply_safe_area")


func _check_mode(hud: Node, mode: String, size: Vector2i) -> void:
	var throw_button := hud.get("throw_button") as Control
	var run_button := hud.get("quick_run_button") as Control
	var menu_button := hud.get("menu_button") as Control
	if throw_button == null or run_button == null or menu_button == null:
		_fail("%s HUD buttons missing at %s" % [mode, size])
		return
	if not throw_button.visible or not run_button.visible or not menu_button.visible:
		_fail("%s HUD buttons hidden at %s" % [mode, size])
		return
	_check_size_match(throw_button, PHASE1_SIZES.throw, "throw", mode, size)
	_check_size_match(run_button, PHASE1_SIZES.run, "run", mode, size)
	_check_size_match(menu_button, PHASE1_SIZES.menu, "menu", mode, size)
	var buttons: Array[Control] = [throw_button, run_button, menu_button]
	for extra_name in ["phase3_buy_button", "phase3_score_button", "phase3_chat_button"]:
		var extra := hud.get(extra_name) as Control
		if extra != null and extra.visible:
			buttons.append(extra)
	for i in buttons.size():
		for j in range(i + 1, buttons.size()):
			var hit := buttons[i].get_global_rect().intersection(buttons[j].get_global_rect())
			if hit.size.x > 1.0 and hit.size.y > 1.0:
				_fail("%s %s overlaps %s at %s" % [mode, buttons[i].name, buttons[j].name, size])


func _check_size_match(control: Control, expected: Vector2, label: String, mode: String, size: Vector2i) -> void:
	if absf(control.size.x - expected.x) > 1.0 or absf(control.size.y - expected.y) > 1.0:
		_fail("%s %s size %s != phase 1 %s at %s" % [mode, label, control.size, expected, size])
	if absf(control.scale.x - 1.0) > 0.01 or absf(control.scale.y - 1.0) > 0.01:
		_fail("%s %s scale %s is not 1 at %s" % [mode, label, control.scale, size])


func _fail(text: String) -> void:
	failed += 1
	push_error(text)
