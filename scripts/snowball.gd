extends Area3D

const GRAVITY := 9.8
const HURTBOX_LAYER_BIT := 2

var velocity := Vector3.ZERO
var owner_player: Node
var life := 3.0
var spent := false
var previous_position := Vector3.ZERO
var start_position := Vector3.ZERO
var release_hand_position := Vector3.ZERO
var release_elapsed := 0.0


static func ballistic_velocity(from: Vector3, to: Vector3, speed: float) -> Vector3:
	var displacement := to - from
	var flight_time := maxf(displacement.length() / maxf(speed, 0.1), 0.08)
	var gravity_vector := Vector3.DOWN * GRAVITY
	return displacement / flight_time - 0.5 * gravity_vector * flight_time


func _ready() -> void:
	previous_position = global_position
	collision_layer = 0
	collision_mask = 1 | HURTBOX_LAYER_BIT
	monitoring = true
	monitorable = false
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.44
	mesh_instance.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.99, 1.0)
	mat.roughness = 0.7
	mesh_instance.material_override = mat
	mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.22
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
	var query := PhysicsRayQueryParameters3D.create(previous_position, next_position)
	query.collide_with_bodies = true
	query.collide_with_areas = true
	query.collision_mask = 1 | HURTBOX_LAYER_BIT
	if is_instance_valid(owner_player):
		query.exclude = [owner_player.get_rid(), get_rid()]
		if owner_player.has_method("get_hurtbox_rid"):
			query.exclude.append(owner_player.call("get_hurtbox_rid"))
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider = hit.get("collider")
		var target := _resolve_hit_target(collider)
		if target != null:
			_on_body_entered(target)
			return

	global_position = next_position
	previous_position = next_position
	if life <= 0.0:
		queue_free()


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


func _on_body_entered(body: Node3D) -> void:
	if spent or body == owner_player:
		return

	# Bot snowballs pass through other bots: friendly fire is disabled.
	if (
		is_instance_valid(owner_player)
		and owner_player.is_in_group("damageable")
		and body.is_in_group("damageable")
	):
		return

	spent = true
	set_deferred("monitoring", false)

	if _is_strong_hit() and body.has_method("take_strong_hit"):
		body.take_strong_hit(global_position)
	elif body.has_method("take_hit"):
		body.take_hit(global_position)

	_shatter()


func _shatter() -> void:
	var shard_root := Node3D.new()
	shard_root.name = "SnowballShatter"
	get_tree().current_scene.add_child(shard_root)
	shard_root.global_position = global_position
	for i in range(7):
		var shard := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.06
		mesh.height = 0.12
		shard.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.98, 1.0)
		shard.material_override = mat
		shard_root.add_child(shard)
		var offset := Vector3(randf_range(-0.18, 0.18), randf_range(0.02, 0.22), randf_range(-0.18, 0.18))
		var tween := shard.create_tween()
		tween.tween_property(shard, "position", offset, 0.18)
		tween.parallel().tween_property(shard, "scale", Vector3.ZERO, 0.18)
	var cleanup := get_tree().create_timer(0.22)
	cleanup.timeout.connect(shard_root.queue_free)
	queue_free()


func _is_strong_hit() -> bool:
	# Sniper throws are the only current strong projectile; ordinary player and
	# runner/tank snowballs continue to use the regular damage path.
	return (
		is_instance_valid(owner_player)
		and owner_player.is_in_group("damageable")
		and velocity.length() >= 15.0
	)
