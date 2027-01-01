extends SceneTree

const BotDifficulty = preload("res://scripts/bot_difficulty.gd")
const SnowballScript = preload("res://scripts/snowball.gd")

var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var measured: Array = []
	for difficulty in BotDifficulty.ORDER:
		measured.append(_measure(String(difficulty)))
	for i in range(measured.size() - 1):
		var easier: Dictionary = measured[i]
		var harder: Dictionary = measured[i + 1]
		if float(harder.reaction) >= float(easier.reaction):
			_fail("%s reaction %.3f is not faster than %s %.3f" % [harder.id, harder.reaction, easier.id, easier.reaction])
		if float(harder.miss) >= float(easier.miss):
			_fail("%s miss %.3f is not tighter than %s %.3f" % [harder.id, harder.miss, easier.id, easier.miss])
		if float(harder.hits) + 0.001 < float(easier.hits):
			_fail("%s hit rate %.3f is lower than %s %.3f" % [harder.id, harder.hits, easier.id, easier.hits])
	var water := load("res://assets/fx/water.gdshader")
	var ice := load("res://assets/fx/ice.gdshader")
	if water == null or ice == null:
		_fail("water or ice shader failed to load")
	if failed > 0:
		print("PHASE5_BOT_DIFFICULTY_FAIL %d" % failed)
		quit(1)
		return
	print("PHASE5_REACTION_ORDER_OK")
	print("PHASE5_ACCURACY_ORDER_OK")
	print("PHASE5_BOT_DIFFICULTY_OK")
	quit(0)


func _measure(difficulty: String) -> Dictionary:
	var profile := BotDifficulty.profile(difficulty)
	var reaction := float(profile.reaction)
	var miss_total := 0.0
	var hits := 0
	var samples := 48
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for _i in samples:
		var miss := float(profile.aim_error)
		var offset := Vector3(rng.randf_range(-miss, miss), 0.0, rng.randf_range(-miss, miss))
		miss_total += offset.length()
		var origin := Vector3(0.0, 1.35, 8.0)
		var target := Vector3(0.0, 1.15, -2.0)
		var aim := target + offset
		var velocity := SnowballScript.ballistic_velocity(origin, aim, 22.0)
		var closest := _closest_distance(origin, velocity, target)
		if closest <= 0.55:
			hits += 1
	return {
		"id": difficulty,
		"reaction": reaction,
		"miss": miss_total / float(samples),
		"hits": float(hits) / float(samples),
	}


func _closest_distance(origin: Vector3, velocity: Vector3, target: Vector3) -> float:
	var best := INF
	var pos := origin
	var vel := velocity
	for _step in 40:
		vel.y -= 8.5 * 0.03
		pos += vel * 0.03
		best = minf(best, pos.distance_to(target))
	return best


func _fail(text: String) -> void:
	failed += 1
	print("FAIL %s" % text)
