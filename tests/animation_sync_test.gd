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

	visual.set_player_locomotion("Crouch Idle", 0.0, 0.016, 0.0)
	if String(visual.rigged_current_state) != "crouch_idle":
		_fail("Stationary crouch did not select crouch_idle.")
		return
	var crouch_source := "runtime/crouch_idle"
	if not visual.rigged_animation_player.has_animation(crouch_source):
		_fail("Crouch idle runtime animation is missing.")
		return
	var sneak_state := String(visual.assigned_clip_states.get("Sneak Walk", ""))
	if visual.rigged_playback.get_current_node() == sneak_state:
		_fail("Crouched idle was still playing the Sneak Walk cycle.")
		return

	if change_scene_to_file("res://scenes/main.tscn") != OK:
		_fail("Could not open the main scene for crouched idle.")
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
	for enemy in get_nodes_in_group("damageable"):
		enemy.queue_free()
	var player := scene.get_node_or_null("Player") as CharacterBody3D
	if player == null:
		_fail("Player is missing from the main scene.")
		return
	for _frame in range(120):
		await physics_frame
		if player.is_on_floor():
			break
	player.set("velocity", Vector3.ZERO)
	player.get_node("CharacterVisual").call("cancel_animation_action")
	player.call("set_crouch_enabled", true)
	for _frame in range(20):
		await physics_frame
	var player_visual = player.get_node("CharacterVisual")
	if String(player_visual.get("rigged_current_state")) != "crouch_idle":
		_fail("A crouched stationary player was not in crouch_idle: " + String(player_visual.get("rigged_current_state")))
		return
	if String(player.call("_select_locomotion_clip", false, false, 0.0, false)) != "Crouch Idle":
		_fail("Crouched idle locomotion selection did not return Crouch Idle.")
		return
	var sneak_node := String(player_visual.get("assigned_clip_states").get("Sneak Walk", ""))
	if String(player_visual.get("rigged_playback").get_current_node()) == sneak_node:
		_fail("Crouched stationary player was still advancing Sneak Walk.")
		return

	player.call("set_crouch_enabled", false)
	var low_peak := await _measure_climb_peak(scene, player, 0.6, Vector3(13.0, 0.0, 2.0))
	var high_peak := await _measure_climb_peak(scene, player, 1.5, Vector3(-13.0, 0.0, 2.0))
	if low_peak < 0.0 or high_peak < 0.0:
		return
	print("CLIMB_LOW_PEAK_RISE_M=%.3f" % low_peak)
	print("CLIMB_HIGH_PEAK_RISE_M=%.3f" % high_peak)
	if low_peak < 0.50 or low_peak > 1.15:
		_fail("A 0.6 m climb did not scale the hips rise to the obstacle height.")
		return
	if high_peak < 1.30 or high_peak > 2.00:
		_fail("A 1.5 m climb did not scale the hips rise to the obstacle height.")
		return
	if high_peak < low_peak + 0.50:
		_fail("Climb hips rise did not increase with obstacle height.")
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
	print("THROW_HAND_RELEASE_OK")
	print("CLIMB_HEIGHT_OK")
	print("CLIMB_MONOTONIC_OK")
	print("ANIMATION_SYNC_OK")
	quit(0)

func _measure_climb_peak(scene: Node, player: CharacterBody3D, obstacle_height: float, origin: Vector3) -> float:
	var body := StaticBody3D.new()
	var shape_node := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, obstacle_height, 1.4)
	shape_node.shape = box
	body.add_child(shape_node)
	body.position = origin + Vector3(0.0, obstacle_height * 0.5, -1.3)
	scene.add_child(body)
	player.global_position = origin + Vector3(0.0, 1.0, 0.0)
	player.velocity = Vector3.ZERO
	player.set("last_move_direction", Vector3.FORWARD)
	player.get_node("CharacterVisual").call("cancel_animation_action")
	for _frame in range(90):
		await physics_frame
		if player.is_on_floor():
			break
	if not player.is_on_floor():
		_fail("Climb fixture could not settle on the floor.")
		body.queue_free()
		return -1.0
	var candidate: Dictionary = player.call("_find_climb_candidate", Vector3.FORWARD)
	if candidate.is_empty():
		_fail("No climb candidate for a %.2f m obstacle." % obstacle_height)
		body.queue_free()
		return -1.0
	player.get_node("CharacterVisual").call("cancel_animation_action")
	player.set("climb_candidate", candidate)
	player.call("try_climb")
	if not bool(player.get("is_climbing")):
		_fail("Climb did not start for a %.2f m obstacle." % obstacle_height)
		body.queue_free()
		return -1.0
	var visual = player.get_node("CharacterVisual")
	var skeleton: Skeleton3D = visual.get("rigged_target_skeleton")
	var hips := skeleton.find_bone("mixamorig6_Hips")
	await physics_frame
	var start_y := (skeleton.global_transform * skeleton.get_bone_global_pose(hips).origin).y
	var peak_rise := 0.0
	var peak_body := player.global_position.y
	var hips_samples: Array[float] = [start_y]
	for _frame in range(280):
		await physics_frame
		var hips_y := (skeleton.global_transform * skeleton.get_bone_global_pose(hips).origin).y
		hips_samples.append(hips_y)
		peak_rise = maxf(peak_rise, hips_y - start_y)
		peak_body = maxf(peak_body, player.global_position.y)
		if not bool(player.get("is_climbing")):
			hips_samples.remove_at(hips_samples.size() - 1)
			break
	var peak_index := 0
	var peak_sample := hips_samples[0]
	for sample_index in range(hips_samples.size()):
		if hips_samples[sample_index] > peak_sample + 0.001:
			peak_sample = hips_samples[sample_index]
			peak_index = sample_index
	for sample_index in range(1, peak_index + 1):
		if hips_samples[sample_index] + 0.025 < hips_samples[sample_index - 1]:
			_fail("Climb hips height dipped before the peak for a %.2f m obstacle." % obstacle_height)
			body.queue_free()
			return -1.0
	var saw_rise := false
	var saw_plateau := false
	for sample_index in range(1, peak_index + 1):
		var delta_y := hips_samples[sample_index] - hips_samples[sample_index - 1]
		if delta_y > 0.012:
			if saw_plateau:
				_fail("Climb hips rose again after a plateau for a %.2f m obstacle." % obstacle_height)
				body.queue_free()
				return -1.0
			saw_rise = true
		elif saw_rise and absf(delta_y) <= 0.006:
			saw_plateau = true
	if bool(player.get("is_climbing")):
		_fail("Climb did not finish for a %.2f m obstacle." % obstacle_height)
		body.queue_free()
		return -1.0
	if absf(player.global_position.y - float(candidate.get("target", player.global_position).y)) > 0.2:
		_fail("Climb ended off the landing height for a %.2f m obstacle." % obstacle_height)
		body.queue_free()
		return -1.0
	body.queue_free()
	return peak_rise

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
