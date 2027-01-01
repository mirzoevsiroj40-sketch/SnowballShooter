extends SceneTree

const NetSession = preload("res://scripts/net_session.gd")

var session: Node
var role := "guest"
var url := "ws://127.0.0.1:9080"
var nick := "Клиент"
var room_code := ""
var started := false
var saw_remote := false
var saw_score := false
var saw_move := false
var saw_lobby := false
var joined_code := false
var start_msec := 0
var throw_sent := false
var latency := 0
var loss := 0.0


func _initialize() -> void:
	_read_args()
	_run.call_deferred()


func _read_args() -> void:
	for arg in OS.get_cmdline_user_args():
		var text := String(arg)
		if text.begins_with("role="):
			role = text.substr(5)
		elif text.begins_with("url="):
			url = text.substr(4)
		elif text.begins_with("nick="):
			nick = text.substr(5)
		elif text.begins_with("code="):
			room_code = text.substr(5)
		elif text.begins_with("latency="):
			latency = int(text.substr(8))
		elif text.begins_with("loss="):
			loss = float(text.substr(5))


func _run() -> void:
	session = NetSession.new()
	root.add_child(session)
	session.latency_ms = latency
	session.loss_percent = loss
	session.lobby_changed.connect(_on_lobby)
	session.match_started.connect(func(): started = true)
	session.snapshot_received.connect(_on_snapshot)
	session.failed.connect(func(text: String): print("CLIENT_ERROR ", text))
	session.connect_to(url, nick)
	start_msec = Time.get_ticks_msec()
	var sent_hello_action := false
	while Time.get_ticks_msec() - start_msec < 24000:
		session.poll_session(1.0 / 30.0)
		if session.connected and session.peer_id != 0 and not sent_hello_action:
			sent_hello_action = true
			_begin()
		if started:
			_play()
		if saw_score and saw_remote and saw_move:
			print("PHASE2_CLIENT_OK role=%s score=1 remote=1 move=1 ping=%d" % [role, session.ping_ms])
			var linger := Time.get_ticks_msec()
			while Time.get_ticks_msec() - linger < 800:
				session.poll_session(1.0 / 30.0)
				if started:
					_play()
				await process_frame
			session.close()
			quit(0)
			return
		await process_frame
	print("PHASE2_CLIENT_FAIL role=%s lobby=%s start=%s remote=%s move=%s score=%s code=%s" % [role, saw_lobby, started, saw_remote, saw_move, saw_score, joined_code])
	quit(1)


func _begin() -> void:
	if role == "host":
		session.send({"t": "create", "name": "Тест", "nick": nick, "team_size": 1, "private": false})
	elif role == "codehost":
		session.send({"t": "create", "name": "Код", "nick": nick, "team_size": 1, "private": true, "relay": true})
	elif role == "codeguest":
		session.send({"t": "code", "code": room_code, "nick": nick})
	else:
		session.send({"t": "quick", "nick": nick})


func _on_lobby(state: Dictionary) -> void:
	saw_lobby = true
	room_code = String(state.get("code", room_code))
	if role == "codehost":
		print("PHASE2_CODE %s" % room_code)
	var players: Array = state.get("players", [])
	if String(state.get("phase", "")) == "lobby":
		if not bool(session.get_meta("readied", false)):
			session.set_meta("readied", true)
			session.send({"t": "ready", "ready": true})
	var everyone_ready := players.size() >= 2
	for player in players:
		if not bool(player.get("ready", false)):
			everyone_ready = false
	if String(state.get("phase", "")) == "lobby" and everyone_ready and int(state.get("host", 0)) == session.peer_id:
		session.send({"t": "start"})
	if role == "codeguest":
		joined_code = true
		print("PHASE2_CODE_JOIN_OK")


func _play() -> void:
	var target := Vector3(0, 1.2, -8)
	for fighter in session.fighters.values():
		if int(fighter.id) != session.peer_id:
			saw_remote = true
			target = Vector3(float(fighter.x), 1.2, float(fighter.z))
		elif absf(float(fighter.z)) < 7.6:
			saw_move = true
	var move := Vector2(0, -1) if role == "host" or role == "codehost" else Vector2(0, 1)
	session.predict_local(move, true, 0.0, 1.0 / 30.0)
	var should_throw := saw_remote and Time.get_ticks_msec() - start_msec > 2500 and not saw_score
	if should_throw:
		throw_sent = true
	session.send_input(move, true, 0.0, should_throw, target)
	if latency > 0 and session.predicted.length() > 0.2:
		saw_move = true
	if session.ping_ms == 0:
		session.send({"t": "ping", "c": Time.get_ticks_msec()})


func _on_snapshot(snapshot: Dictionary) -> void:
	started = true
	if int(snapshot.get("b", 0)) + int(snapshot.get("r", 0)) > 0:
		saw_score = true
		print("PHASE2_SCORE b=%s r=%s" % [snapshot.get("b", 0), snapshot.get("r", 0)])
