extends CharacterBody3D

signal defeated

const SnowballScript = preload("res://scripts/snowball.gd")
const CharacterVisualScript = preload("res://scripts/character_visual.gd")

var max_health := 3
var move_speed := 2.5
var approach_distance := 7.0
var retreat_distance := 4.5
var max_attack_distance := 11.0
var throw_speed := 13.0
var bot_type := "runner"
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
var visual
var action_tween: Tween
var hit_react_timer := 0.0
var throw_release_pending := false
var throw_release_elapsed := 0.0
var pending_throw_target := Vector3.ZERO
const HIT_REACT_SECONDS := 0.35
const HIT_MOVE_SCALE := 0.18


func _ready() -> void:
	_apply_archetype()
	health = max_health
	add_to_group("damageable")
	strafe_sign = -1.0 if get_instance_id() % 2 == 0 else 1.0
	throw_timer = 0.8 + float(get_instance_id() % 10) * 0.12
	_build_character()


func _apply_archetype() -> void:
	match bot_type:
		"runner":
			approach_distance = 5.0
			retreat_distance = 2.5
			max_attack_distance = 9.5
			throw_speed = 12.5
			move_speed *= 1.28
			throw_interval *= 0.82
		"tank":
			approach_distance = 6.0
			retreat_distance = 3.2
			max_attack_distance = 10.0
			throw_speed = 14.5
			move_speed *= 0.72
			throw_interval *= 1.22
		"sniper":
			approach_distance = 11.0
			retreat_distance = 8.5
			max_attack_distance = 16.0
			throw_speed = 15.5
			move_speed *= 0.78
			throw_interval *= 1.45


func _build_character() -> void:
	visual = CharacterVisualScript.new()
	visual.name = "CharacterVisual"
	visual.call("configure", bot_color, Color(0.12, 0.16, 0.2), bot_type)
	add_child(visual)

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 2.1
	collision.shape = shape
	collision.position.y = 1.05
	add_child(collision)


func _physics_process(delta: float) -> void:
	_tick_throw_release(delta)
	if not is_instance_valid(target):
		_stop_horizontal(delta)
		_apply_gravity(delta)
		move_and_slide()
		visual.call("set_locomotion", 0.0, delta)
		return

	throw_timer = maxf(0.0, throw_timer - delta)
	strafe_timer += delta
	hit_react_timer = maxf(0.0, hit_react_timer - delta)

	_apply_gravity(delta)

	var to_target := target.global_position - global_position
	to_target.y = 0.0
	var distance := to_target.length()
	if distance < 0.01:
		move_and_slide()
		visual.call("set_locomotion", 0.0, delta)
		return

	var toward_target := to_target / distance
	var desired_direction := Vector3.ZERO

	if distance > approach_distance:
		desired_direction = toward_target
	elif distance < retreat_distance:
		desired_direction = -toward_target
	else:
		# Move laterally while in the combat zone.
		desired_direction = toward_target.rotated(
			Vector3.UP,
			strafe_sign * 0.75
		) * 0.65

	desired_direction = _avoid_obstacles(desired_direction, toward_target)
	desired_direction.y = 0.0
	desired_direction = desired_direction.normalized()

	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var wanted := desired_direction * move_speed
	if hit_react_timer > 0.0:
		wanted *= HIT_MOVE_SCALE
	horizontal = horizontal.move_toward(wanted, ACCELERATION * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z

	move_and_slide()
	var actual_speed := Vector2(velocity.x, velocity.z).length()
	if is_instance_valid(visual):
		if actual_speed > 0.12:
			visual.call("face_horizontal_velocity", Vector3(velocity.x, 0.0, velocity.z), delta)
		elif distance > 0.1:
			visual.call("face_horizontal_velocity", toward_target, delta)
		visual.call("set_locomotion", actual_speed / maxf(move_speed, 0.01), delta, actual_speed)

	if distance >= retreat_distance and distance <= max_attack_distance:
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

	# Move along the obstacle surface.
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
	pending_throw_target = target.global_position + Vector3.UP * 0.9
	if target is CharacterBody3D:
		pending_throw_target += target.velocity * 0.2
	if visual != null and visual.has_method("get_right_hand_global_position") and visual.get("rigged_model") != null:
		throw_release_pending = true
		throw_release_elapsed = 0.0
	else:
		_release_snowball()

func _tick_throw_release(delta: float) -> void:
	if not throw_release_pending:
		return
	throw_release_elapsed += delta
	var released := throw_release_elapsed >= 0.28
	if visual != null and visual.has_method("is_throw_release_ready"):
		released = bool(visual.call("is_throw_release_ready")) or throw_release_elapsed >= 0.40
	if released:
		throw_release_pending = false
		_release_snowball()

func _release_snowball() -> void:
	var ball = SnowballScript.new()
	get_tree().current_scene.add_child(ball)
	var start := global_position + Vector3.UP * 1.25
	if visual != null and visual.has_method("get_right_hand_global_position"):
		var hand: Vector3 = visual.call("get_right_hand_global_position")
		if hand != Vector3.INF:
			start = hand
	var target_point := pending_throw_target
	if target_point == Vector3.ZERO and is_instance_valid(target):
		target_point = target.global_position + Vector3.UP * 0.9
	var aim := target_point - start
	aim.y += aim.length() * 0.045
	var direction := aim.normalized()
	ball.global_position = start + direction * 0.05
	ball.previous_position = ball.global_position
	ball.start_position = ball.global_position
	ball.release_hand_position = start
	ball.velocity = direction * throw_speed
	ball.owner_player = self


func _play_throw_animation() -> void:
	if not is_instance_valid(visual):
		return
	if action_tween != null and action_tween.is_running():
		action_tween.kill()

	visual.call("play_throw")
	visual.scale = Vector3.ONE
	visual.rotation.x = 0.0
	action_tween = create_tween()
	action_tween.tween_property(visual, "rotation:x", -0.1, 0.08)
	action_tween.tween_property(visual, "rotation:x", 0.0, 0.14)


func take_hit(source_position: Vector3 = Vector3.ZERO) -> void:
	if health <= 0:
		return

	health -= 1

	hit_react_timer = HIT_REACT_SECONDS
	if source_position != Vector3.ZERO:
		var knockback := global_position - source_position
		knockback.y = 0.0
		if knockback.length_squared() > 0.01:
			velocity += knockback.normalized() * HIT_KNOCKBACK
	velocity.x *= HIT_MOVE_SCALE
	velocity.z *= HIT_MOVE_SCALE

	if is_instance_valid(visual):
		visual.call("play_hit")
		visual.call("set_jacket_tint", Color.WHITE if health > 0 else Color(0.18, 0.2, 0.22))
		if action_tween != null and action_tween.is_running():
			action_tween.kill()
		visual.scale = Vector3.ONE
		visual.rotation.z = 0.0
		action_tween = create_tween()
		action_tween.tween_property(visual, "scale", Vector3(1.08, 0.94, 1.08), 0.07)
		action_tween.parallel().tween_property(visual, "rotation:z", 0.12, 0.07)
		action_tween.tween_property(visual, "scale", Vector3.ONE, 0.13)
		action_tween.parallel().tween_property(visual, "rotation:z", 0.0, 0.13)

	if health <= 0:
		defeated.emit()
		queue_free()
