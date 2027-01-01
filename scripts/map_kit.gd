extends RefCounted

const ArenaBuilder = preload("res://scripts/arena_builder.gd")


static func ground(host: Node3D, size: Vector3, kind: String, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "SnowGround"
	body.position = Vector3(0.0, -0.5, 0.0)
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3.ZERO, size, kind, tint, 0.55, 1.0)
	ArenaBuilder._collision_box(body, Vector3.ZERO, size)


static func cabin(host: Node3D, pos: Vector3, yaw: float, tint: Color) -> void:
	var root := Node3D.new()
	root.name = "LogCabin"
	root.position = pos
	root.rotation_degrees.y = yaw
	host.add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 1.2, 0.0), Vector3(4.4, 2.4, 3.6), "wood", tint, 0.2, 1.6)
	ArenaBuilder._collision_box(body, Vector3(0.0, 1.2, 0.0), Vector3(4.4, 2.4, 3.6))
	for i in 5:
		var y := 0.35 + float(i) * 0.42
		ArenaBuilder._mesh_box(root, Vector3(0.0, y, 1.82), Vector3(4.45, 0.08, 0.06), "wood", tint.darkened(0.22), 0.05, 1.0)
		ArenaBuilder._mesh_box(root, Vector3(0.0, y, -1.82), Vector3(4.45, 0.08, 0.06), "wood", tint.darkened(0.22), 0.05, 1.0)
	_roof(root, Vector3(0.0, 2.72, 0.0), Vector3(5.0, 1.35, 4.2), Color(0.90, 0.93, 0.97))
	ArenaBuilder._mesh_box(root, Vector3(0.0, 3.42, 0.0), Vector3(4.6, 0.12, 0.28), "snow", Color(0.95, 0.97, 1.0), 0.8, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(1.35, 3.35, -0.55), Vector3(0.46, 1.25, 0.46), "brick", Color(0.52, 0.28, 0.22), 0.15, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(1.35, 4.02, -0.55), Vector3(0.58, 0.12, 0.58), "brick", Color(0.40, 0.22, 0.18), 0.1, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(0.0, 0.9, 1.84), Vector3(0.78, 1.6, 0.08), "wood", Color(0.28, 0.16, 0.09), 0.05, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(-1.2, 1.4, 1.84), Vector3(0.72, 0.58, 0.06), "metal", Color(0.42, 0.66, 0.82), 0.0, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(1.2, 1.4, 1.84), Vector3(0.72, 0.58, 0.06), "metal", Color(0.42, 0.66, 0.82), 0.0, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(-1.2, 1.4, 1.88), Vector3(0.08, 0.58, 0.04), "wood", Color(0.35, 0.22, 0.12), 0.0, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(1.2, 1.4, 1.88), Vector3(0.08, 0.58, 0.04), "wood", Color(0.35, 0.22, 0.12), 0.0, 1.0)


static func _roof(parent: Node, pos: Vector3, size: Vector3, tint: Color) -> void:
	var roof := MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = Vector3(size.x, size.y, size.z)
	roof.mesh = mesh
	roof.position = pos
	ArenaBuilder._apply_fade_material(roof, ArenaBuilder._pbr("snow", tint, 0.85, 1.1, 0.0))
	parent.add_child(roof)


static func well(host: Node3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "VillageWell"
	body.position = pos
	host.add_child(body)
	var wall := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.72
	cyl.bottom_radius = 0.8
	cyl.height = 0.95
	wall.mesh = cyl
	wall.position.y = 0.48
	ArenaBuilder._apply_fade_material(wall, ArenaBuilder._pbr("concrete", Color(0.58, 0.54, 0.48), 0.35, 1.0, 0.0))
	body.add_child(wall)
	ArenaBuilder._mesh_box(body, Vector3(-0.7, 1.35, 0.0), Vector3(0.12, 1.5, 0.12), "wood", Color(0.42, 0.26, 0.14), 0.2, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.7, 1.35, 0.0), Vector3(0.12, 1.5, 0.12), "wood", Color(0.42, 0.26, 0.14), 0.2, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 2.05, 0.0), Vector3(1.7, 0.12, 1.5), "wood", Color(0.48, 0.30, 0.16), 0.45, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.7, 0.0), Vector3(1.6, 1.4, 1.6))


static func fir(host: Node3D, pos: Vector3, scale: float = 1.0) -> void:
	var body := StaticBody3D.new()
	body.name = "FirTree"
	body.position = pos
	host.add_child(body)
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.1 * scale
	trunk_mesh.bottom_radius = 0.16 * scale
	trunk_mesh.height = 1.0 * scale
	trunk_mesh.radial_segments = 8
	trunk.mesh = trunk_mesh
	trunk.position.y = 0.5 * scale
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.32, 0.20, 0.11)
	trunk.material_override = bark
	body.add_child(trunk)
	for i in 4:
		var cone := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.04 * scale
		mesh.bottom_radius = (1.25 - float(i) * 0.22) * scale
		mesh.height = 1.05 * scale
		mesh.radial_segments = 8
		cone.mesh = mesh
		cone.position.y = (1.05 + float(i) * 0.62) * scale
		var needles := StandardMaterial3D.new()
		needles.albedo_color = Color(0.12, 0.32, 0.22).lightened(float(i) * 0.04)
		cone.material_override = needles
		body.add_child(cone)
		var snow := MeshInstance3D.new()
		var snow_mesh := CylinderMesh.new()
		snow_mesh.top_radius = 0.02 * scale
		snow_mesh.bottom_radius = (0.7 - float(i) * 0.12) * scale
		snow_mesh.height = 0.16 * scale
		snow_mesh.radial_segments = 8
		snow.mesh = snow_mesh
		snow.position.y = cone.position.y + 0.28 * scale
		var snow_mat := StandardMaterial3D.new()
		snow_mat.albedo_color = Color(0.93, 0.96, 0.99)
		snow.material_override = snow_mat
		body.add_child(snow)
	ArenaBuilder._collision_box(body, Vector3(0.0, 1.2 * scale, 0.0), Vector3(0.8 * scale, 2.4 * scale, 0.8 * scale))


static func cover_box(host: Node3D, pos: Vector3, size: Vector3, kind: String, tint: Color, node_name: String = "Cover") -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos + Vector3(0.0, size.y * 0.5, 0.0)
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3.ZERO, size, kind, tint, 0.25, 1.1)
	ArenaBuilder._collision_box(body, Vector3.ZERO, size)


static func haystack(host: Node3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Haystack"
	body.position = pos
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.55, 0.0), Vector3(1.6, 1.1, 1.5), "wood", Color(0.82, 0.66, 0.24), 0.15, 1.4)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 1.15, 0.0), Vector3(1.2, 0.28, 1.15), "snow", Color(0.93, 0.95, 0.97), 0.7, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.6, 0.0), Vector3(1.6, 1.2, 1.5))


static func woodpile(host: Node3D, pos: Vector3, yaw: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.name = "Woodpile"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	for i in 3:
		ArenaBuilder._mesh_box(body, Vector3(0.0, 0.18 + float(i) * 0.28, 0.0), Vector3(1.7, 0.24, 0.7), "wood", Color(0.46, 0.28, 0.15).lightened(float(i) * 0.04), 0.1, 1.2)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.5, 0.0), Vector3(1.7, 1.0, 0.75))


static func sled(host: Node3D, pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Sled"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.28, 0.0), Vector3(1.7, 0.12, 0.72), "wood", Color(0.55, 0.32, 0.16), 0.1, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.12, -0.28), Vector3(1.8, 0.08, 0.08), "metal", Color(0.35, 0.36, 0.38), 0.0, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.12, 0.28), Vector3(1.8, 0.08, 0.08), "metal", Color(0.35, 0.36, 0.38), 0.0, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.28, 0.0), Vector3(1.7, 0.56, 0.75))


static func cart(host: Node3D, pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Cart"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.62, 0.0), Vector3(1.9, 0.7, 1.15), "wood", Color(0.50, 0.32, 0.18), 0.12, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 1.02, 0.0), Vector3(1.7, 0.12, 1.0), "wood", Color(0.62, 0.42, 0.22), 0.2, 1.0)
	for x in [-0.7, 0.7]:
		var wheel := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.28
		mesh.bottom_radius = 0.28
		mesh.height = 0.12
		mesh.radial_segments = 10
		wheel.mesh = mesh
		wheel.rotation_degrees.z = 90.0
		wheel.position = Vector3(x, 0.28, 0.62)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.18, 0.16, 0.14)
		wheel.material_override = mat
		body.add_child(wheel)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.55, 0.0), Vector3(1.9, 1.1, 1.2))


static func container(host: Node3D, pos: Vector3, yaw: float, tint: Color, stacked: bool) -> void:
	_one_container(host, pos, yaw, tint)
	if stacked:
		_one_container(host, pos + Vector3(0.0, 2.48, 0.0), yaw, tint.darkened(0.08))


static func _one_container(host: Node3D, pos: Vector3, yaw: float, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "PortContainer"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 1.22, 0.0), Vector3(5.4, 2.44, 2.3), "rust", tint, 0.12, 1.0)
	for i in 8:
		var x := -2.4 + float(i) * 0.68
		ArenaBuilder._mesh_box(body, Vector3(x, 1.22, 1.18), Vector3(0.07, 2.2, 0.05), "metal", tint.darkened(0.28), 0.02, 1.0)
		ArenaBuilder._mesh_box(body, Vector3(x, 1.22, -1.18), Vector3(0.07, 2.2, 0.05), "metal", tint.darkened(0.28), 0.02, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 1.85, 1.2), Vector3(1.6, 0.32, 0.04), "metal", Color(0.93, 0.93, 0.88), 0.0, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(1.8, 0.7, 1.2), Vector3(0.7, 0.22, 0.04), "metal", Color(0.15, 0.15, 0.16), 0.0, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 2.48, 0.0), Vector3(5.45, 0.08, 2.35), "snow", Color(0.90, 0.93, 0.96), 0.6, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 1.22, 0.0), Vector3(5.4, 2.44, 2.3))


static func gantry(host: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "GantryCrane_%d_%d" % [int(round(pos.x)), int(round(pos.z))]
	root.position = pos
	host.add_child(root)
	var yellow := Color(0.94, 0.74, 0.12)
	var brace := Color(0.78, 0.58, 0.10)
	var dark := Color(0.18, 0.20, 0.23)
	for x in [-2.35, 2.35]:
		for z in [-1.2, 1.2]:
			_paint_box(root, Vector3(x, 4.35, z), Vector3(0.52, 8.7, 0.52), yellow, true)
			_paint_box(root, Vector3(x, 0.14, z), Vector3(0.92, 0.28, 0.92), dark, false)
	_paint_box(root, Vector3(0.0, 3.15, -1.2), Vector3(4.7, 0.16, 0.16), brace, false)
	_paint_box(root, Vector3(0.0, 3.15, 1.2), Vector3(4.7, 0.16, 0.16), brace, false)
	_paint_box(root, Vector3(-2.35, 3.15, 0.0), Vector3(0.16, 0.16, 2.4), brace, false)
	_paint_box(root, Vector3(2.35, 3.15, 0.0), Vector3(0.16, 0.16, 2.4), brace, false)
	_paint_box(root, Vector3(0.0, 8.85, 0.0), Vector3(5.6, 0.40, 2.9), yellow, false)
	_paint_box(root, Vector3(-1.35, 9.42, 0.0), Vector3(1.7, 0.78, 1.45), Color(0.20, 0.28, 0.36), false)
	_paint_box(root, Vector3(3.35, 8.62, 0.0), Vector3(6.2, 0.28, 0.42), yellow, false)
	_paint_box(root, Vector3(5.55, 6.85, 0.0), Vector3(0.07, 3.2, 0.07), dark, false)
	_paint_box(root, Vector3(5.55, 5.12, 0.0), Vector3(0.62, 0.30, 0.42), Color(0.32, 0.34, 0.36), false)


static func _paint_box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, collide: bool) -> void:
	var host: Node = parent
	var local := pos
	if collide:
		var body := StaticBody3D.new()
		body.position = pos
		parent.add_child(body)
		host = body
		local = Vector3.ZERO
		ArenaBuilder._collision_box(body, Vector3.ZERO, size)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = 0.22
	material.roughness = 0.46
	mesh_instance.material_override = material
	mesh_instance.position = local
	host.add_child(mesh_instance)


static func boat(host: Node3D, pos: Vector3, yaw: float, tint: Color) -> void:
	var root := Node3D.new()
	root.name = "Boat"
	root.position = pos
	root.rotation_degrees.y = yaw
	host.add_child(root)
	ArenaBuilder._mesh_box(root, Vector3(0.0, 0.15, 0.0), Vector3(5.4, 0.7, 1.7), "wood", tint, 0.08, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(-0.3, 0.85, 0.0), Vector3(2.0, 0.8, 1.25), "wood", tint.lightened(0.12), 0.05, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(1.6, 0.7, 0.0), Vector3(1.2, 0.35, 1.4), "wood", tint.darkened(0.1), 0.05, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(-0.3, 1.7, 0.0), Vector3(0.08, 1.1, 0.08), "metal", Color(0.75, 0.76, 0.78), 0.0, 1.0)


static func forklift(host: Node3D, pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Forklift"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(-0.15, 0.55, 0.0), Vector3(1.5, 0.85, 1.05), "metal", Color(0.88, 0.64, 0.12), 0.06, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(-0.35, 1.15, 0.0), Vector3(0.9, 0.55, 0.95), "metal", Color(0.2, 0.22, 0.24), 0.04, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.95, 0.85, 0.0), Vector3(0.12, 1.5, 0.12), "metal", Color(0.25, 0.25, 0.27), 0.0, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(1.25, 0.18, -0.28), Vector3(0.7, 0.08, 0.1), "metal", Color(0.3, 0.3, 0.32), 0.0, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(1.25, 0.18, 0.28), Vector3(0.7, 0.08, 0.1), "metal", Color(0.3, 0.3, 0.32), 0.0, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.15, 0.6, 0.0), Vector3(2.0, 1.2, 1.15))


static func bollard(host: Node3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Bollard"
	body.position = pos
	host.add_child(body)
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.16
	mesh.bottom_radius = 0.2
	mesh.height = 0.75
	mesh.radial_segments = 10
	mesh_instance.mesh = mesh
	mesh_instance.position.y = 0.38
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.19, 0.2)
	mesh_instance.material_override = mat
	body.add_child(mesh_instance)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.38, 0.0), Vector3(0.4, 0.75, 0.4))


static func gazebo(host: Node3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Gazebo"
	body.position = pos
	host.add_child(body)
	for x in [-1.35, 1.35]:
		for z in [-1.35, 1.35]:
			ArenaBuilder._mesh_box(body, Vector3(x, 1.25, z), Vector3(0.16, 2.5, 0.16), "wood", Color(0.55, 0.36, 0.22), 0.1, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.12, 0.0), Vector3(3.2, 0.16, 3.2), "wood", Color(0.62, 0.46, 0.30), 0.15, 1.0)
	_roof(body, Vector3(0.0, 2.85, 0.0), Vector3(3.8, 1.1, 3.8), Color(0.72, 0.28, 0.24))
	ArenaBuilder._collision_box(body, Vector3(0.0, 1.3, 0.0), Vector3(3.0, 2.6, 3.0))


static func kiosk(host: Node3D, pos: Vector3, yaw: float, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "Kiosk"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 1.15, 0.0), Vector3(2.6, 2.3, 2.2), "wood", tint, 0.15, 1.1)
	_roof(body, Vector3(0.0, 2.55, 0.0), Vector3(3.0, 0.9, 2.6), Color(0.92, 0.94, 0.97))
	ArenaBuilder._mesh_box(body, Vector3(0.0, 1.15, 1.14), Vector3(1.6, 0.9, 0.08), "wood", Color(0.35, 0.22, 0.12), 0.05, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 1.7, 1.16), Vector3(1.8, 0.18, 0.06), "metal", Color(0.95, 0.82, 0.28), 0.0, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 1.2, 0.0), Vector3(2.6, 2.4, 2.2))


static func bench(host: Node3D, pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Bench"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.42, 0.0), Vector3(1.8, 0.12, 0.5), "wood", Color(0.52, 0.34, 0.20), 0.15, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.72, -0.2), Vector3(1.8, 0.4, 0.1), "wood", Color(0.48, 0.30, 0.18), 0.1, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(-0.7, 0.2, 0.0), Vector3(0.1, 0.4, 0.4), "metal", Color(0.25, 0.26, 0.28), 0.0, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.7, 0.2, 0.0), Vector3(0.1, 0.4, 0.4), "metal", Color(0.25, 0.26, 0.28), 0.0, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.4, 0.0), Vector3(1.8, 0.8, 0.55))


static func snowman(host: Node3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Snowman"
	body.position = pos
	host.add_child(body)
	for part in [[0.42, 0.42], [1.05, 0.32], [1.52, 0.22]]:
		var ball := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = float(part[1])
		mesh.height = float(part[1]) * 2.0
		mesh.radial_segments = 12
		mesh.rings = 8
		ball.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.97, 1.0)
		ball.material_override = mat
		ball.position = Vector3(0.0, float(part[0]), 0.0)
		body.add_child(ball)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 1.78, 0.0), Vector3(0.28, 0.22, 0.28), "wood", Color(0.15, 0.15, 0.16), 0.0, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.75, 0.0), Vector3(0.9, 1.5, 0.9))


static func barracks(host: Node3D, pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.name = "Barracks"
	root.position = pos
	root.rotation_degrees.y = yaw
	host.add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	var khaki := Color(0.42, 0.48, 0.30)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 1.35, 0.0), Vector3(6.2, 2.7, 3.8), "concrete", khaki, 0.2, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 1.35, 0.0), Vector3(6.2, 2.7, 3.8))
	_roof(root, Vector3(0.0, 3.05, 0.0), Vector3(6.7, 1.15, 4.3), Color(0.34, 0.38, 0.28))
	ArenaBuilder._mesh_box(root, Vector3(0.0, 0.95, 1.94), Vector3(0.85, 1.7, 0.08), "metal", Color(0.22, 0.26, 0.18), 0.0, 1.0)
	for x in [-2.0, -0.7, 0.7, 2.0]:
		ArenaBuilder._mesh_box(root, Vector3(x, 1.55, 1.94), Vector3(0.7, 0.55, 0.06), "metal", Color(0.55, 0.62, 0.48), 0.0, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(0.0, 2.55, 1.96), Vector3(5.6, 0.18, 0.06), "metal", Color(0.28, 0.32, 0.22), 0.0, 1.0)


static func hangar(host: Node3D, pos: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.name = "Hangar"
	root.position = pos
	root.rotation_degrees.y = yaw
	host.add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	var paint := Color(0.36, 0.42, 0.30)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 2.15, 0.0), Vector3(6.4, 4.3, 7.2), "metal", paint, 0.12, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 2.15, 0.0), Vector3(6.4, 4.3, 7.2))
	_roof(root, Vector3(0.0, 4.7, 0.0), Vector3(7.0, 1.4, 7.8), Color(0.30, 0.34, 0.26))
	ArenaBuilder._mesh_box(root, Vector3(0.0, 1.7, 3.64), Vector3(3.6, 3.0, 0.1), "metal", Color(0.22, 0.24, 0.18), 0.0, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(0.0, 3.35, 3.68), Vector3(3.8, 0.16, 0.08), "metal", Color(0.75, 0.7, 0.28), 0.0, 1.0)


static func sandbags(host: Node3D, pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Sandbags"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	var sand := Color(0.62, 0.55, 0.34)
	for row in 3:
		for i in 4:
			var x := -1.35 + float(i) * 0.9
			var y := 0.22 + float(row) * 0.32
			ArenaBuilder._mesh_box(body, Vector3(x, y, 0.0), Vector3(0.82, 0.28, 0.55), "concrete", sand.darkened(float(row) * 0.04), 0.08, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.55, 0.0), Vector3(3.6, 1.1, 0.7))


static func jersey(host: Node3D, pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.name = "ConcreteBarrier"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.28, 0.0), Vector3(2.3, 0.56, 0.7), "concrete", Color(0.62, 0.63, 0.60), 0.1, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.78, 0.0), Vector3(2.3, 0.5, 0.38), "concrete", Color(0.70, 0.71, 0.68), 0.08, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.55, 0.0), Vector3(2.3, 1.1, 0.7))


static func truck(host: Node3D, pos: Vector3, yaw: float, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "MilitaryTruck"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(-0.7, 0.85, 0.0), Vector3(2.8, 1.15, 1.7), "metal", tint, 0.08, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(-0.7, 1.55, 0.0), Vector3(2.6, 0.35, 1.55), "wood", tint.darkened(0.12), 0.05, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(1.45, 1.05, 0.0), Vector3(1.3, 1.15, 1.6), "metal", tint.lightened(0.05), 0.06, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(1.7, 1.25, 0.82), Vector3(0.7, 0.45, 0.06), "metal", Color(0.45, 0.55, 0.62), 0.0, 1.0)
	for x in [-1.4, 0.2, 1.5]:
		for z in [-0.85, 0.85]:
			var wheel := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.32
			mesh.bottom_radius = 0.32
			mesh.height = 0.22
			mesh.radial_segments = 10
			wheel.mesh = mesh
			wheel.rotation_degrees.z = 90.0
			wheel.position = Vector3(x, 0.32, z)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.12, 0.12, 0.12)
			wheel.material_override = mat
			body.add_child(wheel)
	ArenaBuilder._collision_box(body, Vector3(0.15, 0.9, 0.0), Vector3(4.4, 1.8, 1.8))


static func jeep(host: Node3D, pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Jeep"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	var tint := Color(0.32, 0.38, 0.24)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.55, 0.0), Vector3(2.4, 0.7, 1.3), "metal", tint, 0.06, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(-0.15, 1.05, 0.0), Vector3(1.3, 0.45, 1.2), "metal", tint.lightened(0.06), 0.04, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.85, 0.7, 0.0), Vector3(0.7, 0.35, 1.15), "metal", tint.darkened(0.08), 0.04, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.6, 0.0), Vector3(2.5, 1.2, 1.4))


static func fuel_barrel(host: Node3D, pos: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "FuelBarrel"
	body.position = pos
	host.add_child(body)
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.32
	mesh.bottom_radius = 0.34
	mesh.height = 0.95
	mesh.radial_segments = 12
	mesh_instance.mesh = mesh
	mesh_instance.position.y = 0.48
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.45
	mesh_instance.material_override = mat
	body.add_child(mesh_instance)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.48, 0.0), Vector3(0.68, 0.95, 0.68))


static func camo_net(host: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "CamoNet"
	root.position = pos
	host.add_child(root)
	ArenaBuilder._mesh_box(root, Vector3(0.0, 1.85, 0.0), Vector3(3.0, 0.06, 2.6), "wood", Color(0.28, 0.38, 0.22), 0.05, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(0.4, 1.78, 0.3), Vector3(1.4, 0.05, 1.1), "wood", Color(0.40, 0.36, 0.22), 0.05, 1.0)
	ArenaBuilder._solid_box(root, Vector3(-1.3, 0.9, -1.1), Vector3(0.1, 1.8, 0.1), "metal", Color(0.28, 0.3, 0.26), 0.0, 1.0)
	ArenaBuilder._solid_box(root, Vector3(1.3, 0.9, 1.1), Vector3(0.1, 1.8, 0.1), "metal", Color(0.28, 0.3, 0.26), 0.0, 1.0)
	ArenaBuilder._solid_box(root, Vector3(-1.3, 0.9, 1.1), Vector3(0.1, 1.8, 0.1), "metal", Color(0.28, 0.3, 0.26), 0.0, 1.0)
	ArenaBuilder._solid_box(root, Vector3(1.3, 0.9, -1.1), Vector3(0.1, 1.8, 0.1), "metal", Color(0.28, 0.3, 0.26), 0.0, 1.0)


static func watchtower(host: Node3D, pos: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Watchtower"
	root.position = pos
	host.add_child(root)
	var paint := Color(0.38, 0.42, 0.32)
	for x in [-0.85, 0.85]:
		for z in [-0.85, 0.85]:
			ArenaBuilder._solid_box(root, Vector3(x, 2.1, z), Vector3(0.18, 4.2, 0.18), "wood", Color(0.40, 0.32, 0.22), 0.05, 1.0)
	ArenaBuilder._solid_box(root, Vector3(0.0, 4.25, 0.0), Vector3(2.6, 0.18, 2.6), "wood", Color(0.46, 0.38, 0.26), 0.08, 1.0)
	ArenaBuilder._mesh_box(root, Vector3(0.0, 5.05, 0.0), Vector3(2.3, 1.3, 2.3), "metal", paint, 0.06, 1.0)
	_roof(root, Vector3(0.0, 5.95, 0.0), Vector3(2.8, 0.7, 2.8), Color(0.30, 0.34, 0.26))
	var inward := -1.0 if pos.x > 0.0 else 1.0
	ArenaBuilder._ramp(root, Vector3(inward * 2.3, 1.05, 0.0), Vector3(2.6, 0.22, 1.3), -28.0 if inward < 0.0 else 28.0)


static func helipad(host: Node3D, pos: Vector3) -> void:
	var pad := MeshInstance3D.new()
	pad.name = "Helipad"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 3.1
	mesh.bottom_radius = 3.1
	mesh.height = 0.06
	mesh.radial_segments = 24
	pad.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.22, 0.24, 0.22)
	pad.material_override = mat
	pad.position = pos + Vector3(0.0, 0.03, 0.0)
	host.add_child(pad)
	var ring := MeshInstance3D.new()
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 2.7
	ring_mesh.bottom_radius = 2.7
	ring_mesh.height = 0.02
	ring.mesh = ring_mesh
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.86, 0.78, 0.22)
	ring.material_override = ring_mat
	ring.position = pos + Vector3(0.0, 0.07, 0.0)
	host.add_child(ring)
	var inner := MeshInstance3D.new()
	var inner_mesh := CylinderMesh.new()
	inner_mesh.top_radius = 2.45
	inner_mesh.bottom_radius = 2.45
	inner_mesh.height = 0.025
	inner.mesh = inner_mesh
	inner.material_override = mat
	inner.position = pos + Vector3(0.0, 0.08, 0.0)
	host.add_child(inner)
	ArenaBuilder._mesh_box(host, pos + Vector3(0.0, 0.1, 0.0), Vector3(0.28, 0.02, 1.7), "metal", Color(0.92, 0.86, 0.28), 0.0, 1.0)
	ArenaBuilder._mesh_box(host, pos + Vector3(0.0, 0.1, 0.0), Vector3(1.7, 0.02, 0.28), "metal", Color(0.92, 0.86, 0.28), 0.0, 1.0)


static func barbed_fence(host: Node3D, pos: Vector3, length: float, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.name = "ChainFence"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	var posts := int(length / 1.4) + 1
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.08, 2.1, 0.08)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = post_mesh
	multi.instance_count = posts
	for i in posts:
		var x := -length * 0.5 + float(i) * (length / float(maxi(posts - 1, 1)))
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, 1.05, 0.0)))
	var post_instances := MultiMeshInstance3D.new()
	post_instances.multimesh = multi
	var post_mat := StandardMaterial3D.new()
	post_mat.albedo_color = Color(0.55, 0.57, 0.52)
	post_instances.material_override = post_mat
	body.add_child(post_instances)
	var link := MeshInstance3D.new()
	var link_mesh := BoxMesh.new()
	link_mesh.size = Vector3(length, 1.7, 0.04)
	link.mesh = link_mesh
	link.position.y = 0.95
	var link_mat := StandardMaterial3D.new()
	link_mat.albedo_color = Color(0.62, 0.66, 0.60, 0.35)
	link_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	link.material_override = link_mat
	body.add_child(link)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 1.85, 0.0), Vector3(length, 0.035, 0.035), "metal", Color(0.72, 0.73, 0.7), 0.0, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 2.05, 0.0), Vector3(length, 0.035, 0.035), "metal", Color(0.72, 0.73, 0.7), 0.0, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 1.05, 0.0), Vector3(length, 2.1, 0.16))


static func path(host: Node3D, pos: Vector3, size: Vector3, tint: Color) -> void:
	ArenaBuilder._mesh_box(host, pos, size, "concrete", tint, 0.12, 1.0)
