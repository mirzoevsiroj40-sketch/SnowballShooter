extends RefCounted

const SNOW_SHADER := preload("res://assets/world/snow_ground.gdshader")


static func build(host: Node3D) -> void:
	_add_ground(host)
	_add_boundary_buildings(host)
	_add_cover(host)
	_add_elevation(host)
	_add_dressing(host)


static func _add_ground(host: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "SnowGround"
	body.position = Vector3(0.0, -0.5, 0.0)
	host.add_child(body)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(32.0, 1.0, 32.0)
	mesh_instance.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = SNOW_SHADER
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(32.0, 1.0, 32.0)
	shape.shape = box
	body.add_child(shape)


static func _add_boundary_buildings(host: Node3D) -> void:
	# Low industrial sheds and brick blocks form the yard walls.
	_building(host, Vector3(0.0, 1.7, -16.4), Vector3(32.4, 3.4, 1.6), Color(0.62, 0.30, 0.24), Color(0.40, 0.18, 0.14))
	_building(host, Vector3(0.0, 1.7, 16.4), Vector3(32.4, 3.4, 1.6), Color(0.58, 0.32, 0.26), Color(0.38, 0.20, 0.16))
	_building(host, Vector3(-16.4, 1.9, 0.0), Vector3(1.6, 3.8, 32.4), Color(0.42, 0.45, 0.48), Color(0.28, 0.30, 0.33))
	_building(host, Vector3(16.4, 1.9, 0.0), Vector3(1.6, 3.8, 32.4), Color(0.60, 0.32, 0.26), Color(0.40, 0.20, 0.16))
	_building(host, Vector3(-11.6, 1.55, -12.4), Vector3(6.4, 3.1, 4.2), Color(0.66, 0.32, 0.24), Color(0.42, 0.18, 0.14))
	_building(host, Vector3(11.4, 1.45, 12.2), Vector3(6.0, 2.9, 4.0), Color(0.44, 0.47, 0.50), Color(0.30, 0.32, 0.35))
	_shed(host, Vector3(11.8, 0.0, -12.0))


static func _add_cover(host: Node3D) -> void:
	_dumpster(host, Vector3(-6.4, 0.0, 1.6), 12.0)
	_dumpster(host, Vector3(6.8, 0.0, -3.4), -18.0)
	_crate(host, Vector3(-3.4, 0.0, -3.6), 0.95)
	_crate(host, Vector3(-2.3, 0.0, -3.5), 0.78)
	_crate(host, Vector3(3.6, 0.0, 3.2), 0.9)
	_concrete(host, Vector3(0.2, 0.0, -4.6), Vector3(2.6, 1.15, 0.7))
	# Keep a solid cover block on the old auto-run safety probe at (5, -2).
	_concrete(host, Vector3(5.0, 0.0, -2.0), Vector3(2.4, 1.3, 1.5))
	_concrete(host, Vector3(-8.4, 0.0, 5.4), Vector3(1.8, 1.05, 0.65))
	_pipe(host, Vector3(-9.6, 0.42, -2.2), 3.4, 90.0)
	_pipe(host, Vector3(8.8, 0.38, 5.6), 2.8, 0.0)
	_barrel(host, Vector3(4.8, 0.0, -6.6))
	_barrel(host, Vector3(5.5, 0.0, -6.3))
	_barrel(host, Vector3(-5.2, 0.0, 7.4))
	_fence(host, Vector3(-12.4, 0.0, 2.0), 6.5, 0.0)
	_fence(host, Vector3(12.2, 0.0, -1.5), 5.8, 0.0)
	_snow_pile(host, Vector3(-7.6, 0.0, -6.8), 1.15)
	_snow_pile(host, Vector3(7.2, 0.0, 8.2), 1.35)
	_snow_pile(host, Vector3(2.4, 0.0, 9.4), 0.9)


static func _add_elevation(host: Node3D) -> void:
	_solid_box(host, Vector3(9.4, 0.8, 1.6), Vector3(4.4, 1.6, 3.6), Color(0.62, 0.64, 0.66), 0.88)
	_ramp(host, Vector3(6.3, 0.42, 1.6), Vector3(2.6, 0.28, 2.4), -28.0)
	_snow_pile(host, Vector3(10.6, 1.6, 2.4), 0.7)


static func _add_dressing(host: Node3D) -> void:
	_window_strip(host, Vector3(-11.6, 2.15, -10.25), Vector3(4.6, 0.7, 0.08))
	_window_strip(host, Vector3(11.4, 2.05, 10.15), Vector3(4.2, 0.64, 0.08))
	_lamp(host, Vector3(-13.6, 0.0, -8.4))
	_lamp(host, Vector3(13.6, 0.0, 8.6))


static func _building(host: Node3D, pos: Vector3, size: Vector3, wall: Color, trim: Color) -> void:
	_solid_box(host, pos, size, wall, 0.9)
	var cap := MeshInstance3D.new()
	var cap_mesh := BoxMesh.new()
	cap_mesh.size = Vector3(size.x + 0.18, 0.16, size.z + 0.18)
	cap.mesh = cap_mesh
	cap.material_override = _mat(Color(0.93, 0.96, 0.99), 0.95)
	cap.position = pos + Vector3(0.0, size.y * 0.5 + 0.06, 0.0)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	host.add_child(cap)
	var band := MeshInstance3D.new()
	var band_mesh := BoxMesh.new()
	band_mesh.size = Vector3(size.x + 0.04, 0.18, size.z + 0.04)
	band.mesh = band_mesh
	band.material_override = _mat(trim, 0.86)
	band.position = pos + Vector3(0.0, -size.y * 0.28, 0.0)
	host.add_child(band)


static func _shed(host: Node3D, pos: Vector3) -> void:
	_solid_box(host, pos + Vector3(0.0, 1.15, 0.0), Vector3(3.4, 2.3, 2.8), Color(0.42, 0.30, 0.22), 0.84)
	var roof := MeshInstance3D.new()
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(3.8, 0.18, 3.2)
	roof.mesh = roof_mesh
	roof.material_override = _mat(Color(0.28, 0.34, 0.40), 0.7)
	roof.position = pos + Vector3(0.0, 2.38, 0.0)
	roof.rotation_degrees = Vector3(0.0, 0.0, 8.0)
	host.add_child(roof)
	var snow := MeshInstance3D.new()
	var snow_mesh := BoxMesh.new()
	snow_mesh.size = Vector3(3.7, 0.1, 3.1)
	snow.mesh = snow_mesh
	snow.material_override = _mat(Color(0.93, 0.96, 0.99), 0.96)
	snow.position = pos + Vector3(0.0, 2.50, 0.0)
	host.add_child(snow)


static func _dumpster(host: Node3D, pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	_mesh_box(body, Vector3(0.0, 0.62, 0.0), Vector3(2.1, 1.24, 1.15), Color(0.10, 0.52, 0.28), 0.55)
	_mesh_box(body, Vector3(0.0, 1.28, 0.0), Vector3(2.16, 0.12, 1.2), Color(0.12, 0.34, 0.22), 0.55)
	_collision_box(body, Vector3(0.0, 0.64, 0.0), Vector3(2.1, 1.28, 1.15))


static func _crate(host: Node3D, pos: Vector3, size: float) -> void:
	_solid_box(host, pos + Vector3(0.0, size * 0.5, 0.0), Vector3(size, size, size), Color(0.62, 0.46, 0.28), 0.8)


static func _concrete(host: Node3D, pos: Vector3, size: Vector3) -> void:
	_solid_box(host, pos + Vector3(0.0, size.y * 0.5, 0.0), size, Color(0.66, 0.68, 0.70), 0.9)


static func _pipe(host: Node3D, pos: Vector3, length: float, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.28
	mesh.bottom_radius = 0.28
	mesh.height = length
	mesh.radial_segments = 10
	mesh_instance.mesh = mesh
	mesh_instance.rotation_degrees.z = 90.0
	mesh_instance.material_override = _mat(Color(0.42, 0.46, 0.50), 0.48, 0.35)
	body.add_child(mesh_instance)
	_collision_box(body, Vector3.ZERO, Vector3(length, 0.56, 0.56))


static func _barrel(host: Node3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	host.add_child(body)
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.32
	mesh.bottom_radius = 0.34
	mesh.height = 0.92
	mesh.radial_segments = 10
	mesh_instance.mesh = mesh
	mesh_instance.position.y = 0.46
	mesh_instance.material_override = _mat(Color(0.55, 0.22, 0.16), 0.58, 0.2)
	body.add_child(mesh_instance)
	var band := MeshInstance3D.new()
	var band_mesh := CylinderMesh.new()
	band_mesh.top_radius = 0.35
	band_mesh.bottom_radius = 0.35
	band_mesh.height = 0.08
	band.mesh = band_mesh
	band.position.y = 0.5
	band.material_override = _mat(Color(0.78, 0.80, 0.82), 0.4, 0.55)
	body.add_child(band)
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.34
	cyl.height = 0.92
	shape.shape = cyl
	shape.position.y = 0.46
	body.add_child(shape)


static func _fence(host: Node3D, pos: Vector3, length: float, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	var posts := int(length / 1.3) + 1
	for i in posts:
		var x := -length * 0.5 + float(i) * (length / float(maxi(posts - 1, 1)))
		_mesh_box(body, Vector3(x, 0.7, 0.0), Vector3(0.1, 1.4, 0.1), Color(0.38, 0.40, 0.42), 0.7)
	_mesh_box(body, Vector3(0.0, 1.15, 0.0), Vector3(length, 0.08, 0.06), Color(0.46, 0.48, 0.50), 0.65)
	_mesh_box(body, Vector3(0.0, 0.55, 0.0), Vector3(length, 0.08, 0.06), Color(0.46, 0.48, 0.50), 0.65)
	_collision_box(body, Vector3(0.0, 0.7, 0.0), Vector3(length, 1.4, 0.16))


static func _snow_pile(host: Node3D, pos: Vector3, radius: float) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 0.85
	mesh.radial_segments = 10
	mesh.rings = 6
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _mat(Color(0.93, 0.96, 0.99), 0.97)
	mesh_instance.position = pos + Vector3(0.0, radius * 0.22, 0.0)
	mesh_instance.scale = Vector3(1.15, 0.55, 1.05)
	host.add_child(mesh_instance)


static func _ramp(host: Node3D, pos: Vector3, size: Vector3, pitch: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.x = pitch
	host.add_child(body)
	_mesh_box(body, Vector3.ZERO, size, Color(0.70, 0.72, 0.74), 0.88)
	_collision_box(body, Vector3.ZERO, size)


static func _lamp(host: Node3D, pos: Vector3) -> void:
	var pole := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.06
	mesh.bottom_radius = 0.08
	mesh.height = 3.2
	pole.mesh = mesh
	pole.position = pos + Vector3(0.0, 1.6, 0.0)
	pole.material_override = _mat(Color(0.22, 0.24, 0.26), 0.5, 0.4)
	host.add_child(pole)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.16
	head_mesh.height = 0.32
	head.mesh = head_mesh
	var mat := _mat(Color(1.0, 0.96, 0.82), 0.3)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.94, 0.75)
	mat.emission_energy_multiplier = 1.4
	head.material_override = mat
	head.position = pos + Vector3(0.0, 3.25, 0.0)
	host.add_child(head)


static func _window_strip(host: Node3D, pos: Vector3, size: Vector3) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var mat := _mat(Color(0.55, 0.74, 0.88), 0.18, 0.15)
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.55, 0.72)
	mat.emission_energy_multiplier = 0.35
	mesh_instance.material_override = mat
	mesh_instance.position = pos
	host.add_child(mesh_instance)


static func _solid_box(host: Node3D, pos: Vector3, size: Vector3, color: Color, roughness: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	host.add_child(body)
	_mesh_box(body, Vector3.ZERO, size, color, roughness)
	_collision_box(body, Vector3.ZERO, size)


static func _mesh_box(parent: Node, pos: Vector3, size: Vector3, color: Color, roughness: float) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = _mat(color, roughness)
	mesh_instance.position = pos
	parent.add_child(mesh_instance)


static func _collision_box(parent: Node, pos: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = pos
	parent.add_child(shape)


static func _mat(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material
