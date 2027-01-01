extends RefCounted

## Data-driven map list. Phase 4 maps appear in the vote as soon as they are added here.

const MAPS := [
	{"id": "yard", "label": "Промышленный двор"},
]


static func all_maps() -> Array:
	return MAPS.duplicate(true)


static func label_for(map_id: String) -> String:
	for row in MAPS:
		if String(row.id) == map_id:
			return String(row.label)
	return String(MAPS[0].label)


static func has_map(map_id: String) -> bool:
	for row in MAPS:
		if String(row.id) == map_id:
			return true
	return false


static func vote_cards(current_map: String) -> Array:
	var cards: Array = []
	for row in MAPS:
		cards.append({"id": String(row.id), "key": String(row.id), "label": String(row.label), "repeat": false})
		if cards.size() >= 3:
			break
	if cards.size() == 1:
		cards.append({"id": current_map if has_map(current_map) else "yard", "key": "repeat", "label": "Повторить", "repeat": true})
	return cards
