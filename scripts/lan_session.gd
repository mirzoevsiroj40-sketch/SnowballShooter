extends Node

signal lobby_changed(state: Dictionary)
signal rooms_changed(rooms: Array)
signal match_started
signal snapshot_received(snapshot: Dictionary)
signal status_changed(text: String)
signal failed(text: String)

const NetConfig = preload("res://scripts/net_config.gd")
const NetProtocol = preload("res://scripts/net_protocol.gd")
const RoomHost = preload("res://scripts/room_host.gd")
const LanDiscovery = preload("res://scripts/lan_discovery.gd")

var peer := ENetMultiplayerPeer.new()
var connected := false
var hosting := false
var peer_id := 0
var room_id := 0
var lobby: Dictionary = {}
var snapshot: Dictionary = {}
var fighters: Dictionary = {}
var ping_ms := 0
var seq := 0
var nickname := "Игрок"
var rooms = RoomHost.new()
var discovery: Node
var interp: Array = []
var pending_inputs: Array = []
var predicted := Vector3.ZERO
var last_acked_seq := 0
var known: Dictionary = {}


func host_game(room_name: String, nick: String, team_size: int) -> void:
	nickname = nick
	hosting = true
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(NetConfig.LAN_GAME_PORT, NetConfig.MAX_PLAYERS)
	if err != OK:
		failed.emit("Не удалось создать LAN-игру")
		return
	peer_id = 1
	connected = true
	var room: Dictionary = rooms.create_room(1, {
		"name": room_name,
		"nick": nick,
		"team_size": team_size,
		"private": false,
	})
	room_id = int(room.id)
	_ensure_discovery()
	discovery.start_host(room_name)
	status_changed.emit("LAN: игра создана")
	_emit_lobby(room)


func join_game(address: String, nick: String) -> void:
	nickname = nick
	hosting = false
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(address, NetConfig.LAN_GAME_PORT)
	if err != OK:
		failed.emit("Не удалось войти по IP")
		return
	status_changed.emit("LAN: подключение…")
	_ensure_discovery()
	discovery.start_listener()


func poll_session(delta: float) -> void:
	if peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED and not hosting:
		return
	peer.poll()
	if hosting:
		_poll_host()
		for item in rooms.tick(delta):
			_broadcast(item.message)
	elif peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		if not connected:
			connected = true
			status_changed.emit("LAN: на связи")
			_send_to(1, {"t": "hello_lan", "nick": nickname})
		_read_client_packets()
	if discovery != null:
		discovery._process(delta)


func send(message: Dictionary) -> void:
	if hosting:
		_handle_host(1, message)
	elif connected:
		_send_to(1, message)


func send_input(move: Vector2, run: bool, yaw: float, throw_pressed: bool, aim: Vector3) -> void:
	seq += 1
	var message := {
		"t": "input",
		"seq": seq,
		"mx": move.x,
		"mz": move.y,
		"run": run,
		"yaw": yaw,
		"throw": throw_pressed,
		"ax": aim.x,
		"ay": aim.y,
		"az": aim.z,
	}
	pending_inputs.append(message)
	send(message)


func predict_local(move: Vector2, run: bool, _yaw: float, delta: float) -> Vector3:
	var speed := 6.0 * (1.34 if run else 1.0)
	var wish := Vector3(move.x, 0.0, move.y).limit_length(1.0) * speed
	predicted.x = clampf(predicted.x + wish.x * delta, -14.0, 14.0)
	predicted.z = clampf(predicted.z + wish.z * delta, -14.0, 14.0)
	return predicted


func interpolated_fighters() -> Array:
	if interp.is_empty():
		return fighters.values()
	return interp[interp.size() - 1].fighters


func close() -> void:
	peer.close()
	connected = false
	if discovery != null:
		discovery.stop_host()


func discovered_games() -> Array:
	if discovery == null:
		return []
	return discovery.games.values()


func _ensure_discovery() -> void:
	if discovery != null:
		return
	discovery = LanDiscovery.new()
	add_child(discovery)


func _poll_host() -> void:
	while peer.get_available_packet_count() > 0:
		var from_id := peer.get_packet_peer()
		known[from_id] = true
		var text := peer.get_packet().get_string_from_utf8()
		_handle_host(from_id, NetProtocol.decode(text))
	var gone: Array = []
	for id in known.keys():
		if not peer.get_peer(int(id)).is_active():
			gone.append(id)
	for id in gone:
		known.erase(id)
		rooms.drop_peer(int(id))


func _read_client_packets() -> void:
	while peer.get_available_packet_count() > 0:
		_handle_client(NetProtocol.decode(peer.get_packet().get_string_from_utf8()))


func _handle_host(from_id: int, message: Dictionary) -> void:
	var kind := String(message.get("t", ""))
	match kind:
		"hello_lan":
			peer_id = 1
			var err := rooms.join_room(from_id, room_id, "", String(message.get("nick", "Игрок")))
			if not err.is_empty():
				_send_to(from_id, {"t": "error", "error": err})
			else:
				_send_to(from_id, {"t": "hello", "id": from_id})
				_broadcast(rooms.lobby_state(rooms.room_of(from_id)))
		"ready":
			rooms.set_ready(from_id, true)
			_broadcast(rooms.lobby_state(rooms.room_of(from_id)))
		"team":
			rooms.switch_team(from_id)
			_broadcast(rooms.lobby_state(rooms.room_of(from_id)))
		"start":
			var start_err := rooms.start_match(from_id)
			if start_err.is_empty():
				_broadcast({"t": "start", "room": room_id})
		"input":
			rooms.apply_input(from_id, message)
		"ping":
			_send_to(from_id, {"t": "pong", "c": message.get("c", 0)})
		_:
			pass
	if from_id == 1 and kind != "input" and kind != "ping" and kind != "start":
		var room: Dictionary = rooms.room_of(1)
		if not room.is_empty() and kind != "start":
			_emit_lobby(room)


func _handle_client(message: Dictionary) -> void:
	match String(message.get("t", "")):
		"hello":
			peer_id = int(message.get("id", 0))
		"lobby":
			lobby = message
			room_id = int(message.get("room", 0))
			lobby_changed.emit(lobby)
		"start":
			match_started.emit()
		"snap":
			_apply_snapshot(message)
		"pong":
			ping_ms = maxi(0, Time.get_ticks_msec() - int(message.get("c", Time.get_ticks_msec())))
		"error":
			failed.emit(String(message.get("error", "Ошибка")))


func _apply_snapshot(message: Dictionary) -> void:
	snapshot = message
	for row in message.get("p", []):
		var fighter := NetProtocol.unpack_fighter(row)
		fighters[int(fighter.id)] = fighter
		if int(fighter.id) == peer_id:
			predicted = Vector3(float(fighter.x), float(fighter.y), float(fighter.z))
	interp.append({"at": Time.get_ticks_msec(), "fighters": fighters.values()})
	while interp.size() > 8:
		interp.pop_front()
	snapshot_received.emit(message)
	if hosting:
		pass


func _emit_lobby(room: Dictionary) -> void:
	lobby = rooms.lobby_state(room)
	lobby_changed.emit(lobby)


func _broadcast(message: Dictionary) -> void:
	var payload := NetProtocol.encode(message).to_utf8_buffer()
	for id in known.keys():
		peer.set_target_peer(int(id))
		peer.put_packet(payload)
	if String(message.get("t", "")) == "lobby":
		lobby = message
		lobby_changed.emit(lobby)
	elif String(message.get("t", "")) == "snap":
		_apply_snapshot(message)
	elif String(message.get("t", "")) == "start":
		match_started.emit()


func _send_to(target: int, message: Dictionary) -> void:
	peer.set_target_peer(target)
	peer.put_packet(NetProtocol.encode(message).to_utf8_buffer())
