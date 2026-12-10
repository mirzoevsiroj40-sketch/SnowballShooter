extends CharacterBody3D

signal defeated

const SnowballScript = preload("res://scripts/snowball.gd")

var max_health := 3
var move_speed := 2.5
const APPROACH_DISTANCE := 7.0
const RETREAT_DISTANCE := 4.5
const MAX_ATTACK_DISTANCE := 11.0
const THROW_SPEED := 13.0
var throw_interval := 1.8
const ACCELERATION := 8.0
const HIT_KNOCKBACK := 3.2

var target: Node3D
var health := 3
var bot_color := Color(0.92, 0.28, 0.24)
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var throw_timer := 1.0
var strafe_sign := 1.0
var strafe_timer := 0.0
var visual: MeshInstance3D
var action_tween: Tween


func _ready() -> void:
	health = max_health
	add_to_group("damageable")
	strafe_sign = -1.0 if get_instance_id() % 2 == 0 else 1.0
	throw_timer = 0.8 + float(get_instance_id() % 10) * 0.12
	_build_character()


func _build_character() -> void:
	var visual_mesh := CapsuleMesh.new()
	visual_mesh.radius = 0.42
	visual_mesh.height = 1.6

	visual = MeshInstance3D.new()
	visual.mesh = visual_mesh

	var mat := StandardMaterial3D.new()
	mat.albedo_color = bot_color
	mat.roughness = 0.8
	visual.material_override = mat
	visual.position.y = 0.8
	add_child(visual)

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 1.6
	collision.shape = shape
	collision.position.y = 0.8
	add_child(collision)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		_stop_horizontal(delta)
		_apply_gravity(delta)
		move_and_slide()
		return

	throw_timer = maxf(0.0, throw_timer - delta)
	strafe_timer += delta

	_apply_gravity(delta)

	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance < 0.01:
		move_and_slide()
		return

	var toward_target := to_target / distance
	var desired_direction := Vector3.ZERO

	if distance > APPROACH_DISTANCE:
		desired_direction = toward_target
	elif distance < RETREAT_DISTANCE:
		desired_direction = -toward_target
	else:
		# В боевой зоне бот перемещается боком, а не стоит на месте.
		desired_direction = toward_target.rotated(
			Vector3.UP,
			strafe_sign * 0.75
		) * 0.65

	desired_direction = _avoid_obstacles(desired_direction, toward_target)
	desired_direction.y = 0.0
	desired_direction = desired_direction.normalized()

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var wanted := desired_direction * move_speed
	horizontal = horizontal.move_toward(wanted, ACCELERATION * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	if distance > 0.1:
		look_at(
			Vector3(target.global_position.x, global_position.y, target.global_position.z),
			Vector3.UP
		)

	move_and_slide()

	if distance >= RETREAT_DISTANCE and distance <= MAX_ATTACK_DISTANCE:
		if _has_line_of_sight():
			_try_throw_snowball()


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta


func _stop_horizontal(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, 0.0, ACCELERATION * delta)


func _avoid_obstacles(direction: Vector3, toward_target: Vector3) -> Vector3:
	if direction.length_squared() < 0.01:
		return direction

	var space := get_world_3d().direct_space_state
	var origin := global_position + Vector3.UP * 0.8
	var ray_end := origin + direction.normalized() * 1.8
	var query := PhysicsRayQueryParameters3D.create(origin, ray_end)
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)

	if hit.is_empty():
		return direction

	var normal: Vector3 = hit.normal
	normal.y = 0.0
	if normal.length_squared() < 0.01:
		return direction

	# Движение вдоль поверхности препятствия.
	var tangent_a := Vector3(-normal.z, 0.0, normal.x).normalized()
	var tangent_b := -tangent_a
	var chosen := tangent_a if tangent_a.dot(toward_target) > tangent_b.dot(toward_target) else tangent_b
	return chosen + normal.normalized() * 0.25


func _has_line_of_sight() -> bool:
	if not is_instance_valid(target):
		return false

	var from := global_position + Vector3.UP * 1.0
	var to := target.global_position + Vector3.UP * 0.9
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)

	return hit.is_empty() or hit.get("collider") == target


func _try_throw_snowball() -> void:
	if throw_timer > 0.0 or not is_instance_valid(target):
		return

	throw_timer = throw_interval
	_play_throw_animation()

	var ball = SnowballScript.new()
	get_tree().current_scene.add_child(ball)

	var start := global_position + Vector3.UP * 1.25
	var target_point := target.global_position + Vector3.UP * 0.9
	if target is CharacterBody3D:
		target_point += target.velocity * 0.2

	var aim := target_point - start
	aim.y += aim.length() * 0.045
	var direction := aim.normalized()

	ball.global_position = start + direction * 0.8
	ball.velocity = direction * THROW_SPEED
	ball.owner_player = self


func _play_throw_animation() -> void:
	if not is_instance_valid(visual):
		return
	if action_tween != null and action_tween.is_running():
		action_tween.kill()

	visual.scale = Vector3.ONE
	visual.rotation.x = 0.0
	action_tween = create_tween()
	action_tween.tween_property(visual, "rotation:x", -0.22, 0.08)
	action_tween.tween_property(visual, "rotation:x", 0.0, 0.14)


func take_hit(source_position: Vector3 = Vector3.ZERO) -> void:
	if health <= 0:
		return

	health -= 1

	if source_position != Vector3.ZERO:
		var knockback := global_position - source_position
		knockback.y = 0.0
		if knockback.length_squared() > 0.01:
			velocity += knockback.normalized() * HIT_KNOCKBACK

	if is_instance_valid(visual):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = bot_color.lerp(Color.WHITE, 0.3) if health > 0 else Color(0.35, 0.35, 0.35)
		mat.roughness = 0.8
		visual.material_override = mat

		if action_tween != null and action_tween.is_running():
			action_tween.kill()
		visual.scale = Vector3.ONE
		visual.rotation.z = 0.0
		action_tween = create_tween()
		action_tween.tween_property(visual, "scale", Vector3(1.16, 0.84, 1.16), 0.07)
		action_tween.parallel().tween_property(visual, "rotation:z", 0.16, 0.07)
		action_tween.tween_property(visual, "scale", Vector3.ONE, 0.13)
		action_tween.parallel().tween_property(visual, "rotation:z", 0.0, 0.13)

	if health <= 0:
		defeated.emit()
		queue_free()
