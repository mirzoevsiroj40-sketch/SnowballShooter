extends CharacterBody3D

const SnowballScript = preload("res://scripts/snowball.gd")
const CombatFx = preload("res://scripts/combat_fx.gd")
const CharacterVisualScript = preload("res://scripts/character_visual.gd")
const MatchRules = preload("res://scripts/match_rules.gd")
const FighterCommand = preload("res://scripts/fighter_command.gd")

const SPEED := 6.0
const THROW_COOLDOWN := MatchRules.THROW_COOLDOWN
const ACCELERATION := 18.0
const DECELERATION := 22.0
const MOUSE_SENSITIVITY := 0.0025
const TOUCH_SENSITIVITY := 0.0015
const SNOWBALL_SPEED := 26.0
const AIM_DISTANCE := 80.0
const CAMERA_FOLLOW_SMOOTHING := 8.0
const CAMERA_ROTATION_SMOOTHING := 10.0
const CAMERA_SHOULDER_OFFSET := Vector3(0.90, 1.48, 0.0)
const CAMERA_DISTANCE := 2.52
const CAMERA_FOV := 70.0
const CAMERA_COLLISION_RADIUS := 0.2
const CAMERA_MIN_PITCH := -0.65
const CAMERA_MAX_PITCH := 0.35
const MAX_CAMERA_DRAG_PIXELS := 60.0
const AIM_ASSIST_SCREEN_RADIUS := 78.0
const AIM_ASSIST_STRENGTH := 0.38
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
var online_visual_throw := false
var pending_online_throw := false
var health := 1
var knocked_out := false
var invulnerable := false
var team_id := MatchRules.TEAM_BLUE
var spawn_position := Vector3(0, 1.2, 7)
var target_camera_yaw := 0.0
var target_camera_pitch := 0.0
var damage_cooldown := 0.0
var respawn_timer := 0.0
var invuln_timer := 0.0
var ko_elapsed := 0.0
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
var rounds_mode := false
var buy_frozen := false
var gear_speed := 1.0
var gear_cooldown := 1.0
var slow_timer := 0.0
var armor_hits := 0
var spawn_limit_z := 0.0
var hurtbox_shape: CollisionShape3D
var hurtbox_capsule: CapsuleShape3D


func _exit_tree() -> void:
	if is_instance_valid(camera_yaw_pivot):
		camera_yaw_pivot.queue_free()
		camera_yaw_pivot = null


func _ready() -> void:
	_build_character()
	add_to_group("player")
	add_to_group("combatant")
	if spawn_position == Vector3.ZERO:
		spawn_position = global_position
	if visual != null and visual.has_method("set_team_marker"):
		visual.call("set_team_marker", team_id)
	if visual != null and visual.has_method("apply_team_look"):
		visual.call("apply_team_look", team_id)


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
	spring.margin = 0.28
	spring.collision_mask = 1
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


var camera_trauma := 0.0
var camera_shake_time := 0.0
var fov_tween: Tween


func _process(delta: float) -> void:
	if not is_instance_valid(camera_pivot) or not is_instance_valid(camera_yaw_pivot):
		return
	var follow_weight := 1.0 - exp(-CAMERA_FOLLOW_SMOOTHING * delta)
	var rotation_weight := 1.0 - exp(-CAMERA_ROTATION_SMOOTHING * delta)
	camera_yaw_pivot.global_position = camera_yaw_pivot.global_position.lerp(global_position, follow_weight)
	camera_yaw_pivot.rotation.y = lerp_angle(camera_yaw_pivot.rotation.y, target_camera_yaw, rotation_weight)
	camera_pivot.rotation.x = lerp_angle(camera_pivot.rotation.x, target_camera_pitch, rotation_weight)
	_tick_camera_shake(delta)
	_pull_camera_out_of_walls()
	_fade_camera_blockers()


func _pull_camera_out_of_walls() -> void:
	if camera == null:
		return
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * 1.35
	var to := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return
	var point: Vector3 = hit.get("position", to)
	var normal: Vector3 = hit.get("normal", Vector3.UP)
	camera.global_position = point + normal * 0.22


func _physics_process(delta: float) -> void:
	throw_timer = maxf(0.0, throw_timer - delta)
	damage_cooldown = maxf(0.0, damage_cooldown - delta)
	_tick_throw_release(delta)
	_tick_respawn(delta)
	_update_aim_assist_hud()

	if knocked_out:
		auto_run = false
		velocity.x = move_toward(velocity.x, 0.0, DECELERATION * delta)
		velocity.z = move_toward(velocity.z, 0.0, DECELERATION * delta)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		visual.call("set_airborne", not is_on_floor())
		return

	var hud = get_tree().get_first_node_in_group("hud")
	var command := read_local_command()
	var input_dir := command.move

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
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - delta)
	var target_speed := SPEED * input_magnitude * gear_speed
	if slow_timer > 0.0:
		target_speed *= 0.55
	if buy_frozen:
		target_speed = 0.0
		input_magnitude = 0.0
	if sprinting:
		target_speed *= SPRINT_SPEED_MULTIPLIER
	var target_velocity := direction.normalized() * target_speed if direction.length() > 0.05 else Vector3.ZERO
	var rate := ACCELERATION if direction.length() > 0.05 else DECELERATION
	var scene := get_tree().current_scene
	if scene != null and scene.get("current_map_id") != null:
		var MapCatalog = load("res://scripts/map_catalog.gd")
		if MapCatalog.on_ice(String(scene.get("current_map_id")), global_position):
			rate *= 0.22 if direction.length() <= 0.05 else 0.42
	horizontal_velocity = horizontal_velocity.move_toward(target_velocity, rate * delta)
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.z
	move_and_slide()
	if rounds_mode and buy_frozen:
		if team_id == MatchRules.TEAM_BLUE:
			global_position.z = maxf(global_position.z, 5.0)
		else:
			global_position.z = minf(global_position.z, -5.0)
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
	_tick_footprints(delta, actual_speed)
	_tick_snow_kicks(delta, actual_speed, running_now)


func _update_visual_facing(delta: float, actual_speed: float) -> void:
	if not is_instance_valid(visual):
		return
	if bool(visual.get("throw_aim_active")):
		return
	var local_move := Vector3.ZERO
	if camera_yaw_pivot != null:
		local_move = camera_yaw_pivot.global_basis.inverse() * Vector3(velocity.x, 0.0, velocity.z)
	var strafing := actual_speed > 0.35 and absf(local_move.x) > absf(local_move.z) * 0.85
	if strafing:
		visual.rotation.y = camera_yaw_pivot.rotation.y
		if visual.has_method("set_strafe_lean"):
			visual.call("set_strafe_lean", clampf(local_move.x / maxf(actual_speed, 0.01), -1.0, 1.0))
		visual.rotation.z = lerpf(visual.rotation.z, clampf(local_move.x / maxf(actual_speed, 0.01), -1.0, 1.0) * -0.16, 1.0 - exp(-10.0 * delta))
	elif actual_speed > 0.12:
		if visual.has_method("set_strafe_lean"):
			visual.call("set_strafe_lean", 0.0)
		visual.rotation.z = lerpf(visual.rotation.z, 0.0, 1.0 - exp(-10.0 * delta))
		visual.call("face_horizontal_velocity", Vector3(velocity.x, 0.0, velocity.z), delta)
	elif visual.has_method("set_strafe_lean"):
		visual.call("set_strafe_lean", 0.0)
		visual.rotation.z = lerpf(visual.rotation.z, 0.0, 1.0 - exp(-10.0 * delta))


func _get_camera_relative_direction(input_dir: Vector2) -> Vector3:
	var forward := -camera_yaw_pivot.global_basis.z
	var right := camera_yaw_pivot.global_basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	return (right * input_dir.x + forward * -input_dir.y).limit_length(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if knocked_out:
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


var _faded_meshes: Array[MeshInstance3D] = []


var footprint_timer := 0.0


var snow_kick_timer := 0.0


func _tick_snow_kicks(delta: float, speed: float, running_now: bool) -> void:
	snow_kick_timer = maxf(0.0, snow_kick_timer - delta)
	if not running_now or speed < 4.0 or snow_kick_timer > 0.0 or not is_on_floor():
		return
	snow_kick_timer = 0.16
	var scene := get_tree().current_scene
	if scene != null:
		CombatFx.spawn_snow_kick(scene, global_position)


func _tick_footprints(delta: float, speed: float) -> void:
	footprint_timer = maxf(0.0, footprint_timer - delta)
	if speed < 2.2 or footprint_timer > 0.0 or not is_on_floor():
		return
	footprint_timer = 0.22
	var scene := get_tree().current_scene
	if scene != null:
		CombatFx.spawn_footprint(scene, global_position)


func _fade_camera_blockers() -> void:
	for mesh in _faded_meshes:
		if is_instance_valid(mesh):
			_set_mesh_fade(mesh, 0.0)
	_faded_meshes.clear()
	if camera == null:
		return
	var space := get_world_3d().direct_space_state
	var from := camera.global_position
	var to := global_position + Vector3.UP * 1.25
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return
	var collider := hit.get("collider") as Node
	if collider == null or collider == self:
		return
	if collider.is_in_group("combatant"):
		return
	if collider.name == "SnowGround":
		return
	var blocker_size := _collider_extent(collider)
	if blocker_size > 3.2:
		# Large walls stay solid. The spring arm pulls the camera forward instead.
		return
	for node in collider.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null:
			continue
		_set_mesh_fade(mesh, 0.86)
		_faded_meshes.append(mesh)


func _collider_extent(collider: Node) -> float:
	var extent := 0.0
	for node in collider.find_children("*", "CollisionShape3D", true, false):
		var shape_node := node as CollisionShape3D
		if shape_node == null or shape_node.shape == null:
			continue
		if shape_node.shape is BoxShape3D:
			var box := shape_node.shape as BoxShape3D
			extent = maxf(extent, maxf(box.size.x, maxf(box.size.y, box.size.z)))
		elif shape_node.shape is CylinderShape3D:
			var cyl := shape_node.shape as CylinderShape3D
			extent = maxf(extent, maxf(cyl.height, cyl.radius * 2.0))
	return extent


func _set_mesh_fade(mesh: MeshInstance3D, fade: float) -> void:
	var material := mesh.material_override
	if material is ShaderMaterial:
		var faded := (material as ShaderMaterial).duplicate() as ShaderMaterial
		faded.set_shader_parameter("fade", fade)
		mesh.material_override = faded
	elif fade > 0.0:
		mesh.visible = false
	else:
		mesh.visible = true


func _punch_camera_shake(amount: float) -> void:
	camera_trauma = minf(camera_trauma + amount, 1.0)


func _tick_camera_shake(delta: float) -> void:
	if camera == null:
		return
	if camera_trauma <= 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		return
	camera_trauma = maxf(camera_trauma - 1.8 * delta, 0.0)
	camera_shake_time += delta * 28.0
	var shake := camera_trauma * camera_trauma
	camera.h_offset = sin(camera_shake_time * 1.7) * 0.08 * shake
	camera.v_offset = cos(camera_shake_time * 2.1) * 0.06 * shake


func _punch_throw_fov() -> void:
	if camera == null:
		return
	if fov_tween != null and fov_tween.is_running():
		fov_tween.kill()
	camera.fov = CAMERA_FOV
	fov_tween = create_tween()
	fov_tween.tween_property(camera, "fov", CAMERA_FOV + 4.5, 0.06)
	fov_tween.tween_property(camera, "fov", CAMERA_FOV, 0.14)


func set_spawn_position(value: Vector3) -> void:
	spawn_position = value


func get_team_id() -> int:
	return team_id


func is_knocked_out() -> bool:
	return knocked_out


func take_hit(source_position: Vector3 = Vector3.ZERO, killer: Node = null) -> void:
	_apply_player_hit(source_position, killer)


func take_strong_hit(source_position: Vector3 = Vector3.ZERO, killer: Node = null) -> void:
	_apply_player_hit(source_position, killer)


func _apply_player_hit(source_position: Vector3, killer: Node = null) -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("is_god_mode") and bool(hud.call("is_god_mode")):
		return
	if knocked_out or invulnerable or damage_cooldown > 0.0:
		return
	if armor_hits > 0:
		armor_hits -= 1
		if hud != null and hud.has_method("show_hurt_vignette"):
			hud.call("show_hurt_vignette")
		if is_instance_valid(visual) and visual.has_method("play_hit_react"):
			visual.call("play_hit_react", source_position)
		elif is_instance_valid(visual) and visual.has_method("flash_hit"):
			visual.call("flash_hit")
		return
	health = 0
	knocked_out = true
	hit_count += 1
	ko_elapsed = 0.0
	respawn_timer = MatchRules.PLAYER_RESPAWN
	idle_sequence_active = false
	auto_run = false
	throw_release_pending = false
	collision_layer = 0
	collision_mask = 0
	if hurtbox != null:
		hurtbox.collision_layer = 0
	if is_instance_valid(visual):
		if visual.has_method("note_hit_direction"):
			visual.call("note_hit_direction", source_position)
		visual.call("play_ko")
		visual.call("set_held_snowball_visible", false)
	_punch_camera_shake(0.55)
	if hud != null and hud.has_method("show_hurt_vignette"):
		hud.call("show_hurt_vignette")
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("register_knockout"):
		scene.call("register_knockout", self, killer)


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
		var planar := Vector3(velocity.x, 0.0, velocity.z)
		var lateral := 0.0
		if camera_yaw_pivot != null and planar.length() > 0.05:
			lateral = absf(planar.normalized().dot(camera_yaw_pivot.global_basis.x))
		if lateral > 0.62:
			return "Running Arc"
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
	if hit_count >= 3 and not idle_sad_played and idle_elapsed >= idle_sad_delay:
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
	if not knocked_out and not idle_happy_played and idle_elapsed >= idle_happy_delay:
		idle_happy_played = _play_assigned_action("Happy Idle")
		if idle_happy_played:
			idle_default_clip = "Idle"
			return
	if not idle_long_played and idle_elapsed >= idle_long_delay and (hit_count > 0 or idle_happy_played):
		idle_long_played = _play_assigned_action("Idle")
		idle_default_clip = "Idle"


func throw_snowball() -> void:
	if buy_frozen:
		return
	if knocked_out or throw_timer > 0.0:
		return

	throw_timer = THROW_COOLDOWN * gear_cooldown
	_play_throw_animation()
	_punch_throw_fov()
	var audio := get_tree().get_first_node_in_group("game_audio")
	if audio != null and audio.has_method("play_throw"):
		audio.call("play_throw")
	if visual != null and visual.has_method("begin_throw_aim"):
		var aim_point := _get_throw_aim_point()
		visual.call("begin_throw_aim", aim_point - global_position)
	if visual != null and visual.has_method("get_right_hand_global_position") and visual.get("rigged_model") != null:
		throw_release_pending = true
		throw_release_elapsed = 0.0
	else:
		_release_snowball()


func _tick_throw_release(delta: float) -> void:
	if not throw_release_pending:
		return
	throw_release_elapsed += delta
	var released := false
	if visual != null and visual.has_method("is_throw_release_ready"):
		released = bool(visual.call("is_throw_release_ready"))
		if not released and throw_release_elapsed >= 0.2:
			released = true
	elif throw_release_elapsed >= 0.14:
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
	var aim_point: Vector3 = hit.get("position", ray_origin + ray_direction * AIM_DISTANCE)
	return _apply_aim_assist(aim_point, ray_origin, ray_direction)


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
	pending_online_throw = true
	if online_visual_throw:
		if visual != null and visual.has_method("set_held_snowball_visible"):
			visual.call("set_held_snowball_visible", false)
		get_tree().create_timer(0.16).timeout.connect(_restore_held_snowball)
		return
	if visual != null and visual.has_method("set_held_snowball_visible"):
		visual.call("set_held_snowball_visible", false)
	var ball = _acquire_snowball()
	ball.owner_player = self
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
	if visual != null and visual.has_method("set_held_snowball_visible"):
		visual.call("set_held_snowball_visible", false)
	get_tree().create_timer(0.16).timeout.connect(_restore_held_snowball)


func _acquire_snowball() -> Area3D:
	var scene := get_tree().current_scene
	var runtime := scene.get_node_or_null("GraphicsRuntime") if scene != null else null
	if runtime != null:
		var pool := runtime.get("pool") as Node
		if pool != null and pool.has_method("acquire"):
			return pool.call("acquire", scene) as Area3D
	var ball = SnowballScript.new()
	scene.add_child(ball)
	return ball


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


func _restore_held_snowball() -> void:
	if knocked_out or not is_instance_valid(visual):
		return
	if visual.get("throw_pose_locked") == true:
		return
	if visual.has_method("set_held_snowball_visible"):
		visual.call("set_held_snowball_visible", true)


func _tick_respawn(delta: float) -> void:
	if invuln_timer > 0.0:
		invuln_timer = maxf(0.0, invuln_timer - delta)
		if invuln_timer <= 0.0:
			invulnerable = false
			if is_instance_valid(visual) and visual.has_method("set_invulnerable_blink"):
				visual.call("set_invulnerable_blink", false)
	if not knocked_out:
		return
	ko_elapsed += delta
	if is_instance_valid(visual) and visual.has_method("set_ko_progress"):
		var fade := clampf(ko_elapsed / maxf(MatchRules.KO_FADE, 0.4), 0.0, 1.0)
		visual.call("set_ko_progress", fade)
	respawn_timer = maxf(0.0, respawn_timer - delta)
	if respawn_timer <= 0.0 and not rounds_mode:
		_respawn()


func _respawn() -> void:
	knocked_out = false
	health = 1
	ko_elapsed = 0.0
	global_position = spawn_position
	velocity = Vector3.ZERO
	collision_layer = 1
	collision_mask = 1
	if hurtbox != null:
		hurtbox.collision_layer = HURTBOX_LAYER_BIT
	invulnerable = true
	invuln_timer = MatchRules.PLAYER_INVULN
	if is_instance_valid(visual):
		if visual.has_method("clear_ko"):
			visual.call("clear_ko")
		if visual.has_method("set_invulnerable_blink"):
			visual.call("set_invulnerable_blink", true)
		if visual.has_method("set_held_snowball_visible"):
			visual.call("set_held_snowball_visible", true)
		if visual.has_method("set_team_marker"):
			visual.call("set_team_marker", team_id)
		if visual.has_method("apply_team_look"):
			visual.call("apply_team_look", team_id)


func read_local_command() -> FighterCommand:
	var command := FighterCommand.new()
	var hud = get_tree().get_first_node_in_group("hud")
	command.move = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if hud and hud.active_touch != -1:
		command.move = hud.move_vector
	command.run = quick_run_enabled
	return command


func _apply_aim_assist(aim_point: Vector3, ray_origin: Vector3, ray_direction: Vector3) -> Vector3:
	var hud = get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("is_aim_assist_enabled") and not bool(hud.call("is_aim_assist_enabled")):
		return aim_point
	var target := _find_assist_target()
	if target == null:
		return aim_point
	var chest := target.global_position + Vector3.UP * 1.15
	return aim_point.lerp(chest, AIM_ASSIST_STRENGTH)


func _find_assist_target() -> Node3D:
	if camera == null:
		return null
	var screen_center := get_viewport().get_visible_rect().size * 0.5
	var best: Node3D = null
	var best_distance := AIM_ASSIST_SCREEN_RADIUS
	for node in get_tree().get_nodes_in_group("combatant"):
		if node == self or not (node is Node3D):
			continue
		if node.has_method("is_knocked_out") and bool(node.call("is_knocked_out")):
			continue
		if node.has_method("get_team_id") and int(node.call("get_team_id")) == team_id:
			continue
		var chest: Vector3 = (node as Node3D).global_position + Vector3.UP * 1.15
		if camera.is_position_behind(chest):
			continue
		var screen := camera.unproject_position(chest)
		var distance := screen.distance_to(screen_center)
		if distance < best_distance:
			best_distance = distance
			best = node as Node3D
	return best


func _update_aim_assist_hud() -> void:
	var hud = get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("set_aim_locked"):
		hud.call("set_aim_locked", _find_assist_target() != null)
	if hud != null and hud.has_method("set_throw_cooldown"):
		hud.call("set_throw_cooldown", throw_timer, THROW_COOLDOWN)
