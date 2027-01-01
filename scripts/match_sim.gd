extends RefCounted

const MatchRules = preload("res://scripts/match_rules.gd")
const NetProtocol = preload("res://scripts/net_protocol.gd")
const NetConfig = preload("res://scripts/net_config.gd")

const SPEED := 6.0
const SPRINT := 1.34
const ACCEL := 14.0
const THROW_COOLDOWN := MatchRules.THROW_COOLDOWN
const BALL_SPEED := 26.0
const BALL_GRAVITY := 8.5
const HIT_RADIUS := 0.72
const ARENA := 14.0
const RESPAWN := MatchRules.PLAYER_RESPAWN

var tick := 0
var team_size := 4
var kill_limit := 25
var duration := 300.0
var time_left := 300.0
var blue_score := 0
var red_score := 0
var match_over := false
var winner := ""
var fighters: Dictionary = {}
var balls: Array = []
var next_ball_id := 1
var history: Dictionary = {}
var events: Array = []
var difficulty := "normal"


func configure(size: int, limit: int, seconds: float) -> void:
	team_size = clampi(size, 1, 5)
	kill_limit = limit
	duration = seconds
	time_left = seconds


func add_fighter(fighter_id: int, team: int, nick: String, bot: bool) -> void:
	var spawn := _spawn_point(team, fighters.size())
	fighters[fighter_id] = {
		"id": fighter_id,
		"team": team,
		"nick": nick,
		"bot": bot,
		"x": spawn.x,
		"y": 0.0,
		"z": spawn.z,
		"vx": 0.0,
		"vz": 0.0,
		"yaw": 0.0 if team == MatchRules.TEAM_BLUE else PI,
		"anim": NetProtocol.ANIM_IDLE,
		"alive": true,
		"cooldown": 0.0,
		"respawn": 0.0,
		"throw_timer": 0.0,
		"input_move": Vector2.ZERO,
		"input_run": false,
		"input_yaw": 0.0,
		"want_throw": false,
		"aim": spawn + Vector3(0, 1.2, -8 if team == MatchRules.TEAM_BLUE else 8),
		"last_seq": 0,
	}
	history[fighter_id] = []


func remove_fighter(fighter_id: int) -> void:
	fighters.erase(fighter_id)
	history.erase(fighter_id)


func set_input(fighter_id: int, seq: int, move: Vector2, run: bool, yaw: float, throw_pressed: bool, aim: Vector3) -> void:
	if not fighters.has(fighter_id):
		return
	var fighter: Dictionary = fighters[fighter_id]
	if seq < int(fighter.last_seq):
		return
	fighter.last_seq = seq
	fighter.input_move = move.limit_length(1.0)
	fighter.input_run = run
	fighter.input_yaw = yaw
	fighter.yaw = yaw
	fighter.aim = aim
	if throw_pressed:
		fighter.want_throw = true
	fighters[fighter_id] = fighter


func step(delta: float) -> void:
	if match_over:
		return
	tick += 1
	time_left = maxf(0.0, time_left - delta)
	events.clear()
	for fighter_id in fighters.keys():
		_step_fighter(int(fighter_id), delta)
	_step_balls(delta)
	_record_history()
	var result := MatchRules.tdm_result(blue_score, red_score, time_left, kill_limit)
	if not result.is_empty():
		match_over = true
		winner = result


func snapshot(since: Dictionary = {}) -> Dictionary:
	var rows: Array = []
	var packed_now: Dictionary = {}
	for fighter_id in fighters.keys():
		var packed: Array = NetProtocol.pack_fighter(fighters[fighter_id])
		packed_now[int(fighter_id)] = packed
		var previous: Array = since.get(int(fighter_id), [])
		if NetProtocol.fighter_changed(previous, packed):
			rows.append(packed)
	var ball_rows: Array = []
	for ball in balls:
		ball_rows.append([
			int(ball.id),
			NetProtocol.quantize_cm(float(ball.x)),
			NetProtocol.quantize_cm(float(ball.y)),
			NetProtocol.quantize_cm(float(ball.z)),
		])
	return {
		"t": "snap",
		"k": tick,
		"b": blue_score,
		"r": red_score,
		"tm": int(ceil(time_left)),
		"over": match_over,
		"win": winner,
		"p": rows,
		"s": ball_rows,
		"ev": events.duplicate(true),
		"full": since.is_empty(),
		"_packed": packed_now,
	}


func rewind_position(fighter_id: int, rewind_seconds: float) -> Vector3:
	var fighter: Dictionary = fighters.get(fighter_id, {})
	if fighter.is_empty():
		return Vector3.ZERO
	var current := Vector3(float(fighter.x), float(fighter.y), float(fighter.z))
	var samples: Array = history.get(fighter_id, [])
	if samples.is_empty() or rewind_seconds <= 0.0:
		return current
	var target_tick := tick - int(round(rewind_seconds * float(NetConfig.TICK_HZ)))
	var chosen: Dictionary = samples[0]
	for sample in samples:
		if int(sample.k) <= target_tick:
			chosen = sample
	return Vector3(float(chosen.x), float(chosen.y), float(chosen.z))


func _step_fighter(fighter_id: int, delta: float) -> void:
	var fighter: Dictionary = fighters[fighter_id]
	fighter.cooldown = maxf(0.0, float(fighter.cooldown) - delta)
	fighter.throw_timer = maxf(0.0, float(fighter.throw_timer) - delta)
	if not bool(fighter.alive):
		fighter.respawn = maxf(0.0, float(fighter.respawn) - delta)
		fighter.anim = NetProtocol.ANIM_FALL
		if float(fighter.respawn) <= 0.0:
			var spawn := _spawn_point(int(fighter.team), fighter_id)
			fighter.x = spawn.x
			fighter.z = spawn.z
			fighter.alive = true
			fighter.anim = NetProtocol.ANIM_IDLE
		fighters[fighter_id] = fighter
		return
	if bool(fighter.bot):
		_drive_bot(fighter)
	var move: Vector2 = fighter.input_move
	var speed := SPEED * (SPRINT if bool(fighter.input_run) else 1.0)
	var wish := Vector3(move.x, 0.0, move.y) * speed
	var vx := move_toward(float(fighter.vx), wish.x, ACCEL * delta)
	var vz := move_toward(float(fighter.vz), wish.z, ACCEL * delta)
	var next := Vector3(float(fighter.x) + vx * delta, 0.0, float(fighter.z) + vz * delta)
	next = _resolve_collision(next)
	fighter.x = next.x
	fighter.z = next.z
	fighter.vx = vx
	fighter.vz = vz
	fighter.yaw = float(fighter.input_yaw)
	if float(fighter.throw_timer) > 0.0:
		fighter.anim = NetProtocol.ANIM_THROW
	elif Vector2(vx, vz).length() > 0.4:
		fighter.anim = NetProtocol.ANIM_RUN
	else:
		fighter.anim = NetProtocol.ANIM_IDLE
	if bool(fighter.want_throw) and float(fighter.cooldown) <= 0.0:
		fighter.want_throw = false
		fighter.cooldown = THROW_COOLDOWN
		fighter.throw_timer = 0.28
		fighter.anim = NetProtocol.ANIM_THROW
		_spawn_ball(fighter)
	fighters[fighter_id] = fighter


func _drive_bot(fighter: Dictionary) -> void:
	var target := _nearest_enemy(fighter)
	if target.is_empty():
		fighter.input_move = Vector2.ZERO
		return
	var dx := float(target.x) - float(fighter.x)
	var dz := float(target.z) - float(fighter.z)
	var offset := Vector2(dx, dz)
	if offset.length() > 6.0:
		fighter.input_move = offset.normalized()
		fighter.input_run = true
	else:
		fighter.input_move = Vector2(-offset.y, offset.x).normalized() * 0.4
		fighter.input_run = false
	fighter.input_yaw = atan2(dx, dz)
	fighter.aim = Vector3(float(target.x), 1.2, float(target.z))
	var reach := 12.0
	if difficulty == "easy":
		reach = 8.0
	elif difficulty == "hard" or difficulty == "expert":
		reach = 14.0
	if offset.length() < reach and float(fighter.cooldown) <= 0.0:
		fighter.want_throw = true


func _spawn_ball(fighter: Dictionary) -> void:
	var origin := Vector3(float(fighter.x), 1.25, float(fighter.z))
	var aim: Vector3 = fighter.aim
	var velocity := _ballistic(origin, aim, BALL_SPEED)
	balls.append({
		"id": next_ball_id,
		"owner": int(fighter.id),
		"team": int(fighter.team),
		"x": origin.x,
		"y": origin.y,
		"z": origin.z,
		"vx": velocity.x,
		"vy": velocity.y,
		"vz": velocity.z,
		"life": 2.4,
	})
	events.append({"e": "throw", "id": int(fighter.id), "ball": next_ball_id})
	next_ball_id += 1


func _step_balls(delta: float) -> void:
	var kept: Array = []
	for ball in balls:
		ball.life = float(ball.life) - delta
		ball.vy = float(ball.vy) - BALL_GRAVITY * delta
		ball.x = float(ball.x) + float(ball.vx) * delta
		ball.y = float(ball.y) + float(ball.vy) * delta
		ball.z = float(ball.z) + float(ball.vz) * delta
		var hit_id := _ball_hit(ball)
		if hit_id != 0:
			_apply_hit(hit_id, ball)
			continue
		if float(ball.life) > 0.0 and float(ball.y) > -0.2:
			kept.append(ball)
	balls = kept


func _ball_hit(ball: Dictionary) -> int:
	var owner_id := int(ball.owner)
	var rewind := 0.28
	for fighter_id in fighters.keys():
		if int(fighter_id) == owner_id:
			continue
		var fighter: Dictionary = fighters[fighter_id]
		if not bool(fighter.alive) or int(fighter.team) == int(ball.team):
			continue
		var pos := rewind_position(int(fighter_id), rewind)
		var chest := pos + Vector3(0, 1.1, 0)
		var ball_pos := Vector3(float(ball.x), float(ball.y), float(ball.z))
		if chest.distance_to(ball_pos) <= HIT_RADIUS:
			return int(fighter_id)
	return 0


func _apply_hit(victim_id: int, ball: Dictionary) -> void:
	var victim: Dictionary = fighters[victim_id]
	victim.alive = false
	victim.respawn = RESPAWN
	victim.anim = NetProtocol.ANIM_HIT
	victim.vx = 0.0
	victim.vz = 0.0
	fighters[victim_id] = victim
	var killer: Dictionary = fighters.get(int(ball.owner), {})
	if not killer.is_empty():
		if int(killer.team) == MatchRules.TEAM_BLUE:
			blue_score += 1
		else:
			red_score += 1
	events.append({"e": "hit", "victim": victim_id, "killer": int(ball.owner), "b": blue_score, "r": red_score})


func _record_history() -> void:
	for fighter_id in fighters.keys():
		var fighter: Dictionary = fighters[fighter_id]
		var samples: Array = history.get(fighter_id, [])
		samples.append({"k": tick, "x": fighter.x, "y": fighter.y, "z": fighter.z})
		while samples.size() > 20:
			samples.pop_front()
		history[fighter_id] = samples


func _nearest_enemy(fighter: Dictionary) -> Dictionary:
	var best := {}
	var best_dist := 9999.0
	for other_id in fighters.keys():
		var other: Dictionary = fighters[other_id]
		if int(other.team) == int(fighter.team) or not bool(other.alive):
			continue
		var dist := Vector2(float(other.x) - float(fighter.x), float(other.z) - float(fighter.z)).length()
		if dist < best_dist:
			best_dist = dist
			best = other
	return best


func _spawn_point(team: int, index: int) -> Vector3:
	var lane := float((index % 5) - 2) * 1.6
	if team == MatchRules.TEAM_BLUE:
		return Vector3(lane, 0.0, 8.0)
	return Vector3(lane, 0.0, -8.0)


func _resolve_collision(point: Vector3) -> Vector3:
	point.x = clampf(point.x, -ARENA, ARENA)
	point.z = clampf(point.z, -ARENA, ARENA)
	var covers := [
		Rect2(-6.5, -1.2, 2.2, 2.4),
		Rect2(4.3, -1.2, 2.2, 2.4),
		Rect2(-1.1, 2.4, 2.2, 2.2),
	]
	for cover_rect in covers:
		var cover: Rect2 = cover_rect
		if cover.has_point(Vector2(point.x, point.z)):
			var center: Vector2 = cover.get_center()
			var push: Vector2 = Vector2(point.x, point.z) - center
			if absf(push.x) > absf(push.y):
				point.x = cover.position.x - 0.05 if push.x < 0.0 else cover.end.x + 0.05
			else:
				point.z = cover.position.y - 0.05 if push.y < 0.0 else cover.end.y + 0.05
	return point


func _ballistic(from: Vector3, to: Vector3, speed: float) -> Vector3:
	var displacement := to - from
	var flight := maxf(displacement.length() / maxf(speed, 0.1), 0.06)
	return displacement / flight - 0.5 * Vector3.DOWN * BALL_GRAVITY * flight


func fill_bots(next_id: int) -> int:
	var blue := 0
	var red := 0
	for fighter_id in fighters.keys():
		if int(fighters[fighter_id].team) == MatchRules.TEAM_BLUE:
			blue += 1
		else:
			red += 1
	while blue < team_size and fighters.size() < NetConfig.MAX_PLAYERS:
		add_fighter(next_id, MatchRules.TEAM_BLUE, "Бот %d" % next_id, true)
		next_id += 1
		blue += 1
	while red < team_size and fighters.size() < NetConfig.MAX_PLAYERS:
		add_fighter(next_id, MatchRules.TEAM_RED, "Бот %d" % next_id, true)
		next_id += 1
		red += 1
	return next_id
