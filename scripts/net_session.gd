extends Node

signal lobby_changed(state: Dictionary)
signal rooms_changed(rooms: Array)
signal match_started
signal snapshot_received(snapshot: Dictionary)
signal chat_received(message: Dictionary)
signal status_changed(text: String)
signal failed(text: String)

const NetConfig = preload("res://scripts/net_config.gd")
const NetProtocol = preload("res://scripts/net_protocol.gd")
const MatchSim = preload("res://scripts/match_sim.gd")

var socket := WebSocketPeer.new()
var connected := false
var peer_id := 0
var room_id := 0
var lobby: Dictionary = {}
var snapshot: Dictionary = {}
var fighters: Dictionary = {}
var ping_ms := 0
var seq := 0
var nickname := "Игрок"
var server_url := NetConfig.DEFAULT_SERVER_URL
var reconnect_old := 0
var reconnect_until := 0.0
var relay_host := false
var relay_sim = null
var interp: Array = []
var pending_inputs: Array = []
var predicted := Vector3.ZERO
var last_reconcile_error := 0.0
var latency_ms := 0
var loss_percent := 0.0
var delay_queue: Array = []
var lan_mode := false
var ping_timer := 0.0
var relay_accum := 0.0
var last_acked_seq := 0


func connect_to(url: String, nick: String) -> void:
	nickname = nick
	server_url = NetConfig.server_url(url)
	socket = WebSocketPeer.new()
	var err := socket.connect_to_url(server_url)
	if err != OK:
		failed.emit("Не удалось подключиться")
		return
	status_changed.emit("Подключение…")


func poll_session(delta: float) -> void:
	_flush_delayed()
	if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED and connected:
		connected = false
		reconnect_old = peer_id
		reconnect_until = Time.get_unix_time_from_system() + NetConfig.RECONNECT_SECONDS
		status_changed.emit("Связь потеряна, переподключение…")
		connect_to(server_url, nickname)
	socket.poll()
	var state := socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if not connected:
			connected = true
			status_changed.emit("На связи")
			if reconnect_old != 0 and Time.get_unix_time_from_system() <= reconnect_until:
				send({"t": "reconnect", "old": reconnect_old, "room": room_id})
		while socket.get_available_packet_count() > 0:
			if socket.was_string_packet():
				socket.get_packet()
			else:
				_receive_bytes(socket.get_packet())
		ping_timer -= delta
		if connected and ping_timer <= 0.0:
			ping_timer = 1.0
			send({"t": "ping", "c": Time.get_ticks_msec(), "ms": ping_ms})
	if relay_host and relay_sim != null:
		relay_accum += delta
		var step := 1.0 / float(NetConfig.TICK_HZ)
		while relay_accum >= step:
			relay_accum -= step
			relay_sim.step(step)
			var snap: Dictionary = relay_sim.snapshot()
			snap.erase("_packed")
			snap["t"] = "relay_snap"
			send(snap)
			_apply_snapshot(snap)


func send(message: Dictionary) -> void:
	if latency_ms > 0 or loss_percent > 0.0:
		var kind := String(message.get("t", ""))
		var unreliable := kind == "input" or kind == "snap" or kind == "relay_snap" or kind == "ping"
		if unreliable and randf() * 100.0 < loss_percent:
			return
		delay_queue.append({"at": Time.get_ticks_msec() + latency_ms, "message": message, "out": true})
		return
	_send_now(message)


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
	if relay_host and relay_sim != null:
		relay_sim.set_input(peer_id, seq, move, run, yaw, throw_pressed, aim)
	else:
		send(message)


func predict_local(move: Vector2, run: bool, yaw: float, delta: float) -> Vector3:
	var speed := 6.0 * (1.34 if run else 1.0)
	var wish := Vector3(move.x, 0.0, move.y).limit_length(1.0) * speed
	predicted.x = clampf(predicted.x + wish.x * delta, -14.0, 14.0)
	predicted.z = clampf(predicted.z + wish.z * delta, -14.0, 14.0)
	return predicted


func interpolated_fighters() -> Array:
	if interp.is_empty():
		return fighters.values()
	var render_time := Time.get_ticks_msec() - int(NetConfig.INTERP_DELAY * 1000.0)
	var older: Dictionary = interp[0]
	var newer: Dictionary = interp[interp.size() - 1]
	for i in range(interp.size() - 1):
		if int(interp[i].at) <= render_time and int(interp[i + 1].at) >= render_time:
			older = interp[i]
			newer = interp[i + 1]
			break
		if int(interp[i].at) <= render_time:
			older = interp[i]
			newer = interp[i]
	var span := maxi(1, int(newer.at) - int(older.at))
	var alpha := clampf(float(render_time - int(older.at)) / float(span), 0.0, 1.0)
	var blended: Array = []
	var newer_by_id: Dictionary = {}
	for fighter in newer.fighters:
		newer_by_id[int(fighter.id)] = fighter
	for fighter in older.fighters:
		var copy: Dictionary = fighter.duplicate()
		var other: Dictionary = newer_by_id.get(int(fighter.id), fighter)
		copy.x = lerpf(float(fighter.x), float(other.x), alpha)
		copy.y = lerpf(float(fighter.y), float(other.y), alpha)
		copy.z = lerpf(float(fighter.z), float(other.z), alpha)
		copy.yaw = lerp_angle(float(fighter.yaw), float(other.yaw), alpha)
		copy.anim = int(other.anim)
		copy.alive = bool(other.alive)
		blended.append(copy)
	return blended


func close() -> void:
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.close()
	connected = false


func _send_now(message: Dictionary) -> void:
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		var payload := NetProtocol.encode(message)
		bytes_up += payload.size()
		socket.send(payload, WebSocketPeer.WRITE_MODE_BINARY)


func _flush_delayed() -> void:
	var now := Time.get_ticks_msec()
	var kept: Array = []
	for item in delay_queue:
		if int(item.at) <= now:
			if bool(item.get("out", false)):
				_send_now(item.message)
			else:
				_handle(item.message)
		else:
			kept.append(item)
	delay_queue = kept


var bytes_up := 0
var bytes_down := 0


func _receive_bytes(payload: PackedByteArray) -> void:
	bytes_down += payload.size()
	var message := NetProtocol.decode(payload)
	if message.is_empty():
		return
	if latency_ms > 0 or loss_percent > 0.0:
		var kind := String(message.get("t", ""))
		var unreliable := kind == "input" or kind == "snap" or kind == "relay_snap" or kind == "ping" or kind == "pong"
		if unreliable and randf() * 100.0 < loss_percent:
			return
		delay_queue.append({"at": Time.get_ticks_msec() + latency_ms, "message": message, "out": false})
		return
	_handle(message)


func _handle(message: Dictionary) -> void:
	match String(message.get("t", "")):
		"hello":
			peer_id = int(message.get("id", 0))
			send({"t": "ping", "c": Time.get_ticks_msec(), "ms": ping_ms})
			send({"t": "list"})
		"pong":
			ping_ms = maxi(0, Time.get_ticks_msec() - int(message.get("c", Time.get_ticks_msec())))
		"rooms":
			rooms_changed.emit(message.get("rooms", []))
		"lobby":
			lobby = message
			room_id = int(message.get("room", 0))
			relay_host = bool(message.get("relay", false)) and int(message.get("host", 0)) == peer_id
			lobby_changed.emit(lobby)
		"start":
			if relay_host:
				_start_relay_sim()
			match_started.emit()
		"snap", "relay_snap":
			_apply_snapshot(message)
		"input":
			if relay_host and relay_sim != null:
				var move := Vector2(float(message.get("mx", 0.0)), float(message.get("mz", 0.0)))
				var aim := Vector3(float(message.get("ax", 0.0)), float(message.get("ay", 1.2)), float(message.get("az", 0.0)))
				relay_sim.set_input(int(message.get("from", 0)), int(message.get("seq", 0)), move, bool(message.get("run", false)), float(message.get("yaw", 0.0)), bool(message.get("throw", false)), aim)
		"buy":
			if relay_host and relay_sim != null:
				relay_sim.buy_item(int(message.get("from", peer_id)), String(message.get("item", "")))
		"use":
			if relay_host and relay_sim != null and String(message.get("item", "")) == "wall":
				relay_sim.use_wall(int(message.get("from", peer_id)))
		"chat":
			chat_received.emit(message)
		"error":
			failed.emit(String(message.get("error", "Ошибка")))
		"reconnected":
			if bool(message.get("ok", false)):
				peer_id = int(message.get("id", peer_id))
				reconnect_old = 0
				status_changed.emit("Снова в комнате")
		_:
			pass


func _apply_snapshot(message: Dictionary) -> void:
	snapshot = message
	for row in message.get("p", []):
		var fighter := NetProtocol.unpack_fighter(row)
		fighters[int(fighter.id)] = fighter
		if int(fighter.id) == peer_id:
			_reconcile_local(fighter)
	interp.append({"at": Time.get_ticks_msec(), "fighters": fighters.values()})
	while interp.size() > 12:
		interp.pop_front()
	snapshot_received.emit(message)


func _start_relay_sim() -> void:
	relay_sim = MatchSim.new()
	if String(lobby.get("mode", "tdm")) == "rounds":
		relay_sim.configure_rounds(int(lobby.get("team_size", 4)), int(lobby.get("wins", 7)))
	else:
		relay_sim.configure(int(lobby.get("team_size", 4)), 25, 300.0)
	relay_sim.map_id = String(lobby.get("map", "yard"))
	for player in lobby.get("players", []):
		relay_sim.add_fighter(int(player.id), int(player.team), String(player.nick), false)
	relay_sim.fill_bots(1000)
	relay_accum = 0.0


func _reconcile_local(fighter: Dictionary) -> void:
	var server_pos := Vector3(float(fighter.x), float(fighter.y), float(fighter.z))
	last_acked_seq = int(fighter.get("last_seq", last_acked_seq))
	var kept: Array = []
	for item in pending_inputs:
		if int(item.seq) > last_acked_seq:
			kept.append(item)
	pending_inputs = kept
	last_reconcile_error = predicted.distance_to(server_pos)
	predicted = server_pos
	var step := 1.0 / float(NetConfig.TICK_HZ)
	for item in pending_inputs:
		predict_local(Vector2(float(item.mx), float(item.mz)), bool(item.run), float(item.yaw), step)
	if last_reconcile_error < 0.35:
		predicted = predicted.lerp(server_pos, 0.15) if pending_inputs.is_empty() else predicted
