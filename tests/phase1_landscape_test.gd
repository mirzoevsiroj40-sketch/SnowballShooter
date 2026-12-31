extends SceneTree

const BotDifficulty = preload("res://scripts/bot_difficulty.gd")
const GameSettings = preload("res://scripts/game_settings.gd")
const MatchState = preload("res://scripts/match_state.gd")
const FighterCommand = preload("res://scripts/fighter_command.gd")

func _initialize() -> void:
	_run_test.call_deferred()

func _run_test() -> void:
	var order := BotDifficulty.ORDER
	for i in range(order.size() - 1):
		if not BotDifficulty.is_strictly_harder(order[i], order[i + 1]):
			_fail("Difficulty %s is not clearly easier than %s." % [order[i], order[i + 1]])
			return
	var expert := BotDifficulty.profile("expert")
	if String(expert.target) != "priority" or float(expert.cover) < 0.8:
		_fail("Expert bots do not prioritize targets or use cover.")
		return
	print("BOT_DIFFICULTY_OK")

	var settings := GameSettings.new()
	settings.camera_sensitivity = 2.2
	settings.quality = "low"
	settings.fps_limit = 30
	settings.shadows = false
	settings.aim_assist = false
	settings.hud_layout["throw"] = {"x": 0.8, "y": 0.6, "scale": 1.4}
	settings.hud_opacity = 0.7
	settings.save_to_disk()
	var loaded := GameSettings.new()
	if absf(float(loaded.camera_sensitivity) - 2.2) > 0.01 or String(loaded.quality) != "low" or int(loaded.fps_limit) != 30:
		_fail("Graphics and control settings did not persist.")
		return
	if bool(loaded.shadows) or bool(loaded.aim_assist):
		_fail("Shadow or aim-assist settings did not persist.")
		return
	print("SETTINGS_PERSIST_OK")
	var throw_layout: Dictionary = loaded.hud_entry("throw")
	if absf(float(throw_layout.scale) - 1.4) > 0.01 or absf(float(loaded.hud_opacity) - 0.7) > 0.01:
		_fail("HUD layout did not persist.")
		return
	print("HUD_LAYOUT_OK")

	var state := MatchState.new()
	state.reset_for("tdm")
	state.record_knockout(1, 0, false)
	if int(state.red_score) != 1:
		_fail("MatchState did not record a red knockout.")
		return
	var command := FighterCommand.new()
	command.move = Vector2(0.4, -0.2)
	command.throw_pressed = true
	if command.move.length() < 0.4 or not command.throw_pressed:
		_fail("Fighter command did not keep move and throw.")
		return
	state.free()
	print("MATCH_STATE_OK")

	if change_scene_to_file("res://scenes/main.tscn") != OK:
		_fail("Could not open the main scene.")
		return
	var scene: Node = null
	for _frame in range(60):
		await process_frame
		if current_scene != null:
			scene = current_scene
			break
	if scene == null:
		_fail("Main scene did not become current.")
		return
	var hud := scene.get_node_or_null("HUD")
	if hud == null or not hud.has_method("show_match_setup") or not hud.has_method("show_hud_editor"):
		_fail("Landscape menu screens are missing.")
		return
	var texts: Array[String] = []
	_collect_button_text(hud, texts)
	for needed in ["Играть", "Онлайн", "Настройки", "Кастомизация", "Выход", "Волны", "Команда на команду"]:
		if not texts.has(needed):
			_fail("Menu is missing button: " + needed)
			return
	print("PHASE1_LANDSCAPE_OK")
	for _frame in range(30):
		await process_frame
		if scene.get_node_or_null("RenderPrewarm") == null:
			break
	if current_scene != null:
		current_scene.free()
	await create_timer(0.2).timeout
	quit(0)

func _collect_button_text(node: Node, texts: Array[String]) -> void:
	if node is Button:
		texts.append(String((node as Button).text))
	for child in node.get_children():
		_collect_button_text(child, texts)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
