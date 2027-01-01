extends SceneTree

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

	var match_state = scene.get("match_state")
	if match_state != null:
		match_state.team_size = 3
		match_state.difficulty = "hard"
		match_state.map_id = "yard"
	scene.call("start_rounds")
	for _frame in range(20):
		await process_frame
	var bought := 0
	var spent := 0
	for node in get_nodes_in_group("combatant"):
		if node == scene.get("player"):
			continue
		if int(node.get("armor_hits")) > 0 or float(node.get("gear_speed")) > 1.01:
			bought += 1
		if node.get("bot_money") != null and int(node.get("bot_money")) < 800:
			spent += 1
	if bought < 1 or spent < 1:
		_fail("Bots did not buy gear during the rounds buy phase.")
		return

	scene.call("start_tdm")
	var player: CharacterBody3D = null
	for _frame in range(40):
		await physics_frame
		player = scene.get_node_or_null("Player") as CharacterBody3D
		if player != null and player.is_on_floor():
			break
	if player == null or player.get("camera") == null:
		_fail("Player camera is missing.")
		return
	player.global_position = Vector3(0.0, 1.15, 2.4)
	player.set("target_camera_yaw", PI)
	for _frame in range(24):
		await physics_frame
	var camera: Camera3D = player.get("camera") as Camera3D
	var space := player.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP * 1.35, camera.global_position)
	query.exclude = [player.get_rid()]
	query.collision_mask = 1
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		_fail("Camera stayed inside a wall after collision pull-in.")
		return

	print("PHASE5_BOT_BUY_OK")
	print("PHASE5_CAMERA_COLLISION_OK")
	print("PHASE5_SYSTEMS_OK")
	quit(0)


func _fail(text: String) -> void:
	print("FAIL %s" % text)
	quit(1)
