extends RefCounted

const NetConfig = preload("res://scripts/net_config.gd")
const MapCatalog = preload("res://scripts/map_catalog.gd")

const ANIM_IDLE := 0
const ANIM_RUN := 1
const ANIM_THROW := 2
const ANIM_HIT := 3
const ANIM_FALL := 4

const TYPES := {
	"hello": 1,
	"ping": 2,
	"pong": 3,
	"list": 4,
	"rooms": 5,
	"create": 6,
	"join": 7,
	"code": 8,
	"quick": 9,
	"ready": 10,
	"team": 11,
	"start": 12,
	"input": 13,
	"snap": 14,
	"relay_snap": 15,
	"lobby": 16,
	"error": 17,
	"reconnect": 18,
	"reconnected": 19,
	"kick": 20,
	"leave": 21,
	"hello_lan": 22,
	"buy": 23,
	"chat": 24,
	"map_vote": 25,
	"vote_kick": 26,
	"use": 27,
}

const TYPE_NAMES := [
	"",
	"hello",
	"ping",
	"pong",
	"list",
	"rooms",
	"create",
	"join",
	"code",
	"quick",
	"ready",
	"team",
	"start",
	"input",
	"snap",
	"relay_snap",
	"lobby",
	"error",
	"reconnect",
	"reconnected",
	"kick",
	"leave",
	"hello_lan",
	"buy",
	"chat",
	"map_vote",
	"vote_kick",
	"use",
]


static func encode(message: Dictionary) -> PackedByteArray:
	var buf := StreamPeerBuffer.new()
	var kind := String(message.get("t", ""))
	buf.put_u8(1)
	buf.put_u8(int(TYPES.get(kind, 0)))
	match kind:
		"hello":
			buf.put_u16(int(message.get("id", 0)))
			buf.put_u8(int(message.get("protocol", NetConfig.PROTOCOL)))
		"ping", "pong":
			buf.put_u32(int(message.get("c", 0)))
			buf.put_u16(clampi(int(message.get("ms", 0)), 0, 65535))
		"list", "team", "start", "leave":
			pass
		"create":
			_put_str(buf, String(message.get("name", "Комната")))
			_put_str(buf, String(message.get("nick", "Игрок")))
			buf.put_u8(_mode_id(String(message.get("mode", "tdm"))))
			_put_str(buf, MapCatalog.sanitize(String(message.get("map", "yard"))))
			buf.put_u8(clampi(int(message.get("team_size", 4)), 1, 5))
			var flags := 0
			if bool(message.get("private", false)):
				flags |= 1
			if bool(message.get("relay", false)):
				flags |= 2
			if bool(message.get("bots", true)):
				flags |= 4
			buf.put_u8(flags)
			buf.put_u8(_difficulty_id(String(message.get("difficulty", "normal"))))
			_put_str(buf, String(message.get("password", "")))
			buf.put_u8(clampi(int(message.get("wins", 7)), 1, 10))
			buf.put_u16(clampi(int(round(float(message.get("round_time", 105.0)))), 1, 600))
			buf.put_u8(clampi(int(round(float(message.get("buy_time", 10.0)))), 1, 30))
		"join":
			buf.put_u16(int(message.get("room", 0)))
			_put_str(buf, String(message.get("password", "")))
			_put_str(buf, String(message.get("nick", "Игрок")))
		"code":
			_put_str(buf, String(message.get("code", "")))
			_put_str(buf, String(message.get("nick", "Игрок")))
		"quick", "hello_lan":
			_put_str(buf, String(message.get("nick", "Игрок")))
		"ready":
			buf.put_u8(1 if bool(message.get("ready", true)) else 0)
		"input":
			buf.put_u16(int(message.get("seq", 0)))
			buf.put_8(clampi(int(round(float(message.get("mx", 0.0)) * 100.0)), -100, 100))
			buf.put_8(clampi(int(round(float(message.get("mz", 0.0)) * 100.0)), -100, 100))
			var input_flags := 0
			if bool(message.get("run", false)):
				input_flags |= 1
			if bool(message.get("throw", false)):
				input_flags |= 2
			buf.put_u8(input_flags)
			buf.put_16(clampi(int(round(float(message.get("yaw", 0.0)) * 1000.0)), -32768, 32767))
			buf.put_16(quantize_cm(float(message.get("ax", 0.0))))
			buf.put_16(quantize_cm(float(message.get("ay", 1.2))))
			buf.put_16(quantize_cm(float(message.get("az", 0.0))))
			buf.put_u16(int(message.get("from", 0)))
		"snap", "relay_snap":
			_put_snapshot(buf, message)
		"lobby":
			_put_lobby(buf, message)
		"rooms":
			var rooms: Array = message.get("rooms", [])
			buf.put_u8(mini(rooms.size(), 255))
			for room in rooms:
				buf.put_u16(int(room.get("id", 0)))
				_put_str(buf, String(room.get("name", "")))
				_put_str(buf, MapCatalog.sanitize(String(room.get("map", "yard"))))
				buf.put_u8(1 if String(room.get("mode", "tdm")) == "tdm" else 0)
				buf.put_u8(int(room.get("players", 0)))
				buf.put_u8(int(room.get("max", 10)))
				buf.put_u8(1 if bool(room.get("locked", false)) else 0)
		"error":
			_put_str(buf, String(message.get("error", "Ошибка")))
		"reconnect":
			buf.put_u16(int(message.get("old", 0)))
			buf.put_u16(int(message.get("room", 0)))
		"reconnected":
			buf.put_u8(1 if bool(message.get("ok", false)) else 0)
			buf.put_u16(int(message.get("id", 0)))
		"kick", "vote_kick":
			buf.put_u16(int(message.get("id", 0)))
		"buy", "use":
			_put_str(buf, String(message.get("item", "")))
		"chat":
			buf.put_u8(1 if String(message.get("channel", "all")) == "team" else 0)
			_put_str(buf, String(message.get("nick", "")))
			_put_str(buf, String(message.get("text", "")))
			buf.put_u8(int(message.get("team", 0)))
		"map_vote":
			_put_str(buf, String(message.get("map", "yard")))
		_:
			pass
	return buf.data_array


static func decode(payload: PackedByteArray) -> Dictionary:
	if payload.size() < 2:
		return {}
	var buf := StreamPeerBuffer.new()
	buf.data_array = payload
	buf.seek(0)
	if buf.get_u8() != 1:
		return {}
	var type_id := buf.get_u8()
	if type_id <= 0 or type_id >= TYPE_NAMES.size():
		return {}
	var kind: String = TYPE_NAMES[type_id]
	var message := {"t": kind}
	match kind:
		"hello":
			message["id"] = buf.get_u16()
			message["protocol"] = buf.get_u8()
		"ping", "pong":
			message["c"] = buf.get_u32()
			message["ms"] = buf.get_u16()
		"create":
			message["name"] = _get_str(buf)
			message["nick"] = _get_str(buf)
			message["mode"] = _mode_name(buf.get_u8())
			message["map"] = MapCatalog.sanitize(_get_str(buf))
			message["team_size"] = buf.get_u8()
			var flags := buf.get_u8()
			message["private"] = (flags & 1) != 0
			message["relay"] = (flags & 2) != 0
			message["bots"] = (flags & 4) != 0
			message["difficulty"] = _difficulty_name(buf.get_u8())
			message["password"] = _get_str(buf)
			if buf.get_position() < buf.get_size():
				message["wins"] = buf.get_u8()
				message["round_time"] = float(buf.get_u16())
				message["buy_time"] = float(buf.get_u8())
		"join":
			message["room"] = buf.get_u16()
			message["password"] = _get_str(buf)
			message["nick"] = _get_str(buf)
		"code":
			message["code"] = _get_str(buf)
			message["nick"] = _get_str(buf)
		"quick", "hello_lan":
			message["nick"] = _get_str(buf)
		"ready":
			message["ready"] = buf.get_u8() == 1
		"input":
			message["seq"] = buf.get_u16()
			message["mx"] = float(buf.get_8()) / 100.0
			message["mz"] = float(buf.get_8()) / 100.0
			var input_flags := buf.get_u8()
			message["run"] = (input_flags & 1) != 0
			message["throw"] = (input_flags & 2) != 0
			message["yaw"] = float(buf.get_16()) / 1000.0
			message["ax"] = dequantize_cm(buf.get_16())
			message["ay"] = dequantize_cm(buf.get_16())
			message["az"] = dequantize_cm(buf.get_16())
			message["from"] = buf.get_u16()
		"snap", "relay_snap":
			_get_snapshot(buf, message)
		"lobby":
			_get_lobby(buf, message)
		"rooms":
			var count := buf.get_u8()
			var rooms: Array = []
			for _i in count:
				rooms.append({
					"id": buf.get_u16(),
					"name": _get_str(buf),
					"map": MapCatalog.sanitize(_get_str(buf)),
					"mode": _mode_name(buf.get_u8()),
					"players": buf.get_u8(),
					"max": buf.get_u8(),
					"locked": buf.get_u8() == 1,
				})
			message["rooms"] = rooms
		"error":
			message["error"] = _get_str(buf)
		"reconnect":
			message["old"] = buf.get_u16()
			message["room"] = buf.get_u16()
		"reconnected":
			message["ok"] = buf.get_u8() == 1
			message["id"] = buf.get_u16()
		"kick", "vote_kick":
			message["id"] = buf.get_u16()
		"buy", "use":
			message["item"] = _get_str(buf)
		"chat":
			message["channel"] = "team" if buf.get_u8() == 1 else "all"
			message["nick"] = _get_str(buf)
			message["text"] = _get_str(buf)
			message["team"] = buf.get_u8()
		"map_vote":
			message["map"] = _get_str(buf)
	return message


static func quantize_cm(value: float) -> int:
	return clampi(int(round(value * 100.0)), -32768, 32767)


static func dequantize_cm(value: int) -> float:
	return float(value) / 100.0


static func pack_fighter(fighter: Dictionary) -> Array:
	return [
		int(fighter.id),
		int(fighter.team),
		quantize_cm(float(fighter.x)),
		quantize_cm(float(fighter.y)),
		quantize_cm(float(fighter.z)),
		int(round(float(fighter.yaw) * 1000.0)),
		int(fighter.anim),
		1 if bool(fighter.alive) else 0,
		1 if bool(fighter.bot) else 0,
		String(fighter.nick),
		int(fighter.get("last_seq", 0)),
	]


static func unpack_fighter(row: Array) -> Dictionary:
	return {
		"id": int(row[0]),
		"team": int(row[1]),
		"x": dequantize_cm(int(row[2])),
		"y": dequantize_cm(int(row[3])),
		"z": dequantize_cm(int(row[4])),
		"yaw": float(row[5]) / 1000.0,
		"anim": int(row[6]),
		"alive": int(row[7]) == 1,
		"bot": int(row[8]) == 1,
		"nick": String(row[9]),
		"last_seq": int(row[10]) if row.size() > 10 else 0,
	}


static func fighter_changed(previous: Array, current: Array) -> bool:
	if previous.is_empty() or previous.size() != current.size():
		return true
	for i in current.size():
		if previous[i] != current[i]:
			return true
	return false


static func make_code() -> String:
	const ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var code := ""
	for _i in 6:
		code += ALPHABET[randi() % ALPHABET.length()]
	return code


static func mode_label(mode_id: String) -> String:
	if mode_id == "rounds":
		return "Раунды"
	if mode_id == "waves":
		return "Волны"
	return "Команда на команду"


static func map_label(map_id: String) -> String:
	return MapCatalog.label_for(map_id)


static func _put_snapshot(buf: StreamPeerBuffer, message: Dictionary) -> void:
	buf.put_u16(int(message.get("k", 0)))
	buf.put_u8(clampi(int(message.get("b", 0)), 0, 255))
	buf.put_u8(clampi(int(message.get("r", 0)), 0, 255))
	buf.put_u16(clampi(int(message.get("tm", 0)), 0, 65535))
	var flags := 0
	if bool(message.get("over", false)):
		flags |= 1
	if bool(message.get("full", false)):
		flags |= 2
	buf.put_u8(flags)
	_put_str(buf, String(message.get("win", "")))
	var rows: Array = message.get("p", [])
	buf.put_u8(mini(rows.size(), 255))
	for row in rows:
		buf.put_u16(int(row[0]))
		buf.put_u8(int(row[1]))
		buf.put_16(int(row[2]))
		buf.put_16(int(row[3]))
		buf.put_16(int(row[4]))
		buf.put_16(clampi(int(row[5]), -32768, 32767))
		buf.put_u8(int(row[6]))
		var fighter_flags := 0
		if int(row[7]) == 1:
			fighter_flags |= 1
		if int(row[8]) == 1:
			fighter_flags |= 2
		buf.put_u8(fighter_flags)
		_put_str(buf, String(row[9]))
		buf.put_u16(int(row[10]) if row.size() > 10 else 0)
	var balls: Array = message.get("s", [])
	buf.put_u8(mini(balls.size(), 255))
	for ball in balls:
		buf.put_u16(int(ball[0]))
		buf.put_16(int(ball[1]))
		buf.put_16(int(ball[2]))
		buf.put_16(int(ball[3]))
	var events: Array = message.get("ev", [])
	buf.put_u8(mini(events.size(), 255))
	for event in events:
		var kind := String(event.get("e", ""))
		var event_id := 2
		if kind == "hit":
			event_id = 1
		elif kind == "armor":
			event_id = 3
		elif kind == "round":
			event_id = 4
		buf.put_u8(event_id)
		buf.put_u16(int(event.get("killer", event.get("id", 0))))
		buf.put_u16(int(event.get("victim", event.get("ball", 0))))
	_put_phase3(buf, message)


static func _get_snapshot(buf: StreamPeerBuffer, message: Dictionary) -> void:
	message["k"] = buf.get_u16()
	message["b"] = buf.get_u8()
	message["r"] = buf.get_u8()
	message["tm"] = buf.get_u16()
	var flags := buf.get_u8()
	message["over"] = (flags & 1) != 0
	message["full"] = (flags & 2) != 0
	message["win"] = _get_str(buf)
	var fighter_count := buf.get_u8()
	var rows: Array = []
	for _i in fighter_count:
		var fighter_id := buf.get_u16()
		var team := buf.get_u8()
		var x := buf.get_16()
		var y := buf.get_16()
		var z := buf.get_16()
		var yaw := buf.get_16()
		var anim := buf.get_u8()
		var fighter_flags := buf.get_u8()
		var nick := _get_str(buf)
		var seq := buf.get_u16()
		rows.append([fighter_id, team, x, y, z, yaw, anim, 1 if (fighter_flags & 1) != 0 else 0, 1 if (fighter_flags & 2) != 0 else 0, nick, seq])
	message["p"] = rows
	var ball_count := buf.get_u8()
	var balls: Array = []
	for _j in ball_count:
		balls.append([buf.get_u16(), buf.get_16(), buf.get_16(), buf.get_16()])
	message["s"] = balls
	var event_count := buf.get_u8()
	var events: Array = []
	for _k in event_count:
		var event_kind := buf.get_u8()
		var a := buf.get_u16()
		var b := buf.get_u16()
		if event_kind == 1:
			events.append({"e": "hit", "killer": a, "victim": b})
		elif event_kind == 3:
			events.append({"e": "armor", "killer": a, "victim": b})
		elif event_kind == 4:
			events.append({"e": "round", "killer": a, "victim": b})
		else:
			events.append({"e": "throw", "id": a, "ball": b})
	message["ev"] = events
	_get_phase3(buf, message)


static func _put_lobby(buf: StreamPeerBuffer, message: Dictionary) -> void:
	buf.put_u16(int(message.get("room", 0)))
	_put_str(buf, String(message.get("name", "")))
	_put_str(buf, String(message.get("code", "")))
	buf.put_u8(_phase_id(String(message.get("phase", "lobby"))))
	buf.put_u8(int(message.get("team_size", 4)))
	var flags := 0
	if bool(message.get("relay", false)):
		flags |= 1
	if bool(message.get("bots", true)):
		flags |= 2
	buf.put_u8(flags)
	buf.put_u16(int(message.get("host", 0)))
	# mode/wins/map are appended after players so older fields stay in place
	var players: Array = message.get("players", [])
	buf.put_u8(mini(players.size(), 255))
	for player in players:
		buf.put_u16(int(player.get("id", 0)))
		_put_str(buf, String(player.get("nick", "")))
		buf.put_u8(int(player.get("team", 0)))
		var player_flags := 0
		if bool(player.get("ready", false)):
			player_flags |= 1
		if bool(player.get("host", false)):
			player_flags |= 2
		if bool(player.get("connected", true)):
			player_flags |= 4
		if bool(player.get("bot", false)):
			player_flags |= 8
		buf.put_u8(player_flags)
		buf.put_u16(clampi(int(player.get("ping", 0)), 0, 65535))
	buf.put_u8(_mode_id(String(message.get("mode", "tdm"))))
	buf.put_u8(clampi(int(message.get("wins", 7)), 1, 10))
	_put_str(buf, String(message.get("map", "yard")))


static func _get_lobby(buf: StreamPeerBuffer, message: Dictionary) -> void:
	message["room"] = buf.get_u16()
	message["name"] = _get_str(buf)
	message["code"] = _get_str(buf)
	message["phase"] = _phase_name(buf.get_u8())
	message["team_size"] = buf.get_u8()
	var flags := buf.get_u8()
	message["relay"] = (flags & 1) != 0
	message["bots"] = (flags & 2) != 0
	message["host"] = buf.get_u16()
	var count := buf.get_u8()
	var players: Array = []
	for _i in count:
		var player_flags := 0
		var player := {
			"id": buf.get_u16(),
			"nick": _get_str(buf),
			"team": buf.get_u8(),
		}
		player_flags = buf.get_u8()
		player["ready"] = (player_flags & 1) != 0
		player["host"] = (player_flags & 2) != 0
		player["connected"] = (player_flags & 4) != 0
		player["bot"] = (player_flags & 8) != 0
		player["ping"] = buf.get_u16()
		players.append(player)
	message["players"] = players
	if buf.get_position() < buf.get_size():
		message["mode"] = _mode_name(buf.get_u8())
		message["wins"] = buf.get_u8()
		message["map"] = _get_str(buf)
	else:
		message["mode"] = "tdm"
		message["wins"] = 7
		message["map"] = "yard"


static func _put_str(buf: StreamPeerBuffer, value: String) -> void:
	var bytes := value.to_utf8_buffer()
	var size := mini(bytes.size(), 255)
	buf.put_u8(size)
	if size > 0:
		buf.put_data(bytes.slice(0, size))


static func _get_str(buf: StreamPeerBuffer) -> String:
	var size := buf.get_u8()
	if size <= 0:
		return ""
	var chunk: Array = buf.get_data(size)
	if int(chunk[0]) != OK:
		return ""
	return (chunk[1] as PackedByteArray).get_string_from_utf8()


static func _mode_id(mode_id: String) -> int:
	if mode_id == "rounds":
		return 2
	if mode_id == "waves":
		return 0
	return 1


static func _mode_name(value: int) -> String:
	if value == 2:
		return "rounds"
	if value == 0:
		return "waves"
	return "tdm"


static func _phase_id(phase: String) -> int:
	if phase == "lobby":
		return 1
	if phase == "vote":
		return 3
	return 2


static func _phase_name(value: int) -> String:
	if value == 1:
		return "lobby"
	if value == 3:
		return "vote"
	return "match"


static func _put_phase3(buf: StreamPeerBuffer, message: Dictionary) -> void:
	buf.put_u8(_mode_id(String(message.get("mode", "tdm"))))
	var phase := String(message.get("phase", "live"))
	var phase_id := 0
	if phase == "buy":
		phase_id = 1
	elif phase == "end":
		phase_id = 2
	elif phase == "vote":
		phase_id = 3
	elif phase == "over":
		phase_id = 4
	buf.put_u8(phase_id)
	buf.put_u16(clampi(int(message.get("rt", 0)), 0, 65535))
	buf.put_u8(clampi(int(message.get("wins", 7)), 1, 10))
	_put_str(buf, String(message.get("banner", "")))
	_put_str(buf, String(message.get("mvp", "")))
	_put_str(buf, String(message.get("map", "yard")))
	var board: Array = message.get("board", [])
	buf.put_u8(mini(board.size(), 255))
	for row in board:
		buf.put_u16(int(row.get("id", 0)))
		buf.put_u8(clampi(int(row.get("kills", 0)), 0, 255))
		buf.put_u8(clampi(int(row.get("deaths", 0)), 0, 255))
		buf.put_u8(clampi(int(row.get("assists", 0)), 0, 255))
		buf.put_u16(clampi(int(row.get("money", 0)), 0, 65535))
		buf.put_u8(clampi(int(row.get("mvp", 0)), 0, 255))
		var gear := 0
		if bool(row.get("armor", false)):
			gear |= 1
		if bool(row.get("alive", true)):
			gear |= 2
		buf.put_u8(gear)


static func _get_phase3(buf: StreamPeerBuffer, message: Dictionary) -> void:
	if buf.get_position() >= buf.get_size():
		message["mode"] = "tdm"
		message["phase"] = "live"
		message["board"] = []
		return
	message["mode"] = _mode_name(buf.get_u8())
	var phase_id := buf.get_u8()
	var phase := "live"
	if phase_id == 1:
		phase = "buy"
	elif phase_id == 2:
		phase = "end"
	elif phase_id == 3:
		phase = "vote"
	elif phase_id == 4:
		phase = "over"
	message["phase"] = phase
	message["rt"] = buf.get_u16()
	message["wins"] = buf.get_u8()
	message["banner"] = _get_str(buf)
	message["mvp"] = _get_str(buf)
	message["map"] = _get_str(buf)
	var count := buf.get_u8()
	var board: Array = []
	for _i in count:
		var gear := 0
		var row := {
			"id": buf.get_u16(),
			"kills": buf.get_u8(),
			"deaths": buf.get_u8(),
			"assists": buf.get_u8(),
			"money": buf.get_u16(),
			"mvp": buf.get_u8(),
		}
		gear = buf.get_u8()
		row["armor"] = (gear & 1) != 0
		row["alive"] = (gear & 2) != 0
		board.append(row)
	message["board"] = board


static func _difficulty_id(value: String) -> int:
	match value:
		"easy":
			return 0
		"hard":
			return 2
		"expert":
			return 3
		_:
			return 1


static func _difficulty_name(value: int) -> String:
	match value:
		0:
			return "easy"
		2:
			return "hard"
		3:
			return "expert"
		_:
			return "normal"
