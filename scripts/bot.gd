extends CharacterBody3D

signal defeated
signal hit_landed

const SnowballScript = preload("res://scripts/snowball.gd")
const CharacterVisualScript = preload("res://scripts/character_visual.gd")
const MatchRules = preload("res://scripts/match_rules.gd")
const BotDifficulty = preload("res://scripts/bot_difficulty.gd")
const GraphicsProfile = preload("res://scripts/graphics_profile.gd")
const FighterCommand = preload("res://scripts/fighter_command.gd")

var max_health := 1
var move_speed := 3.6
var approach_distance := 7.0
var retreat_distance := 4.5
var max_attack_distance := 11.0
var throw_speed := 22.0
var bot_type := "runner"
var throw_interval := 0.85
const ACCELERATION := 8.0
const HIT_KNOCKBACK := 3.2
const HIT_REACT_SECONDS := 0.55
const HIT_MOVE_SCALE := 0.0
const HURTBOX_LAYER_BIT := 2
const SPEED_SCALE_MAX := 2.0
const SEPARATION_RADIUS := 1.55
const SEPARATION_STRENGTH := 4.6
const MIN_SEPARATION := 1.05
const LOCOMOTION_BLEND := 8.0

var target: Node3D
var health := 1
var knocked_out := false
var team_id := MatchRules.TEAM_RED
var spawn_position := Vector3.ZERO
var respawns := false
var bot_color := Color(0.92, 0.28, 0.24)
var ko_elapsed := 0.0
var respawn_timer := 0.0
var invuln_timer := 0.0
var invulnerable := false
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var throw_timer := 1.0
var rounds_mode := false
var buy_frozen := false
var gear_speed := 1.0
var slow_timer := 0.0
var armor_hits := 0
var bot_money := 800
var snow_kick_timer := 0.0
var cover_crouched := false
var strafe_sign := 1.0
var strafe_timer := 0.0
var visual
var action_tween: Tween
var hit_react_timer := 0.0
var throw_release_pending := false
var throw_release_elapsed := 0.0
var pending_throw_target := Vector3.ZERO
var hurtbox: Area3D
var nav_agent: NavigationAgent3D
var smoothed_speed := 0.0
var stuck_timer := 0.0
var last_position := Vector3.ZERO
var anim_sample_position := Vector3.ZERO
var difficulty_id := BotDifficulty.NORMAL
var reaction_left := 0.0
var seen_target := false
var last_command: FighterCommand


func _ready() -> void:
	_apply_archetype()
	_apply_difficulty()
	health = max_health
	add_to_group("damageable")
	add_to_group("combatant")
	if spawn_position == Vector3.ZERO:
		spawn_position = global_position
	strafe_sign = -1.0 if get_instance_id() % 2 == 0 else 1.0
	throw_timer = 0.8 + float(get_instance_id() % 10) * 0.12
	_build_character()
	_clamp_speed_to_animation()
	last_position = global_position
	anim_sample_position = global_position


func _apply_archetype() -> void:
	match bot_type:
		"runner":
			approach_distance = 5.0
			retreat_distance = 2.5
			max_attack_distance = 9.5
			throw_speed = 21.0
			move_speed *= 1.18
			throw_interval *= 0.88
		"tank":
			approach_distance = 6.0
			retreat_distance = 3.2
			max_attack_distance = 10.0
			throw_speed = 23.0
			move_speed *= 0.86
			throw_interval *= 1.12
		"sniper":
			approach_distance = 11.0
			retreat_distance = 8.5
			max_attack_distance = 16.0
			throw_speed = 25.0
			move_speed *= 0.9
			throw_interval *= 1.2


func _build_character() -> void:
	visual = CharacterVisualScript.new()
	visual.name = "CharacterVisual"
	visual.call("configure", bot_color, Color(0.12, 0.16, 0.2), bot_type)
	add_child(visual)
	if visual.has_method("set_team_marker"):
		visual.call("set_team_marker", team_id)
	if visual.has_method("apply_team_look"):
		visual.call("apply_team_look", team_id)

	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 2.1
	collision.shape = shape
	collision.position.y = 1.05
	add_child(collision)
	collision_layer = 1
	collision_mask = 1
	_build_hurtbox()
	_build_navigation_agent()


func _build_hurtbox() -> void:
	hurtbox = Area3D.new()
	hurtbox.name = "Hurtbox"
	hurtbox.collision_layer = HURTBOX_LAYER_BIT
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	hurtbox.monitorable = true
	var hurt_shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.48
	capsule.height = 2.15
	hurt_shape.shape = capsule
	hurt_shape.position.y = 1.075
	hurtbox.add_child(hurt_shape)
	add_child(hurtbox)


func get_hurtbox_rid() -> RID:
	if hurtbox != null:
		return hurtbox.get_rid()
	return RID()


func _build_navigation_agent() -> void:
	nav_agent = NavigationAgent3D.new()
	nav_agent.name = "NavigationAgent"
	nav_agent.radius = 0.48
	nav_agent.height = 2.0
	nav_agent.path_desired_distance = 0.55
	nav_agent.target_desired_distance = 0.7
	# Web builds are single-threaded. RVO avoidance can stall or overwrite
	# separation, so bots keep a direct steering force instead.
	nav_agent.avoidance_enabled = false
	nav_agent.radius = 0.5
	nav_agent.max_speed = maxf(move_speed, 1.0)
	nav_agent.neighbor_distance = 4.0
	nav_agent.time_horizon_agents = 1.2
	nav_agent.avoidance_layers = 1
	nav_agent.avoidance_mask = 1
	add_child(nav_agent)
	nav_agent.velocity_computed.connect(_on_avoidance_velocity_computed)


func _clamp_speed_to_animation() -> void:
	if visual == null or not visual.has_method("get_clip_native_speed"):
		return
	var walk_speed := float(visual.call("get_clip_native_speed", "Walking"))
	var run_speed := float(visual.call("get_clip_native_speed", "Run"))
	var native := walk_speed
	if run_speed > 0.05 and move_speed > (walk_speed + run_speed) * 0.5:
		native = run_speed
	if native > 0.05 and move_speed / native > SPEED_SCALE_MAX:
		move_speed = native * SPEED_SCALE_MAX
	if nav_agent != null:
		nav_agent.max_speed = maxf(move_speed, 1.0)


func get_team_id() -> int:
	return team_id


func is_knocked_out() -> bool:
	return knocked_out


func set_spawn_position(value: Vector3) -> void:
	spawn_position = value


var _ai_frame := 0


func _physics_process(delta: float) -> void:
	_ai_frame += 1
	_tick_throw_release(delta)
	_tick_ko(delta)
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - delta)
	if buy_frozen and not knocked_out:
		_stop_horizontal(delta)
		_apply_gravity(delta)
		move_and_slide()
		if team_id == MatchRules.TEAM_BLUE:
			global_position.z = maxf(global_position.z, 5.0)
		else:
			global_position.z = minf(global_position.z, -5.0)
		return
	if knocked_out:
		_stop_horizontal(delta)
		_apply_gravity(delta)
		move_and_slide()
		return
	var stride := int(GraphicsProfile.ai_stride)
	if stride <= 1 or _ai_frame % stride == 0 or not is_instance_valid(target):
		_refresh_target()
	if not is_instance_valid(target):
		_stop_horizontal(delta)
		var separation := _separation_force()
		velocity.x += separation.x
		velocity.z += separation.z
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

	if hit_react_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
		move_and_slide()
		_separate_from_neighbors()
		_update_visual(delta, toward_target, distance)
		return

	var profile := BotDifficulty.profile(difficulty_id)
	if float(profile.wander) > 0.5 and not _has_line_of_sight():
		desired_direction = Vector3(sin(strafe_timer * 0.7), 0.0, cos(strafe_timer * 0.55))
	elif distance > approach_distance:
		desired_direction = toward_target
		if float(profile.flank) > 0.4:
			desired_direction = (toward_target + Vector3(-toward_target.z, 0.0, toward_target.x) * strafe_sign * float(profile.flank)).normalized()
	elif distance < retreat_distance:
		desired_direction = -toward_target
	else:
		var strafe := float(profile.strafe)
		desired_direction = toward_target.rotated(
			Vector3.UP,
			strafe_sign * 0.75 * strafe
		) * (0.35 + 0.40 * strafe)
		desired_direction = _cover_direction(desired_direction, toward_target)
	desired_direction = _dodge_direction(desired_direction)

	desired_direction = _navigate_direction(desired_direction, toward_target)
	desired_direction = _avoid_obstacles(desired_direction, toward_target)
	desired_direction.y = 0.0
	if desired_direction.length() > 0.05:
		desired_direction = desired_direction.normalized()
	else:
		desired_direction = Vector3.ZERO

	var wanted := desired_direction * move_speed + _separation_force()
	wanted.y = 0.0
	wanted = wanted.limit_length(move_speed + 1.8)
	_apply_horizontal_velocity(wanted, delta)
	move_and_slide()
	_separate_from_neighbors()
	_update_stuck(delta)
	_update_visual(delta, toward_target, distance)

	last_command = build_command(desired_direction, distance)
	if last_command.throw_pressed:
		_try_throw_snowball()


func _on_avoidance_velocity_computed(safe_velocity: Vector3) -> void:
	if hit_react_timer > 0.0:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	velocity.x = safe_velocity.x
	velocity.z = safe_velocity.z


func _apply_horizontal_velocity(wanted: Vector3, delta: float) -> void:
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	var accel := ACCELERATION
	var scene := get_tree().current_scene
	if scene != null and scene.get("current_map_id") != null:
		var MapCatalog = load("res://scripts/map_catalog.gd")
		if MapCatalog.on_ice(String(scene.get("current_map_id")), global_position):
			accel *= 0.38
	horizontal = horizontal.move_toward(wanted, accel * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.z


func _navigate_direction(desired_direction: Vector3, toward_target: Vector3) -> Vector3:
	if nav_agent == null or desired_direction.length() < 0.05:
		return desired_direction
	var destination := global_position + desired_direction.normalized() * 3.0
	if is_instance_valid(target) and desired_direction.dot(toward_target) > 0.2:
		destination = target.global_position
	nav_agent.target_position = destination
	if nav_agent.is_navigation_finished():
		return desired_direction
	var next_point := nav_agent.get_next_path_position()
	var path_dir := next_point - global_position
	path_dir.y = 0.0
	if path_dir.length() < 0.05:
		return desired_direction
	return path_dir.normalized()


func _separate_from_neighbors() -> void:
	for other in get_tree().get_nodes_in_group("damageable"):
		if other == self or not (other is Node3D):
			continue
		var offset: Vector3 = global_position - (other as Node3D).global_position
		offset.y = 0.0
		var dist := offset.length()
		if dist < 0.001 or dist >= MIN_SEPARATION:
			continue
		var push := offset.normalized() * ((MIN_SEPARATION - dist) * 0.5)
		global_position += push


func _separation_force() -> Vector3:
	var force := Vector3.ZERO
	for other in get_tree().get_nodes_in_group("damageable"):
		if other == self or not (other is Node3D):
			continue
		var offset: Vector3 = global_position - (other as Node3D).global_position
		offset.y = 0.0
		var dist := offset.length()
		if dist < 0.001 or dist > SEPARATION_RADIUS:
			continue
		force += offset.normalized() * (SEPARATION_RADIUS - dist) * SEPARATION_STRENGTH
	return force


func _update_stuck(delta: float) -> void:
	var moved := Vector2(global_position.x - last_position.x, global_position.z - last_position.z).length()
	last_position = global_position
	if moved < 0.02 and Vector2(velocity.x, velocity.z).length() > 0.4:
		stuck_timer += delta
	else:
		stuck_timer = 0.0
	if stuck_timer > 0.7:
		strafe_sign *= -1.0
		stuck_timer = 0.0
		var side := Vector3(-velocity.z, 0.0, velocity.x)
		if side.length() > 0.05:
			velocity += side.normalized() * 1.4


func _update_visual(delta: float, toward_target: Vector3, distance: float) -> void:
	var moved := Vector2(global_position.x - anim_sample_position.x, global_position.z - anim_sample_position.z).length()
	anim_sample_position = global_position
	var displacement_speed := moved / maxf(delta, 0.0001)
	var actual_speed := maxf(Vector2(velocity.x, velocity.z).length(), displacement_speed)
	smoothed_speed = lerpf(smoothed_speed, actual_speed, 1.0 - exp(-LOCOMOTION_BLEND * delta))
	if is_instance_valid(visual):
		if bool(visual.get("throw_aim_active")):
			pass
		elif actual_speed > 0.12:
			visual.call("face_horizontal_velocity", Vector3(velocity.x, 0.0, velocity.z), delta)
		elif distance > 0.1:
			visual.call("face_horizontal_velocity", toward_target, delta)
		if cover_crouched and visual.has_method("set_cover_pose"):
			visual.call("set_cover_pose", true)
		elif cover_crouched and visual.has_method("set_player_locomotion"):
			visual.call("set_player_locomotion", "Crouch Idle", 0.0, delta, 0.0)
		else:
			if visual.has_method("set_cover_pose"):
				visual.call("set_cover_pose", false)
			visual.call("set_locomotion", smoothed_speed / maxf(move_speed, 0.01), delta, smoothed_speed)
	snow_kick_timer = maxf(0.0, snow_kick_timer - delta)
	if smoothed_speed > 3.4 and snow_kick_timer <= 0.0 and is_on_floor():
		snow_kick_timer = 0.18
		var scene := get_tree().current_scene
		if scene != null:
			var CombatFx = load("res://scripts/combat_fx.gd")
			CombatFx.spawn_snow_kick(scene, global_position)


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

	var collider = hit.get("collider")
	if hit.is_empty() or collider == target:
		return true
	if collider is Area3D and (collider as Area3D).get_parent() == target:
		return true
	return false


func _try_throw_snowball() -> void:
	if throw_timer > 0.0 or not is_instance_valid(target):
		return

	throw_timer = throw_interval * float(BotDifficulty.profile(difficulty_id).throw_scale)
	_play_throw_animation()
	if visual != null and visual.has_method("set_held_snowball_visible"):
		visual.call("set_held_snowball_visible", false)
	var profile := BotDifficulty.profile(difficulty_id)
	pending_throw_target = target.global_position + Vector3.UP * 1.15
	if visual != null and visual.has_method("begin_throw_aim"):
		visual.call("begin_throw_aim", pending_throw_target - global_position)
	if target is CharacterBody3D:
		pending_throw_target += target.velocity * float(profile.lead)
	var miss := float(profile.aim_error)
	pending_throw_target += Vector3(randf_range(-miss, miss), 0.0, randf_range(-miss, miss))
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


func _release_snowball() -> void:
	var ball = _acquire_snowball()
	var start := global_position + Vector3.UP * 1.35
	if visual != null and visual.has_method("_apply_throw_aim_modifier"):
		visual.call("_apply_throw_aim_modifier")
	if visual != null and visual.has_method("get_right_hand_global_position"):
		var hand: Vector3 = visual.call("get_right_hand_global_position")
		if hand != Vector3.INF:
			var height := hand.y - global_position.y
			var reach := Vector2(hand.x - global_position.x, hand.z - global_position.z).length()
			if height >= 0.95 and height <= 1.95 and reach <= 1.35:
				start = hand
	var target_point := pending_throw_target
	if target_point == Vector3.ZERO and is_instance_valid(target):
		target_point = target.global_position + Vector3.UP * 0.9
	var direction := (target_point - start).normalized()
	ball.global_position = start + direction * 0.05
	ball.previous_position = ball.global_position
	ball.start_position = ball.global_position
	ball.release_hand_position = start
	ball.velocity = SnowballScript.ballistic_velocity(ball.global_position, target_point, throw_speed)
	ball.owner_player = self
	if visual != null and visual.has_method("set_held_snowball_visible"):
		get_tree().create_timer(0.16).timeout.connect(_restore_held_snowball)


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


func take_hit(source_position: Vector3 = Vector3.ZERO, killer: Node = null) -> void:
	if knocked_out or invulnerable or health <= 0:
		return
	if armor_hits > 0:
		armor_hits -= 1
		if is_instance_valid(visual) and visual.has_method("play_hit_react"):
			visual.call("play_hit_react", source_position)
		elif is_instance_valid(visual) and visual.has_method("flash_hit"):
			visual.call("flash_hit")
		return

	health = 0
	knocked_out = true
	ko_elapsed = 0.0
	respawn_timer = MatchRules.PLAYER_RESPAWN
	hit_landed.emit()
	throw_release_pending = false
	hit_react_timer = MatchRules.KO_FADE
	velocity = Vector3.ZERO

	if is_instance_valid(visual):
		if visual.has_method("note_hit_direction"):
			visual.call("note_hit_direction", source_position)
		visual.call("play_ko")
		visual.call("set_held_snowball_visible", false)

	collision_layer = 0
	collision_mask = 0
	if hurtbox != null:
		hurtbox.collision_layer = 0
	defeated.emit()
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("register_knockout"):
		scene.call("register_knockout", self, killer)


func _restore_held_snowball() -> void:
	if knocked_out or not is_instance_valid(visual):
		return
	if visual.has_method("set_held_snowball_visible"):
		visual.call("set_held_snowball_visible", true)


func _tick_ko(delta: float) -> void:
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
	if respawns and not rounds_mode:
		respawn_timer = maxf(0.0, respawn_timer - delta)
		if respawn_timer <= 0.0:
			_respawn()
	elif ko_elapsed >= MatchRules.KO_FADE:
		queue_free()


func _respawn() -> void:
	knocked_out = false
	health = 1
	ko_elapsed = 0.0
	global_position = spawn_position if spawn_position != Vector3.ZERO else global_position
	velocity = Vector3.ZERO
	collision_layer = 1
	collision_mask = 1
	if hurtbox != null:
		hurtbox.collision_layer = HURTBOX_LAYER_BIT
	invulnerable = true
	invuln_timer = MatchRules.PLAYER_INVULN
	throw_timer = 0.6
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


func _apply_difficulty() -> void:
	var scene := get_tree().current_scene if is_inside_tree() else null
	if scene != null and scene.get("match_state") != null:
		difficulty_id = BotDifficulty.normalize(String(scene.get("match_state").get("difficulty")))
	else:
		difficulty_id = BotDifficulty.NORMAL
	reaction_left = float(BotDifficulty.profile(difficulty_id).reaction)


func build_command(desired_direction: Vector3, distance: float) -> FighterCommand:
	var command := FighterCommand.new()
	command.move = Vector2(desired_direction.x, desired_direction.z)
	var profile := BotDifficulty.profile(difficulty_id)
	if not is_instance_valid(target) or not _has_line_of_sight():
		seen_target = false
		reaction_left = float(profile.reaction)
		return command
	if not seen_target:
		seen_target = true
		reaction_left = float(profile.reaction)
	reaction_left = maxf(0.0, reaction_left - get_physics_process_delta_time())
	var in_range := distance >= retreat_distance and distance <= max_attack_distance
	command.throw_pressed = in_range and reaction_left <= 0.0 and throw_timer <= 0.0
	if is_instance_valid(target):
		command.aim_point = target.global_position + Vector3.UP * 1.15
	return command


func _cover_direction(desired_direction: Vector3, toward_target: Vector3) -> Vector3:
	var cover := float(BotDifficulty.profile(difficulty_id).cover)
	cover_crouched = false
	if cover <= 0.05 or not is_instance_valid(target):
		return desired_direction
	var side := Vector3(-toward_target.z, 0.0, toward_target.x) * strafe_sign
	var cover_point := _nearest_cover_point()
	if cover_point != Vector3.INF and global_position.distance_to(cover_point) > 0.85:
		var to_cover := cover_point - global_position
		to_cover.y = 0.0
		if to_cover.length() > 0.05:
			return to_cover.normalized()
	if cover_point != Vector3.INF and is_instance_valid(visual):
		cover_crouched = true
		visual.call("set_player_locomotion", "Crouch Idle", 0.0, get_physics_process_delta_time(), 0.0)
		var peek := cover_point + side * (0.55 if fmod(strafe_timer, 2.4) > 1.2 else -0.15)
		var to_peek := peek - global_position
		to_peek.y = 0.0
		if to_peek.length() > 0.12:
			return to_peek.normalized()
	return (desired_direction + side * cover).normalized()


func _nearest_cover_point() -> Vector3:
	var scene := get_tree().current_scene
	if scene == null or scene.get("current_map_id") == null:
		return Vector3.INF
	var MapCatalog = load("res://scripts/map_catalog.gd")
	var best := Vector3.INF
	var best_dist := INF
	for cover_rect in MapCatalog.covers(String(scene.get("current_map_id"))):
		var rect: Rect2 = cover_rect
		var center := Vector3(rect.get_center().x, 0.0, rect.get_center().y)
		var away := center - target.global_position
		away.y = 0.0
		if away.length() < 0.05:
			away = Vector3.FORWARD
		var point := center + away.normalized() * 1.35
		var dist := global_position.distance_to(point)
		if dist < best_dist:
			best_dist = dist
			best = point
	return best


func _dodge_direction(desired_direction: Vector3) -> Vector3:
	var dodge := float(BotDifficulty.profile(difficulty_id).dodge)
	if dodge <= 0.05:
		return desired_direction
	for node in get_tree().current_scene.get_children():
		if not (node is Area3D) or node.get("velocity") == null or node.get("owner_player") == self:
			continue
		var ball := node as Area3D
		var offset := global_position - ball.global_position
		offset.y = 0.0
		if offset.length() > 4.5:
			continue
		var vel: Vector3 = ball.get("velocity")
		vel.y = 0.0
		if vel.length() < 1.0 or vel.normalized().dot(offset.normalized()) < 0.35:
			continue
		var side := Vector3(-vel.z, 0.0, vel.x).normalized() * strafe_sign
		return (desired_direction + side * dodge).normalized()
	return desired_direction


func _refresh_target() -> void:
	var best: Node3D = null
	var best_score := INF
	var priority := String(BotDifficulty.profile(difficulty_id).target) == "priority"
	for node in get_tree().get_nodes_in_group("combatant"):
		if node == self or not (node is Node3D):
			continue
		if node.has_method("is_knocked_out") and bool(node.call("is_knocked_out")):
			continue
		if node.has_method("get_team_id") and int(node.call("get_team_id")) == team_id:
			continue
		var distance := global_position.distance_to((node as Node3D).global_position)
		var score := distance
		if priority:
			var health_value := float(node.get("health")) if node.get("health") != null else 1.0
			score = health_value * 8.0 + distance
		if score < best_score:
			best_score = score
			best = node as Node3D
	if best != null:
		target = best
