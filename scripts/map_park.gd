extends RefCounted

const ArenaBuilder = preload("res://scripts/arena_builder.gd")


static func build(host: Node3D) -> void:
	ArenaBuilder._solid_box(host, Vector3(0.0, -0.5, 0.0), Vector3(36.0, 1.0, 36.0), "snow", Color(0.90, 0.94, 0.97), 0.75, 1.0)
	_ice(host)
	_tree_field(host)
	_bench(host, Vector3(-7.4, 0.0, 0.2), 90.0)
	_bench(host, Vector3(7.4, 0.0, -0.2), 90.0)
	_kiosk(host, Vector3(-8.6, 0.0, 7.2))
	_kiosk(host, Vector3(8.6, 0.0, -7.2))
	_snowman(host, Vector3(-7.5, 0.0, -0.3))
	_snowman(host, Vector3(7.5, 0.0, 0.1))
	ArenaBuilder._lamp(host, Vector3(-11.5, 0.0, 11.0))
	ArenaBuilder._lamp(host, Vector3(11.5, 0.0, -11.0))


static func _ice(host: Node3D) -> void:
	var ice := MeshInstance3D.new()
	ice.name = "IceRink"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(11.0, 0.06, 8.0)
	ice.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.82, 0.94, 0.95)
	mat.roughness = 0.08
	mat.metallic = 0.15
	ice.material_override = mat
	ice.position = Vector3(0.0, 0.03, 0.0)
	host.add_child(ice)


static func _tree_field(host: Node3D) -> void:
	var spots := [
		Vector3(-12.2, 0.0, -8.4), Vector3(-12.0, 0.0, 8.2), Vector3(12.2, 0.0, -8.0), Vector3(12.0, 0.0, 8.4),
		Vector3(-11.4, 0.0, 0.0), Vector3(11.4, 0.0, 0.4), Vector3(-4.8, 0.0, -12.2), Vector3(4.8, 0.0, 12.2),
	]
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.18
	mesh.bottom_radius = 0.28
	mesh.height = 2.2
	var multi := MultiMeshInstance3D.new()
	multi.name = "ParkTrees"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		var spot: Vector3 = spots[i]
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, spot + Vector3(0.0, 1.1, 0.0)))
		_tree_collision(host, spot)
		_canopy(host, spot)
	multi.multimesh = mm
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.42, 0.28, 0.16)
	multi.material_override = bark
	host.add_child(multi)


static func _tree_collision(host: Node3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	host.add_child(body)
	ArenaBuilder._collision_box(body, Vector3(0.0, 1.1, 0.0), Vector3(0.55, 2.2, 0.55))


static func _canopy(host: Node3D, pos: Vector3) -> void:
	var crown := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.15
	mesh.height = 2.0
	crown.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.78, 0.88, 0.92)
	crown.material_override = mat
	crown.position = pos + Vector3(0.0, 2.5, 0.0)
	host.add_child(crown)


static func _bench(host: Node3D, pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.42, 0.0), Vector3(1.8, 0.16, 0.55), "wood", Color(0.62, 0.42, 0.26), 0.2, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.4, 0.0), Vector3(1.8, 0.8, 0.55))


static func _kiosk(host: Node3D, pos: Vector3) -> void:
	ArenaBuilder._building(host, pos + Vector3(0.0, 1.2, 0.0), Vector3(3.2, 2.4, 2.6), "wood", Color(0.70, 0.28, 0.24))


static func _snowman(host: Node3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Snowman"
	body.position = pos
	host.add_child(body)
	for part in [[0.42, 0.42], [1.05, 0.32], [1.52, 0.22]]:
		var ball := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = float(part[1])
		mesh.height = float(part[1]) * 2.0
		ball.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.97, 1.0)
		ball.material_override = mat
		ball.position = Vector3(0.0, float(part[0]), 0.0)
		body.add_child(ball)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.7, 0.0), Vector3(0.9, 1.4, 0.9))
