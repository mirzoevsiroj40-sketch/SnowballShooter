extends SceneTree

const CharacterVisualScript = preload("res://scripts/character_visual.gd")
const PlayerScript = preload("res://scripts/player.gd")

func _initialize() -> void:
	_run_test.call_deferred()

func _run_test() -> void:
	var visual = CharacterVisualScript.new()
	root.add_child(visual)
	visual.configure(Color(0.16, 0.43, 0.62), Color(0.12, 0.17, 0.22), "player")
	await process_frame
	if visual.rigged_model == null or visual.rigged_animation_tree == null:
		_fail("Rigged character did not load for animation sync checks.")
		return
	if visual.has_assigned_animation_clip("Run Look Back"):
		_fail("Run Look Back must stay imported but unused by gameplay assignment.")
		return
	if not visual.rigged_states.has("crouch_idle"):
		_fail("Crouch idle state was not created.")
		return
	if not visual.rigged_states.has("fall") or not visual.rigged_states.has("land"):
		_fail("Fall and land states are missing.")
		return

	var run_distance: float = float(visual.get_clip_root_distance("Run"))
	var walk_distance: float = float(visual.get_clip_root_distance("Walking"))
	var slow_distance: float = float(visual.get_clip_root_distance("Slow Run"))
	var sneak_distance: float = float(visual.get_clip_root_distance("Sneak Walk"))
	var run_speed: float = float(visual.get_clip_native_speed("Run"))
	var walk_speed: float = float(visual.get_clip_native_speed("Walking"))
	var slow_speed: float = float(visual.get_clip_native_speed("Slow Run"))
	var sneak_speed: float = float(visual.get_clip_native_speed("Sneak Walk"))
	print("NATIVE_RUN_DISTANCE_M=%.4f SPEED_MPS=%.4f" % [run_distance, run_speed])
	print("NATIVE_WALK_DISTANCE_M=%.4f SPEED_MPS=%.4f" % [walk_distance, walk_speed])
	print("NATIVE_SLOW_RUN_DISTANCE_M=%.4f SPEED_MPS=%.4f" % [slow_distance, slow_speed])
	print("NATIVE_SNEAK_WALK_DISTANCE_M=%.4f SPEED_MPS=%.4f" % [sneak_distance, sneak_speed])
	if run_distance < 2.8 or run_distance > 3.2:
		_fail("Run native distance was not measured from the original hips track.")
		return
	if walk_distance < 1.6 or walk_distance > 1.85:
		_fail("Walking native distance was not measured from the original hips track.")
		return
	if slow_distance < 2.0 or slow_distance > 2.3:
		_fail("Slow Run native distance was not measured from the original hips track.")
		return
	if sneak_distance < 1.85 or sneak_distance > 2.1:
		_fail("Sneak Walk native distance was not measured from the original hips track.")
		return

	visual.rotation.y = 0.0
	for _frame in range(24):
		visual.face_horizontal_velocity(Vector3.RIGHT, 1.0 / 60.0)
	var facing: Vector3 = -visual.global_basis.z
	facing.y = 0.0
	facing = facing.normalized()
	if facing.dot(Vector3.RIGHT) < 0.92:
		_fail("Visual facing did not follow a sideways velocity.")
		return
	visual.face_horizontal_velocity(Vector3.LEFT, 1.0 / 60.0)
	facing = -visual.global_basis.z
	facing.y = 0.0
	facing = facing.normalized()
	if facing.dot(Vector3.LEFT) < 0.92:
		_fail("A reverse larger than 120 degrees did not snap the visual to the new velocity.")
		return

	visual.set_player_locomotion("Walking", 0.3, 1.0, 1.0)
	var walk_scale_slow: float = float(visual.get_current_locomotion_speed_scale())
	visual.set_player_locomotion("Walking", 0.6, 1.0, 2.0)
	var walk_scale_fast: float = float(visual.get_current_locomotion_speed_scale())
	if walk_scale_fast <= walk_scale_slow + 0.15:
		_fail("Walking playback scale was not proportional to horizontal speed.")
		return
	if walk_scale_slow < 0.49 or walk_scale_fast > 2.01:
		_fail("Walking playback scale left the 0.5-2.0 clamp.")
		return

	if change_scene_to_file("res://scenes/main.tscn") != OK:
		_fail("Could not open the main scene for throw checks.")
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
	if scene.has_method("start_waves"):
		scene.call("start_waves")
	var player: CharacterBody3D = null
	for _frame in range(60):
		await process_frame
		player = scene.get_node_or_null("Player") as CharacterBody3D
		if player != null:
			break
	for enemy in get_nodes_in_group("damageable"):
		enemy.queue_free()
	if player == null:
		_fail("Player is missing from the main scene.")
		return
	for _frame in range(120):
		await physics_frame
		if player.is_on_floor():
			break
	player.set("velocity", Vector3.ZERO)
	player.get_node("CharacterVisual").call("cancel_animation_action")
	if player.has_method("set_crouch_enabled") or player.has_method("try_climb") or player.has_method("request_slide") or player.has_method("begin_jump_input"):
		_fail("Jump, crouch, slide, or climb is still available on the player.")
		return
	if String(player.call("_select_locomotion_clip", false, false, 0.0, false)) == "Crouch Idle":
		_fail("Standing locomotion still selected Crouch Idle.")
		return

	player.global_position = Vector3(0.0, 1.0, 7.0)
	player.velocity = Vector3.ZERO
	player.get_node("CharacterVisual").call("cancel_animation_action")
	for _frame in range(60):
		await physics_frame
		if player.is_on_floor():
			break
	for _frame in range(80):
		await physics_frame
	player.call("throw_snowball")
	var released_ball: Node3D = null
	var spawned_on_first_frame := false
	for _frame in range(50):
		await physics_frame
		for child in scene.get_children():
			if child.get_script() == load("res://scripts/snowball.gd"):
				released_ball = child as Node3D
				break
		if released_ball != null:
			spawned_on_first_frame = _frame == 0
			break
	if released_ball == null:
		_fail("Throw release did not spawn a snowball.")
		return
	if spawned_on_first_frame:
		_fail("The snowball spawned at the start of the throw instead of the release frame.")
		return
	var spawn_point: Vector3 = released_ball.get("start_position")
	var release_hand: Vector3 = released_ball.get("release_hand_position")
	if release_hand == Vector3.ZERO or spawn_point.distance_to(release_hand) > 0.15:
		_fail("The snowball start position was not within 0.15 m of the right hand.")
		return
	if spawn_point.y < player.global_position.y + 1.25:
		_fail("The snowball spawned near the hip/torso instead of the raised throwing hand.")
		return
	if spawn_point.y > player.global_position.y + 2.05:
		_fail("The snowball spawned above the player's head.")
		return
	print("THROW_HAND_RELEASE_OK")
	print("REMOVED_ACTIONS_OK")
	print("ANIMATION_SYNC_OK")
	if current_scene != null:
		current_scene.free()
	await create_timer(0.35).timeout
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
