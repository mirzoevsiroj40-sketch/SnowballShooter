extends RefCounted

const ArenaBuilder = preload("res://scripts/arena_builder.gd")
const MapKit = preload("res://scripts/map_kit.gd")


static func build(host: Node3D) -> void:
	MapKit.ground(host, Vector3(36.0, 1.0, 36.0), "snow", Color(0.90, 0.93, 0.96))
	MapKit.path(host, Vector3(0.0, 0.03, 0.0), Vector3(3.4, 0.05, 22.0), Color(0.62, 0.56, 0.46))
	MapKit.path(host, Vector3(-5.4, 0.03, 0.0), Vector3(2.6, 0.05, 20.0), Color(0.58, 0.52, 0.42))
	MapKit.path(host, Vector3(5.4, 0.03, 0.0), Vector3(2.6, 0.05, 20.0), Color(0.58, 0.52, 0.42))
	MapKit.path(host, Vector3(0.0, 0.04, 0.0), Vector3(8.4, 0.06, 8.4), Color(0.66, 0.60, 0.50))
	MapKit.well(host, Vector3(0.0, 0.0, 0.0))
	MapKit.fir(host, Vector3(2.6, 0.0, -2.4), 1.15)
	var cabins := [
		[Vector3(-10.6, 0.0, -9.2), 90.0, Color(0.58, 0.36, 0.20)],
		[Vector3(-10.6, 0.0, -3.6), 90.0, Color(0.66, 0.42, 0.24)],
		[Vector3(-10.6, 0.0, 2.4), 90.0, Color(0.54, 0.34, 0.18)],
		[Vector3(-10.6, 0.0, 8.0), 90.0, Color(0.62, 0.40, 0.22)],
		[Vector3(10.6, 0.0, -9.2), -90.0, Color(0.64, 0.40, 0.22)],
		[Vector3(10.6, 0.0, -3.4), -90.0, Color(0.56, 0.34, 0.18)],
		[Vector3(10.6, 0.0, 2.6), -90.0, Color(0.68, 0.44, 0.26)],
		[Vector3(10.6, 0.0, 8.0), -90.0, Color(0.60, 0.38, 0.20)],
		[Vector3(-4.8, 0.0, -13.6), 0.0, Color(0.63, 0.39, 0.21)],
		[Vector3(4.8, 0.0, -13.6), 0.0, Color(0.57, 0.35, 0.19)],
		[Vector3(-5.0, 0.0, 13.5), 180.0, Color(0.65, 0.41, 0.23)],
		[Vector3(5.0, 0.0, 13.5), 180.0, Color(0.59, 0.37, 0.21)],
	]
	for row in cabins:
		MapKit.cabin(host, row[0], float(row[1]), row[2])
	for z in [-8.4, -4.2, 4.2, 8.4]:
		ArenaBuilder._fence(host, Vector3(-7.4, 0.0, z), 2.6, 90.0)
		ArenaBuilder._fence(host, Vector3(7.4, 0.0, z), 2.6, 90.0)
	MapKit.haystack(host, Vector3(-2.8, 0.0, 6.6))
	MapKit.haystack(host, Vector3(2.9, 0.0, 6.2))
	MapKit.haystack(host, Vector3(-2.6, 0.0, -6.4))
	MapKit.haystack(host, Vector3(2.7, 0.0, -6.6))
	MapKit.haystack(host, Vector3(-4.6, 0.0, 1.6))
	MapKit.haystack(host, Vector3(4.6, 0.0, -1.4))
	MapKit.woodpile(host, Vector3(-4.8, 0.0, -5.2), 90.0)
	MapKit.woodpile(host, Vector3(4.8, 0.0, 5.0), 90.0)
	MapKit.woodpile(host, Vector3(-5.0, 0.0, 8.6), 0.0)
	MapKit.woodpile(host, Vector3(5.0, 0.0, -8.6), 0.0)
	MapKit.sled(host, Vector3(-1.8, 0.0, 8.8), 18.0)
	MapKit.sled(host, Vector3(1.9, 0.0, -8.8), -16.0)
	MapKit.cart(host, Vector3(-5.2, 0.0, 3.6), 8.0)
	MapKit.cart(host, Vector3(5.2, 0.0, -3.4), -10.0)
	MapKit.cart(host, Vector3(-5.0, 0.0, -8.0), 90.0)
	MapKit.cart(host, Vector3(5.0, 0.0, 8.0), -90.0)
	ArenaBuilder._snow_pile(host, Vector3(-3.6, 0.0, 9.4), 0.8)
	ArenaBuilder._snow_pile(host, Vector3(3.8, 0.0, -9.4), 0.85)
	ArenaBuilder._snow_pile(host, Vector3(-7.4, 0.0, 0.2), 0.7)
	ArenaBuilder._snow_pile(host, Vector3(7.4, 0.0, -0.2), 0.75)
	for lamp in [
		Vector3(-3.2, 0.0, 8.8), Vector3(3.2, 0.0, 8.8),
		Vector3(-3.2, 0.0, -8.8), Vector3(3.2, 0.0, -8.8),
		Vector3(-3.4, 0.0, 3.6), Vector3(3.4, 0.0, -3.6),
		Vector3(-6.8, 0.0, 0.0), Vector3(6.8, 0.0, 0.0),
	]:
		ArenaBuilder._lamp(host, lamp)
