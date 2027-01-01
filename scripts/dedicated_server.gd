extends Node

const WsHub = preload("res://scripts/ws_hub.gd")
const RoomHost = preload("res://scripts/room_host.gd")
const NetProtocol = preload("res://scripts/net_protocol.gd")
const NetConfig = preload("res://scripts/net_config.gd")

var hub = WsHub.new()
var rooms = RoomHost.new()
var known_peers: Dictionary = {}
var port := NetConfig.DEFAULT_PORT


func _ready() -> void:
	port = _read_port()
	var err := hub.listen(port)
	if err != OK:
		push_error("Dedicated server could not listen on %d" % port)
		get_tree().quit(1)
		return
	print("SNOWBALL_SERVER_READY port=%d" % port)
	print("SNOWBALL_HEALTH http://127.0.0.1:%d/health" % port)


func _process(delta: float) -> void:
	hub.poll()
	var live := hub.peer_ids()
	for peer_id in live:
		if not known_peers.has(peer_id):
			known_peers[peer_id] = true
			_send(peer_id, {"t": "hello", "id": peer_id, "protocol": NetConfig.PROTOCOL})
		for payload in hub.take_messages(peer_id):
			_handle(peer_id, NetProtocol.decode(payload))
	var gone: Array = []
	for peer_id in known_peers.keys():
		if not live.has(peer_id):
			gone.append(peer_id)
	for peer_id in gone:
		known_peers.erase(peer_id)
		rooms.drop_peer(int(peer_id))
	for item in rooms.tick(delta):
		_broadcast_room(int(item.room), item.message)


func _handle(peer_id: int, message: Dictionary) -> void:
	var kind := String(message.get("t", ""))
	match kind:
		"ping":
			rooms.note_ping(peer_id, int(message.get("ms", 0)))
			var ping_room: Dictionary = rooms.room_of(peer_id)
			if String(ping_room.get("phase", "")) == "lobby":
				_send_lobby(ping_room)
			_send(peer_id, {"t": "pong", "c": message.get("c", 0)})
		"list":
			_send(peer_id, {"t": "rooms", "rooms": rooms.list_public()})
		"create":
			var room: Dictionary = rooms.create_room(peer_id, message)
			_send_lobby(room)
		"join":
			var err := rooms.join_room(peer_id, int(message.get("room", 0)), String(message.get("password", "")), String(message.get("nick", "Игрок")))
			if not err.is_empty():
				_send(peer_id, {"t": "error", "error": err})
			else:
				_send_lobby(rooms.room_of(peer_id))
		"code":
			var result: Dictionary = rooms.join_code(peer_id, String(message.get("code", "")), String(message.get("nick", "Игрок")))
			if not String(result.error).is_empty():
				_send(peer_id, {"t": "error", "error": result.error})
			else:
				_send_lobby(result.room)
		"quick":
			var quick: Dictionary = rooms.quick_match(peer_id, String(message.get("nick", "Игрок")))
			if not String(quick.error).is_empty():
				_send(peer_id, {"t": "error", "error": quick.error})
			else:
				_send_lobby(quick.room)
		"ready":
			rooms.set_ready(peer_id, bool(message.get("ready", true)))
			_send_lobby(rooms.room_of(peer_id))
		"team":
			rooms.switch_team(peer_id)
			_send_lobby(rooms.room_of(peer_id))
		"start":
			var start_err := rooms.start_match(peer_id)
			if not start_err.is_empty():
				_send(peer_id, {"t": "error", "error": start_err})
			else:
				var room: Dictionary = rooms.room_of(peer_id)
				_broadcast_room(int(room.id), {"t": "start", "room": int(room.id)})
				_send_lobby(room)
		"input":
			var room: Dictionary = rooms.room_of(peer_id)
			if bool(room.get("relay", false)) and int(room.get("host", 0)) != peer_id:
				message["from"] = peer_id
				_send(int(room.host), message)
			else:
				rooms.apply_input(peer_id, message)
		"relay_snap":
			var relay_room: Dictionary = rooms.room_of(peer_id)
			if bool(relay_room.get("relay", false)) and int(relay_room.get("host", 0)) == peer_id:
				_broadcast_room(int(relay_room.id), message, peer_id)
		"reconnect":
			var ok := rooms.reconnect(peer_id, int(message.get("old", 0)), int(message.get("room", 0)))
			_send(peer_id, {"t": "reconnected", "ok": ok, "id": peer_id})
			if ok:
				_send_lobby(rooms.room_of(peer_id))
		"kick":
			var kick_room: Dictionary = rooms.room_of(peer_id)
			if bool(kick_room.get("relay", false)) and int(kick_room.get("host", 0)) != peer_id:
				_send(int(kick_room.host), message)
			else:
				var kicked: Dictionary = rooms.kick_player(peer_id, int(message.get("id", 0)))
				if not kicked.is_empty():
					_send(int(message.get("id", 0)), {"t": "error", "error": "Вас исключили из комнаты"})
					_send_lobby(kicked)
		"buy":
			_relay_or_host(peer_id, message)
			if not _is_relay_guest(peer_id):
				var buy_err := rooms.buy(peer_id, String(message.get("item", "")))
				if not buy_err.is_empty():
					_send(peer_id, {"t": "error", "error": buy_err})
		"use":
			_relay_or_host(peer_id, message)
			if not _is_relay_guest(peer_id):
				rooms.use_item(peer_id, String(message.get("item", "")))
		"chat":
			var chat_room: Dictionary = rooms.room_of(peer_id)
			if bool(chat_room.get("relay", false)):
				message["from"] = peer_id
				if int(chat_room.get("host", 0)) != peer_id:
					_send(int(chat_room.host), message)
				else:
					_broadcast_chat(chat_room, rooms.chat(peer_id, String(message.get("channel", "all")), String(message.get("text", "")), bool(message.get("filter", true))))
			else:
				_broadcast_chat(chat_room, rooms.chat(peer_id, String(message.get("channel", "all")), String(message.get("text", "")), true))
		"map_vote":
			_relay_or_host(peer_id, message)
			if not _is_relay_guest(peer_id):
				rooms.map_vote(peer_id, String(message.get("map", "yard")))
		"vote_kick":
			var voted: Dictionary = rooms.vote_kick(peer_id, int(message.get("id", 0)))
			if not voted.is_empty():
				_send(int(message.get("id", 0)), {"t": "error", "error": "Вас исключили из комнаты"})
				_send_lobby(voted)
		"leave":
			var left: Dictionary = rooms.leave_room(peer_id)
			if not left.is_empty():
				_send_lobby(left)
		_:
			pass


func _is_relay_guest(peer_id: int) -> bool:
	var room: Dictionary = rooms.room_of(peer_id)
	return bool(room.get("relay", false)) and int(room.get("host", 0)) != peer_id


func _relay_or_host(peer_id: int, message: Dictionary) -> void:
	if _is_relay_guest(peer_id):
		var room: Dictionary = rooms.room_of(peer_id)
		message["from"] = peer_id
		_send(int(room.host), message)


func _broadcast_chat(room: Dictionary, payload: Dictionary) -> void:
	if room.is_empty() or payload.is_empty():
		return
	for peer_id in room.players.keys():
		if not bool(room.players[peer_id].connected):
			continue
		if String(payload.get("channel", "all")) == "team" and int(room.players[peer_id].team) != int(payload.get("team", 0)):
			continue
		_send(int(peer_id), payload)


func _send(peer_id: int, message: Dictionary) -> void:
	hub.send_bytes(peer_id, NetProtocol.encode(message))


func _send_lobby(room: Dictionary) -> void:
	if room.is_empty():
		return
	_broadcast_room(int(room.id), rooms.lobby_state(room))


func _broadcast_room(room_id: int, message: Dictionary, except_id: int = 0) -> void:
	if not rooms.rooms.has(room_id):
		return
	var room: Dictionary = rooms.rooms[room_id]
	var payload := NetProtocol.encode(message)
	for peer_id in room.players.keys():
		if int(peer_id) == except_id:
			continue
		if bool(room.players[peer_id].connected):
			hub.send_bytes(int(peer_id), payload)


func _read_port() -> int:
	var env_port := OS.get_environment("PORT")
	if not env_port.is_empty():
		return int(env_port)
	for arg in OS.get_cmdline_user_args():
		if String(arg).begins_with("port="):
			return int(String(arg).substr(5))
	return NetConfig.DEFAULT_PORT
