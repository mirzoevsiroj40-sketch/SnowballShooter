extends SceneTree

func _initialize() -> void:
	_run_test.call_deferred()

func _run_test() -> void:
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
	if hud == null or not hud.has_method("is_god_mode"):
		_fail("HUD god-mode API is missing.")
		return
	if bool(hud.call("is_god_mode")):
		_fail("God mode was on by default.")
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

	player.call("take_hit", player.global_position + Vector3(0, 0, -2), null)
	await physics_frame
	if not bool(player.get("knocked_out")):
		_fail("Player was not knocked out while god mode was off.")
		return

	scene.call("start_waves")
	for _frame in range(60):
		await process_frame
		player = scene.get_node_or_null("Player") as CharacterBody3D
		if player != null:
			break
	hud.call("set_god_mode", true, false)
	if not bool(hud.call("is_god_mode")):
		_fail("God mode did not turn on.")
		return
	player.call("take_hit", player.global_position + Vector3(0, 0, -2), null)
	await physics_frame
	if bool(player.get("knocked_out")):
		_fail("God mode did not ignore a player hit.")
		return

	var bots := get_nodes_in_group("damageable")
	if bots.is_empty():
		_fail("God mode test spawned no bots.")
		return
	var score_before := int(scene.get("score"))
	bots[0].call("take_hit", player.global_position, player)
	await physics_frame
	if int(scene.get("score")) <= score_before:
		_fail("God mode blocked the player's score.")
		return

	print("GOD_MODE_DEFAULT_OFF_OK")
	print("GOD_MODE_BLOCKS_KO_OK")
	print("GOD_MODE_SCORE_OK")
	print("GOD_MODE_OK")
	if current_scene != null:
		current_scene.free()
	await create_timer(0.35).timeout
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
