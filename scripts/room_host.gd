extends RefCounted

const MatchSim = preload("res://scripts/match_sim.gd")
const NetProtocol = preload("res://scripts/net_protocol.gd")
const NetConfig = preload("res://scripts/net_config.gd")
const MatchRules = preload("res://scripts/match_rules.gd")

var rooms: Dictionary = {}
var next_room := 1
var next_fighter := 1000
var peer_room: Dictionary = {}
var reserved: Dictionary = {}


func list_public() -> Array:
	var rows: Array = []
	for room_id in rooms.keys():
		var room: Dictionary = rooms[room_id]
		if bool(room.private):
			continue
		rows.append(_room_summary(room))
	return rows


func create_room(peer_id: int, spec: Dictionary) -> Dictionary:
	var room_id := next_room
	next_room += 1
	var code := NetProtocol.make_code()
	var room := {
		"id": room_id,
		"name": String(spec.get("name", "Комната")),
		"mode": String(spec.get("mode", "tdm")),
		"map": String(spec.get("map", "yard")),
		"team_size": clampi(int(spec.get("team_size", 4)), 1, 5),
		"private": bool(spec.get("private", false)),
		"password": String(spec.get("password", "")),
		"code": code,
		"relay": bool(spec.get("relay", false)),
		"bots": bool(spec.get("bots", true)),
		"difficulty": String(spec.get("difficulty", "normal")),
		"host": peer_id,
		"phase": "lobby",
		"players": {},
		"sim": null,
		"tick_accum": 0.0,
		"last_packed": {},
	}
	rooms[room_id] = room
	_seat(room, peer_id, String(spec.get("nick", "Игрок")), true)
	return room


func join_room(peer_id: int, room_id: int, password: String, nick: String) -> String:
	if not rooms.has(room_id):
		return "Комната не найдена"
	var room: Dictionary = rooms[room_id]
	if String(room.password) != "" and String(room.password) != password:
		return "Неверный пароль"
	if _human_count(room) >= NetConfig.MAX_PLAYERS:
		return "Комната заполнена"
	if String(room.phase) != "lobby" and not _can_reconnect(room, peer_id):
		return "Матч уже идёт"
	_seat(room, peer_id, nick, false)
	return ""


func join_code(peer_id: int, code: String, nick: String) -> Dictionary:
	var wanted := code.strip_edges().to_upper()
	for room_id in rooms.keys():
		var room: Dictionary = rooms[room_id]
		if String(room.code) == wanted:
			var err := join_room(peer_id, int(room_id), String(room.password), nick)
			return {"error": err, "room": room}
	return {"error": "Код не найден", "room": {}}


func quick_match(peer_id: int, nick: String) -> Dictionary:
	for room_id in rooms.keys():
		var room: Dictionary = rooms[room_id]
		if bool(room.private) or String(room.phase) != "lobby":
			continue
		if _human_count(room) < int(room.team_size) * 2:
			var err := join_room(peer_id, int(room_id), "", nick)
			return {"error": err, "room": room}
	var created := create_room(peer_id, {"name": "Быстрый матч", "nick": nick, "team_size": 4})
	return {"error": "", "room": created}


func set_ready(peer_id: int, ready: bool) -> void:
	var room := _room_of(peer_id)
	if room.is_empty() or not room.players.has(peer_id):
		return
	room.players[peer_id].ready = ready


func switch_team(peer_id: int) -> void:
	var room := _room_of(peer_id)
	if room.is_empty() or String(room.phase) != "lobby":
		return
	var player: Dictionary = room.players[peer_id]
	player.team = MatchRules.TEAM_RED if int(player.team) == MatchRules.TEAM_BLUE else MatchRules.TEAM_BLUE
	room.players[peer_id] = player


func start_match(peer_id: int) -> String:
	var room := _room_of(peer_id)
	if room.is_empty():
		return "Нет комнаты"
	if int(room.host) != peer_id:
		return "Только хост начинает матч"
	if not _all_ready(room):
		return "Не все игроки готовы"
	_balance(room)
	var sim = MatchSim.new()
	sim.configure(int(room.team_size), 25, 300.0)
	sim.difficulty = String(room.get("difficulty", "normal"))
	for member_id in room.players.keys():
		var player: Dictionary = room.players[member_id]
		sim.add_fighter(int(member_id), int(player.team), String(player.nick), false)
	if bool(room.get("bots", true)):
		next_fighter = sim.fill_bots(next_fighter)
	room.sim = sim
	room.phase = "match"
	room.last_packed = {}
	return ""


func apply_input(peer_id: int, message: Dictionary) -> void:
	var room := _room_of(peer_id)
	if room.is_empty() or room.sim == null:
		return
	var move := Vector2(float(message.get("mx", 0.0)), float(message.get("mz", 0.0)))
	var aim := Vector3(float(message.get("ax", 0.0)), float(message.get("ay", 1.2)), float(message.get("az", 0.0)))
	room.sim.set_input(
		peer_id,
		int(message.get("seq", 0)),
		move,
		bool(message.get("run", false)),
		float(message.get("yaw", 0.0)),
		bool(message.get("throw", false)),
		aim
	)


func drop_peer(peer_id: int) -> void:
	var room := _room_of(peer_id)
	peer_room.erase(peer_id)
	if room.is_empty():
		return
	if room.players.has(peer_id):
		var player: Dictionary = room.players[peer_id]
		player.connected = false
		player.left_at = Time.get_unix_time_from_system()
		room.players[peer_id] = player
		reserved[peer_id] = {"room": int(room.id), "until": Time.get_unix_time_from_system() + NetConfig.RECONNECT_SECONDS}
	if int(room.host) == peer_id and String(room.phase) == "lobby":
		_promote_host(room)


func reconnect(peer_id: int, old_id: int, token_room: int) -> bool:
	if not reserved.has(old_id):
		return false
	var slot: Dictionary = reserved[old_id]
	if int(slot.room) != token_room or Time.get_unix_time_from_system() > float(slot.until):
		reserved.erase(old_id)
		return false
	if not rooms.has(token_room):
		return false
	var room: Dictionary = rooms[token_room]
	if not room.players.has(old_id):
		return false
	var player: Dictionary = room.players[old_id]
	room.players.erase(old_id)
	player.connected = true
	room.players[peer_id] = player
	peer_room[peer_id] = token_room
	if room.sim != null and room.sim.fighters.has(old_id):
		var fighter: Dictionary = room.sim.fighters[old_id]
		room.sim.fighters.erase(old_id)
		fighter.id = peer_id
		room.sim.fighters[peer_id] = fighter
	if int(room.host) == old_id:
		room.host = peer_id
	reserved.erase(old_id)
	return true


func tick(delta: float) -> Array:
	var outbound: Array = []
	var step := 1.0 / float(NetConfig.TICK_HZ)
	for room_id in rooms.keys():
		var room: Dictionary = rooms[room_id]
		_expire_disconnects(room)
		if String(room.phase) != "match" or room.sim == null or bool(room.relay):
			continue
		room.tick_accum = float(room.tick_accum) + delta
		while float(room.tick_accum) >= step:
			room.tick_accum = float(room.tick_accum) - step
			room.sim.step(step)
			var snap: Dictionary = room.sim.snapshot(room.last_packed)
			room.last_packed = snap.get("_packed", {})
			snap.erase("_packed")
			outbound.append({"room": int(room_id), "message": snap})
			if bool(room.sim.match_over):
				room.phase = "lobby"
	return outbound


func lobby_state(room: Dictionary) -> Dictionary:
	var players: Array = []
	for peer_id in room.players.keys():
		var player: Dictionary = room.players[peer_id]
		players.append({
			"id": int(peer_id),
			"nick": String(player.nick),
			"team": int(player.team),
			"ready": bool(player.ready),
			"host": int(peer_id) == int(room.host),
			"connected": bool(player.connected),
			"bot": false,
			"ping": int(player.get("ping", 0)),
		})
	return {
		"t": "lobby",
		"room": int(room.id),
		"name": String(room.name),
		"code": String(room.code),
		"phase": String(room.phase),
		"team_size": int(room.team_size),
		"relay": bool(room.relay),
		"bots": bool(room.get("bots", true)),
		"host": int(room.host),
		"players": players,
	}


func room_of(peer_id: int) -> Dictionary:
	return _room_of(peer_id)


func note_ping(peer_id: int, ping_ms: int) -> void:
	var room := _room_of(peer_id)
	if room.is_empty() or not room.players.has(peer_id):
		return
	room.players[peer_id].ping = ping_ms


func kick_player(host_id: int, target_id: int) -> Dictionary:
	var room := _room_of(host_id)
	if room.is_empty() or int(room.host) != host_id or String(room.phase) != "lobby":
		return {}
	if target_id == host_id or not room.players.has(target_id):
		return {}
	room.players.erase(target_id)
	peer_room.erase(target_id)
	return room


func leave_room(peer_id: int) -> Dictionary:
	var room := _room_of(peer_id)
	if room.is_empty():
		return {}
	room.players.erase(peer_id)
	peer_room.erase(peer_id)
	if room.players.is_empty():
		rooms.erase(int(room.id))
		return {}
	if int(room.host) == peer_id:
		_promote_host(room)
	return room


func _all_ready(room: Dictionary) -> bool:
	for peer_id in room.players.keys():
		var player: Dictionary = room.players[peer_id]
		if bool(player.connected) and not bool(player.ready):
			return false
	return true


func _seat(room: Dictionary, peer_id: int, nick: String, host: bool) -> void:
	var blue := 0
	var red := 0
	for member_id in room.players.keys():
		if int(room.players[member_id].team) == MatchRules.TEAM_BLUE:
			blue += 1
		else:
			red += 1
	var team := MatchRules.TEAM_BLUE if blue <= red else MatchRules.TEAM_RED
	room.players[peer_id] = {
		"nick": nick if not nick.is_empty() else "Игрок",
		"team": team,
		"ready": host,
		"connected": true,
		"left_at": 0.0,
		"ping": 0,
	}
	peer_room[peer_id] = int(room.id)
	if host:
		room.host = peer_id


func _balance(room: Dictionary) -> void:
	var members: Array = room.players.keys()
	members.sort()
	var index := 0
	for peer_id in members:
		var player: Dictionary = room.players[peer_id]
		player.team = MatchRules.TEAM_BLUE if index % 2 == 0 else MatchRules.TEAM_RED
		room.players[peer_id] = player
		index += 1


func _human_count(room: Dictionary) -> int:
	var count := 0
	for peer_id in room.players.keys():
		if bool(room.players[peer_id].connected):
			count += 1
	return count


func _room_summary(room: Dictionary) -> Dictionary:
	return {
		"id": int(room.id),
		"name": String(room.name),
		"map": String(room.map),
		"mode": String(room.mode),
		"players": _human_count(room),
		"max": mini(NetConfig.MAX_PLAYERS, int(room.team_size) * 2),
		"phase": String(room.phase),
		"locked": String(room.password) != "",
	}


func _room_of(peer_id: int) -> Dictionary:
	if not peer_room.has(peer_id):
		return {}
	var room_id := int(peer_room[peer_id])
	if not rooms.has(room_id):
		return {}
	return rooms[room_id]


func _can_reconnect(room: Dictionary, _peer_id: int) -> bool:
	return String(room.phase) == "match"


func _promote_host(room: Dictionary) -> void:
	for peer_id in room.players.keys():
		if bool(room.players[peer_id].connected):
			room.host = int(peer_id)
			return


func _expire_disconnects(room: Dictionary) -> void:
	var now := Time.get_unix_time_from_system()
	var drop: Array = []
	for peer_id in room.players.keys():
		var player: Dictionary = room.players[peer_id]
		if bool(player.connected):
			continue
		if now - float(player.left_at) > NetConfig.RECONNECT_SECONDS:
			drop.append(peer_id)
	for peer_id in drop:
		room.players.erase(peer_id)
		if room.sim != null:
			room.sim.remove_fighter(int(peer_id))
		reserved.erase(peer_id)
	if room.players.is_empty():
		rooms.erase(int(room.id))
		peer_room.erase(int(room.host))
