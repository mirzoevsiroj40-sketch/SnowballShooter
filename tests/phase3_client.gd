extends SceneTree

const NetSession = preload("res://scripts/net_session.gd")

var session: Node
var role := "guest"
var url := "ws://127.0.0.1:9080"
var nick := "Клиент"
var started := false
var bought := false
var chatted := false
var saw_chat := false
var saw_board := false
var saw_buy := false
var saw_round := false
var voted := false
var saw_vote := false
var kicked := false
var start_msec := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var text := String(arg)
		if text.begins_with("role="):
			role = text.substr(5)
		elif text.begins_with("url="):
			url = text.substr(4)
		elif text.begins_with("nick="):
			nick = text.substr(5)
	_run.call_deferred()


func _run() -> void:
	session = NetSession.new()
	root.add_child(session)
	session.lobby_changed.connect(_on_lobby)
	session.match_started.connect(func(): started = true)
	session.snapshot_received.connect(_on_snap)
	session.chat_received.connect(func(_message): saw_chat = true)
	session.failed.connect(_on_fail)
	session.connect_to(url, nick)
	start_msec = Time.get_ticks_msec()
	var began := false
	while Time.get_ticks_msec() - start_msec < 240000:
		session.poll_session(0.05)
		if session.connected and session.peer_id != 0 and not began:
			began = true
			if role == "host":
				session.send({"t": "create", "name": "Раунды", "nick": nick, "team_size": 2, "bots": false, "mode": "rounds", "map": "yard", "wins": 5, "round_time": 8.0, "buy_time": 2.0})
			else:
				session.send({"t": "quick", "nick": nick})
		if started:
			session.send_input(Vector2(0, -1 if role == "host" else 1), true, 0.0, true, Vector3(0, 1.2, 0))
		if started and String(session.snapshot.get("phase", "")) == "buy" and not bought:
			session.send({"t": "buy", "item": "vest"})
			bought = true
		if started and not chatted:
			session.send({"t": "chat", "channel": "all", "text": "Привет!", "nick": nick})
			chatted = true
		if role == "host" and saw_vote and not voted:
			session.send({"t": "map_vote", "map": "yard"})
			voted = true
		if role == "host" and started and not kicked and Time.get_ticks_msec() - start_msec > 12000:
			for player in session.lobby.get("players", []):
				if String(player.get("nick", "")) == "КикМи":
					session.send({"t": "kick", "id": int(player.id)})
					kicked = true
		if _done():
			print("PHASE3_CLIENT_OK %s" % role)
			quit(0)
			return
		await process_frame
	print("PHASE3_CLIENT_TIMEOUT %s buy=%s chat=%s board=%s round=%s vote=%s phase=%s b=%s r=%s" % [role, saw_buy, saw_chat, saw_board, saw_round, saw_vote, session.snapshot.get("phase", ""), session.snapshot.get("b", -1), session.snapshot.get("r", -1)])
	quit(1)


func _on_lobby(state: Dictionary) -> void:
	if String(state.get("phase", "lobby")) == "lobby" and not bool(session.get_meta("readied", false)):
		session.set_meta("readied", true)
		session.send({"t": "ready", "ready": true})
	if role == "host" and String(state.get("phase", "lobby")) == "lobby":
		var humans := 0
		var ready := true
		for player in state.get("players", []):
			if bool(player.get("connected", true)):
				humans += 1
				if not bool(player.get("ready", false)):
					ready = false
		if humans >= 4 and ready:
			session.send({"t": "start"})
	if String(state.get("phase", "")) == "vote":
		saw_vote = true
	if role == "kick" and String(state.get("phase", "")) != "lobby":
		pass


func _on_snap(snapshot: Dictionary) -> void:
	if String(snapshot.get("phase", "")) == "buy":
		saw_buy = true
	if snapshot.get("board", []).size() >= 2:
		saw_board = true
	if int(snapshot.get("b", 0)) + int(snapshot.get("r", 0)) > 0 or String(snapshot.get("phase", "")) == "end":
		saw_round = true
	if bool(snapshot.get("over", false)):
		saw_vote = true


func _on_fail(text: String) -> void:
	if role == "kick" and text.find("исключили") >= 0:
		print("PHASE3_KICKED_OK")
		quit(0)


func _done() -> bool:
	if role == "kick":
		return false
	return started and saw_buy and saw_chat and saw_board and saw_round and saw_vote
