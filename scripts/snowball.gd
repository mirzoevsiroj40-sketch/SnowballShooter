extends Area3D

const CombatFx = preload("res://scripts/combat_fx.gd")

const GRAVITY := 8.5
const HURTBOX_LAYER_BIT := 2
const BALL_RADIUS := 0.32

var velocity := Vector3.ZERO
var owner_player: Node
var life := 2.4
var spent := false
var previous_position := Vector3.ZERO
var start_position := Vector3.ZERO
var release_hand_position := Vector3.ZERO
var release_elapsed := 0.0
var trail_timer := 0.0
static var _ball_material: StandardMaterial3D
static var _shard_material: StandardMaterial3D


static func ballistic_velocity(from: Vector3, to: Vector3, speed: float) -> Vector3:
	var displacement := to - from
	var flight_time := maxf(displacement.length() / maxf(speed, 0.1), 0.06)
	var gravity_vector := Vector3.DOWN * GRAVITY
	return displacement / flight_time - 0.5 * gravity_vector * flight_time


static func _shared_ball_material() -> StandardMaterial3D:
	if _ball_material == null:
		_ball_material = StandardMaterial3D.new()
		_ball_material.albedo_color = Color(0.98, 0.99, 1.0)
		_ball_material.roughness = 0.62
	return _ball_material


static func _shared_shard_material() -> StandardMaterial3D:
	if _shard_material == null:
		_shard_material = StandardMaterial3D.new()
		_shard_material.albedo_color = Color(0.95, 0.98, 1.0)
		_shard_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _shard_material


func _ready() -> void:
	previous_position = global_position
	collision_layer = 0
	collision_mask = 1 | HURTBOX_LAYER_BIT
	monitoring = true
	monitorable = false
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.075
	mesh.height = 0.15
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _shared_ball_material()
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = BALL_RADIUS
	collision.shape = sphere
	add_child(collision)
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)


func _physics_process(delta: float) -> void:
	if spent:
		return

	life -= delta
	release_elapsed += delta
	velocity.y -= GRAVITY * delta
	var next_position := global_position + velocity * delta
	var hit_target := _sweep_hit(previous_position, next_position)
	if hit_target != null:
		_on_body_entered(hit_target)
		return

	global_position = next_position
	previous_position = next_position
	trail_timer -= delta
	if trail_timer <= 0.0:
		trail_timer = 0.05
		_spawn_trail()
	if life <= 0.0:
		_retire()


func _spawn_trail() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var puff := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.07
	mesh.height = 0.14
	puff.mesh = mesh
	puff.material_override = _shared_shard_material()
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add_child(puff)
	puff.global_position = global_position
	var tween := puff.create_tween()
	tween.tween_property(puff, "scale", Vector3.ZERO, 0.48)
	tween.tween_callback(puff.queue_free)


func _sweep_hit(from: Vector3, to: Vector3) -> Node3D:
	var space := get_world_3d().direct_space_state
	var exclude: Array[RID] = [get_rid()]
	if is_instance_valid(owner_player):
		exclude.append(owner_player.get_rid())
		if owner_player.has_method("get_hurtbox_rid"):
			exclude.append(owner_player.call("get_hurtbox_rid"))

	var ray := PhysicsRayQueryParameters3D.create(from, to)
	ray.collide_with_bodies = true
	ray.collide_with_areas = true
	ray.collision_mask = 1 | HURTBOX_LAYER_BIT
	ray.exclude = exclude
	var ray_hit := space.intersect_ray(ray)
	if not ray_hit.is_empty():
		var ray_target := _resolve_hit_target(ray_hit.get("collider"))
		if ray_target != null and not _should_ignore(ray_target):
			return ray_target

	var sphere := SphereShape3D.new()
	sphere.radius = BALL_RADIUS
	var motion := to - from
	var steps := maxi(1, int(ceil(motion.length() / 0.16)))
	for step in range(steps + 1):
		var sample := from.lerp(to, float(step) / float(steps))
		var shape_query := PhysicsShapeQueryParameters3D.new()
		shape_query.shape = sphere
		shape_query.transform = Transform3D(Basis.IDENTITY, sample)
		shape_query.collision_mask = 1 | HURTBOX_LAYER_BIT
		shape_query.collide_with_bodies = true
		shape_query.collide_with_areas = true
		shape_query.exclude = exclude
		var overlaps := space.intersect_shape(shape_query, 6)
		for overlap in overlaps:
			var target := _resolve_hit_target(overlap.get("collider"))
			if target != null and not _should_ignore(target):
				return target
	return null


func _on_area_entered(area: Area3D) -> void:
	var target := _resolve_hit_target(area)
	if target != null:
		_on_body_entered(target)


func _resolve_hit_target(collider: Object) -> Node3D:
	if collider is Area3D:
		var area := collider as Area3D
		var parent := area.get_parent()
		if parent is Node3D:
			return parent as Node3D
		return null
	if collider is Node3D:
		return collider as Node3D
	return null


func _should_ignore(body: Node3D) -> bool:
	if body == owner_player:
		return true
	if not is_instance_valid(owner_player):
		return false
	if owner_player.has_method("get_team_id") and body.has_method("get_team_id"):
		return int(owner_player.call("get_team_id")) == int(body.call("get_team_id"))
	if owner_player.is_in_group("damageable") and body.is_in_group("damageable"):
		return true
	return false


func _on_body_entered(body: Node3D) -> void:
	if spent or _should_ignore(body):
		return

	spent = true
	set_deferred("monitoring", false)

	var hit_combatant := body.has_method("take_hit") or body.has_method("take_strong_hit")
	if hit_combatant:
		CombatFx.spawn_hit_puff(get_tree().current_scene, global_position)
		var audio := get_tree().get_first_node_in_group("game_audio")
		if audio != null and audio.has_method("play_hit"):
			audio.call("play_hit")
		if is_instance_valid(owner_player) and owner_player.is_in_group("player"):
			var hud := get_tree().get_first_node_in_group("hud")
			if hud != null and hud.has_method("show_hit_marker"):
				hud.call("show_hit_marker")
		if body.has_method("take_hit"):
			body.take_hit(global_position, owner_player)
		elif body.has_method("take_strong_hit"):
			body.take_strong_hit(global_position)
	else:
		CombatFx.spawn_impact_puff(get_tree().current_scene, global_position)
		var normal := Vector3.UP
		var space := get_world_3d().direct_space_state
		var ray := PhysicsRayQueryParameters3D.create(previous_position, global_position + velocity.normalized() * 0.4)
		ray.collision_mask = 1
		var hit := space.intersect_ray(ray)
		if not hit.is_empty():
			normal = hit.get("normal", Vector3.UP)
			CombatFx.spawn_wall_decal(get_tree().current_scene, hit.get("position", global_position), normal)
		else:
			CombatFx.spawn_wall_decal(get_tree().current_scene, global_position, normal)

	_shatter()


func _shatter() -> void:
	var shard_root := Node3D.new()
	shard_root.name = "SnowballShatter"
	get_tree().current_scene.add_child(shard_root)
	shard_root.global_position = global_position
	for i in range(7):
		var shard := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.07
		mesh.height = 0.14
		shard.mesh = mesh
		shard.material_override = _shared_shard_material()
		shard_root.add_child(shard)
		var offset := Vector3(randf_range(-0.22, 0.22), randf_range(0.02, 0.26), randf_range(-0.22, 0.22))
		var tween := shard.create_tween()
		tween.tween_property(shard, "position", offset, 0.16)
		tween.parallel().tween_property(shard, "scale", Vector3.ZERO, 0.16)
	var cleanup := get_tree().create_timer(0.2)
	cleanup.timeout.connect(shard_root.queue_free)
	_retire()


func reactivate() -> void:
	spent = false
	life = 2.4
	release_elapsed = 0.0
	trail_timer = 0.0
	velocity = Vector3.ZERO
	visible = true
	monitoring = true
	set_physics_process(true)


func deactivate() -> void:
	spent = true
	visible = false
	set_deferred("monitoring", false)
	velocity = Vector3.ZERO
	set_physics_process(false)


func _retire() -> void:
	var scene := get_tree().current_scene if get_tree() != null else null
	if scene != null:
		var runtime := scene.get_node_or_null("GraphicsRuntime")
		if runtime != null:
			var pool := runtime.get("pool") as Node
			if pool != null and pool.has_method("release"):
				pool.call_deferred("release", self)
				return
	call_deferred("queue_free")
