extends RefCounted

const ArenaBuilder = preload("res://scripts/arena_builder.gd")


static func build(host: Node3D) -> void:
	ArenaBuilder._solid_box(host, Vector3(-1.0, -0.5, 0.0), Vector3(30.0, 1.0, 36.0), "concrete", Color(0.78, 0.80, 0.82), 0.35, 1.0)
	_water(host)
	_stack(host, Vector3(-6.2, 0.0, -0.6), Color(0.74, 0.22, 0.16))
	_stack(host, Vector3(3.8, 0.0, 0.6), Color(0.16, 0.40, 0.68))
	_stack(host, Vector3(-6.4, 0.0, 7.2), Color(0.18, 0.46, 0.62))
	_stack(host, Vector3(3.6, 0.0, -7.0), Color(0.72, 0.42, 0.16))
	_container_low(host, Vector3(0.6, 0.0, 2.8), 90.0, Color(0.82, 0.58, 0.14))
	_container_low(host, Vector3(0.6, 0.0, -2.8), 90.0, Color(0.22, 0.52, 0.34))
	_container_low(host, Vector3(-10.4, 0.0, 6.4), 0.0, Color(0.55, 0.28, 0.62))
	_container_low(host, Vector3(-10.2, 0.0, -6.6), 0.0, Color(0.70, 0.36, 0.18))
	_crane(host, Vector3(-12.2, 0.0, 12.4))
	_crane(host, Vector3(-12.0, 0.0, -12.2))
	ArenaBuilder._barrel(host, Vector3(-8.6, 0.0, 1.4))
	ArenaBuilder._barrel(host, Vector3(6.4, 0.0, -5.2))
	ArenaBuilder._lamp(host, Vector3(-12.4, 0.0, 0.0))


static func _water(host: Node3D) -> void:
	var water := MeshInstance3D.new()
	water.name = "Water"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(8.0, 0.2, 36.0)
	water.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.42, 0.62, 0.92)
	mat.roughness = 0.18
	water.material_override = mat
	water.position = Vector3(16.2, -0.15, 0.0)
	host.add_child(water)
	ArenaBuilder._invisible_wall(host, Vector3(13.4, 2.0, 0.0), Vector3(0.6, 4.0, 34.0))


static func _stack(host: Node3D, pos: Vector3, tint: Color) -> void:
	_container_low(host, pos, 0.0, tint)
	_container_low(host, pos + Vector3(0.0, 2.45, 0.0), 0.0, tint.lightened(0.08))


static func _container_low(host: Node3D, pos: Vector3, yaw: float, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "PortContainer"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 1.2, 0.0), Vector3(5.4, 2.4, 2.2), "rust", tint, 0.22, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 1.2, 0.0), Vector3(5.4, 2.4, 2.2))


static func _crane(host: Node3D, pos: Vector3) -> void:
	ArenaBuilder._solid_box(host, pos + Vector3(0.0, 3.2, 0.0), Vector3(0.7, 6.4, 0.7), "metal", Color(0.86, 0.62, 0.16), 0.05, 1.0)
	ArenaBuilder._mesh_box(host, pos + Vector3(2.4, 6.2, 0.0), Vector3(5.2, 0.35, 0.35), "metal", Color(0.86, 0.62, 0.16), 0.05, 1.0)
