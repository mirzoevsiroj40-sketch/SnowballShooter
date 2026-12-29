extends Area3D

var velocity := Vector3.ZERO
var owner_player: Node
var life := 3.0
var spent := false
var previous_position := Vector3.ZERO
var start_position := Vector3.ZERO
var release_hand_position := Vector3.ZERO


func _ready() -> void:
	previous_position = global_position
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.44
	mesh_instance.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.99, 1.0)
	mat.roughness = 0.7
	mesh_instance.material_override = mat
	add_child(mesh_instance)

	var collision := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.22
	collision.shape = sphere
	add_child(collision)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if spent:
		return

	life -= delta
	velocity.y -= 9.8 * delta
	var next_position := global_position + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(previous_position, next_position)
	if is_instance_valid(owner_player):
		query.exclude = [owner_player.get_rid(), get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider = hit.get("collider")
		if collider is Node3D:
			_on_body_entered(collider)
			return

	global_position = next_position
	previous_position = next_position
	if life <= 0.0:
		queue_free()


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

	queue_free()


func _is_strong_hit() -> bool:
	# Sniper throws are the only current strong projectile; ordinary player and
	# runner/tank snowballs continue to use the regular damage path.
	return (
		is_instance_valid(owner_player)
		and owner_player.is_in_group("damageable")
		and velocity.length() >= 15.0
	)
