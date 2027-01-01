extends RefCounted

const ArenaBuilder = preload("res://scripts/arena_builder.gd")


static func build(host: Node3D) -> void:
	ArenaBuilder._solid_box(host, Vector3(0.0, -0.5, 0.0), Vector3(36.0, 1.0, 36.0), "snow", Color(0.86, 0.88, 0.84), 0.45, 1.0)
	_barracks(host, Vector3(-10.6, 0.0, -8.6))
	_barracks(host, Vector3(10.6, 0.0, 8.6))
	_barracks(host, Vector3(-10.6, 0.0, 8.6))
	_barracks(host, Vector3(10.6, 0.0, -8.6))
	_sandbags(host, Vector3(-5.2, 0.0, -0.8))
	_sandbags(host, Vector3(5.2, 0.0, 0.8))
	_vehicle(host, Vector3(0.0, 0.0, 3.1), Color(0.32, 0.40, 0.28))
	_vehicle(host, Vector3(0.0, 0.0, -3.1), Color(0.36, 0.34, 0.28))
	_tower(host, Vector3(-12.4, 0.0, 0.0))
	_tower(host, Vector3(12.4, 0.0, 0.0))
	ArenaBuilder._fence(host, Vector3(0.0, 0.0, -14.2), 26.0, 0.0)
	ArenaBuilder._fence(host, Vector3(0.0, 0.0, 14.2), 26.0, 0.0)
	ArenaBuilder._fence(host, Vector3(-14.2, 0.0, 0.0), 26.0, 90.0)
	ArenaBuilder._fence(host, Vector3(14.2, 0.0, 0.0), 26.0, 90.0)
	ArenaBuilder._lamp(host, Vector3(-6.5, 0.0, 6.5))
	ArenaBuilder._lamp(host, Vector3(6.5, 0.0, -6.5))


static func _barracks(host: Node3D, pos: Vector3) -> void:
	ArenaBuilder._building(host, pos + Vector3(0.0, 1.35, 0.0), Vector3(5.2, 2.7, 3.4), "concrete", Color(0.62, 0.64, 0.52))


static func _sandbags(host: Node3D, pos: Vector3) -> void:
	ArenaBuilder._solid_box(host, pos + Vector3(0.0, 0.45, 0.0), Vector3(3.2, 0.9, 1.1), "concrete", Color(0.72, 0.64, 0.42), 0.2, 1.0)


static func _vehicle(host: Node3D, pos: Vector3, tint: Color) -> void:
	var body := StaticBody3D.new()
	body.name = "CoverVehicle"
	body.position = pos
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.7, 0.0), Vector3(3.2, 1.4, 1.7), "metal", tint, 0.12, 1.0)
	ArenaBuilder._mesh_box(body, Vector3(-0.4, 1.55, 0.0), Vector3(1.5, 0.5, 1.5), "metal", tint.lightened(0.08), 0.1, 1.0)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.85, 0.0), Vector3(3.2, 1.7, 1.7))


static func _tower(host: Node3D, pos: Vector3) -> void:
	ArenaBuilder._solid_box(host, pos + Vector3(0.0, 1.7, 0.0), Vector3(2.2, 3.4, 2.2), "wood", Color(0.55, 0.42, 0.28), 0.2, 1.0)
	ArenaBuilder._solid_box(host, pos + Vector3(0.0, 3.55, 0.0), Vector3(2.8, 0.25, 2.8), "wood", Color(0.62, 0.48, 0.32), 0.15, 1.0)
	ArenaBuilder._mesh_box(host, pos + Vector3(0.0, 4.3, 0.0), Vector3(2.4, 1.2, 2.4), "wood", Color(0.50, 0.38, 0.26), 0.1, 1.0)
	var inward := -1.0 if pos.x > 0.0 else 1.0
	ArenaBuilder._ramp(host, pos + Vector3(inward * 2.4, 0.9, 0.0), Vector3(2.8, 0.28, 1.6), -32.0 if inward < 0.0 else 32.0)
