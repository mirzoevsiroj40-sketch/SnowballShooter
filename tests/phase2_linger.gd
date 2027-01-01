extends SceneTree

const NetSession = preload("res://scripts/net_session.gd")

var session: Node
var nick := "Гость"
var url := "ws://127.0.0.1:9080"
var room_name := ""
var mode := "join"


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var text := String(arg)
		if text.begins_with("nick="):
			nick = text.substr(5)
		elif text.begins_with("url="):
			url = text.substr(4)
		elif text.begins_with("room="):
			room_name = text.substr(5)
		elif text.begins_with("mode="):
			mode = text.substr(5)
	_run.call_deferred()


func _run() -> void:
	session = NetSession.new()
	root.add_child(session)
	session.lobby_changed.connect(func(_state):
		if not bool(session.get_meta("readied", false)):
			session.set_meta("readied", true)
			session.send({"t": "ready", "ready": true})
	)
	session.rooms_changed.connect(_on_rooms)
	session.connect_to(url, nick)
	var started := Time.get_ticks_msec()
	var sent := false
	while Time.get_ticks_msec() - started < 20000:
		session.poll_session(1.0 / 30.0)
		if session.connected and session.peer_id != 0 and not sent:
			sent = true
			if mode == "host":
				session.send({"t": "create", "name": room_name if not room_name.is_empty() else "Двор", "nick": nick, "team_size": 5, "private": false})
			else:
				session.send({"t": "list"})
		if mode != "host" and session.room_id == 0 and Time.get_ticks_msec() - started > 800:
			session.send({"t": "list"})
		await process_frame
	quit(0)


func _on_rooms(rooms: Array) -> void:
	if mode == "host" or session.room_id != 0 or rooms.is_empty():
		return
	var chosen: Dictionary = rooms[0]
	for room in rooms:
		if int(room.get("id", 0)) > int(chosen.get("id", 0)):
			chosen = room
	session.send({"t": "join", "room": int(chosen.get("id", 0)), "nick": nick})
