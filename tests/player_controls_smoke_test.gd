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
	for enemy in get_nodes_in_group("damageable"):
		enemy.queue_free()

	var player := scene.get_node_or_null("Player") as CharacterBody3D
	var hud := scene.get_node_or_null("HUD") as CanvasLayer
	if player == null or hud == null:
		_fail("Player or HUD is missing from the main scene.")
		return

	for connection in [
		["jump_started", "begin_jump_input"],
		["jump_released", "end_jump_input"],
		["quick_run_toggled", "set_quick_run_enabled"],
		["crouch_toggled", "set_crouch_enabled"],
		["slide_requested", "request_slide"],
		["climb_requested", "try_climb"]
	]:
		var signal_name := String(connection[0])
		var method_name := String(connection[1])
		if not hud.is_connected(signal_name, Callable(player, method_name)):
			_fail("HUD action is not connected: " + signal_name + " -> " + method_name)
			return

	var climb_button := hud.get("climb_button") as Button
	var quick_run_button := hud.get("quick_run_button") as Button
	if quick_run_button.get_global_rect().intersects(climb_button.get_global_rect()):
		_fail("The quick-run and dynamic climb buttons overlap.")
		return
	if climb_button.visible:
		_fail("Climb button should start hidden away from obstacles.")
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
	# Stabilize the test fixture before validating directional hit reactions.
	player.set("auto_run", false)
	player.set("jump_has_started", false)
	player.set("is_sliding", false)
	player.set("is_climbing", false)
	player.set("damage_cooldown", 0.0)
	player.set("velocity", Vector3.ZERO)
	visual.call("cancel_animation_action")
	for frame_index in range(3):
		await physics_frame
	player.set("velocity", Vector3.ZERO)
	var facing: Vector3 = -visual.global_basis.z
	facing.y = 0.0
	facing = facing.normalized()
	player.call("take_strong_hit", player.global_position - facing * 2.0)
	if String(visual.get("rigged_current_state")) == react_state:
		_fail("A strong hit from behind incorrectly played the front reaction.")
		return
	player.set("damage_cooldown", 0.0)
	visual.call("cancel_animation_action")
	player.set("velocity", Vector3.ZERO)
	player.call("take_strong_hit", player.global_position + facing * 2.0)
	if String(visual.get("rigged_current_state")) != react_state:
		_fail("A strong hit from the front did not play its assigned reaction.")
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
	hud.set("active_touch", 42)
	hud.set("move_vector", Vector2(0.0, -0.3))
	await physics_frame
	if bool(player.get("auto_run")):
		_fail("A new joystick touch did not return direction control to the player.")
		return
	hud.set("active_touch", -1)
	hud.set("move_vector", Vector2.ZERO)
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
	if not climb_button.visible:
		_fail("The dynamic climb button did not appear at a suitable cover obstacle.")
		return
	player.call("try_climb")
	if not bool(player.get("is_climbing")):
		_fail("The player could not start the climb over the detected cover obstacle.")
		return
	var climbing_state := String(assigned_states.get("Climbing", ""))
	if String(visual.get("rigged_current_state")) != climbing_state:
		_fail("Climbing did not activate its assigned AnimationTree state.")
		return
	for frame_index in range(240):
		await physics_frame
		if not bool(player.get("is_climbing")):
			break
	if bool(player.get("is_climbing")):
		_fail("The cover climb did not finish.")
		return
	if player.global_position.z > -2.75:
		_fail("The climb did not move the player beyond the cover obstacle.")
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

	var drop_high_body := StaticBody3D.new()
	var drop_high_collision := CollisionShape3D.new()
	var drop_high_shape := BoxShape3D.new()
	drop_high_shape.size = Vector3(4.0, 1.0, 4.0)
	drop_high_collision.shape = drop_high_shape
	drop_high_body.add_child(drop_high_collision)
	drop_high_body.position = Vector3(60.0, -0.5, 0.0)
	scene.add_child(drop_high_body)

	var drop_lower_body := StaticBody3D.new()
	var drop_lower_collision := CollisionShape3D.new()
	var drop_lower_shape := BoxShape3D.new()
	drop_lower_shape.size = Vector3(4.0, 1.0, 4.0)
	drop_lower_collision.shape = drop_lower_shape
	drop_lower_body.add_child(drop_lower_collision)
	drop_lower_body.position = Vector3(60.0, -1.5, -4.0)
	scene.add_child(drop_lower_body)

	player.global_position = Vector3(60.0, 0.0, -1.3)
	player.velocity = Vector3.ZERO
	for frame_index in range(120):
		await physics_frame
		if player.is_on_floor():
			break
	if not player.is_on_floor():
		_fail("Player did not settle on the automatic-drop test platform.")
		return
	for frame_index in range(90):
		if not bool(visual.call("is_animation_action_locked")):
			break
		await physics_frame
	player.call("_try_automatic_drop", Vector3.FORWARD)
	if not bool(player.get("auto_drop_active")) or String(player.get("jump_animation_name")) != "Jumping Down":
		_fail("A safe low ledge did not start the low drop animation.")
		return
	if String(visual.get("rigged_current_state")) != String(assigned_states.get("Jumping Down", "")):
		_fail("The low drop did not activate its assigned AnimationTree state.")
		return
	player.call("_on_landed")
	for frame_index in range(240):
		if not bool(visual.call("is_animation_action_locked")):
			break
		await physics_frame
	drop_lower_body.position.y = -2.5
	await physics_frame
	player.call("_try_automatic_drop", Vector3.FORWARD)
	if not bool(player.get("auto_drop_active")) or String(player.get("jump_animation_name")) != "Jumping Down (1)":
		_fail("A safe high ledge did not start the high drop animation.")
		return
	if String(visual.get("rigged_current_state")) != String(assigned_states.get("Jumping Down (1)", "")):
		_fail("The high drop did not activate its assigned AnimationTree state.")
		return
	player.call("_on_landed")
	drop_high_body.queue_free()
	drop_lower_body.queue_free()
	player.global_position = Vector3(0.0, 0.0, 7.0)
	player.velocity = Vector3.ZERO
	for frame_index in range(120):
		await physics_frame
		if player.is_on_floor():
			break

	player.velocity = Vector3.ZERO
	for frame_index in range(90):
		await physics_frame
		if Vector2(player.velocity.x, player.velocity.z).length() < 0.12 and player.is_on_floor():
			break
	for frame_index in range(300):
		if not bool(visual.call("is_animation_action_locked")):
			break
		await physics_frame
	player.call("set_crouch_enabled", true)
	var player_capsule: CapsuleShape3D = player.get("player_capsule")
	for frame_index in range(20):
		await physics_frame
	if not bool(player.get("is_crouched")) or player_capsule.height > 1.20:
		_fail("Crouching did not lower the player capsule after the previous action completed.")
		return
	var crouch_button := hud.get("crouch_button") as Button
	if not crouch_button.button_pressed:
		_fail("HUD did not reflect the crouched state.")
		return
	if String(player.call("_select_locomotion_clip", true, false, 0.4, false)) != "Sneak Walk":
		_fail("Crouched movement did not select Sneak Walk.")
		return
	if String(player.call("_select_locomotion_clip", true, true, 0.9, false)) != "Running Arc":
		_fail("Fast crouched movement did not select Running Arc.")
		return
	visual.call("play_assigned_clip", "Happy Idle")
	player.call("set_crouch_enabled", false)
	for frame_index in range(36):
		await physics_frame
	if bool(player.get("is_crouched")) or player_capsule.height < 2.05:
		_fail("Standing up did not restore the player capsule.")
		return

	player.velocity = Vector3(0.0, 0.0, -6.0)
	player.call("request_slide")
	if not bool(player.get("is_sliding")) or not is_equal_approx(player_capsule.height, 0.96):
		_fail("A running slide did not start with the lowered capsule.")
		return
	if String(visual.get("rigged_current_state")) != String(assigned_states.get("Running Slide", "")):
		_fail("Slide did not activate its assigned animation.")
		return
	for frame_index in range(60):
		await physics_frame
		if not bool(player.get("is_sliding")):
			break
	if bool(player.get("is_sliding")):
		_fail("Slide did not finish automatically.")
		return
	if not is_equal_approx(player_capsule.height, 2.1):
		_fail("Slide did not restore the standing collider.")
		return
	if bool(visual.call("is_animation_action_locked")):
		_fail("Slide action lock remained active after the physical slide ended.")
		return
	for frame_index in range(180):
		if not bool(visual.call("is_animation_action_locked")):
			break
		await physics_frame

	# Re-establish a deterministic grounded, idle fixture after the slide test.
	player.set("auto_run", false)
	player.set("jump_input_held", false)
	player.set("jump_has_started", false)
	player.set("auto_drop_active", false)
	player.set("is_sliding", false)
	player.set("is_climbing", false)
	player.set("velocity", Vector3.ZERO)
	player.global_position = Vector3(0.0, 0.0, 7.0)
	visual.call("cancel_animation_action")
	var jump_fixture_grounded := false
	for frame_index in range(120):
		await physics_frame
		if player.is_on_floor():
			jump_fixture_grounded = true
			break
	if not jump_fixture_grounded:
		_fail("Jump-from-rest fixture could not settle on the arena floor.")
		return
	player.set("velocity", Vector3.ZERO)
	visual.call("cancel_animation_action")
	player.call("begin_jump_input")
	if not bool(player.get("jump_has_started")) or String(player.get("jump_animation_name")) != "Jump":
		_fail("A jump from rest did not select the ordinary Jump clip.")
		return
	player.set("jump_was_running", true)
	player.set("jump_direction", Vector3.FORWARD)
	player.set("jump_long_triggered", false)
	player.velocity = Vector3(0.0, 5.2, -6.0)
	player.call("_try_long_jump")
	if String(player.get("jump_animation_name")) != "Running Jump":
		_fail("Holding jump while running did not select Running Jump.")
		return
	if String(visual.get("rigged_current_state")) != String(assigned_states.get("Running Jump", "")):
		_fail("Long jump did not activate its assigned AnimationTree state.")
		return
	player.call("end_jump_input")
	for frame_index in range(180):
		if player.is_on_floor() and not bool(visual.call("is_animation_action_locked")):
			break
		await physics_frame

	var ammo_before_throw := int(player.get("snowballs"))
	player.call("throw_snowball")
	if int(player.get("snowballs")) != ammo_before_throw - 1:
		_fail("Throwing a snowball did not consume one snowball.")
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
	var hand_position: Vector3 = visual_for_throw.call("get_right_hand_global_position")
	var spawned_ball: Node3D = null
	for child in scene.get_children():
		if child.get_script() == load("res://scripts/snowball.gd"):
			spawned_ball = child as Node3D
	if spawned_ball == null:
		_fail("The released snowball node was not found.")
		return
	var spawn_point: Vector3 = spawned_ball.get("start_position")
	var release_hand: Vector3 = spawned_ball.get("release_hand_position")
	if release_hand != Vector3.ZERO and spawn_point.distance_to(release_hand) > 0.15:
		_fail("The snowball did not spawn near the right hand.")
		return

	print("PLAYER_CONTROL_SIGNALS_OK")
	print("PLAYER_CROUCH_COLLIDER_OK")
	print("PLAYER_STRONG_HIT_DIRECTION_OK")
	print("PLAYER_AUTOMATIC_DROPS_OK")
	print("PLAYER_THROW_MECHANIC_OK")
	print("PLAYER_JUMP_VARIANTS_OK")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
