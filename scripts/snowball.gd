extends Area3D

var velocity := Vector3.ZERO
var owner_player: Node
var life := 3.0
var spent := false


func _ready() -> void:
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
	life -= delta
	velocity.y -= 9.8 * delta
	global_position += velocity * delta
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

	if body.has_method("take_hit"):
		body.take_hit(global_position)

	queue_free()
