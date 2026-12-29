extends CharacterBody3D

const SnowballScript = preload("res://scripts/snowball.gd")
const CharacterVisualScript = preload("res://scripts/character_visual.gd")

const SPEED := 6.0
const THROW_COOLDOWN := 0.65
const ACCELERATION := 14.0
const DECELERATION := 18.0
const MOUSE_SENSITIVITY := 0.0025
const TOUCH_SENSITIVITY := 0.0015
const SNOWBALL_SPEED := 15.5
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
const JOYSTICK_WALK_LIMIT := 0.42
const JOYSTICK_RUN_THRESHOLD := 0.82
const SPRINT_SPEED_MULTIPLIER := 1.34
const STANDING_CAPSULE_HEIGHT := 2.1
const HURTBOX_LAYER_BIT := 2
const STANDING_HURTBOX_HEIGHT := 2.15
const MAX_SAFE_AUTO_DROP := 3.5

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
var quick_run_enabled := false
var auto_run := false
var auto_run_direction := Vector3.ZERO
var last_move_direction := Vector3.FORWARD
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
	var follow_weight := 1.0 - exp(-CAMERA_FOLLOW_SMOOTHING * delta)
	var rotation_weight := 1.0 - exp(-CAMERA_ROTATION_SMOOTHING * delta)
	camera_yaw_pivot.global_position = camera_yaw_pivot.global_position.lerp(global_position, follow_weight)
	camera_yaw_pivot.rotation.y = lerp_angle(camera_yaw_pivot.rotation.y, target_camera_yaw, rotation_weight)
	camera_pivot.rotation.x = lerp_angle(camera_pivot.rotation.x, target_camera_pitch, rotation_weight)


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
			auto_run = false
		elif hud and input_dir.length() <= 0.05:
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

	if not is_on_floor():
		velocity.y -= gravity * delta

	var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var target_speed := SPEED * input_magnitude
	if sprinting:
		target_speed *= SPRINT_SPEED_MULTIPLIER
	var target_velocity := direction.normalized() * target_speed if direction.length() > 0.05 else Vector3.ZERO
	var rate := ACCELERATION if direction.length() > 0.05 else DECELERATION
	horizontal_velocity = horizontal_velocity.move_toward(target_velocity, rate * delta)
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z
	move_and_slide()
	if auto_run and is_on_wall():
		auto_run = false

	var airborne := not is_on_floor()
	if was_airborne and is_on_floor():
		velocity.y = 0.0
	was_airborne = airborne
	visual.call("set_airborne", airborne, velocity.y <= -0.05)

	var actual_speed := Vector2(velocity.x, velocity.z).length()
	_update_visual_facing(delta, actual_speed)
	var moving := actual_speed > 0.14
	var running_now := sprinting and actual_speed >= SPEED * 0.72 and moving
	_update_run_timers(delta, running_now)
	_update_idle_animation(delta, moving or airborne)

	var locomotion_clip := _select_locomotion_clip(moving, sprinting, input_magnitude, _is_moving_up_stairs(direction))
	var speed_ratio := clampf(actual_speed / (SPEED * SPRINT_SPEED_MULTIPLIER), 0.0, 1.0)
	visual.call("set_player_locomotion", locomotion_clip, speed_ratio, delta, actual_speed)


func _update_visual_facing(delta: float, actual_speed: float) -> void:
	if not is_instance_valid(visual):
		return
	if bool(visual.get("throw_aim_active")):
		return
	if actual_speed > 0.12:
		visual.call("face_horizontal_velocity", Vector3(velocity.x, 0.0, velocity.z), delta)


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
	var stable_delta := relative.limit_length(MAX_CAMERA_DRAG_PIXELS)
	target_camera_yaw -= stable_delta.x * sensitivity
	target_camera_pitch -= stable_delta.y * sensitivity
	target_camera_pitch = clampf(target_camera_pitch, CAMERA_MIN_PITCH, CAMERA_MAX_PITCH)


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


func _build_hurtbox() -> void:
	hurtbox = Area3D.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = HURTBOX_LAYER_BIT
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.monitorable = true
	hurtbox_capsule = CapsuleShape3D.new()
	hurtbox_capsule.radius = 0.52
	hurtbox_capsule.height = STANDING_HURTBOX_HEIGHT
	hurtbox_shape = CollisionShape3D.new()
	hurtbox_shape.shape = hurtbox_capsule
	hurtbox_shape.position.y = STANDING_HURTBOX_HEIGHT * 0.5
	hurtbox.add_child(hurtbox_shape)
	add_child(hurtbox)


func get_hurtbox_rid() -> RID:
	if hurtbox != null:
		return hurtbox.get_rid()
	return RID()


func _ground_ahead(direction: Vector3) -> Dictionary:
	var origin := global_position + direction.normalized() * 1.0 + Vector3.UP * 1.5
	var query := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * 8.0)
	query.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or Vector3(hit.normal).y < 0.7:
		return {}
	var ground_position: Vector3 = hit.get("position", global_position)
	return {"height": maxf(0.0, global_position.y - ground_position.y), "position": ground_position}


func _is_auto_run_path_safe(direction: Vector3) -> bool:
	if direction.length() < 0.05:
		return false
	var origin := global_position + Vector3.UP * 0.92
	var obstacle_query := PhysicsRayQueryParameters3D.create(origin, origin + direction.normalized() * 1.25)
	obstacle_query.exclude = [get_rid()]
	if not get_world_3d().direct_space_state.intersect_ray(obstacle_query).is_empty():
		return false
	var ground := _ground_ahead(direction)
	return not ground.is_empty() and float(ground.get("height", MAX_SAFE_AUTO_DROP + 1.0)) <= MAX_SAFE_AUTO_DROP


func _is_moving_up_stairs(direction: Vector3) -> bool:
	if not is_on_floor() or direction.length() < 0.05:
		return false
	if Vector2(velocity.x, velocity.z).length() < 0.2:
		return false
	var floor_normal: Vector3 = get_floor_normal()
	var floor_angle: float = floor_normal.angle_to(Vector3.UP)
	if floor_angle > deg_to_rad(2.0) and floor_angle < floor_max_angle:
		var slope_direction := Vector3(floor_normal.x, 0.0, floor_normal.z)
		return slope_direction.dot(direction.normalized()) < -0.1 and velocity.dot(direction) > 0.2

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
	if not is_on_floor():
		return "Falling" if velocity.y <= 0.12 else idle_default_clip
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
	var released := false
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
	var ray_query := PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_direction * AIM_DISTANCE)
	ray_query.exclude = [get_rid()]
	if hurtbox != null:
		ray_query.exclude.append(hurtbox.get_rid())
	var hit := get_world_3d().direct_space_state.intersect_ray(ray_query)
	return hit.get("position", ray_origin + ray_direction * AIM_DISTANCE)


func _get_throw_spawn_position(aim_point: Vector3) -> Vector3:
	var fallback := global_position + Vector3.UP * 1.42
	if is_instance_valid(visual):
		var facing: Vector3 = -visual.global_basis.z
		facing.y = 0.0
		if facing.length() > 0.05:
			fallback += facing.normalized() * 0.28
	var hand := Vector3.INF
	if visual != null and visual.has_method("get_right_hand_global_position"):
		hand = visual.call("get_right_hand_global_position")
	var spawn_position := fallback
	if hand != Vector3.INF:
		var height := hand.y - global_position.y
		var reach := Vector2(hand.x - global_position.x, hand.z - global_position.z).length()
		if height >= 0.95 and height <= 1.95 and reach <= 1.35:
			spawn_position = hand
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
