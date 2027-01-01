extends RefCounted

const ArenaBuilder = preload("res://scripts/arena_builder.gd")
const MapKit = preload("res://scripts/map_kit.gd")


static func build(host: Node3D) -> void:
	MapKit.ground(host, Vector3(32.0, 1.0, 36.0), "concrete", Color(0.58, 0.60, 0.62))
	_water(host)
	ArenaBuilder._building(host, Vector3(-13.6, 2.3, 0.0), Vector3(2.6, 4.6, 26.0), "metal", Color(0.38, 0.44, 0.48))
	ArenaBuilder._mesh_box(host, Vector3(-12.2, 2.4, -6.0), Vector3(0.08, 1.4, 3.2), "metal", Color(0.22, 0.24, 0.26), 0.0, 1.0)
	ArenaBuilder._mesh_box(host, Vector3(-12.2, 2.4, 6.0), Vector3(0.08, 1.4, 3.2), "metal", Color(0.22, 0.24, 0.26), 0.0, 1.0)
	var stacks := [
		[Vector3(-8.0, 0.0, -9.0), 0.0, Color(0.74, 0.20, 0.16), true],
		[Vector3(-8.0, 0.0, -3.2), 0.0, Color(0.16, 0.38, 0.66), false],
		[Vector3(-8.0, 0.0, 3.0), 0.0, Color(0.84, 0.58, 0.12), true],
		[Vector3(-8.0, 0.0, 8.8), 0.0, Color(0.18, 0.50, 0.32), true],
		[Vector3(-1.4, 0.0, -6.2), 0.0, Color(0.52, 0.26, 0.60), false],
		[Vector3(-1.4, 0.0, -3.0), 0.0, Color(0.72, 0.34, 0.16), true],
		[Vector3(-1.4, 0.0, 3.2), 0.0, Color(0.16, 0.44, 0.60), false],
		[Vector3(-1.4, 0.0, 6.2), 0.0, Color(0.70, 0.40, 0.14), false],
		[Vector3(5.4, 0.0, -6.4), 0.0, Color(0.20, 0.34, 0.52), false],
		[Vector3(-8.0, 0.0, -11.4), 90.0, Color(0.42, 0.24, 0.48), false],
		[Vector3(5.4, 0.0, -2.8), 0.0, Color(0.64, 0.22, 0.18), true],
		[Vector3(5.4, 0.0, 3.0), 0.0, Color(0.78, 0.62, 0.16), true],
		[Vector3(5.4, 0.0, 6.4), 0.0, Color(0.22, 0.46, 0.40), false],
		[Vector3(-8.0, 0.0, 11.4), 90.0, Color(0.55, 0.28, 0.18), false],
	]
	for row in stacks:
		MapKit.container(host, row[0], float(row[1]), row[2], bool(row[3]))
	MapKit.gantry(host, Vector3(9.6, 0.0, -11.4))
	MapKit.gantry(host, Vector3(9.6, 0.0, 11.2))
	MapKit.boat(host, Vector3(16.6, -0.15, -7.2), 6.0, Color(0.78, 0.80, 0.84))
	MapKit.boat(host, Vector3(16.8, -0.15, 1.2), -4.0, Color(0.55, 0.22, 0.18))
	MapKit.boat(host, Vector3(16.4, -0.15, 8.4), 10.0, Color(0.28, 0.40, 0.55))
	for z in [-11.0, -7.0, -3.0, 1.0, 5.0, 9.0]:
		MapKit.bollard(host, Vector3(12.0, 0.0, z))
	MapKit.forklift(host, Vector3(-4.6, 0.0, 8.6), 12.0)
	MapKit.forklift(host, Vector3(2.0, 0.0, -6.0), -18.0)
	MapKit.forklift(host, Vector3(-4.8, 0.0, -0.4), 90.0)
	ArenaBuilder._pallet_stack(host, Vector3(-11.0, 0.0, 1.4))
	ArenaBuilder._pallet_stack(host, Vector3(-11.0, 0.0, -1.6))
	ArenaBuilder._pallet_stack(host, Vector3(2.2, 0.0, 0.2))
	ArenaBuilder._pallet_stack(host, Vector3(8.6, 0.0, -0.2))
	ArenaBuilder._pallet_stack(host, Vector3(-4.6, 0.0, 9.6))
	for patch in [Vector3(-4.8, 0.04, 2.4), Vector3(2.0, 0.04, 5.6), Vector3(-10.4, 0.04, 8.2), Vector3(8.4, 0.04, 6.4), Vector3(-4.4, 0.04, -8.2), Vector3(8.2, 0.04, -8.0)]:
		ArenaBuilder._snow_pile(host, patch, 0.65)
	ArenaBuilder._barrel(host, Vector3(-11.0, 0.0, 4.4))
	ArenaBuilder._barrel(host, Vector3(-11.0, 0.0, 5.1))
	ArenaBuilder._barrel(host, Vector3(8.8, 0.0, 5.6))
	ArenaBuilder._crate(host, Vector3(8.6, 0.0, -5.4), 0.85)
	ArenaBuilder._crate(host, Vector3(9.4, 0.0, -5.2), 0.7)
	ArenaBuilder._lamp(host, Vector3(-11.4, 0.0, 12.0))
	ArenaBuilder._lamp(host, Vector3(-11.4, 0.0, -12.0))
	ArenaBuilder._lamp(host, Vector3(11.2, 0.0, 0.0))


static func _water(host: Node3D) -> void:
	var water := MeshInstance3D.new()
	water.name = "Water"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(8.0, 0.2, 36.0)
	water.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.36, 0.55)
	mat.roughness = 0.12
	mat.metallic = 0.15
	water.material_override = mat
	water.position = Vector3(16.4, -0.18, 0.0)
	host.add_child(water)
	ArenaBuilder._invisible_wall(host, Vector3(13.2, 2.0, 0.0), Vector3(0.6, 4.0, 34.0))
	ArenaBuilder._solid_box(host, Vector3(12.7, 0.28, 0.0), Vector3(0.55, 0.56, 32.0), "concrete", Color(0.50, 0.52, 0.54), 0.12, 1.0)
