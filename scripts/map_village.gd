extends RefCounted

const ArenaBuilder = preload("res://scripts/arena_builder.gd")


static func build(host: Node3D) -> void:
	_ground(host)
	# Narrow streets between wooden houses, open square in the middle.
	for z in [-9.2, -4.6, 4.6, 9.2]:
		_house(host, Vector3(-10.4, 0.0, z), Color(0.72, 0.48, 0.30))
		_house(host, Vector3(10.4, 0.0, z), Color(0.64, 0.42, 0.28))
	_house(host, Vector3(-10.4, 0.0, 0.0), Color(0.78, 0.52, 0.32))
	_house(host, Vector3(10.4, 0.0, 0.0), Color(0.70, 0.46, 0.30))
	ArenaBuilder._fence(host, Vector3(-6.6, 0.0, -7.4), 5.2, 90.0)
	ArenaBuilder._fence(host, Vector3(6.6, 0.0, 7.4), 5.2, 90.0)
	ArenaBuilder._fence(host, Vector3(-6.6, 0.0, 7.4), 4.4, 90.0)
	ArenaBuilder._fence(host, Vector3(6.6, 0.0, -7.4), 4.4, 90.0)
	_hay(host, Vector3(-1.4, 0.0, -0.3))
	_hay(host, Vector3(1.6, 0.0, 0.4))
	_hay(host, Vector3(-2.8, 0.0, 3.2))
	_hay(host, Vector3(2.6, 0.0, -3.4))
	ArenaBuilder._solid_box(host, Vector3(0.0, 0.03, 0.0), Vector3(8.5, 0.06, 8.5), "concrete", Color(0.78, 0.80, 0.82), 0.25, 1.0)
	ArenaBuilder._crate(host, Vector3(-3.6, 0.0, 2.4), 0.9)
	ArenaBuilder._crate(host, Vector3(3.4, 0.0, -2.6), 0.85)
	ArenaBuilder._snow_pile(host, Vector3(-5.4, 0.0, 1.8), 0.9)
	ArenaBuilder._snow_pile(host, Vector3(5.2, 0.0, -1.6), 1.0)
	ArenaBuilder._lamp(host, Vector3(-5.8, 0.0, -5.6))
	ArenaBuilder._lamp(host, Vector3(5.8, 0.0, 5.6))


static func _ground(host: Node3D) -> void:
	ArenaBuilder._solid_box(host, Vector3(0.0, -0.5, 0.0), Vector3(36.0, 1.0, 36.0), "snow", Color(0.92, 0.95, 0.98), 0.8, 1.0)


static func _house(host: Node3D, pos: Vector3, tint: Color) -> void:
	ArenaBuilder._building(host, pos + Vector3(0.0, 1.45, 0.0), Vector3(4.6, 2.9, 3.6), "wood", tint)
	ArenaBuilder._door(host, pos + Vector3(0.0, 0.0, 1.82 if pos.x < 0.0 else -1.82))


static func _hay(host: Node3D, pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = "Haystack"
	body.position = pos
	host.add_child(body)
	ArenaBuilder._mesh_box(body, Vector3(0.0, 0.55, 0.0), Vector3(1.5, 1.1, 1.5), "wood", Color(0.86, 0.72, 0.28), 0.15, 1.2)
	ArenaBuilder._collision_box(body, Vector3(0.0, 0.55, 0.0), Vector3(1.5, 1.1, 1.5))
