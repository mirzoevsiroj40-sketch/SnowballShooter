extends SceneTree

const LanSession = preload("res://scripts/lan_session.gd")

var role := "host"
var session: Node
var started := false
var saw_remote := false
var start_msec := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if String(arg).begins_with("role="):
			role = String(arg).substr(5)
	_run.call_deferred()


func _run() -> void:
	session = LanSession.new()
	root.add_child(session)
	session.lobby_changed.connect(_on_lobby)
	session.match_started.connect(func(): started = true)
	session.snapshot_received.connect(_on_snapshot)
	session.failed.connect(func(text: String): print("LAN_ERROR ", text))
	if role == "host":
		session.host_game("Двор", "Хост", 1)
	else:
		session.join_game("127.0.0.1", "Гость")
	start_msec = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start_msec < 12000:
		session.poll_session(1.0 / 30.0)
		if started:
			var move := Vector2(0, -1) if role == "host" else Vector2(0, 1)
			session.send_input(move, true, 0.0, saw_remote, Vector3(0, 1.2, 0))
			for fighter in session.fighters.values():
				if int(fighter.id) != int(session.peer_id):
					saw_remote = true
		if started and saw_remote:
			print("PHASE2_LAN_MATCH_OK role=%s" % role)
			var linger := Time.get_ticks_msec()
			while Time.get_ticks_msec() - linger < 1500:
				session.poll_session(1.0 / 30.0)
				await process_frame
			session.close()
			quit(0)
			return
		await process_frame
	print("PHASE2_LAN_MATCH_FAIL role=%s start=%s remote=%s" % [role, started, saw_remote])
	quit(1)


func _on_lobby(state: Dictionary) -> void:
	var players: Array = state.get("players", [])
	if String(state.get("phase", "")) == "lobby" and not bool(session.get_meta("readied", false)):
		session.set_meta("readied", true)
		session.send({"t": "ready", "ready": true})
	var everyone_ready := players.size() >= 2
	for player in players:
		if not bool(player.get("ready", false)):
			everyone_ready = false
	if role == "host" and everyone_ready and String(state.get("phase", "")) == "lobby":
		session.send({"t": "start"})


func _on_snapshot(_snapshot: Dictionary) -> void:
	started = true
