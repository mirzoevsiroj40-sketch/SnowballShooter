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
	# Persistence check writes a 1.4 throw scale. Restore the phase 1 defaults
	# so a later match does not load the editor sample layout.
	loaded.reset_hud_layout()
	loaded.save_to_disk()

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
	if not hud.has_method("choice_is_highlighted"):
		_fail("Selected menu choices are not exposed for review.")
		return
	hud.call("show_match_setup")
	await process_frame
	texts.clear()
	_collect_button_text(hud, texts)
	for needed in ["Лёгкий", "Обычный", "Сложный", "Эксперт", "10", "25", "50", "3 мин", "5 мин", "10 мин", "Промышленный двор", "1v1", "5v5"]:
		if not texts.has(needed):
			_fail("Match setup is missing choice: " + needed)
			return
	if texts.has("Лимит 25") or texts.has("5:00"):
		_fail("Match setup still uses cycling kill-limit or timer buttons.")
		return
	if not bool(hud.call("choice_is_highlighted", "SetupSize4")) or not bool(hud.call("choice_is_highlighted", "SetupModeTdm")):
		_fail("Match setup does not highlight the selected team size or mode.")
		return
	if not bool(hud.call("choice_is_highlighted", "SetupDiffNormal")) or not bool(hud.call("choice_is_highlighted", "SetupLimit25")):
		_fail("Match setup does not highlight the selected difficulty or kill limit.")
		return
	hud.call("show_settings_screen")
	await process_frame
	if not bool(hud.call("choice_is_highlighted", "SettingsTabGraphics")):
		_fail("The active settings tab is not highlighted.")
		return
	if not bool(hud.call("choice_is_highlighted", "QualityLow")) or not bool(hud.call("choice_is_highlighted", "Fps30")):
		_fail("Graphics settings do not show the selected quality or FPS.")
		return
	if bool(hud.call("choice_is_highlighted", "QualityHigh")) or bool(hud.call("choice_is_highlighted", "Fps60")):
		_fail("Graphics settings highlight an unselected quality or FPS.")
		return
	var controls_tab := hud.find_child("SettingsTabControls", true, false) as Button
	var hud_tab := hud.find_child("SettingsTabHud", true, false) as Button
	if controls_tab == null or hud_tab == null or controls_tab.size.x < 132.0 or hud_tab.size.x < 132.0:
		_fail("Settings tabs are too narrow for Управление and Интерфейс.")
		return
	hud.call("show_hud_editor")
	await process_frame
	var hint := hud.find_child("EditorHint", true, false) as Label
	var size_label := hud.find_child("EditorSizeLabel", true, false) as Label
	var opacity_label := hud.find_child("EditorOpacityLabel", true, false) as Label
	if hint == null or hint.text != "Перетащи кнопку, чтобы переместить":
		_fail("HUD editor hint is missing.")
		return
	if size_label == null or not size_label.text.begins_with("Размер") or opacity_label == null or not opacity_label.text.begins_with("Прозрачность"):
		_fail("HUD editor size and opacity labels are missing.")
		return
	var scoreboard := hud.get("tdm_panel") as Control
	if scoreboard == null or not scoreboard.visible:
		_fail("HUD editor does not show the scoreboard for dragging.")
		return
	print("PHASE1_LANDSCAPE_OK")
	scene.call("start_waves")
	for _frame in range(20):
		await process_frame
	hud.call("set_god_mode", true, false)
	await process_frame
	var badge := hud.get("god_badge_panel") as Control
	var view := hud.get_viewport().get_visible_rect().size
	if badge == null or not badge.visible or badge.position.x > view.x * 0.35 or badge.position.y > view.y * 0.62:
		_fail("God-mode badge is not a small top-left badge under the score.")
		return
	var player := scene.get_node_or_null("Player") as Node3D
	var camera := player.get("camera") as Camera3D if player != null else null
	if camera == null or camera.global_position.distance_to(player.global_position) > 3.40:
		_fail("Landscape camera is still too far from the player.")
		return
	print("PHASE1_REVIEW_OK")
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
