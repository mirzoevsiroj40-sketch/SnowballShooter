extends RefCounted

const EASY := "easy"
const NORMAL := "normal"
const HARD := "hard"
const EXPERT := "expert"
const ORDER := [EASY, NORMAL, HARD, EXPERT]


static func normalize(value: String) -> String:
	if ORDER.has(value):
		return value
	return NORMAL


static func label(value: String) -> String:
	match normalize(value):
		EASY:
			return "Лёгкий"
		HARD:
			return "Сложный"
		EXPERT:
			return "Эксперт"
		_:
			return "Обычный"


static func profile(value: String) -> Dictionary:
	match normalize(value):
		EASY:
			return {
				"reaction": 0.90,
				"aim_error": 1.70,
				"lead": 0.04,
				"throw_scale": 1.60,
				"strafe": 0.22,
				"cover": 0.0,
				"wander": 1.0,
				"dodge": 0.0,
				"flank": 0.0,
				"target": "nearest",
			}
		HARD:
			return {
				"reaction": 0.20,
				"aim_error": 0.26,
				"lead": 0.36,
				"throw_scale": 0.76,
				"strafe": 0.95,
				"cover": 0.58,
				"wander": 0.0,
				"dodge": 0.35,
				"flank": 0.25,
				"target": "nearest",
			}
		EXPERT:
			return {
				"reaction": 0.08,
				"aim_error": 0.07,
				"lead": 0.52,
				"throw_scale": 0.60,
				"strafe": 1.20,
				"cover": 0.88,
				"wander": 0.0,
				"dodge": 0.92,
				"flank": 0.8,
				"target": "priority",
			}
		_:
			return {
				"reaction": 0.46,
				"aim_error": 0.72,
				"lead": 0.20,
				"throw_scale": 1.0,
				"strafe": 0.65,
				"cover": 0.12,
				"wander": 0.15,
				"dodge": 0.08,
				"flank": 0.0,
				"target": "nearest",
			}


static func is_strictly_harder(easier: String, harder: String) -> bool:
	var low := profile(easier)
	var high := profile(harder)
	return (
		float(high.reaction) < float(low.reaction)
		and float(high.aim_error) < float(low.aim_error)
		and float(high.lead) > float(low.lead)
		and float(high.throw_scale) < float(low.throw_scale)
		and float(high.strafe) > float(low.strafe)
		and float(high.cover) > float(low.cover)
	)
