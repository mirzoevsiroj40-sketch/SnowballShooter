extends SceneTree

const MapCatalog = preload("res://scripts/map_catalog.gd")
const NetProtocol = preload("res://scripts/net_protocol.gd")

var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_registry()
	_check_protocol()
	for row in MapCatalog.all_maps():
		await _check_map(String(row.id))
	if failed > 0:
		print("PHASE4_MAPS_FAIL %d" % failed)
		quit(1)
		return
	print("PHASE4_MAPS_OK")
	quit(0)


func _check_registry() -> void:
	var maps: Array = MapCatalog.all_maps()
	if maps.size() != 5:
		_fail("registry should list 5 maps")
	for row in maps:
		var map_id := String(row.id)
		if not MapCatalog.supports_mode(map_id, "waves") or not MapCatalog.supports_mode(map_id, "tdm") or not MapCatalog.supports_mode(map_id, "rounds"):
			_fail("%s does not support every mode" % map_id)
		if int(row.max_players) != 10:
			_fail("%s max players is not 5v5" % map_id)
		if MapCatalog.spawns(map_id, 0).size() < 5 or MapCatalog.spawns(map_id, 1).size() < 5:
			_fail("%s is missing 5v5 spawns" % map_id)
	if MapCatalog.sanitize("nope") != "yard":
		_fail("unknown map id was not rejected")


func _check_protocol() -> void:
	var created := NetProtocol.decode(NetProtocol.encode({"t": "create", "name": "Порт", "nick": "Хост", "mode": "rounds", "map": "port", "team_size": 5}))
	if String(created.get("map", "")) != "port":
		_fail("create packet lost map id")
	var rooms := NetProtocol.decode(NetProtocol.encode({"t": "rooms", "rooms": [{"id": 1, "name": "База", "map": "base", "mode": "tdm", "players": 1, "max": 10}]}))
	var listed: Array = rooms.get("rooms", [])
	if listed.is_empty() or String(listed[0].get("map", "")) != "base":
		_fail("room list lost map id")
	var bad := NetProtocol.decode(NetProtocol.encode({"t": "create", "name": "X", "nick": "Хост", "map": "moon", "team_size": 2}))
	if String(bad.get("map", "")) != "yard":
		_fail("invalid map id was not replaced")


func _check_map(map_id: String) -> void:
	change_scene_to_file("res://scenes/main.tscn")
	for _frame in 8:
		await process_frame
	var scene := current_scene
	if scene == null:
		_fail("%s scene missing" % map_id)
		return
	var state: Object = scene.get("match_state")
	state.set("map_id", map_id)
	state.set("team_size", 2)
	scene.call("start_tdm")
	for _frame in 12:
		await process_frame
	if String(scene.get("current_map_id")) != map_id:
		_fail("%s did not load" % map_id)
	_check_spawns(scene, map_id)
	_check_bounds(scene, map_id)
	await _check_bots(scene, map_id)
	if current_scene != null:
		current_scene.free()
	await process_frame


func _check_spawns(scene: Node, map_id: String) -> void:
	var space: PhysicsDirectSpaceState3D = scene.get_world_3d().direct_space_state
	var ignore: Array[RID] = []
	for node in scene.get_tree().get_nodes_in_group("combatant"):
		if node is CollisionObject3D:
			ignore.append((node as CollisionObject3D).get_rid())
	for team in [0, 1]:
		var points: Array = MapCatalog.spawns(map_id, team)
		for point in points:
			var spawn: Vector3 = point
			var ground := PhysicsRayQueryParameters3D.create(spawn + Vector3(0, 1.5, 0), spawn + Vector3(0, -3, 0))
			var hit: Dictionary = space.intersect_ray(ground)
			if hit.is_empty():
				_fail("%s spawn %s has no ground" % [map_id, spawn])
				continue
			var shape := SphereShape3D.new()
			shape.radius = 0.35
			var query := PhysicsShapeQueryParameters3D.new()
			query.shape = shape
			query.transform = Transform3D(Basis.IDENTITY, Vector3(spawn.x, 0.9, spawn.z))
			query.collision_mask = 1
			query.exclude = ignore
			var overlaps: Array = space.intersect_shape(query, 4)
			if not overlaps.is_empty():
				_fail("%s spawn %s overlaps geometry" % [map_id, spawn])
			if absf(spawn.x) > MapCatalog.bounds(map_id) or absf(spawn.z) > MapCatalog.bounds(map_id):
				_fail("%s spawn %s is out of bounds" % [map_id, spawn])


func _check_bounds(scene: Node, map_id: String) -> void:
	var player := scene.get("player") as CharacterBody3D
	if player == null:
		_fail("%s player missing for bounds check" % map_id)
		return
	player.global_position = Vector3(12.0, 1.2, 0.0)
	for _step in 36:
		player.velocity = Vector3(12, -2, 0)
		player.move_and_slide()
		await physics_frame
	if player.global_position.y < -0.5 or player.global_position.x > 16.2:
		_fail("%s player left the map at %s" % [map_id, player.global_position])
	player.global_position = MapCatalog.spawn_at(map_id, 0, 0)


func _check_bots(scene: Node, map_id: String) -> void:
	var bots: Array[Node3D] = []
	for node in scene.get_tree().get_nodes_in_group("combatant"):
		if node != scene.get("player") and node is Node3D:
			bots.append(node)
	if bots.is_empty():
		_fail("%s spawned no bots" % map_id)
		return
	var start: Dictionary = {}
	var nearest_start := INF
	for bot in bots:
		start[bot.get_instance_id()] = bot.global_position
		nearest_start = minf(nearest_start, bot.global_position.distance_to((scene.get("player") as Node3D).global_position))
	var moved := false
	var closer := false
	for _frame in 480:
		await physics_frame
		var player := scene.get("player") as Node3D
		if player == null:
			break
		for bot in bots:
			if not is_instance_valid(bot):
				continue
			if bot.global_position.distance_to(start[bot.get_instance_id()]) > 1.2:
				moved = true
			if bot.global_position.distance_to(player.global_position) < nearest_start - 1.5:
				closer = true
	if not moved:
		_fail("%s bots did not move" % map_id)
	if not closer:
		_fail("%s bots did not approach an enemy" % map_id)


func _fail(text: String) -> void:
	failed += 1
	push_error(text)
