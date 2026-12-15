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
const CHARACTER_TURN_SMOOTHING := 11.0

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


func _ready() -> void:
	_build_character()
	add_to_group("player")
	get_tree().call_group("hud", "set_health", health, MAX_HEALTH)


func _build_character() -> void:
	visual = CharacterVisualScript.new()
	visual.name = "CharacterVisual"
	visual.call("configure", Color(0.16, 0.43, 0.62), Color(0.12, 0.17, 0.22), "player")
	add_child(visual)

	var shape := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.42
	capsule_shape.height = 2.1
	shape.shape = capsule_shape
	shape.position.y = 1.05
	add_child(shape)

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

	if health <= 0:
		velocity.x = move_toward(velocity.x, 0.0, DECELERATION * delta)
		velocity.z = move_toward(velocity.z, 0.0, DECELERATION * delta)
		move_and_slide()
		visual.call("set_airborne", not is_on_floor())
		visual.call("set_locomotion", 0.0, delta)
		return

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		jump()

	var input_dir := Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_back"
	)

	var hud = get_tree().get_first_node_in_group("hud")
	if hud and hud.move_vector.length() > 0.12:
		input_dir = hud.move_vector

	var forward := -camera_yaw_pivot.global_basis.z
	var right := camera_yaw_pivot.global_basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()

	var direction := right * input_dir.x + forward * -input_dir.y
	direction = direction.limit_length(1.0)

	var horizontal_velocity := Vector3(velocity.x, 0.0, velocity.z)
	var target_velocity := direction * SPEED
	var rate := ACCELERATION if direction.length() > 0.05 else DECELERATION
	horizontal_velocity = horizontal_velocity.move_toward(
		target_velocity if direction.length() > 0.05 else Vector3.ZERO,
		rate * delta
	)
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z

	if direction.length() > 0.05:
		var desired_visual_yaw := atan2(-direction.x, -direction.z)
		var turn_weight := 1.0 - exp(-CHARACTER_TURN_SMOOTHING * delta)
		visual.rotation.y = lerp_angle(visual.rotation.y, desired_visual_yaw, turn_weight)

	move_and_slide()
	visual.call("set_airborne", not is_on_floor())
	visual.call("set_locomotion", Vector2(velocity.x, velocity.z).length() / SPEED, delta)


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
	if hud and "camera_sensitivity_multiplier" in hud:
		return hud.camera_sensitivity_multiplier
	return 1.5


func _apply_camera_drag(relative: Vector2, sensitivity: float) -> void:
	# Ignore unusually large touch/mouse deltas that can cause sudden camera snaps.
	var stable_delta := relative.limit_length(MAX_CAMERA_DRAG_PIXELS)
	target_camera_yaw -= stable_delta.x * sensitivity
	target_camera_pitch -= stable_delta.y * sensitivity
	target_camera_pitch = clampf(target_camera_pitch, CAMERA_MIN_PITCH, CAMERA_MAX_PITCH)


func jump() -> void:
	if health > 0 and is_on_floor():
		velocity.y = JUMP_VELOCITY


func take_hit(_source_position: Vector3 = Vector3.ZERO) -> void:
	if health <= 0 or damage_cooldown > 0.0:
		return

	health -= 1
	damage_cooldown = 0.55
	get_tree().call_group("hud", "set_health", health, MAX_HEALTH)

	if health <= 0:
		get_tree().call_group("hud", "set_status", "Ты выбыл! Перезапусти игру.")


func throw_snowball() -> void:
	if health <= 0 or throw_timer > 0.0 or snowballs <= 0:
		return

	throw_timer = THROW_COOLDOWN
	snowballs -= 1
	_play_throw_animation()

	var ball = SnowballScript.new()
	ball.owner_player = self
	get_tree().current_scene.add_child(ball)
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
	var aim_point: Vector3 = hit.get("position", ray_origin + ray_direction * AIM_DISTANCE)
	var spawn_position := global_position + Vector3.UP * 1.45 + ray_direction * 0.85
	var displacement := aim_point - spawn_position
	var flight_time := maxf(displacement.length() / SNOWBALL_SPEED, 0.08)
	var gravity_vector := Vector3.DOWN * 9.8
	var launch_velocity := displacement / flight_time - 0.5 * gravity_vector * flight_time
	ball.global_position = spawn_position
	ball.previous_position = spawn_position
	ball.velocity = launch_velocity

	if hud:
		hud.set_ammo(snowballs)

	await get_tree().create_timer(1.4).timeout
	if is_instance_valid(self):
		snowballs = mini(snowballs + 1, 8)
		if is_instance_valid(hud):
			hud.set_ammo(snowballs)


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
