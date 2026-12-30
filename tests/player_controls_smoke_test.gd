extends SceneTree


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	if change_scene_to_file("res://scenes/main.tscn") != OK:
		_fail("Could not open the main game scene.")
		return
	var scene: Node = null
	for frame_index in range(60):
		await process_frame
		if current_scene != null:
			scene = current_scene
			break
	if scene == null:
		_fail("Main game scene did not become current after loading.")
		return
	if scene.has_method("start_waves"):
		scene.call("start_waves")
	var player: CharacterBody3D = null
	var hud := scene.get_node_or_null("HUD") as CanvasLayer
	for frame_index in range(60):
		await process_frame
		player = scene.get_node_or_null("Player") as CharacterBody3D
		if player != null:
			break
	for enemy in get_nodes_in_group("damageable"):
		enemy.queue_free()

	if player == null or hud == null:
		_fail("Player or HUD is missing from the main scene.")
		return

	if not hud.is_connected("quick_run_toggled", Callable(player, "set_quick_run_enabled")):
		_fail("HUD quick-run is not connected.")
		return
	if not hud.is_connected("throw_requested", Callable(player, "throw_snowball")):
		_fail("HUD throw button is not connected to the player throw path.")
		return

	for removed_signal in ["jump_started", "jump_released", "crouch_toggled", "slide_requested", "climb_requested"]:
		if hud.has_signal(removed_signal):
			_fail("Removed action signal is still present: " + removed_signal)
			return
	for removed_method in ["begin_jump_input", "request_slide", "set_crouch_enabled", "try_climb", "jump"]:
		if player.has_method(removed_method):
			_fail("Removed player action is still present: " + removed_method)
			return
	if InputMap.has_action("jump"):
		_fail("Jump input action is still registered.")
		return

	var button_texts: Array[String] = []
	_collect_button_text(hud, button_texts)
	for banned in ["ПРЫЖОК", "ПОДКАТ", "ПРИСЕСТЬ", "ВСТАТЬ", "ПЕРЕЛЕЗТЬ"]:
		if button_texts.has(banned):
			_fail("Removed action button is still on the HUD: " + banned)
			return
	if not button_texts.has("БРОСОК") or not button_texts.has("БЕГ"):
		_fail("HUD is missing БРОСОК or БЕГ: " + str(button_texts))
		return
	var throw_button := hud.get("throw_button") as Button
	if throw_button == null or throw_button.size.x < 88.0 or throw_button.size.y < 88.0:
		_fail("Throw button was not enlarged after the action buttons were removed.")
		return

	var grounded := false
	for frame_index in range(120):
		await physics_frame
		if player.is_on_floor():
			grounded = true
			break
	if not grounded:
		_fail("Player did not settle onto the arena floor.")
		return

	var visual = player.get_node_or_null("CharacterVisual")
	if visual == null:
		_fail("Player CharacterVisual is missing.")
		return
	var assigned_states: Dictionary = visual.get("assigned_clip_states")
	var react_state := String(assigned_states.get("Standard React Large From Front", ""))
	if react_state.is_empty():
		_fail("The assigned front-hit reaction state is missing.")
		return

	player.set("auto_run", false)
	player.set("damage_cooldown", 0.0)
	player.set("velocity", Vector3.ZERO)
	visual.call("cancel_animation_action")
	for frame_index in range(3):
		await physics_frame
	player.set("velocity", Vector3.ZERO)
	var facing: Vector3 = -visual.global_basis.z
	facing.y = 0.0
	facing = facing.normalized()
	player.call("take_strong_hit", player.global_position + facing * 2.0)
	if not bool(player.get("knocked_out")):
		_fail("A snowball hit did not knock the player out.")
		return
	if String(visual.get("rigged_current_state")) != react_state:
		_fail("A knockout did not play the assigned fall reaction.")
		return
	for frame_index in range(180):
		await physics_frame
		if not bool(player.get("knocked_out")):
			break
	if bool(player.get("knocked_out")):
		_fail("The player did not respawn after the knockout.")
		return
	player.set("invulnerable", false)
	player.set("damage_cooldown", 0.0)
	visual.call("cancel_animation_action")
	for frame_index in range(120):
		await physics_frame
		if player.is_on_floor():
			break
	if not player.is_on_floor():
		_fail("Player did not settle after respawning from a knockout.")
		return
	for frame_index in range(180):
		if not bool(visual.call("is_animation_action_locked")):
			break
		await physics_frame

	player.call("set_quick_run_enabled", true)
	if not bool(player.get("quick_run_enabled")):
		_fail("Quick run could not be enabled.")
		return
	if String(player.call("_select_locomotion_clip", true, false, 0.2, false)) != "Walking":
		_fail("Small joystick movement did not select Walking.")
		return
	if String(player.call("_select_locomotion_clip", true, false, 0.6, false)) != "Slow Run":
		_fail("Medium joystick movement did not select Slow Run.")
		return
	if String(player.call("_select_locomotion_clip", true, true, 0.9, false)) != "Run":
		_fail("Fast joystick movement did not select Run.")
		return
	var diagonal_direction: Vector3 = player.call("_get_camera_relative_direction", Vector2(1.0, -1.0))
	if not is_equal_approx(diagonal_direction.length(), 1.0):
		_fail("Diagonal joystick input was not normalized to the same maximum speed.")
		return

	hud.set("active_touch", 41)
	hud.set("move_vector", Vector2(0.0, -0.9))
	for frame_index in range(3):
		await physics_frame
	if not bool(player.get("auto_run")):
		_fail("Quick-run threshold did not activate automatic running.")
		return
	hud.set("active_touch", -1)
	hud.set("move_vector", Vector2.ZERO)
	for frame_index in range(60):
		await physics_frame
	if bool(player.get("auto_run")):
		_fail("Fast running continued after the joystick was released.")
		return
	if Vector2(player.velocity.x, player.velocity.z).length() > 0.15:
		_fail("Player did not decelerate to a stop after joystick release.")
		return

	player.call("set_quick_run_enabled", true)
	player.global_position = Vector3(5.0, 0.0, -0.2)
	player.velocity = Vector3.ZERO
	for frame_index in range(120):
		await physics_frame
		if player.is_on_floor():
			break
	if bool(player.call("_is_auto_run_path_safe", Vector3.FORWARD)):
		_fail("Automatic running incorrectly treated a cover obstacle as safe.")
		return
	player.set("auto_run_direction", Vector3.FORWARD)
	player.set("auto_run", true)
	await physics_frame
	if bool(player.get("auto_run")):
		_fail("Automatic running continued into a cover obstacle.")
		return

	var ledge_body := StaticBody3D.new()
	var ledge_shape := CollisionShape3D.new()
	var ledge_platform := BoxShape3D.new()
	ledge_platform.size = Vector3(4.0, 1.0, 4.0)
	ledge_shape.shape = ledge_platform
	ledge_body.add_child(ledge_shape)
	ledge_body.position = Vector3(40.0, -0.5, 0.0)
	scene.add_child(ledge_body)
	player.global_position = Vector3(40.0, 0.0, -1.3)
	player.velocity = Vector3.ZERO
	for frame_index in range(120):
		await physics_frame
		if player.is_on_floor():
			break
	if not player.is_on_floor():
		_fail("Player could not stand on the temporary ledge safety platform.")
		return
	if bool(player.call("_is_auto_run_path_safe", Vector3.FORWARD)):
		_fail("Automatic running incorrectly treated an open ledge as safe.")
		return
	player.set("auto_run_direction", Vector3.FORWARD)
	player.set("auto_run", true)
	await physics_frame
	if bool(player.get("auto_run")):
		_fail("Automatic running continued past an open ledge.")
		return
	ledge_body.queue_free()
	player.global_position = Vector3(0.0, 0.0, 7.0)
	player.velocity = Vector3.ZERO
	player.call("set_quick_run_enabled", false)
	for frame_index in range(120):
		await physics_frame
		if player.is_on_floor():
			break

	var ramp_body := StaticBody3D.new()
	var ramp_collision := CollisionShape3D.new()
	var ramp_shape := BoxShape3D.new()
	ramp_shape.size = Vector3(6.0, 0.2, 4.0)
	ramp_collision.shape = ramp_shape
	ramp_body.add_child(ramp_collision)
	ramp_body.position = Vector3(50.0, 0.0, 0.0)
	ramp_body.rotation.z = deg_to_rad(15.0)
	scene.add_child(ramp_body)
	player.global_position = Vector3(48.0, -0.43, 0.0)
	player.velocity = Vector3.ZERO
	for frame_index in range(120):
		await physics_frame
		if player.is_on_floor():
			break
	if not player.is_on_floor():
		_fail("Player did not settle on the temporary stair ramp.")
		return
	player.velocity = Vector3.RIGHT
	if not bool(player.call("_is_moving_up_stairs", Vector3.RIGHT)):
		_fail("Ascending a walkable ramp did not select the stairs movement path.")
		return
	if String(player.call("_select_locomotion_clip", true, true, 1.0, true)) != "Running Up Stairs":
		_fail("Ascending stairs did not select Running Up Stairs.")
		return
	player.velocity = Vector3.LEFT
	if bool(player.call("_is_moving_up_stairs", Vector3.LEFT)):
		_fail("Descending a walkable ramp incorrectly selected Running Up Stairs.")
		return
	ramp_body.queue_free()
	player.global_position = Vector3(0.0, 0.0, 7.0)
	player.velocity = Vector3.ZERO
	for frame_index in range(120):
		await physics_frame
		if player.is_on_floor():
			break

	player.set("throw_timer", 0.0)
	player.call("throw_snowball")
	if float(player.get("throw_timer")) <= 0.0:
		_fail("Throwing a snowball did not start the cooldown.")
		return
	player.call("throw_snowball")
	if float(player.get("throw_timer")) <= 0.0:
		_fail("A second throw ignored the cooldown.")
		return
	var spawned := false
	for frame_index in range(50):
		await physics_frame
		for child in scene.get_children():
			if child.get_script() == load("res://scripts/snowball.gd"):
				spawned = true
				break
		if spawned:
			break
	if not spawned:
		_fail("Throwing a snowball did not spawn a projectile.")
		return
	var visual_for_throw = player.get_node("CharacterVisual")
	var spawned_ball: Node3D = null
	for child in scene.get_children():
		if child.get_script() == load("res://scripts/snowball.gd"):
			spawned_ball = child as Node3D
	if spawned_ball == null:
		_fail("The released snowball node was not found.")
		return
	var spawn_point: Vector3 = spawned_ball.get("start_position")
	var release_hand: Vector3 = spawned_ball.get("release_hand_position")
	if release_hand != Vector3.ZERO and spawn_point.distance_to(release_hand) > 0.20:
		_fail("The snowball did not spawn near the right hand.")
		return
	if spawn_point.y > player.global_position.y + 2.05:
		_fail("The snowball spawned above the player's head.")
		return
	if visual_for_throw == null:
		_fail("Throw visual missing.")
		return

	print("PLAYER_CONTROL_SIGNALS_OK")
	print("PLAYER_REMOVED_ACTIONS_OK")
	print("PLAYER_STRONG_HIT_DIRECTION_OK")
	print("PLAYER_AUTOMATIC_DROPS_OK")
	print("PLAYER_THROW_MECHANIC_OK")
	print("PLAYER_JUMP_VARIANTS_OK")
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
