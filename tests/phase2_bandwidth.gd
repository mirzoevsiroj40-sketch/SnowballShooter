extends SceneTree

const NetSession = preload("res://scripts/net_session.gd")

var session: Node
var role := "guest"
var url := "ws://127.0.0.1:9080"
var nick := "Игрок"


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
	session.connect_to(url, nick)
	var started := Time.get_ticks_msec()
	var sent := false
	var match_at := 0
	while Time.get_ticks_msec() - started < 16000:
		session.poll_session(1.0 / 30.0)
		if session.connected and session.peer_id != 0 and not sent:
			sent = true
			if role == "host":
				session.send({"t": "create", "name": "Полоса", "nick": nick, "team_size": 5, "bots": false})
			else:
				session.send({"t": "quick", "nick": nick})
		if session.snapshot.get("t", "") == "snap" or not session.snapshot.is_empty():
			if match_at == 0:
				match_at = Time.get_ticks_msec()
				session.bytes_up = 0
				session.bytes_down = 0
			session.send_input(Vector2(0.2, -0.4), true, 0.3, false, Vector3(0, 1.2, -6))
			if Time.get_ticks_msec() - match_at >= 3000:
				var elapsed := float(Time.get_ticks_msec() - match_at) / 1000.0
				print("PHASE2_BANDWIDTH role=%s up=%.0f down=%.0f" % [role, float(session.bytes_up) / elapsed, float(session.bytes_down) / elapsed])
				quit(0)
				return
		await process_frame
	print("PHASE2_BANDWIDTH_FAIL role=%s" % role)
	quit(1)


func _on_lobby(state: Dictionary) -> void:
	if not bool(session.get_meta("readied", false)):
		session.set_meta("readied", true)
		session.send({"t": "ready", "ready": true})
	var players: Array = state.get("players", [])
	var ready := players.size() >= 10
	for player in players:
		if not bool(player.get("ready", false)):
			ready = false
	if role == "host" and ready and String(state.get("phase", "")) == "lobby":
		session.send({"t": "start"})
