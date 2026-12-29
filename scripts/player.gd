extends CharacterBody3D

const SnowballScript = preload("res://scripts/snowball.gd")
const CharacterVisualScript = preload("res://scripts/character_visual.gd")

const SPEED := 6.0
const JUMP_VELOCITY := 5.2
const THROW_COOLDOWN := 0.65
const ACCELERATION := 14.0
const DECELERATION := 18.0
const MOUSE_SENSITIVITY := 0.0025
const TOUCH_SENSITIVITY := 0.0015
const SNOWBALL_SPEED := 24.0
const AIM_DISTANCE := 80.0
const CAMERA_FOLLOW_SMOOTHING := 8.0
const CAMERA_ROTATION_SMOOTHING := 10.0
const CAMERA_SHOULDER_OFFSET := Vector3(0.82, 1.52, 0.0)
const CAMERA_DISTANCE := 3.10
const CAMERA_FOV := 70.0
const CAMERA_COLLISION_RADIUS := 0.2
const CAMERA_MIN_PITCH := -0.65
const CAMERA_MAX_PITCH := 0.35
const MAX_HEALTH := 5
const MAX_CAMERA_DRAG_PIXELS := 60.0
const CHARACTER_TURN_SMOOTHING := 14.0
const JUMP_TAKEOFF_LOCK := 0.48
const SLIDE_EXIT_BLEND := 0.20
const JOYSTICK_WALK_LIMIT := 0.42
const JOYSTICK_RUN_THRESHOLD := 0.82
const SPRINT_SPEED_MULTIPLIER := 1.34
const CROUCH_SPEED_MULTIPLIER := 0.42
const CROUCH_SPRINT_MULTIPLIER := 0.72
const STANDING_CAPSULE_HEIGHT := 2.1
const CROUCH_CAPSULE_HEIGHT := 1.16
const SLIDE_CAPSULE_HEIGHT := 0.96
const CROUCH_BLEND_TIME := 0.18
const HURTBOX_LAYER_BIT := 2
const STANDING_HURTBOX_HEIGHT := 2.15
const CROUCH_HURTBOX_HEIGHT := 1.42
const SLIDE_SPEED := 9.0
const SLIDE_DURATION := 0.72
const LONG_JUMP_HOLD_SECONDS := 0.38
const LONG_JUMP_HORIZONTAL_BOOST := 3.8
const MAX_SAFE_AUTO_DROP := 3.5
const LOW_DROP_HEIGHT := 1.35

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var camera_yaw_pivot: Node3D
var camera_pivot: Node3D
var camera: Camera3D
var camera_touch_id := -1
var visual
var throw_timer := 0.0
var snowballs := 8
var health := MAX_HEALTH
var target_camera_yaw := 0.0
var target_camera_pitch := 0.0
var damage_cooldown := 0.0
var throw_tween: Tween
var player_collision: CollisionShape3D
var player_capsule: CapsuleShape3D
var standing_probe_capsule: CapsuleShape3D
var quick_run_enabled := false
var auto_run := false
var auto_run_direction := Vector3.ZERO
var last_move_direction := Vector3.FORWARD
var is_crouched := false
var is_sliding := false
var slide_elapsed := 0.0
var slide_direction := Vector3.ZERO
var is_climbing := false
var climb_elapsed := 0.0
var climb_duration := 0.0
var climb_start := Vector3.ZERO
var climb_target := Vector3.ZERO
var climb_height := 0.0
var climb_candidate: Dictionary = {}
var resume_crouch_after_jump := false
var resume_crouch_after_climb := false
var jump_input_held := false
var jump_press_msec := 0
var jump_has_started := false
var jump_was_running := false
var jump_long_triggered := false
var jump_direction := Vector3.ZERO
var jump_animation_name := "Jump"
var auto_drop_active := false
var was_airborne := false
var hit_count := 0
var run_duration := 0.0
var breathing_pending := false
var was_running := false
var run_just_stopped := false
var idle_sequence_active := false
var idle_elapsed := 0.0
var idle_happy_delay := 5.0
var idle_long_delay := 6.5
var idle_sad_delay := 4.0
var idle_default_clip := "Idle (1)"
var idle_happy_played := false
var idle_sad_played := false
var idle_breathing_played := false
var idle_long_played := false
var throw_release_pending := false
var throw_release_elapsed := 0.0
var hurtbox: Area3D
var hurtbox_shape: CollisionShape3D
var hurtbox_capsule: CapsuleShape3D
var capsule_blend_height := STANDING_CAPSULE_HEIGHT


func _ready() -> void:
	_build_character()
	add_to_group("player")
	get_tree().call_group("hud", "set_health", health, MAX_HEALTH)


func _build_character() -> void:
	visual = CharacterVisualScript.new()
	visual.name = "CharacterVisual"
	visual.call("configure", Color(0.06, 0.34, 0.78), Color(0.055, 0.09, 0.17), "player")
	add_child(visual)

	player_capsule = CapsuleShape3D.new()
	player_capsule.radius = 0.42
	player_capsule.height = STANDING_CAPSULE_HEIGHT
	player_collision = CollisionShape3D.new()
	player_collision.shape = player_capsule
	player_collision.position.y = STANDING_CAPSULE_HEIGHT * 0.5
	add_child(player_collision)
	collision_layer = 1
	collision_mask = 1
	_build_hurtbox()
	floor_snap_length = 0.18
	safe_margin = 0.02
	standing_probe_capsule = CapsuleShape3D.new()
	standing_probe_capsule.radius = player_capsule.radius
	standing_probe_capsule.height = STANDING_CAPSULE_HEIGHT

	# Camera rig is independent from the physics body to avoid inheriting
	# CharacterBody3D movement jitter.
	camera_yaw_pivot = Node3D.new()
	camera_yaw_pivot.name = "PlayerCameraRig"
	get_tree().current_scene.add_child(camera_yaw_pivot)
	camera_yaw_pivot.global_position = global_position

	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPitch"
	camera_pivot.position = CAMERA_SHOULDER_OFFSET
	camera_yaw_pivot.add_child(camera_pivot)

	var spring := SpringArm3D.new()
	spring.name = "CameraCollisionArm"
	spring.spring_length = CAMERA_DISTANCE
	spring.margin = 0.12
	var camera_collision_shape := SphereShape3D.new()
	camera_collision_shape.radius = CAMERA_COLLISION_RADIUS
	spring.shape = camera_collision_shape
	spring.add_excluded_object(get_rid())
	camera_pivot.add_child(spring)

	camera = Camera3D.new()
	camera.name = "ThirdPersonCamera"
	camera.position = Vector3.ZERO
	camera.fov = CAMERA_FOV
	camera.current = true
	spring.add_child(camera)

func _process(delta: float) -> void:
	if not is_instance_valid(camera_pivot) or not is_instance_valid(camera_yaw_pivot):
		return

	# Smoothly follow the player's world position independently of physics ticks.
	var follow_weight := 1.0 - exp(-CAMERA_FOLLOW_SMOOTHING * delta)
	var rotation_weight := 1.0 - exp(-CAMERA_ROTATION_SMOOTHING * delta)
	camera_yaw_pivot.global_position = camera_yaw_pivot.global_position.lerp(
		global_position,
		follow_weight
	)
	camera_yaw_pivot.rotation.y = lerp_angle(
		camera_yaw_pivot.rotation.y,
		target_camera_yaw,
		rotation_weight
	)
	camera_pivot.rotation.x = lerp_angle(
		camera_pivot.rotation.x,
		target_camera_pitch,
		rotation_weight
	)


func _physics_process(delta: float) -> void:
	throw_timer = maxf(0.0, throw_timer - delta)
	damage_cooldown = maxf(0.0, damage_cooldown - delta)
	_tick_throw_release(delta)

	if health <= 0:
		auto_run = false
		velocity.x = move_toward(velocity.x, 0.0, DECELERATION * delta)
		velocity.z = move_toward(velocity.z, 0.0, DECELERATION * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		visual.call("set_airborne", not is_on_floor())
		visual.call("set_player_locomotion", "Idle", 0.0, delta)
		return

	if Input.is_action_just_pressed("jump"):
		begin_jump_input()
	if Input.is_action_just_released("jump"):
		end_jump_input()
	if jump_input_held and jump_has_started and not jump_long_triggered:
		var held_seconds := float(Time.get_ticks_msec() - jump_press_msec) / 1000.0
		if held_seconds >= LONG_JUMP_HOLD_SECONDS:
			_try_long_jump()

	var hud = get_tree().get_first_node_in_group("hud")
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if hud and hud.active_touch != -1:
		input_dir = hud.move_vector

	var direction := _get_camera_relative_direction(input_dir)
	var input_magnitude := clampf(input_dir.length(), 0.0, 1.0)
	if direction.length() > 0.05:
		last_move_direction = direction.normalized()

	if auto_run:
		if not quick_run_enabled:
			auto_run = false
		elif hud and hud.active_touch != -1:
			# A fresh joystick touch gives the player control of the run direction.
			auto_run = false
		elif hud and input_dir.length() <= 0.05:
			# Releasing the joystick must stop automatic sprint continuation.
			auto_run = false
		elif not _is_auto_run_path_safe(auto_run_direction):
			auto_run = false
		else:
			direction = auto_run_direction
			input_magnitude = 1.0

	var sprinting := false
	if quick_run_enabled and input_magnitude >= JOYSTICK_RUN_THRESHOLD and direction.length() > 0.05:
		sprinting = true
		auto_run = true
		auto_run_direction = direction.normalized()
	elif auto_run:
		sprinting = true

	if not is_on_floor() and not is_climbing:
		velocity.y -= gravity * delta

	if is_climbing:
		_tick_climb(delta)
	elif is_sliding:
		_tick_slide(delta)
		move_and_slide()
	else:
		var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
		var target_speed := SPEED * input_magnitude
		if is_crouched:
			target_speed *= CROUCH_SPEED_MULTIPLIER
			if sprinting:
				target_speed = maxf(target_speed, SPEED * CROUCH_SPRINT_MULTIPLIER)
		elif sprinting:
			target_speed *= SPRINT_SPEED_MULTIPLIER
		var target_velocity := direction.normalized() * target_speed if direction.length() > 0.05 else Vector3.ZERO
		var rate := ACCELERATION if direction.length() > 0.05 else DECELERATION
		horizontal_velocity = horizontal_velocity.move_toward(target_velocity, rate * delta)
		velocity.x = horizontal_velocity.x
		velocity.z = horizontal_velocity.z

		if is_on_floor() and direction.length() > 0.1 and not jump_has_started:
			_try_automatic_drop(direction.normalized())
		if is_climbing:
			_tick_climb(delta)
		else:
			move_and_slide()
			if auto_run and is_on_wall():
				auto_run = false

	var airborne := not is_on_floor()
	if was_airborne and is_on_floor():
		_on_landed()
	airborne = not is_on_floor()
	was_airborne = airborne
	visual.call("set_airborne", airborne, velocity.y <= -0.05 and not auto_drop_active)

	var actual_speed := Vector2(velocity.x, velocity.z).length()
	_update_visual_facing(delta, actual_speed)
	var moving := actual_speed > 0.14 and not is_climbing
	var running_now := sprinting and actual_speed >= SPEED * 0.72 and not is_crouched and moving
	_update_run_timers(delta, running_now)
	_update_idle_animation(delta, moving or airborne or is_sliding or is_climbing or is_crouched)

	var locomotion_clip := _select_locomotion_clip(
		moving,
		sprinting,
		input_magnitude,
		_is_moving_up_stairs(direction)
	)
	var speed_ratio := clampf(actual_speed / (SPEED * SPRINT_SPEED_MULTIPLIER), 0.0, 1.0)
	visual.call("set_player_locomotion", locomotion_clip, speed_ratio, delta, actual_speed)
	_tick_capsule_blend(delta)
	_update_climb_prompt(direction)

func _update_visual_facing(delta: float, actual_speed: float) -> void:
	if not is_instance_valid(visual):
		return
	var face_velocity := Vector3(velocity.x, 0.0, velocity.z)
	if is_sliding and slide_direction.length() > 0.05:
		face_velocity = slide_direction * maxf(actual_speed, 0.2)
	if bool(visual.get("throw_aim_active")):
		return
	if actual_speed > 0.12 or is_sliding:
		visual.call("face_horizontal_velocity", face_velocity, delta)

func _get_camera_relative_direction(input_dir: Vector2) -> Vector3:
	var forward := -camera_yaw_pivot.global_basis.z
	var right := camera_yaw_pivot.global_basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	return (right * input_dir.x + forward * -input_dir.y).limit_length(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if health <= 0:
		return

	if event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			_apply_camera_drag(event.relative, MOUSE_SENSITIVITY * _get_camera_sensitivity_multiplier())

	elif event is InputEventScreenTouch:
		var screen_width := get_viewport().get_visible_rect().size.x
		if event.pressed:
			if event.position.x >= screen_width * 0.48 and camera_touch_id == -1:
				camera_touch_id = event.index
		elif event.index == camera_touch_id:
			camera_touch_id = -1

	elif event is InputEventScreenDrag:
		if event.index == camera_touch_id:
			_apply_camera_drag(event.relative, TOUCH_SENSITIVITY * _get_camera_sensitivity_multiplier())

	elif event.is_action_pressed("throw_snowball"):
		throw_snowball()


func _get_camera_sensitivity_multiplier() -> float:
	var hud = get_tree().get_first_node_in_group("hud")
	if hud:
		return hud.camera_sensitivity_multiplier
	return 1.5


func _apply_camera_drag(relative: Vector2, sensitivity: float) -> void:
	# Ignore unusually large touch/mouse deltas that can cause sudden camera snaps.
	var stable_delta := relative.limit_length(MAX_CAMERA_DRAG_PIXELS)
	target_camera_yaw -= stable_delta.x * sensitivity
	target_camera_pitch -= stable_delta.y * sensitivity
	target_camera_pitch = clampf(target_camera_pitch, CAMERA_MIN_PITCH, CAMERA_MAX_PITCH)


func jump() -> void:
	# Backward-compatible one-shot entry point used by scripts outside the HUD.
	if not jump_has_started and is_on_floor():
		_start_jump()


func begin_jump_input() -> void:
	if jump_input_held:
		return
	jump_input_held = true
	jump_press_msec = Time.get_ticks_msec()
	if is_on_floor():
		_start_jump()


func end_jump_input() -> void:
	jump_input_held = false


func _start_jump() -> bool:
	if health <= 0 or not is_on_floor() or jump_has_started or is_climbing or is_sliding or bool(visual.call("is_animation_action_locked")):
		return false
	resume_crouch_after_jump = is_crouched
	if is_crouched and not _set_crouched(false):
		resume_crouch_after_jump = false
		return false
	jump_has_started = true
	auto_drop_active = false
	jump_long_triggered = false
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	jump_was_running = horizontal_speed >= SPEED * 0.62 or auto_run
	jump_direction = Vector3(velocity.x, 0.0, velocity.z).normalized()
	if jump_direction.length() < 0.05:
		jump_direction = last_move_direction
	jump_animation_name = "Jump (1)" if jump_was_running else "Jump"
	velocity.y = JUMP_VELOCITY
	_play_assigned_action(jump_animation_name, JUMP_TAKEOFF_LOCK)
	return true


func _try_long_jump() -> void:
	if not jump_has_started or not jump_was_running or jump_long_triggered or auto_drop_active:
		return
	jump_long_triggered = true
	if velocity.y > 0.0:
		velocity.y = maxf(velocity.y, JUMP_VELOCITY * 1.12)
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	horizontal = (horizontal + jump_direction * LONG_JUMP_HORIZONTAL_BOOST).limit_length(
		SPEED * SPRINT_SPEED_MULTIPLIER * 1.55
	)
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	jump_animation_name = "Running Jump"
	_play_assigned_action(jump_animation_name, JUMP_TAKEOFF_LOCK)

func take_hit(source_position: Vector3 = Vector3.ZERO) -> void:
	_apply_player_hit(source_position, false)


func take_strong_hit(source_position: Vector3 = Vector3.ZERO) -> void:
	_apply_player_hit(source_position, true)


func _apply_player_hit(source_position: Vector3, strong_hit: bool) -> void:
	if health <= 0 or damage_cooldown > 0.0:
		return
	health -= 1
	hit_count += 1
	damage_cooldown = 0.55
	idle_sequence_active = false
	get_tree().call_group("hud", "set_health", health, MAX_HEALTH)

	if (
		strong_hit
		and health > 0
		and is_on_floor()
		and Vector2(velocity.x, velocity.z).length() < 0.12
		and not is_climbing
		and not is_sliding
		and not jump_has_started
		and _hit_is_from_front(source_position)
		and not bool(visual.call("is_animation_action_locked"))
	):
		_play_assigned_action("Standard React Large From Front")

	if health <= 0:
		auto_run = false
		get_tree().call_group("hud", "set_status", "Ты выбыл! Перезапусти игру.")


func _hit_is_from_front(source_position: Vector3) -> bool:
	if source_position == Vector3.ZERO or not is_instance_valid(visual):
		return false
	var toward_source := source_position - global_position
	toward_source.y = 0.0
	if toward_source.length_squared() < 0.01:
		return false
	var facing: Vector3 = -visual.global_basis.z
	facing.y = 0.0
	return facing.normalized().dot(toward_source.normalized()) > 0.25

func set_quick_run_enabled(enabled: bool) -> void:
	quick_run_enabled = enabled
	if not enabled:
		auto_run = false
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("set_quick_run_active"):
		hud.set_quick_run_active(enabled)


func set_crouch_enabled(enabled: bool) -> void:
	if health <= 0 or is_sliding or is_climbing or jump_has_started:
		_sync_crouch_button()
		return
	if bool(visual.call("is_animation_action_locked")) and not _idle_action_can_yield():
		_sync_crouch_button()
		return
	if bool(visual.call("is_animation_action_locked")):
		visual.call("cancel_animation_action")
	_set_crouched(enabled)


func _idle_action_can_yield() -> bool:
	var state := String(visual.get("rigged_current_state"))
	return state in ["clip_happy_idle", "clip_sad_idle", "clip_breathing_idle", "clip_idle", "idle", "clip_idle_(1)", "crouch_idle"]


func _set_crouched(enabled: bool) -> bool:
	if enabled == is_crouched:
		_sync_crouch_button()
		return true
	if enabled and not is_on_floor():
		_sync_crouch_button()
		return false
	if not enabled and not _capsule_clear_at(global_position, STANDING_CAPSULE_HEIGHT):
		_sync_crouch_button()
		return false
	is_crouched = enabled
	_sync_crouch_button()
	return true


func _sync_crouch_button() -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("set_crouch_active"):
		hud.set_crouch_active(is_crouched)


func _set_capsule_height(height: float) -> void:
	if player_capsule == null or player_collision == null:
		return
	capsule_blend_height = height
	player_capsule.height = height
	player_collision.position.y = height * 0.5
	_sync_hurtbox_height(height)

func _tick_capsule_blend(delta: float) -> void:
	if is_sliding:
		return
	var target := CROUCH_CAPSULE_HEIGHT if is_crouched else STANDING_CAPSULE_HEIGHT
	if is_sliding:
		target = SLIDE_CAPSULE_HEIGHT
	var step := (STANDING_CAPSULE_HEIGHT - CROUCH_CAPSULE_HEIGHT) / CROUCH_BLEND_TIME * delta
	capsule_blend_height = move_toward(capsule_blend_height, target, step)
	if player_capsule != null:
		player_capsule.height = capsule_blend_height
		player_collision.position.y = capsule_blend_height * 0.5
	_sync_hurtbox_height(capsule_blend_height)

func _build_hurtbox() -> void:
	hurtbox = Area3D.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = HURTBOX_LAYER_BIT
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.monitorable = true
	hurtbox_capsule = CapsuleShape3D.new()
	hurtbox_capsule.radius = 0.48
	hurtbox_capsule.height = STANDING_HURTBOX_HEIGHT
	hurtbox_shape = CollisionShape3D.new()
	hurtbox_shape.shape = hurtbox_capsule
	hurtbox_shape.position.y = STANDING_HURTBOX_HEIGHT * 0.5
	hurtbox.add_child(hurtbox_shape)
	add_child(hurtbox)

func _sync_hurtbox_height(body_height: float) -> void:
	if hurtbox_capsule == null or hurtbox_shape == null:
		return
	var ratio := clampf((body_height - CROUCH_CAPSULE_HEIGHT) / (STANDING_CAPSULE_HEIGHT - CROUCH_CAPSULE_HEIGHT), 0.0, 1.0)
	var hurt_height := lerpf(CROUCH_HURTBOX_HEIGHT, STANDING_HURTBOX_HEIGHT, ratio)
	hurtbox_capsule.height = hurt_height
	hurtbox_shape.position.y = hurt_height * 0.5

func get_hurtbox_rid() -> RID:
	if hurtbox != null:
		return hurtbox.get_rid()
	return RID()


func _capsule_clear_at(feet_position: Vector3, height: float) -> bool:
	if standing_probe_capsule == null or not is_inside_tree():
		return true
	standing_probe_capsule.height = height
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = standing_probe_capsule
	query.transform = Transform3D(Basis.IDENTITY, feet_position + Vector3.UP * (height * 0.5 + 0.025))
	query.collision_mask = collision_mask
	query.exclude = [get_rid()]
	query.margin = 0.01
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func request_slide() -> void:
	if (
		health <= 0
		or not is_on_floor()
		or is_sliding
		or is_climbing
		or is_crouched
		or jump_has_started
		or Vector2(velocity.x, velocity.z).length() < SPEED * 0.72
		or bool(visual.call("is_animation_action_locked"))
	):
		return
	slide_direction = Vector3(velocity.x, 0.0, velocity.z).normalized()
	if slide_direction.length() < 0.05:
		slide_direction = last_move_direction
	is_sliding = true
	slide_elapsed = 0.0
	_set_capsule_height(SLIDE_CAPSULE_HEIGHT)
	_play_assigned_action("Running Slide", SLIDE_DURATION)


func _tick_slide(delta: float) -> void:
	slide_elapsed += delta
	var progress := clampf(slide_elapsed / SLIDE_DURATION, 0.0, 1.0)
	var slide_speed := lerpf(SLIDE_SPEED, SPEED * 0.65, progress)
	velocity.x = slide_direction.x * slide_speed
	velocity.z = slide_direction.z * slide_speed
	if slide_elapsed >= SLIDE_DURATION - SLIDE_EXIT_BLEND and is_instance_valid(visual):
		visual.call("begin_slide_exit")
	if (is_on_wall() and get_slide_collision_count() > 0) or slide_elapsed >= SLIDE_DURATION or not is_on_floor():
		_finish_slide()


func _finish_slide() -> void:
	is_sliding = false
	slide_elapsed = 0.0
	if is_instance_valid(visual):
		visual.call("begin_slide_exit")
	var desired_height := CROUCH_CAPSULE_HEIGHT if is_crouched else STANDING_CAPSULE_HEIGHT
	if not _capsule_clear_at(global_position, desired_height):
		is_crouched = true
		desired_height = CROUCH_CAPSULE_HEIGHT
		_sync_crouch_button()
	_set_capsule_height(desired_height)


func _update_climb_prompt(direction: Vector3) -> void:
	climb_candidate.clear()
	var facing := direction.normalized() if direction.length() > 0.05 else last_move_direction
	if (
		health > 0
		and is_on_floor()
		and not is_climbing
		and not is_sliding
		and not jump_has_started
		and not bool(visual.call("is_animation_action_locked"))
		and facing.length() > 0.05
	):
		climb_candidate = _find_climb_candidate(facing)
	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.has_method("set_climb_available"):
		hud.set_climb_available(not climb_candidate.is_empty())


func _find_climb_candidate(direction: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var obstacle_hit: Dictionary = {}
	for probe_height in [0.92, 0.38]:
		var probe: Vector3 = global_position + Vector3.UP * float(probe_height)
		var obstacle_query := PhysicsRayQueryParameters3D.create(probe, probe + direction * 1.15)
		obstacle_query.exclude = [get_rid()]
		obstacle_hit = space.intersect_ray(obstacle_query)
		if not obstacle_hit.is_empty():
			break
	if obstacle_hit.is_empty():
		return {}
	var collider: Object = obstacle_hit.get("collider")
	if collider == null:
		return {}
	var hit_position: Vector3 = obstacle_hit.get("position", global_position)
	var obstacle_depth := _estimate_obstacle_depth(collider, direction)
	var top_probe := hit_position + direction * 0.05 + Vector3.UP * 2.0
	var top_query := PhysicsRayQueryParameters3D.create(top_probe, top_probe + Vector3.DOWN * 2.8)
	top_query.exclude = [get_rid()]
	var top_hit: Dictionary = space.intersect_ray(top_query)
	if top_hit.is_empty():
		return {}
	var top_position: Vector3 = top_hit.get("position", global_position)
	var height: float = top_position.y - global_position.y
	if height < 0.45 or height > 1.6 or obstacle_depth > 2.2:
		return {}
	var landing_probe := hit_position + direction * (obstacle_depth + 0.52) + Vector3.UP * 2.0
	var landing_query := PhysicsRayQueryParameters3D.create(
		landing_probe,
		landing_probe + Vector3.DOWN * (height + 3.0)
	)
	landing_query.exclude = [get_rid()]
	var landing_hit: Dictionary = space.intersect_ray(landing_query)
	if landing_hit.is_empty() or Vector3(landing_hit.normal).y < 0.7:
		return {}
	var landing_position: Vector3 = landing_hit.get("position", global_position)
	var landing: Vector3 = landing_position + direction * 0.22
	if not _capsule_clear_at(landing, STANDING_CAPSULE_HEIGHT):
		return {}
	return {"target": landing, "height": height}


func _estimate_obstacle_depth(collider: Object, direction: Vector3) -> float:
	if collider is Node:
		var collider_node := collider as Node
		for child in collider_node.get_children():
			if child is CollisionShape3D:
				var shape_node := child as CollisionShape3D
				if shape_node.shape is BoxShape3D:
					var box := shape_node.shape as BoxShape3D
					var local_direction: Vector3 = shape_node.global_basis.inverse() * direction
					return absf(local_direction.x) * box.size.x + absf(local_direction.z) * box.size.z
	return 0.7


func try_climb() -> void:
	if climb_candidate.is_empty() or is_climbing or is_sliding or jump_has_started or not is_on_floor() or bool(visual.call("is_animation_action_locked")):
		return
	resume_crouch_after_climb = is_crouched
	if is_crouched and not _set_crouched(false):
		resume_crouch_after_climb = false
		return
	climb_target = Vector3(climb_candidate.get("target", global_position))
	climb_height = float(climb_candidate.get("height", 0.0))
	if not _capsule_clear_at(climb_target, STANDING_CAPSULE_HEIGHT):
		if resume_crouch_after_climb:
			_set_crouched(true)
		resume_crouch_after_climb = false
		climb_candidate.clear()
		return
	climb_start = global_position
	var clip_duration := clampf(float(visual.call("get_assigned_clip_duration", "Climbing")), 0.6, 3.5)
	var height_ratio := clampf(climb_height / 1.3, 0.62, 1.0)
	climb_duration = clip_duration * height_ratio
	climb_elapsed = 0.0
	is_climbing = true
	auto_run = false
	velocity = Vector3.ZERO
	if visual.has_method("begin_climb_playback"):
		visual.call("begin_climb_playback", climb_height, climb_duration)
	else:
		_play_assigned_action("Climbing", climb_duration)
	climb_candidate.clear()


func _tick_climb(delta: float) -> void:
	climb_elapsed += delta
	var progress := clampf(climb_elapsed / climb_duration, 0.0, 1.0)
	if visual.has_method("set_climb_progress"):
		visual.call("set_climb_progress", progress)
	var desired := climb_start.lerp(climb_target, progress)
	var scaled_rise := 0.0
	if visual.has_method("get_climb_scaled_rise"):
		scaled_rise = float(visual.call("get_climb_scaled_rise", progress))
	else:
		scaled_rise = sin(progress * PI) * (climb_height + 0.12)
	desired.y = climb_start.y + scaled_rise
	# Raise first so the capsule clears the obstacle before moving across it.
	move_and_collide(Vector3(0.0, desired.y - global_position.y, 0.0))
	move_and_collide(Vector3(desired.x - global_position.x, 0.0, desired.z - global_position.z))
	if progress >= 1.0:
		if _capsule_clear_at(climb_target, STANDING_CAPSULE_HEIGHT) and global_position.distance_to(climb_target) <= 0.12:
			global_position = climb_target
		_finish_climb()


func _finish_climb() -> void:
	is_climbing = false
	climb_elapsed = 0.0
	velocity = Vector3.ZERO
	climb_candidate.clear()
	if is_instance_valid(visual) and visual.has_method("end_climb_playback"):
		visual.call("end_climb_playback")
	if resume_crouch_after_climb:
		_set_crouched(true)
	resume_crouch_after_climb = false


func _ground_ahead(direction: Vector3) -> Dictionary:
	var origin := global_position + direction.normalized() * 1.0 + Vector3.UP * 1.5
	var query := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * 8.0)
	query.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or Vector3(hit.normal).y < 0.7:
		return {}
	var ground_position: Vector3 = hit.get("position", global_position)
	return {"height": maxf(0.0, global_position.y - ground_position.y), "position": ground_position}


func _try_automatic_drop(direction: Vector3) -> void:
	if auto_drop_active or is_climbing or is_sliding or bool(visual.call("is_animation_action_locked")):
		return
	var ground := _ground_ahead(direction)
	if ground.is_empty():
		return
	var drop_height: float = float(ground.get("height", 0.0))
	if drop_height < 0.35 or drop_height > MAX_SAFE_AUTO_DROP:
		return
	if is_crouched:
		if not _set_crouched(false):
			return
		resume_crouch_after_jump = true
	jump_has_started = true
	auto_drop_active = true
	jump_long_triggered = false
	jump_was_running = Vector2(velocity.x, velocity.z).length() >= SPEED * 0.62
	jump_direction = direction
	jump_animation_name = "Jumping Down" if drop_height <= LOW_DROP_HEIGHT else "Jumping Down (1)"
	velocity.y = 0.0
	_play_assigned_action(jump_animation_name)

func _is_auto_run_path_safe(direction: Vector3) -> bool:
	if direction.length() < 0.05:
		return false
	var origin := global_position + Vector3.UP * 0.92
	var obstacle_query := PhysicsRayQueryParameters3D.create(
		origin,
		origin + direction.normalized() * 1.25
	)
	obstacle_query.exclude = [get_rid()]
	if not get_world_3d().direct_space_state.intersect_ray(obstacle_query).is_empty():
		return false
	var ground := _ground_ahead(direction)
	return not ground.is_empty() and float(ground.get("height", MAX_SAFE_AUTO_DROP + 1.0)) <= MAX_SAFE_AUTO_DROP


func _is_moving_up_stairs(direction: Vector3) -> bool:
	if not is_on_floor() or direction.length() < 0.05 or is_crouched:
		return false
	if Vector2(velocity.x, velocity.z).length() < 0.2:
		return false
	var floor_normal: Vector3 = get_floor_normal()
	var floor_angle: float = floor_normal.angle_to(Vector3.UP)
	if floor_angle > deg_to_rad(2.0) and floor_angle < floor_max_angle:
		var slope_direction := Vector3(floor_normal.x, 0.0, floor_normal.z)
		return (
			slope_direction.dot(direction.normalized()) < -0.1
			and velocity.dot(direction) > 0.2
		)

	var space := get_world_3d().direct_space_state
	var previous_height := global_position.y - 0.05
	var rise_count := 0
	var total_rise := 0.0
	for distance in [0.35, 0.70, 1.05]:
		var origin: Vector3 = global_position + direction.normalized() * distance + Vector3.UP * 1.7
		var query := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * 3.4)
		query.exclude = [get_rid()]
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty() or Vector3(hit.get("normal", Vector3.UP)).y < 0.7:
			return false
		var hit_position: Vector3 = hit.get("position", global_position)
		var floor_height: float = hit_position.y
		var rise := floor_height - previous_height
		if rise < -0.06 or rise > 0.40:
			return false
		if rise > 0.025:
			rise_count += 1
			total_rise += rise
		previous_height = floor_height
	return rise_count >= 2 and total_rise >= 0.15

func _select_locomotion_clip(moving: bool, sprinting: bool, input_magnitude: float, on_stairs: bool) -> String:
	if is_climbing:
		return "Climbing"
	if is_sliding:
		return "Running Slide"
	if not is_on_floor():
		if auto_drop_active:
			return jump_animation_name
		if jump_has_started and velocity.y > 0.12:
			return jump_animation_name
		if velocity.y <= 0.12:
			return "Falling"
	if is_crouched:
		if not moving:
			return "Crouch Idle"
		if moving and sprinting:
			return "Running Arc"
		return "Sneak Walk"
	if on_stairs:
		return "Running Up Stairs"
	if not moving:
		return idle_default_clip
	if sprinting:
		return "Run"
	if input_magnitude <= JOYSTICK_WALK_LIMIT:
		return "Walking"
	return "Slow Run"


func _play_assigned_action(clip_name: String, lock_seconds: float = -1.0) -> bool:
	if not is_instance_valid(visual):
		return false
	if lock_seconds < 0.0:
		lock_seconds = float(visual.call("get_assigned_clip_duration", clip_name))
	return bool(visual.call("play_assigned_clip", clip_name, lock_seconds))


func _update_run_timers(delta: float, running_now: bool) -> void:
	if running_now:
		run_duration += delta
		if run_duration >= 30.0:
			breathing_pending = true
		run_just_stopped = false
	elif run_duration < 30.0:
		run_duration = 0.0
		breathing_pending = false
	if was_running and not running_now:
		run_just_stopped = true
	was_running = running_now


func _update_idle_animation(delta: float, busy: bool) -> void:
	if busy:
		idle_sequence_active = false
		idle_elapsed = 0.0
		idle_default_clip = "Idle (1)"
		return
	if not idle_sequence_active:
		idle_sequence_active = true
		idle_elapsed = 0.0
		idle_happy_delay = randf_range(3.0, 7.0)
		idle_long_delay = randf_range(5.0, 8.0)
		idle_sad_delay = randf_range(3.0, 5.0)
		idle_happy_played = false
		idle_sad_played = false
		idle_breathing_played = false
		idle_long_played = false
		idle_default_clip = "Idle (1)"
	idle_elapsed += delta
	if bool(visual.call("is_animation_action_locked")):
		return
	if health < MAX_HEALTH and hit_count >= 3 and not idle_sad_played and idle_elapsed >= idle_sad_delay:
		idle_sad_played = _play_assigned_action("Sad Idle")
		if idle_sad_played:
			idle_default_clip = "Idle"
			return
	if breathing_pending and not idle_breathing_played and idle_elapsed >= 10.0:
		idle_breathing_played = _play_assigned_action("Breathing Idle")
		if idle_breathing_played:
			idle_default_clip = "Idle"
			breathing_pending = false
			run_duration = 0.0
			return
	if health == MAX_HEALTH and not idle_happy_played and idle_elapsed >= idle_happy_delay:
		idle_happy_played = _play_assigned_action("Happy Idle")
		if idle_happy_played:
			idle_default_clip = "Idle"
			return
	if not idle_long_played and idle_elapsed >= idle_long_delay and (health < MAX_HEALTH or idle_happy_played):
		idle_long_played = _play_assigned_action("Idle")
		idle_default_clip = "Idle"


func _on_landed() -> void:
	if not jump_has_started:
		return
	jump_has_started = false
	auto_drop_active = false
	jump_long_triggered = false
	velocity.y = 0.0
	apply_floor_snap()
	if resume_crouch_after_jump:
		_set_crouched(true)
	resume_crouch_after_jump = false




func throw_snowball() -> void:
	if health <= 0 or throw_timer > 0.0 or snowballs <= 0:
		return

	throw_timer = THROW_COOLDOWN
	snowballs -= 1
	_play_throw_animation()
	if visual != null and visual.has_method("begin_throw_aim"):
		var aim_point := _get_throw_aim_point()
		visual.call("begin_throw_aim", aim_point - global_position)
	var hud = get_tree().get_first_node_in_group("hud")
	if hud:
		hud.set_ammo(snowballs)
	if visual != null and visual.has_method("get_right_hand_global_position") and visual.get("rigged_model") != null:
		throw_release_pending = true
		throw_release_elapsed = 0.0
	else:
		_release_snowball()

	await get_tree().create_timer(1.4).timeout
	if is_instance_valid(self):
		snowballs = mini(snowballs + 1, 8)
		if is_instance_valid(hud):
			hud.set_ammo(snowballs)

func _tick_throw_release(delta: float) -> void:
	if not throw_release_pending:
		return
	throw_release_elapsed += delta
	var released := throw_release_elapsed >= 0.28
	if visual != null and visual.has_method("is_throw_release_ready"):
		released = bool(visual.call("is_throw_release_ready"))
		if not released and throw_release_elapsed >= 0.85:
			released = true
	elif throw_release_elapsed >= 0.28:
		released = true
	if released:
		throw_release_pending = false
		_release_snowball()

func _get_throw_aim_point() -> Vector3:
	var hud = get_tree().get_first_node_in_group("hud")
	var aim_screen_position := get_viewport().get_visible_rect().size * 0.5
	if hud:
		aim_screen_position = hud.get_aim_position()
	var ray_origin := camera.project_ray_origin(aim_screen_position)
	var ray_direction := camera.project_ray_normal(aim_screen_position)
	var ray_query := PhysicsRayQueryParameters3D.create(
		ray_origin,
		ray_origin + ray_direction * AIM_DISTANCE
	)
	ray_query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(ray_query)
	return hit.get("position", ray_origin + ray_direction * AIM_DISTANCE)

func _get_throw_spawn_position(aim_point: Vector3) -> Vector3:
	var fallback := global_position + Vector3.UP * 1.45
	var hand := Vector3.INF
	if visual != null and visual.has_method("get_right_hand_global_position"):
		hand = visual.call("get_right_hand_global_position")
	var spawn_position := fallback if hand == Vector3.INF else hand
	var direction := (aim_point - spawn_position).normalized()
	if direction.length() < 0.05:
		direction = -global_basis.z
	return spawn_position + direction * 0.05

func _release_snowball() -> void:
	var ball = SnowballScript.new()
	ball.owner_player = self
	get_tree().current_scene.add_child(ball)
	var aim_point := _get_throw_aim_point()
	if visual != null and visual.has_method("_apply_throw_aim_modifier"):
		visual.call("_apply_throw_aim_modifier")
	var spawn_position := _get_throw_spawn_position(aim_point)
	var launch_velocity: Vector3 = SnowballScript.ballistic_velocity(spawn_position, aim_point, SNOWBALL_SPEED)
	ball.global_position = spawn_position
	ball.previous_position = spawn_position
	ball.start_position = spawn_position
	ball.release_hand_position = spawn_position
	if visual != null and visual.has_method("get_right_hand_global_position"):
		var hand: Vector3 = visual.call("get_right_hand_global_position")
		if hand != Vector3.INF:
			ball.release_hand_position = hand
	ball.velocity = launch_velocity


func _play_throw_animation() -> void:
	if not is_instance_valid(visual):
		return
	if throw_tween != null and throw_tween.is_running():
		throw_tween.kill()

	visual.call("play_throw")
	visual.scale = Vector3.ONE
	visual.rotation.x = 0.0
	throw_tween = create_tween()
	throw_tween.tween_property(visual, "scale", Vector3(0.96, 1.05, 0.96), 0.07)
	throw_tween.parallel().tween_property(visual, "rotation:x", -0.08, 0.07)
	throw_tween.tween_property(visual, "scale", Vector3.ONE, 0.12)
	throw_tween.parallel().tween_property(visual, "rotation:x", 0.0, 0.12)
