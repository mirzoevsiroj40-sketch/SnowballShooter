extends RefCounted

## Shared map registry for setup, lobby, vote, spawns, and server collision.

const MODES := ["waves", "tdm", "rounds"]

const MAPS := [
	{
		"id": "yard",
		"label": "Промышленный двор",
		"preview": "res://assets/maps/yard_preview.png",
		"modes": MODES,
		"max_players": 10,
		"bounds": 14.0,
		"blue": [Vector3(0, 1.2, 8.0), Vector3(-3.2, 1.0, 6.2), Vector3(3.2, 1.0, 6.2), Vector3(-1.6, 1.0, 4.6), Vector3(1.6, 1.0, 4.6)],
		"red": [Vector3(-4.5, 1.0, -10), Vector3(-1.5, 1.0, -11), Vector3(1.5, 1.0, -11), Vector3(4.5, 1.0, -10), Vector3(0.0, 1.0, -9.0)],
		"wave_player": Vector3(0, 1.2, 7),
		"wave_bots": [Vector3(-5, 1.0, -8), Vector3(0, 1.0, -8), Vector3(5, 1.0, -8)],
		"covers": [Rect2(-6.5, -1.2, 2.2, 2.4), Rect2(4.3, -1.2, 2.2, 2.4), Rect2(-1.1, 2.4, 2.2, 2.2)],
		"ice": Rect2(),
	},
	{
		"id": "village",
		"label": "Зимняя деревня",
		"preview": "res://assets/maps/village_preview.png",
		"modes": MODES,
		"max_players": 10,
		"bounds": 14.5,
		"blue": [Vector3(0, 1.2, 11.2), Vector3(-2.4, 1.0, 10.4), Vector3(2.4, 1.0, 10.4), Vector3(-4.6, 1.0, 11.0), Vector3(4.6, 1.0, 11.0)],
		"red": [Vector3(0, 1.2, -11.2), Vector3(-2.4, 1.0, -10.4), Vector3(2.4, 1.0, -10.4), Vector3(-4.6, 1.0, -11.0), Vector3(4.6, 1.0, -11.0)],
		"wave_player": Vector3(0, 1.2, 11.0),
		"wave_bots": [Vector3(-4, 1.0, -10.5), Vector3(0, 1.0, -11.0), Vector3(4, 1.0, -10.5)],
		"covers": [Rect2(-3.6, 5.8, 1.6, 1.5), Rect2(2.1, 5.4, 1.6, 1.5), Rect2(-3.4, -7.2, 1.6, 1.5), Rect2(1.9, -7.4, 1.6, 1.5), Rect2(-0.8, -0.8, 1.6, 1.6), Rect2(-12.4, -11.0, 3.6, 3.6), Rect2(8.8, 6.2, 3.6, 3.6)],
		"ice": Rect2(),
	},
	{
		"id": "port",
		"label": "Порт с контейнерами",
		"preview": "res://assets/maps/port_preview.png",
		"modes": MODES,
		"max_players": 10,
		"bounds": 14.5,
		"blue": [Vector3(-1.5, 1.2, 11.4), Vector3(-4.0, 1.0, 10.6), Vector3(1.2, 1.0, 10.6), Vector3(-6.2, 1.0, 11.2), Vector3(3.4, 1.0, 11.2)],
		"red": [Vector3(-1.5, 1.2, -11.4), Vector3(-4.0, 1.0, -10.6), Vector3(1.2, 1.0, -10.6), Vector3(-6.2, 1.0, -11.2), Vector3(3.4, 1.0, -11.2)],
		"wave_player": Vector3(-1.5, 1.2, 11.2),
		"wave_bots": [Vector3(-5, 1.0, -10.8), Vector3(-1.5, 1.0, -11.2), Vector3(2.5, 1.0, -10.8)],
		"covers": [Rect2(-10.7, -10.2, 5.4, 2.3), Rect2(-10.7, -4.4, 5.4, 2.3), Rect2(-4.1, -10.0, 5.4, 2.3), Rect2(-4.1, 2.0, 5.4, 2.3), Rect2(2.7, -9.8, 5.4, 2.3), Rect2(2.7, 1.8, 5.4, 2.3)],
		"ice": Rect2(),
	},
	{
		"id": "park",
		"label": "Парк с катком",
		"preview": "res://assets/maps/park_preview.png",
		"modes": MODES,
		"max_players": 10,
		"bounds": 14.5,
		"blue": [Vector3(0, 1.2, 11.4), Vector3(-2.6, 1.0, 10.6), Vector3(2.6, 1.0, 10.6), Vector3(-5.0, 1.0, 11.2), Vector3(5.0, 1.0, 11.2)],
		"red": [Vector3(0, 1.2, -11.4), Vector3(-2.6, 1.0, -10.6), Vector3(2.6, 1.0, -10.6), Vector3(-5.0, 1.0, -11.2), Vector3(5.0, 1.0, -11.2)],
		"wave_player": Vector3(0, 1.2, 11.2),
		"wave_bots": [Vector3(-4, 1.0, -10.8), Vector3(0, 1.0, -11.2), Vector3(4, 1.0, -10.8)],
		"covers": [Rect2(-4.1, 5.9, 1.0, 1.0), Rect2(3.3, 5.7, 1.0, 1.0), Rect2(-7.7, 1.1, 1.0, 1.0), Rect2(-11.1, -10.3, 3.0, 3.0), Rect2(8.1, 7.3, 3.0, 3.0)],
		"ice": Rect2(-6.6, -4.6, 13.2, 9.2),
	},
	{
		"id": "base",
		"label": "Военная база",
		"preview": "res://assets/maps/base_preview.png",
		"modes": MODES,
		"max_players": 10,
		"bounds": 14.5,
		"blue": [Vector3(0, 1.2, 11.4), Vector3(-2.8, 1.0, 10.6), Vector3(2.8, 1.0, 10.6), Vector3(-5.2, 1.0, 11.2), Vector3(5.2, 1.0, 11.2)],
		"red": [Vector3(0, 1.2, -11.4), Vector3(-2.8, 1.0, -10.6), Vector3(2.8, 1.0, -10.6), Vector3(-5.2, 1.0, -11.2), Vector3(5.2, 1.0, -11.2)],
		"wave_player": Vector3(0, 1.2, 11.2),
		"wave_bots": [Vector3(-4.2, 1.0, -10.8), Vector3(0, 1.0, -11.2), Vector3(4.2, 1.0, -10.8)],
		"covers": [Rect2(-5.2, 5.2, 3.6, 0.7), Rect2(1.6, 5.0, 3.6, 0.7), Rect2(-5.2, -6.0, 3.6, 0.7), Rect2(1.6, -5.8, 3.6, 0.7), Rect2(-6.8, -10.0, 4.4, 1.8), Rect2(2.6, 8.1, 4.4, 1.8)],
		"ice": Rect2(),
	},
]


static func all_maps() -> Array:
	return MAPS.duplicate(true)


static func entry(map_id: String) -> Dictionary:
	for row in MAPS:
		if String(row.id) == map_id:
			return row
	return MAPS[0]


static func label_for(map_id: String) -> String:
	return String(entry(map_id).label)


static func has_map(map_id: String) -> bool:
	for row in MAPS:
		if String(row.id) == map_id:
			return true
	return false


static func sanitize(map_id: String) -> String:
	return map_id if has_map(map_id) else "yard"


static func preview_path(map_id: String) -> String:
	return String(entry(map_id).preview)


static func supports_mode(map_id: String, mode: String) -> bool:
	var modes: Array = entry(map_id).modes
	return modes.has(mode)


static func spawns(map_id: String, team: int) -> Array:
	var row := entry(map_id)
	return row.blue if team == 0 else row.red


static func spawn_at(map_id: String, team: int, index: int) -> Vector3:
	var points: Array = spawns(map_id, team)
	return points[index % points.size()]


static func wave_player(map_id: String) -> Vector3:
	return entry(map_id).wave_player


static func wave_bots(map_id: String) -> Array:
	return entry(map_id).wave_bots


static func bounds(map_id: String) -> float:
	return float(entry(map_id).bounds)


static func covers(map_id: String) -> Array:
	return entry(map_id).covers


static func on_ice(map_id: String, point: Vector3) -> bool:
	var ice: Rect2 = entry(map_id).ice
	if ice.size.x <= 0.0 or ice.size.y <= 0.0:
		return false
	return ice.has_point(Vector2(point.x, point.z))


static func vote_cards(current_map: String) -> Array:
	var cards: Array = []
	for row in MAPS:
		cards.append({"id": String(row.id), "key": String(row.id), "label": String(row.label), "repeat": false})
	if cards.size() == 1:
		var fallback := sanitize(current_map)
		cards.append({"id": fallback, "key": "repeat", "label": "Повторить", "repeat": true})
	return cards
