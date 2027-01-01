extends RefCounted

const SNOW_SHADER := preload("res://assets/world/snow_ground.gdshader")
const PROP_SHADER := preload("res://assets/world/prop_surface.gdshader")

static var _snow_material: ShaderMaterial
static var _pbr_materials: Dictionary = {}

const TEX := {
	"brick": ["res://assets/world/textures/brick_diffuse.jpg", "res://assets/world/textures/brick_nor.jpg", "res://assets/world/textures/brick_rough.jpg"],
	"concrete": ["res://assets/world/textures/concrete_diffuse.jpg", "res://assets/world/textures/concrete_nor.jpg", "res://assets/world/textures/concrete_rough.jpg"],
	"wood": ["res://assets/world/textures/wood_diffuse.jpg", "res://assets/world/textures/wood_nor.jpg", "res://assets/world/textures/wood_rough.jpg"],
	"rust": ["res://assets/world/textures/rust_diffuse.jpg", "res://assets/world/textures/rust_nor.jpg", "res://assets/world/textures/rust_rough.jpg"],
	"metal": ["res://assets/world/textures/metal_diffuse.jpg", "res://assets/world/textures/metal_nor.jpg", "res://assets/world/textures/metal_rough.jpg"],
	"snow": ["res://assets/world/textures/snow_diffuse.jpg", "res://assets/world/textures/snow_nor.jpg", "res://assets/world/textures/snow_rough.jpg"],
}


static func build(host: Node3D, map_id: String = "yard") -> void:
	match map_id:
		"village":
			preload("res://scripts/map_village.gd").build(host)
		"port":
			preload("res://scripts/map_port.gd").build(host)
		"park":
			preload("res://scripts/map_park.gd").build(host)
		"base":
			preload("res://scripts/map_base.gd").build(host)
		_:
			_add_ground(host)
			_add_boundary_buildings(host)
			_add_cover(host)
			_add_elevation(host)
			_add_dressing(host)
			_add_yard_props(host)
	if map_id != "yard":
		_add_invisible_bounds(host, 15.6)


static func _add_invisible_bounds(host: Node3D, edge: float) -> void:
	_invisible_wall(host, Vector3(0.0, 2.0, -edge), Vector3(edge * 2.0 + 1.2, 4.0, 0.6))
	_invisible_wall(host, Vector3(0.0, 2.0, edge), Vector3(edge * 2.0 + 1.2, 4.0, 0.6))
	_invisible_wall(host, Vector3(-edge, 2.0, 0.0), Vector3(0.6, 4.0, edge * 2.0 + 1.2))
	_invisible_wall(host, Vector3(edge, 2.0, 0.0), Vector3(0.6, 4.0, edge * 2.0 + 1.2))


static func _invisible_wall(host: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "InvisibleBound"
	body.position = pos
	host.add_child(body)
	_collision_box(body, Vector3.ZERO, size)


static func _add_ground(host: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "SnowGround"
	body.position = Vector3(0.0, -0.5, 0.0)
	host.add_child(body)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(32.0, 1.0, 32.0)
	mesh_instance.mesh = mesh
	_apply_fade_material(mesh_instance, _snow_material_shared())
	body.add_child(mesh_instance)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(32.0, 1.0, 32.0)
	shape.shape = box
	body.add_child(shape)


static func _add_boundary_buildings(host: Node3D) -> void:
	_building(host, Vector3(0.0, 1.7, -16.4), Vector3(32.4, 3.4, 1.6), "brick", Color(1.0, 0.92, 0.88))
	_building(host, Vector3(0.0, 1.7, 16.4), Vector3(32.4, 3.4, 1.6), "brick", Color(0.96, 0.90, 0.86))
	_building(host, Vector3(-16.4, 1.9, 0.0), Vector3(1.6, 3.8, 32.4), "concrete", Color(0.92, 0.93, 0.94))
	_building(host, Vector3(16.4, 1.9, 0.0), Vector3(1.6, 3.8, 32.4), "brick", Color(1.0, 0.90, 0.86))
	_building(host, Vector3(-11.6, 1.55, -12.4), Vector3(6.4, 3.1, 4.2), "brick", Color(1.0, 0.9, 0.86))
	_building(host, Vector3(11.4, 1.45, 12.2), Vector3(6.0, 2.9, 4.0), "concrete", Color(0.9, 0.91, 0.93))
	_shed(host, Vector3(11.8, 0.0, -12.0))
	_door(host, Vector3(-11.6, 0.0, -10.25))
	_door(host, Vector3(0.0, 0.0, -15.55))


static func _add_cover(host: Node3D) -> void:
	_dumpster(host, Vector3(-7.2, 0.0, -1.4), 18.0)
	_dumpster(host, Vector3(4.6, 0.0, 5.4), -28.0)
	_crate(host, Vector3(-3.4, 0.0, -3.6), 0.95)
	_crate(host, Vector3(-2.3, 0.0, -3.5), 0.78)
	_crate(host, Vector3(3.6, 0.0, 3.2), 0.9)
	_concrete(host, Vector3(0.2, 0.0, -4.6), Vector3(2.6, 1.15, 0.7))
	_concrete(host, Vector3(5.0, 0.0, -2.0), Vector3(2.4, 1.3, 1.5))
	_concrete(host, Vector3(-8.4, 0.0, 5.4), Vector3(1.8, 1.05, 0.65))
	_pipe(host, Vector3(-9.6, 0.42, -2.2), 3.4, 90.0)
	_pipe(host, Vector3(8.8, 0.38, 5.6), 2.8, 0.0)
	_barrel(host, Vector3(4.8, 0.0, -6.6))
	_barrel(host, Vector3(5.5, 0.0, -6.3))
	_barrel(host, Vector3(-5.2, 0.0, 7.4))
	_tires(host, Vector3(-4.6, 0.0, -8.2))
	_tires(host, Vector3(9.2, 0.0, -7.4))
	_fence(host, Vector3(-12.4, 0.0, 2.0), 6.5, 0.0)
	_fence(host, Vector3(12.2, 0.0, -1.5), 5.8, 0.0)
	_snow_pile(host, Vector3(-10.4, 0.0, -7.6), 1.05)
	_snow_pile(host, Vector3(12.0, 0.0, 5.4), 1.15)
	_snow_pile(host, Vector3(-11.2, 0.0, 8.6), 0.85)


static func _add_elevation(host: Node3D) -> void:
	_solid_box(host, Vector3(9.4, 0.8, 1.6), Vector3(4.4, 1.6, 3.6), "concrete", Color(0.92, 0.93, 0.94), 0.7, 1.4)
	_ramp(host, Vector3(6.3, 0.42, 1.6), Vector3(2.6, 0.28, 2.4), -28.0)
	_snow_pile(host, Vector3(10.8, 1.6, 2.6), 0.55)


static func _add_dressing(host: Node3D) -> void:
	_window_strip(host, Vector3(-11.6, 2.15, -10.25), Vector3(4.6, 0.7, 0.08))
	_window_strip(host, Vector3(-11.6, 2.15, -14.55), Vector3(4.6, 0.7, 0.08))
	_window_strip(host, Vector3(11.4, 2.05, 10.15), Vector3(4.2, 0.64, 0.08))
	_window_strip(host, Vector3(-4.5, 2.2, -15.55), Vector3(2.2, 0.7, 0.08))
	_window_strip(host, Vector3(4.5, 2.2, -15.55), Vector3(2.2, 0.7, 0.08))
	_window_strip(host, Vector3(-8.0, 2.25, 15.55), Vector3(2.4, 0.72, 0.08))
	_window_strip(host, Vector3(8.0, 2.25, 15.55), Vector3(2.4, 0.72, 0.08))
	_window_strip(host, Vector3(15.55, 2.3, 6.0), Vector3(0.08, 0.72, 2.2))
	_window_strip(host, Vector3(15.55, 2.3, -6.0), Vector3(0.08, 0.72, 2.2))
	_door(host, Vector3(0.0, 0.0, 15.55))
	_door(host, Vector3(15.55, 0.0, 2.0))
	_lamp(host, Vector3(-13.6, 0.0, -8.4))
	_lamp(host, Vector3(13.6, 0.0, 8.6))
	_lamp(host, Vector3(-13.4, 0.0, 8.2))
	_lamp(host, Vector3(8.2, 0.0, 7.6))


static func _add_yard_props(host: Node3D) -> void:
	_container(host, Vector3(-9.2, 0.0, -6.4), 8.0, Color(0.72, 0.22, 0.16))
	_container(host, Vector3(9.6, 0.0, 8.4), -14.0, Color(0.18, 0.38, 0.62))
	_container(host, Vector3(7.4, 0.0, -10.6), 90.0, Color(0.78, 0.55, 0.16))
	_pallet_stack(host, Vector3(-5.6, 0.0, 2.2))
	_pallet_stack(host, Vector3(2.2, 0.0, -6.8))
	_ac_unit(host, Vector3(-13.8, 0.0, 4.6))
	_ac_unit(host, Vector3(13.6, 0.0, -5.2))
	_pipe(host, Vector3(-12.4, 1.55, -8.8), 4.2, 0.0)
	_pipe(host, Vector3(12.6, 1.7, 3.4), 3.6, 90.0)
	_fence(host, Vector3(-13.8, 0.0, -2.4), 7.0, 0.0)
	_window_frame(host, Vector3(-8.0, 2.25, 15.48), Vector3(2.7, 0.98, 0.1))
	_window_frame(host, Vector3(8.0, 2.25, 15.48), Vector3(2.7, 0.98, 0.1))
	_window_frame(host, Vector3(-4.5, 2.2, -15.48), Vector3(2.5, 0.96, 0.1))
	_window_frame(host, Vector3(4.5, 2.2, -15.48), Vector3(2.5, 0.96, 0.1))
	_snow_ledge(host, Vector3(-11.6, 3.2, -12.4), Vector3(6.6, 0.1, 4.4))
	_snow_ledge(host, Vector3(11.4, 3.0, 12.2), Vector3(6.2, 0.1, 4.2))


static func _container(host: Node3D, pos: Vector3, yaw: float, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "ShippingContainer"
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	_mesh_box(body, Vector3(0.0, 1.2, 0.0), Vector3(5.4, 2.4, 2.2), "rust", tint, 0.28, 1.0)
	_snow_cap(body, Vector3(0.0, 2.46, 0.0), Vector3(5.5, 0.1, 2.3))
	_collision_box(body, Vector3(0.0, 1.2, 0.0), Vector3(5.4, 2.4, 2.2))


static func _pallet_stack(host: Node3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "PalletStack"
	body.position = pos
	host.add_child(body)
	_mesh_box(body, Vector3(0.0, 0.08, 0.0), Vector3(1.2, 0.16, 1.0), "wood", Color(0.72, 0.55, 0.34), 0.15, 1.0)
	_mesh_box(body, Vector3(0.0, 0.42, 0.0), Vector3(0.9, 0.52, 0.8), "wood", Color(0.86, 0.7, 0.48), 0.2, 1.0)
	_snow_cap(body, Vector3(0.0, 0.72, 0.0), Vector3(0.92, 0.06, 0.82))
	_collision_box(body, Vector3(0.0, 0.4, 0.0), Vector3(1.2, 0.8, 1.0))


static func _ac_unit(host: Node3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "AcUnit"
	body.position = pos
	host.add_child(body)
	_mesh_box(body, Vector3(0.0, 0.55, 0.0), Vector3(1.3, 1.1, 0.9), "metal", Color(0.62, 0.66, 0.7), 0.35, 1.0)
	_snow_cap(body, Vector3(0.0, 1.14, 0.0), Vector3(1.34, 0.08, 0.94))
	_collision_box(body, Vector3(0.0, 0.55, 0.0), Vector3(1.3, 1.1, 0.9))


static func _window_frame(host: Node3D, pos: Vector3, size: Vector3) -> void:
	var outward := 0.04 if pos.z >= 0.0 else -0.04
	var glass := Vector3(size.x * 0.72, size.y * 0.58, 0.06)
	_window_strip(host, pos + Vector3(0.0, 0.0, outward), glass)
	var bar := Color(0.22, 0.23, 0.25)
	_mesh_box(host, pos + Vector3(0.0, size.y * 0.42, outward), Vector3(size.x, 0.08, 0.08), "metal", bar, 0.08, 1.0)
	_mesh_box(host, pos + Vector3(0.0, -size.y * 0.42, outward), Vector3(size.x, 0.08, 0.08), "metal", bar, 0.08, 1.0)
	_mesh_box(host, pos + Vector3(-size.x * 0.46, 0.0, outward), Vector3(0.08, size.y, 0.08), "metal", bar, 0.08, 1.0)
	_mesh_box(host, pos + Vector3(size.x * 0.46, 0.0, outward), Vector3(0.08, size.y, 0.08), "metal", bar, 0.08, 1.0)


static func _snow_ledge(host: Node3D, pos: Vector3, size: Vector3) -> void:
	_snow_cap(host, pos, size)


static func _building(host: Node3D, pos: Vector3, size: Vector3, kind: String, tint: Color) -> void:
	_solid_box(host, pos, size, kind, tint, 0.55, 1.0)
	_snow_cap(host, pos + Vector3(0.0, size.y * 0.5 + 0.05, 0.0), Vector3(size.x + 0.16, 0.12, size.z + 0.16))


static func _shed(host: Node3D, pos: Vector3) -> void:
	_solid_box(host, pos + Vector3(0.0, 1.15, 0.0), Vector3(3.4, 2.3, 2.8), "wood", Color(0.92, 0.82, 0.7), 0.4, 1.6)
	_snow_cap(host, pos + Vector3(0.0, 2.42, 0.0), Vector3(3.7, 0.12, 3.1))
	_door(host, pos + Vector3(0.0, 0.0, 1.42))


static func _dumpster(host: Node3D, pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	_mesh_box(body, Vector3(0.0, 0.62, 0.0), Vector3(2.1, 1.24, 1.15), "rust", Color(0.35, 0.72, 0.42), 0.35, 1.3)
	_mesh_box(body, Vector3(0.0, 1.28, 0.0), Vector3(2.16, 0.12, 1.2), "metal", Color(0.7, 0.74, 0.72), 0.45, 1.1)
	_snow_cap(body, Vector3(0.0, 1.38, 0.0), Vector3(2.05, 0.08, 1.1))
	_collision_box(body, Vector3(0.0, 0.64, 0.0), Vector3(2.1, 1.28, 1.15))


static func _crate(host: Node3D, pos: Vector3, size: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0.0, size * 0.5, 0.0)
	host.add_child(body)
	_mesh_box(body, Vector3.ZERO, Vector3(size, size, size), "wood", Color(1.0, 0.92, 0.82), 0.3, 1.8)
	_snow_cap(body, Vector3(0.0, size * 0.5 + 0.03, 0.0), Vector3(size * 0.96, 0.06, size * 0.96))
	_collision_box(body, Vector3.ZERO, Vector3(size, size, size))


static func _concrete(host: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0.0, size.y * 0.5, 0.0)
	host.add_child(body)
	_mesh_box(body, Vector3.ZERO, size, "concrete", Color(0.9, 0.91, 0.92), 0.5, 1.2)
	_snow_cap(body, Vector3(0.0, size.y * 0.5 + 0.03, 0.0), Vector3(size.x * 0.98, 0.06, size.z * 0.98))
	_collision_box(body, Vector3.ZERO, size)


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
	mesh.radial_segments = 14
	mesh_instance.mesh = mesh
	mesh_instance.rotation_degrees.z = 90.0
	_apply_fade_material(mesh_instance, _pbr("metal", Color(0.78, 0.8, 0.82), 0.25, 1.4, 0.55))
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
	mesh.radial_segments = 14
	mesh_instance.mesh = mesh
	mesh_instance.position.y = 0.46
	_apply_fade_material(mesh_instance, _pbr("rust", Color(0.85, 0.45, 0.28), 0.3, 1.5, 0.35))
	body.add_child(mesh_instance)
	_snow_cap(body, Vector3(0.0, 0.94, 0.0), Vector3(0.62, 0.05, 0.62))
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.34
	cyl.height = 0.92
	shape.shape = cyl
	shape.position.y = 0.46
	body.add_child(shape)


static func _tires(host: Node3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	host.add_child(body)
	for i in 3:
		var tire := MeshInstance3D.new()
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.16
		mesh.outer_radius = 0.34
		mesh.rings = 10
		mesh.ring_segments = 8
		tire.mesh = mesh
		tire.position = Vector3(0.0, 0.12 + float(i) * 0.18, 0.0)
		_apply_fade_material(tire, _pbr("rust", Color(0.18, 0.18, 0.18), 0.15, 1.0, 0.05))
		body.add_child(tire)
	_collision_box(body, Vector3(0.0, 0.32, 0.0), Vector3(0.7, 0.64, 0.7))


static func _fence(host: Node3D, pos: Vector3, length: float, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = yaw
	host.add_child(body)
	var posts := int(length / 1.3) + 1
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.1, 1.4, 0.1)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = post_mesh
	multi.instance_count = posts
	for i in posts:
		var x := -length * 0.5 + float(i) * (length / float(maxi(posts - 1, 1)))
		multi.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, 0.7, 0.0)))
	var post_instances := MultiMeshInstance3D.new()
	post_instances.multimesh = multi
	post_instances.material_override = _pbr("metal", Color(0.55, 0.57, 0.6), 0.2, 1.0, 0.05)
	body.add_child(post_instances)
	_mesh_box(body, Vector3(0.0, 1.15, 0.0), Vector3(length, 0.08, 0.06), "metal", Color(0.62, 0.64, 0.66), 0.2, 2.0)
	_mesh_box(body, Vector3(0.0, 0.55, 0.0), Vector3(length, 0.08, 0.06), "metal", Color(0.62, 0.64, 0.66), 0.2, 2.0)
	_collision_box(body, Vector3(0.0, 0.7, 0.0), Vector3(length, 1.4, 0.16))


static func _snow_pile(host: Node3D, pos: Vector3, radius: float) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "SnowMound"
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 0.72
	mesh.radial_segments = 24
	mesh.rings = 12
	mesh_instance.mesh = mesh
	_apply_fade_material(mesh_instance, _snow_material_shared())
	mesh_instance.position = pos + Vector3(0.0, radius * 0.18, 0.0)
	mesh_instance.scale = Vector3(1.25, 0.62, 1.1)
	host.add_child(mesh_instance)


static func _ramp(host: Node3D, pos: Vector3, size: Vector3, pitch: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.x = pitch
	host.add_child(body)
	_mesh_box(body, Vector3.ZERO, size, "concrete", Color(0.88, 0.9, 0.92), 0.4, 1.0)
	_collision_box(body, Vector3.ZERO, size)


static func _lamp(host: Node3D, pos: Vector3) -> void:
	var pole := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.06
	mesh.bottom_radius = 0.08
	mesh.height = 3.2
	mesh.radial_segments = 10
	pole.mesh = mesh
	pole.position = pos + Vector3(0.0, 1.6, 0.0)
	_apply_fade_material(pole, _pbr("metal", Color(0.35, 0.36, 0.38), 0.2, 1.0, 0.6))
	host.add_child(pole)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.16
	head_mesh.height = 0.32
	head_mesh.radial_segments = 12
	head_mesh.rings = 8
	head.mesh = head_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.96, 0.82)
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
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.66, 0.82)
	mat.roughness = 0.12
	mat.metallic = 0.2
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.55, 0.72)
	mat.emission_energy_multiplier = 0.4
	mesh_instance.material_override = mat
	mesh_instance.position = pos
	host.add_child(mesh_instance)


static func _door(host: Node3D, pos: Vector3) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.9, 1.7, 0.08)
	mesh_instance.mesh = mesh
	_apply_fade_material(mesh_instance, _pbr("wood", Color(0.55, 0.38, 0.24), 0.2, 1.2, 0.05))
	mesh_instance.position = pos + Vector3(0.0, 0.85, 0.0)
	host.add_child(mesh_instance)


static func _snow_cap(parent: Node, pos: Vector3, size: Vector3) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	_apply_fade_material(mesh_instance, _snow_material_shared())
	mesh_instance.position = pos
	parent.add_child(mesh_instance)


static func _solid_box(host: Node3D, pos: Vector3, size: Vector3, kind: String, tint: Color, snow: float, uv_scale: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	host.add_child(body)
	_mesh_box(body, Vector3.ZERO, size, kind, tint, snow, uv_scale)
	_collision_box(body, Vector3.ZERO, size)


static func _mesh_box(parent: Node, pos: Vector3, size: Vector3, kind: String, tint: Color, snow: float, uv_scale: float) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	_apply_fade_material(mesh_instance, _pbr(kind, tint, snow, uv_scale, 0.05 if kind == "metal" or kind == "rust" else 0.0))
	mesh_instance.position = pos
	parent.add_child(mesh_instance)


static func _collision_box(parent: Node, pos: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = pos
	parent.add_child(shape)


static func _apply_fade_material(mesh_instance: MeshInstance3D, material: Material) -> void:
	mesh_instance.material_override = material


static func _snow_material_shared() -> ShaderMaterial:
	if _snow_material == null:
		_snow_material = ShaderMaterial.new()
		_snow_material.shader = SNOW_SHADER
		_snow_material.set_shader_parameter("snow_tex", load(TEX.snow[0]))
		_snow_material.set_shader_parameter("snow_nor", load(TEX.snow[1]))
		_snow_material.set_shader_parameter("asphalt_tex", load("res://assets/world/textures/asphalt_diffuse.jpg"))
		_snow_material.set_shader_parameter("asphalt_nor", load("res://assets/world/textures/asphalt_nor.jpg"))
	return _snow_material


static func _world_tile_scale(kind: String) -> float:
	# Brick texture has about 16 courses. 0.25 repeats/m makes each brick about 0.25 m tall.
	match kind:
		"brick":
			return 0.25
		"wood":
			return 0.55
		"concrete":
			return 0.40
		"rust", "metal":
			return 0.50
		_:
			return 0.35


static func _pbr(kind: String, tint: Color, snow: float, uv_scale: float, metallic: float) -> ShaderMaterial:
	var tile := _world_tile_scale(kind)
	var key := "%s|%s|%.2f|%.2f|%.2f" % [kind, tint.to_html(), snow, tile, metallic]
	if _pbr_materials.has(key):
		return _pbr_materials[key]
	var material := ShaderMaterial.new()
	material.shader = PROP_SHADER
	var paths: Array = TEX[kind]
	material.set_shader_parameter("albedo_tex", load(paths[0]))
	material.set_shader_parameter("normal_tex", load(paths[1]))
	material.set_shader_parameter("rough_tex", load(paths[2]))
	material.set_shader_parameter("snow_tex", load(TEX.snow[0]))
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("snow_amount", snow)
	material.set_shader_parameter("uv_scale", tile)
	material.set_shader_parameter("metallic_value", metallic)
	_pbr_materials[key] = material
	return material
