extends SceneTree

const MatchRules = preload("res://scripts/match_rules.gd")

func _initialize() -> void:
	_run_test.call_deferred()

func _run_test() -> void:
	if MatchRules.kill_banner(1) != "ONESHOT" or MatchRules.kill_banner(2) != "DOUBLE HIT" or MatchRules.kill_banner(3) != "TRIPLE HIT":
		_fail("Kill banner text did not follow the ONESHOT / DOUBLE HIT / TRIPLE HIT rules.")
		return
	if MatchRules.next_streak(1, 1.0) != 2 or MatchRules.next_streak(2, 3.2) != 1:
		_fail("Multi-kill streak window is not 3 seconds.")
		return
	if MatchRules.tdm_result(25, 10, 120.0) != "blue" or MatchRules.tdm_result(4, 25, 80.0) != "red":
		_fail("TDM did not end at 25 kills.")
		return
	if MatchRules.tdm_result(8, 7, 0.0) != "blue" or MatchRules.tdm_result(3, 3, 0.0) != "draw":
		_fail("TDM timer end did not pick the leading team.")
		return
	if MatchRules.format_timer(300.0) != "5:00":
		_fail("TDM timer format was not 5:00 at the start of a match.")
		return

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

	var hud := scene.get_node_or_null("HUD") as CanvasLayer
	if hud == null:
		_fail("HUD is missing.")
		return
	var button_texts: Array[String] = []
	_collect_button_text(hud, button_texts)
	if not button_texts.has("Волны") or not button_texts.has("Команда на команду"):
		_fail("Main menu is missing mode buttons: " + str(button_texts))
		return

	scene.call("start_waves")
	var player: CharacterBody3D = null
	for _frame in range(60):
		await process_frame
		player = scene.get_node_or_null("Player") as CharacterBody3D
		if player != null:
			break
	if player == null:
		_fail("Waves mode did not spawn the player.")
		return
	for _frame in range(90):
		await physics_frame
		if player.is_on_floor():
			break

	var bots := get_nodes_in_group("damageable")
	if bots.is_empty():
		_fail("Waves mode spawned no bots.")
		return
	bots[0].call("take_hit", player.global_position, player)
	await physics_frame
	if is_instance_valid(bots[0]) and not bool(bots[0].get("knocked_out")):
		_fail("One hit did not knock the bot out.")
		return
	if String(hud.get("banner_label").text) != "ONESHOT":
		_fail("First player knockout did not show ONESHOT.")
		return

	scene.call("_note_player_kill")
	if String(hud.get("banner_label").text) != "DOUBLE HIT":
		_fail("Second knockout inside the streak window did not show DOUBLE HIT.")
		return
	scene.call("_note_player_kill")
	if String(hud.get("banner_label").text) != "TRIPLE HIT":
		_fail("Third knockout inside the streak window did not show TRIPLE HIT.")
		return

	player.set("throw_timer", 0.0)
	player.call("throw_snowball")
	var cooldown := float(player.get("throw_timer"))
	if cooldown < 0.34 or cooldown > 0.36:
		_fail("Throw cooldown was not about 0.35 s: %.3f" % cooldown)
		return
	player.call("throw_snowball")
	if float(player.get("throw_timer")) < 0.30:
		_fail("Cooldown did not block an immediate second throw.")
		return

	scene.call("start_tdm")
	for _frame in range(60):
		await process_frame
		player = scene.get_node_or_null("Player") as CharacterBody3D
		if player != null:
			break
	if player == null:
		_fail("TDM mode did not spawn the player.")
		return
	var blue_bots := 0
	var red_bots := 0
	for node in get_nodes_in_group("damageable"):
		if int(node.get("team_id")) == MatchRules.TEAM_BLUE:
			blue_bots += 1
		elif int(node.get("team_id")) == MatchRules.TEAM_RED:
			red_bots += 1
	if blue_bots < 2 or blue_bots > 3 or red_bots < 3 or red_bots > 4:
		_fail("TDM team sizes were wrong: blue bots %d red bots %d" % [blue_bots, red_bots])
		return
	var red: Node = null
	for node in get_nodes_in_group("damageable"):
		if int(node.get("team_id")) == MatchRules.TEAM_RED:
			red = node
			break
	red.call("take_hit", player.global_position, player)
	await physics_frame
	if int(scene.get("blue_score")) != 1 or int(scene.get("player_kills")) != 1:
		_fail("TDM did not award a blue/player kill.")
		return
	var board := String(hud.get("tdm_score_label").text)
	if board.find("СИНИЕ 1") < 0 or board.find("КРАСНЫЕ") < 0:
		_fail("TDM scoreboard did not update: " + board)
		return
	var blue_victim: Node = null
	var red_killer: Node = null
	for node in get_nodes_in_group("damageable"):
		if node == player:
			continue
		if int(node.get("team_id")) == MatchRules.TEAM_BLUE and blue_victim == null:
			blue_victim = node
		elif int(node.get("team_id")) == MatchRules.TEAM_RED and red_killer == null:
			red_killer = node
	if blue_victim == null or red_killer == null:
		_fail("TDM was missing a blue victim or red killer.")
		return
	blue_victim.call("take_hit", red_killer.global_position, red_killer)
	await physics_frame
	if int(scene.get("red_score")) != 1:
		_fail("A red kill did not raise the red score.")
		return
	board = String(hud.get("tdm_score_label").text)
	if board.find("| 1 КРАСНЫЕ") < 0:
		_fail("TDM scoreboard did not show the real red score: " + board)
		return
	var red_label := hud.get("tdm_red_label") as Label
	if red_label == null or red_label.text != "1":
		_fail("Red score chip did not show 1.")
		return
	print("TDM_RED_SCORE_OK")

	scene.set("blue_score", 4)
	scene.set("red_score", 2)
	scene.call("debug_end_timer")
	scene.call("_process", 0.016)
	if not bool(scene.get("match_over")):
		_fail("TDM did not end when the timer reached zero.")
		return
	if String(hud.get("end_title").text).find("СИНИХ") < 0:
		_fail("Timer end did not show the leading team as the winner.")
		return

	print("ONESHOT_KO_OK")
	print("MULTI_KILL_TEXT_OK")
	print("THROW_COOLDOWN_OK")
	if hud.has_method("scoreboard_fits"):
		if not bool(hud.call("scoreboard_fits", 360.0)):
			_fail("TDM scoreboard does not fit a 360 px portrait width.")
			return
		if not bool(hud.call("scoreboard_fits", 780.0)):
			_fail("TDM scoreboard does not fit a 780 px landscape width.")
			return
	print("TDM_SCOREBOARD_FIT_OK")
	print("TDM_SCORE_OK")
	print("TDM_TIMER_OK")
	print("ONESHOT_ARCADE_OK")
	if current_scene != null:
		current_scene.free()
	await create_timer(0.35).timeout
	quit(0)

func _collect_button_text(node: Node, texts: Array[String]) -> void:
	if node is Button:
		texts.append(String((node as Button).text))
	for child in node.get_children():
		_collect_button_text(child, texts)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
