extends RefCounted

const ArenaBuilder = preload("res://scripts/arena_builder.gd")
const MapKit = preload("res://scripts/map_kit.gd")


static func build(host: Node3D) -> void:
	MapKit.ground(host, Vector3(36.0, 1.0, 36.0), "snow", Color(0.86, 0.92, 0.96))
	MapKit.path(host, Vector3(0.0, 0.03, 9.2), Vector3(3.4, 0.05, 6.6), Color(0.55, 0.50, 0.44))
	MapKit.path(host, Vector3(0.0, 0.03, -9.2), Vector3(3.4, 0.05, 6.6), Color(0.55, 0.50, 0.44))
	MapKit.path(host, Vector3(-8.6, 0.03, 0.0), Vector3(5.2, 0.05, 2.8), Color(0.55, 0.50, 0.44))
	MapKit.path(host, Vector3(8.6, 0.03, 0.0), Vector3(5.2, 0.05, 2.8), Color(0.55, 0.50, 0.44))
	MapKit.path(host, Vector3(-8.2, 0.03, 8.2), Vector3(2.4, 0.05, 6.0), Color(0.52, 0.48, 0.42))
	MapKit.path(host, Vector3(8.2, 0.03, -8.2), Vector3(2.4, 0.05, 6.0), Color(0.52, 0.48, 0.42))
	_rink(host)
	MapKit.gazebo(host, Vector3(-9.6, 0.0, -8.8))
	MapKit.gazebo(host, Vector3(9.6, 0.0, 8.8))
	var firs := [
		[Vector3(-12.6, 0.0, -12.0), 1.15], [Vector3(-12.4, 0.0, 12.0), 1.05],
		[Vector3(12.6, 0.0, -12.0), 1.1], [Vector3(12.4, 0.0, 12.0), 1.2],
		[Vector3(-12.8, 0.0, -5.2), 0.95], [Vector3(-12.6, 0.0, 5.0), 1.0],
		[Vector3(12.8, 0.0, -5.0), 1.05], [Vector3(12.6, 0.0, 5.2), 0.95],
		[Vector3(-8.4, 0.0, -12.8), 1.0], [Vector3(8.4, 0.0, -12.8), 1.1],
		[Vector3(-8.4, 0.0, 12.8), 1.05], [Vector3(8.4, 0.0, 12.8), 1.0],
		[Vector3(-8.6, 0.0, 4.4), 0.9], [Vector3(8.6, 0.0, -4.4), 0.95],
		[Vector3(-4.8, 0.0, -12.4), 0.85], [Vector3(4.8, 0.0, 12.4), 0.9],
	]
	for row in firs:
		MapKit.fir(host, row[0], float(row[1]))
	MapKit.bench(host, Vector3(-6.4, 0.0, 6.6), 20.0)
	MapKit.bench(host, Vector3(6.4, 0.0, -6.6), 200.0)
	MapKit.bench(host, Vector3(-6.6, 0.0, -6.4), -15.0)
	MapKit.bench(host, Vector3(6.6, 0.0, 6.4), 165.0)
	MapKit.bench(host, Vector3(-10.4, 0.0, 0.0), 90.0)
	MapKit.bench(host, Vector3(10.4, 0.0, 0.0), -90.0)
	MapKit.kiosk(host, Vector3(-9.2, 0.0, 8.6), 180.0, Color(0.74, 0.28, 0.24))
	MapKit.kiosk(host, Vector3(9.2, 0.0, -8.6), 0.0, Color(0.22, 0.42, 0.64))
	MapKit.kiosk(host, Vector3(9.4, 0.0, 4.6), -90.0, Color(0.78, 0.55, 0.18))
	MapKit.snowman(host, Vector3(-3.6, 0.0, 6.4))
	MapKit.snowman(host, Vector3(3.8, 0.0, 6.2))
	MapKit.snowman(host, Vector3(-3.8, 0.0, -6.2))
	MapKit.snowman(host, Vector3(3.6, 0.0, -6.4))
	MapKit.snowman(host, Vector3(-7.2, 0.0, 1.6))
	ArenaBuilder._snow_pile(host, Vector3(4.8, 0.0, 4.6), 1.15)
	ArenaBuilder._snow_pile(host, Vector3(-4.8, 0.0, -4.6), 1.1)
	ArenaBuilder._snow_pile(host, Vector3(-7.4, 0.0, -1.8), 1.0)
	ArenaBuilder._snow_pile(host, Vector3(7.4, 0.0, 1.8), 1.05)
	ArenaBuilder._snow_pile(host, Vector3(2.4, 0.0, 8.8), 0.85)
	ArenaBuilder._snow_pile(host, Vector3(-2.4, 0.0, -8.8), 0.9)
	for lamp in [
		Vector3(-3.6, 0.0, 9.0), Vector3(3.6, 0.0, 9.0),
		Vector3(-3.6, 0.0, -9.0), Vector3(3.6, 0.0, -9.0),
		Vector3(-10.6, 0.0, 3.2), Vector3(10.6, 0.0, -3.2),
		Vector3(-6.8, 0.0, 0.0), Vector3(6.8, 0.0, 0.0),
	]:
		ArenaBuilder._lamp(host, lamp)
	ArenaBuilder._fence(host, Vector3(0.0, 0.0, -14.4), 28.0, 0.0)
	ArenaBuilder._fence(host, Vector3(0.0, 0.0, 14.4), 28.0, 0.0)
	ArenaBuilder._fence(host, Vector3(-14.4, 0.0, 0.0), 28.0, 90.0)
	ArenaBuilder._fence(host, Vector3(14.4, 0.0, 0.0), 28.0, 90.0)


static func _rink(host: Node3D) -> void:
	var ice := MeshInstance3D.new()
	ice.name = "IceRink"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(13.2, 0.08, 9.2)
	ice.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.70, 0.92)
	mat.roughness = 0.04
	mat.metallic = 0.25
	mat.emission_enabled = true
	mat.emission = Color(0.22, 0.48, 0.68)
	mat.emission_energy_multiplier = 0.25
	ice.material_override = mat
	ice.position = Vector3(0.0, 0.05, 0.0)
	host.add_child(ice)
	ArenaBuilder._mesh_box(host, Vector3(0.0, 0.1, 0.0), Vector3(0.14, 0.02, 8.6), "metal", Color(0.86, 0.16, 0.18), 0.0, 1.0)
	ArenaBuilder._mesh_box(host, Vector3(0.0, 0.1, 0.0), Vector3(12.4, 0.02, 0.1), "metal", Color(0.92, 0.94, 0.96), 0.0, 1.0)
	var board := Color(0.16, 0.40, 0.62)
	for z in [-4.8, 4.8]:
		ArenaBuilder._solid_box(host, Vector3(-3.5, 0.55, z), Vector3(5.6, 1.1, 0.2), "wood", board, 0.05, 1.0)
		ArenaBuilder._solid_box(host, Vector3(3.5, 0.55, z), Vector3(5.6, 1.1, 0.2), "wood", board, 0.05, 1.0)
		ArenaBuilder._mesh_box(host, Vector3(-3.5, 1.14, z), Vector3(5.6, 0.08, 0.22), "metal", Color(0.92, 0.93, 0.95), 0.0, 1.0)
		ArenaBuilder._mesh_box(host, Vector3(3.5, 1.14, z), Vector3(5.6, 0.08, 0.22), "metal", Color(0.92, 0.93, 0.95), 0.0, 1.0)
	ArenaBuilder._solid_box(host, Vector3(-6.8, 0.55, -2.7), Vector3(0.2, 1.1, 3.6), "wood", board, 0.05, 1.0)
	ArenaBuilder._solid_box(host, Vector3(-6.8, 0.55, 2.7), Vector3(0.2, 1.1, 3.6), "wood", board, 0.05, 1.0)
	ArenaBuilder._solid_box(host, Vector3(6.8, 0.55, -2.7), Vector3(0.2, 1.1, 3.6), "wood", board, 0.05, 1.0)
	ArenaBuilder._solid_box(host, Vector3(6.8, 0.55, 2.7), Vector3(0.2, 1.1, 3.6), "wood", board, 0.05, 1.0)
