extends CharacterBody3D

signal defeated

var target: Node3D
var health := 3
var speed := 2.2
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	add_to_group("damageable")
	var visual := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.42
	mesh.height = 1.6
	visual.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.92, 0.35, 0.28)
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
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	var to_target := target.global_position - global_position
	to_target.y = 0
	if to_target.length() > 2.8:
		var dir := to_target.normalized()
		velocity.x = dir.x * speed
		velocity.z = dir.z * speed
		look_at(Vector3(target.global_position.x, global_position.y, target.global_position.z))
	else:
		velocity.x = move_toward(velocity.x, 0.0, speed * delta * 4.0)
		velocity.z = move_toward(velocity.z, 0.0, speed * delta * 4.0)
	move_and_slide()

func take_hit() -> void:
	health -= 1
	if health <= 0:
		defeated.emit()
		queue_free()
