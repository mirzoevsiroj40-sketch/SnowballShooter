extends RefCounted

const NetConfig = preload("res://scripts/net_config.gd")

const ANIM_IDLE := 0
const ANIM_RUN := 1
const ANIM_THROW := 2
const ANIM_HIT := 3
const ANIM_FALL := 4


static func encode(message: Dictionary) -> String:
	return JSON.stringify(message)


static func decode(text: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed
	return {}


static func quantize_cm(value: float) -> int:
	return int(round(value * 100.0))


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
