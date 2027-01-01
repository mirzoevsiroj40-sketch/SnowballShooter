extends RefCounted

const MatchRules = preload("res://scripts/match_rules.gd")
const NetProtocol = preload("res://scripts/net_protocol.gd")
const NetConfig = preload("res://scripts/net_config.gd")
const Phase3Balance = preload("res://scripts/phase3_balance.gd")
const Phase3Rules = preload("res://scripts/phase3_rules.gd")
const BotDifficulty = preload("res://scripts/bot_difficulty.gd")
const MapCatalog = preload("res://scripts/map_catalog.gd")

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
var mode := "tdm"
var wins_needed := Phase3Balance.WINS_DEFAULT
var round_phase := "live"
var phase_time := 0.0
var blue_rounds := 0
var red_rounds := 0
var round_banner := ""
var round_mvp := ""
var loss_blue := 0
var loss_red := 0
var walls: Array = []
var next_wall_id := 1
var map_id := "yard"
var buy_duration := Phase3Balance.BUY_TIME


func configure(size: int, limit: int, seconds: float) -> void:
	team_size = clampi(size, 1, 5)
	kill_limit = limit
	duration = seconds
	time_left = seconds
	mode = "tdm"
	round_phase = "live"


func configure_rounds(size: int, wins: int, round_seconds: float = Phase3Balance.ROUND_TIME, buy_seconds: float = Phase3Balance.BUY_TIME) -> void:
	team_size = clampi(size, 1, 5)
	mode = Phase3Balance.MODE_ROUNDS
	wins_needed = Phase3Balance.clamp_wins(wins)
	duration = round_seconds
	time_left = round_seconds
	round_phase = "buy"
	buy_duration = buy_seconds
	phase_time = buy_seconds
	blue_rounds = 0
	red_rounds = 0
	blue_score = 0
	red_score = 0
	match_over = false
	winner = ""
	round_banner = ""
	round_mvp = ""
	loss_blue = 0
	loss_red = 0
	walls.clear()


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
		"money": Phase3Balance.MONEY_START,
		"round_earn": 0,
		"owned": {},
		"kills": 0,
		"deaths": 0,
		"assists": 0,
		"round_kills": 0,
		"round_deaths": 0,
		"armor": false,
		"slow": 0.0,
		"mvp": 0,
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
	events.clear()
	if mode == Phase3Balance.MODE_ROUNDS:
		_step_rounds(delta)
		return
	time_left = maxf(0.0, time_left - delta)
	for fighter_id in fighters.keys():
		_step_fighter(int(fighter_id), delta)
	_step_balls(delta)
	_record_history()
	var result := MatchRules.tdm_result(blue_score, red_score, time_left, kill_limit)
	if not result.is_empty():
		match_over = true
		winner = result


func buy_item(fighter_id: int, item_id: String) -> String:
	if mode != Phase3Balance.MODE_ROUNDS or not fighters.has(fighter_id):
		return "Покупка недоступна"
	var fighter: Dictionary = fighters[fighter_id]
	if not bool(fighter.alive):
		return "Мёртвые не покупают"
	var result := Phase3Rules.apply_buy(item_id, int(fighter.money), round_phase, fighter.owned)
	if not bool(result.ok):
		return String(result.error)
	fighter.money = int(result.money)
	fighter.owned = result.owned
	fighter.armor = int(fighter.owned.get("vest", 0)) > 0
	fighters[fighter_id] = fighter
	return ""


func use_wall(fighter_id: int) -> void:
	if not fighters.has(fighter_id):
		return
	var fighter: Dictionary = fighters[fighter_id]
	if int(fighter.owned.get("wall", 0)) <= 0 or not bool(fighter.alive) or round_phase != "live":
		return
	fighter.owned["wall"] = int(fighter.owned.wall) - 1
	fighters[fighter_id] = fighter
	var yaw := float(fighter.yaw)
	walls.append({
		"id": next_wall_id,
		"x": float(fighter.x) + sin(yaw) * 1.4,
		"z": float(fighter.z) + cos(yaw) * 1.4,
		"life": Phase3Balance.WALL_SECONDS,
	})
	next_wall_id += 1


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
	var board: Array = []
	for fighter_id in fighters.keys():
		var fighter: Dictionary = fighters[fighter_id]
		board.append({
			"id": int(fighter.id),
			"team": int(fighter.team),
			"nick": String(fighter.nick),
			"kills": int(fighter.get("kills", 0)),
			"deaths": int(fighter.get("deaths", 0)),
			"assists": int(fighter.get("assists", 0)),
			"money": int(fighter.get("money", 0)),
			"mvp": int(fighter.get("mvp", 0)),
			"alive": bool(fighter.alive),
			"armor": bool(fighter.get("armor", false)),
			"owned": fighter.get("owned", {}),
			"bot": bool(fighter.get("bot", false)),
			"ping": int(fighter.get("ping", 0)),
			"round_wins": blue_rounds if int(fighter.team) == 0 else red_rounds,
			"earn": int(fighter.get("round_earn", 0)),
		})
	return {
		"t": "snap",
		"k": tick,
		"b": blue_rounds if mode == Phase3Balance.MODE_ROUNDS else blue_score,
		"r": red_rounds if mode == Phase3Balance.MODE_ROUNDS else red_score,
		"tm": int(ceil(phase_time if mode == Phase3Balance.MODE_ROUNDS else time_left)),
		"over": match_over,
		"win": winner,
		"p": rows,
		"s": ball_rows,
		"ev": events.duplicate(true),
		"full": since.is_empty(),
		"mode": mode,
		"phase": round_phase,
		"rt": int(ceil(time_left)),
		"wins": wins_needed,
		"banner": round_banner,
		"mvp": round_mvp,
		"board": board,
		"walls": walls.duplicate(true),
		"map": map_id,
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
	fighter.slow = maxf(0.0, float(fighter.get("slow", 0.0)) - delta)
	if not bool(fighter.alive):
		fighter.anim = NetProtocol.ANIM_FALL
		if mode != Phase3Balance.MODE_ROUNDS:
			fighter.respawn = maxf(0.0, float(fighter.respawn) - delta)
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
	if int(fighter.get("owned", {}).get("boots", 0)) > 0:
		speed *= Phase3Balance.BOOTS_SPEED
	if float(fighter.get("slow", 0.0)) > 0.0:
		speed *= Phase3Balance.SLOW_FACTOR
	var accel := ACCEL
	if MapCatalog.on_ice(map_id, Vector3(float(fighter.x), 0.0, float(fighter.z))):
		speed *= 1.08
		accel *= 0.38
	if mode == Phase3Balance.MODE_ROUNDS and round_phase != "live":
		move = Vector2.ZERO
	var wish := Vector3(move.x, 0.0, move.y) * speed
	var vx := move_toward(float(fighter.vx), wish.x, accel * delta)
	var vz := move_toward(float(fighter.vz), wish.z, accel * delta)
	var next := Vector3(float(fighter.x) + vx * delta, 0.0, float(fighter.z) + vz * delta)
	next = _resolve_collision(next)
	if mode == Phase3Balance.MODE_ROUNDS and round_phase == "buy":
		next = _clamp_spawn(int(fighter.team), next)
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
	if mode == Phase3Balance.MODE_ROUNDS and round_phase != "live":
		fighter.want_throw = false
	if bool(fighter.want_throw) and float(fighter.cooldown) <= 0.0:
		fighter.want_throw = false
		var cooldown := THROW_COOLDOWN
		if int(fighter.get("owned", {}).get("quick", 0)) > 0:
			cooldown *= Phase3Balance.QUICK_COOLDOWN
		fighter.cooldown = cooldown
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
	var profile := BotDifficulty.profile(difficulty)
	if difficulty == "easy" and offset.length() > 9.0:
		fighter.input_move = Vector2(sin(float(fighter.id)), cos(float(fighter.id) * 0.7)).normalized() * 0.45
		fighter.input_run = false
	elif offset.length() > 6.0:
		var flank := float(profile.flank)
		var move := offset.normalized()
		if flank > 0.4:
			move = (move + Vector2(-move.y, move.x) * flank).normalized()
		fighter.input_move = move
		fighter.input_run = true
	else:
		var strafe := float(profile.strafe)
		fighter.input_move = Vector2(-offset.y, offset.x).normalized() * (0.25 + 0.35 * strafe)
		if float(profile.cover) > 0.4:
			fighter.input_move = _cover_move(fighter, fighter.input_move)
		fighter.input_run = false
	fighter.input_yaw = atan2(dx, dz)
	var lead := float(profile.lead)
	fighter.aim = Vector3(float(target.x) + float(target.get("vx", 0.0)) * lead, 1.2, float(target.z) + float(target.get("vz", 0.0)) * lead)
	var miss := float(profile.aim_error)
	fighter.aim += Vector3(randf_range(-miss, miss) * 0.15, 0.0, randf_range(-miss, miss) * 0.15)
	var reach := 12.0
	if difficulty == "easy":
		reach = 8.0
	elif difficulty == "hard" or difficulty == "expert":
		reach = 14.0
	var seen_for := float(fighter.get("seen_for", 0.0)) + 0.033
	fighter.seen_for = seen_for
	if offset.length() < reach and float(fighter.cooldown) <= 0.0 and seen_for >= float(profile.reaction):
		fighter.want_throw = true


func _cover_move(fighter: Dictionary, fallback: Vector2) -> Vector2:
	var best := fallback
	var best_dist := INF
	for cover_rect in MapCatalog.covers(map_id):
		var rect: Rect2 = cover_rect
		var center := rect.get_center()
		var delta := center - Vector2(float(fighter.x), float(fighter.z))
		if delta.length() < best_dist and delta.length() > 0.8:
			best_dist = delta.length()
			best = delta.normalized()
	return best


func _spawn_ball(fighter: Dictionary) -> void:
	var origin := Vector3(float(fighter.x), 1.25, float(fighter.z))
	var aim: Vector3 = fighter.aim
	var velocity := _ballistic(origin, aim, BALL_SPEED)
	var kind := "normal"
	var owned: Dictionary = fighter.get("owned", {})
	if int(owned.get("ice", 0)) > 0:
		kind = "ice"
		owned["ice"] = int(owned.ice) - 1
	elif int(owned.get("big", 0)) > 0:
		kind = "big"
		owned["big"] = int(owned.big) - 1
	fighter["owned"] = owned
	fighters[int(fighter.id)] = fighter
	balls.append({
		"id": next_ball_id,
		"owner": int(fighter.id),
		"team": int(fighter.team),
		"kind": kind,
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
	if String(ball.get("kind", "")) == "ice":
		victim.slow = Phase3Balance.SLOW_SECONDS
	if bool(victim.get("armor", false)):
		victim.armor = false
		victim.owned["vest"] = 0
		fighters[victim_id] = victim
		events.append({"e": "armor", "victim": victim_id, "killer": int(ball.owner)})
		return
	victim.alive = false
	victim.respawn = RESPAWN
	victim.anim = NetProtocol.ANIM_HIT
	victim.vx = 0.0
	victim.vz = 0.0
	victim.deaths = int(victim.get("deaths", 0)) + 1
	victim.round_deaths = int(victim.get("round_deaths", 0)) + 1
	victim.owned = {}
	victim.armor = false
	fighters[victim_id] = victim
	var killer: Dictionary = fighters.get(int(ball.owner), {})
	if not killer.is_empty():
		killer.kills = int(killer.get("kills", 0)) + 1
		killer.round_kills = int(killer.get("round_kills", 0)) + 1
		if mode == Phase3Balance.MODE_ROUNDS:
			killer.money = Phase3Rules.credit(int(killer.money), Phase3Balance.MONEY_KILL)
		elif int(killer.team) == MatchRules.TEAM_BLUE:
			blue_score += 1
		else:
			red_score += 1
		fighters[int(killer.id)] = killer
	if String(ball.get("kind", "")) == "big":
		_splash(ball, victim_id)
	events.append({"e": "hit", "victim": victim_id, "killer": int(ball.owner), "b": blue_score, "r": red_score})


func _splash(ball: Dictionary, already: int) -> void:
	var origin := Vector3(float(ball.x), 0.0, float(ball.z))
	for fighter_id in fighters.keys():
		if int(fighter_id) == already or int(fighter_id) == int(ball.owner):
			continue
		var other: Dictionary = fighters[fighter_id]
		if not bool(other.alive) or int(other.team) == int(ball.team):
			continue
		var pos := Vector3(float(other.x), 0.0, float(other.z))
		if pos.distance_to(origin) <= Phase3Balance.SPLASH_RADIUS:
			var splash_ball := ball.duplicate()
			splash_ball["kind"] = "splash"
			_apply_hit(int(fighter_id), splash_ball)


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


func _step_rounds(delta: float) -> void:
	phase_time = maxf(0.0, phase_time - delta)
	if round_phase == "live":
		time_left = maxf(0.0, time_left - delta)
	_step_walls(delta)
	for fighter_id in fighters.keys():
		if bool(fighters[fighter_id].bot) and round_phase == "buy":
			_bot_buy(int(fighter_id))
		_step_fighter(int(fighter_id), delta)
	if round_phase == "live":
		_step_balls(delta)
	_record_history()
	if round_phase == "buy" and phase_time <= 0.0:
		round_phase = "live"
		phase_time = duration
		time_left = duration
		round_banner = ""
		return
	if round_phase == "live":
		var result := Phase3Rules.round_result(_alive(MatchRules.TEAM_BLUE), _alive(MatchRules.TEAM_RED), time_left <= 0.0)
		if not result.is_empty():
			_finish_round(result)
		return
	if round_phase == "end" and phase_time <= 0.0:
		var decided := Phase3Rules.match_winner(blue_rounds, red_rounds, wins_needed)
		if not decided.is_empty():
			match_over = true
			winner = decided
			round_phase = "over"
			return
		_begin_round()


func _begin_round() -> void:
	round_phase = "buy"
	phase_time = buy_duration
	time_left = duration
	round_banner = ""
	balls.clear()
	walls.clear()
	for fighter_id in fighters.keys():
		var fighter: Dictionary = fighters[fighter_id]
		var spawn := _spawn_point(int(fighter.team), int(fighter_id))
		fighter.x = spawn.x
		fighter.z = spawn.z
		fighter.vx = 0.0
		fighter.vz = 0.0
		fighter.alive = true
		fighter.anim = NetProtocol.ANIM_IDLE
		fighter.owned = {}
		fighter.armor = false
		fighter.slow = 0.0
		fighter.round_kills = 0
		fighter.round_deaths = 0
		fighter.cooldown = 0.0
		fighter.bought_round = false
		fighter.round_earn = 0
		fighters[fighter_id] = fighter


func _finish_round(result: String) -> void:
	round_phase = "end"
	phase_time = Phase3Balance.ROUND_END_TIME
	var rows: Array = []
	for fighter_id in fighters.keys():
		var fighter: Dictionary = fighters[fighter_id]
		rows.append({"id": int(fighter.id), "nick": String(fighter.nick), "kills": int(fighter.get("round_kills", 0)), "deaths": int(fighter.get("round_deaths", 0))})
	var mvp := Phase3Rules.round_mvp(rows)
	round_mvp = String(mvp.get("nick", ""))
	if not mvp.is_empty() and fighters.has(int(mvp.id)):
		var star: Dictionary = fighters[int(mvp.id)]
		star.mvp = int(star.get("mvp", 0)) + 1
		fighters[int(mvp.id)] = star
	if result == "blue":
		blue_rounds += 1
		blue_score = blue_rounds
		loss_blue = 0
		loss_red += 1
		round_banner = "Синие выиграли раунд: %s" % ("время вышло" if time_left <= 0.0 else "все противники выбиты")
		_pay_round(MatchRules.TEAM_BLUE, MatchRules.TEAM_RED)
	elif result == "red":
		red_rounds += 1
		red_score = red_rounds
		loss_red = 0
		loss_blue += 1
		round_banner = "Красные выиграли раунд: %s" % ("время вышло" if time_left <= 0.0 else "все противники выбиты")
		_pay_round(MatchRules.TEAM_RED, MatchRules.TEAM_BLUE)
	else:
		round_banner = "Ничья"
		loss_blue += 1
		loss_red += 1
		_pay_round(-1, -1)
	events.append({"e": "round", "win": result, "banner": round_banner, "mvp": round_mvp})


func _pay_round(winner_team: int, loser_team: int) -> void:
	for fighter_id in fighters.keys():
		var fighter: Dictionary = fighters[fighter_id]
		var team := int(fighter.team)
		if team == winner_team:
			fighter.round_earn = Phase3Balance.MONEY_WIN
			fighter.money = Phase3Rules.credit(int(fighter.money), Phase3Balance.MONEY_WIN)
		elif team == loser_team or winner_team < 0:
			var streak := loss_blue if team == MatchRules.TEAM_BLUE else loss_red
			fighter.round_earn = Phase3Balance.loss_reward(streak)
			fighter.money = Phase3Rules.credit(int(fighter.money), int(fighter.round_earn))
		fighters[fighter_id] = fighter


func _alive(team: int) -> int:
	var count := 0
	for fighter_id in fighters.keys():
		var fighter: Dictionary = fighters[fighter_id]
		if int(fighter.team) == team and bool(fighter.alive):
			count += 1
	return count


func _bot_buy(fighter_id: int) -> void:
	var fighter: Dictionary = fighters[fighter_id]
	if bool(fighter.get("bought_round", false)):
		return
	var plan := Phase3Rules.bot_buy_plan(int(fighter.money), difficulty, fighter.owned)
	for item_id in plan:
		buy_item(fighter_id, String(item_id))
	fighter = fighters[fighter_id]
	fighter.bought_round = true
	fighters[fighter_id] = fighter


func _clamp_spawn(team: int, point: Vector3) -> Vector3:
	if team == MatchRules.TEAM_BLUE:
		point.z = maxf(point.z, Phase3Balance.SPAWN_FREEZE_Z)
	else:
		point.z = minf(point.z, -Phase3Balance.SPAWN_FREEZE_Z)
	return point


func _step_walls(delta: float) -> void:
	var kept: Array = []
	for wall in walls:
		wall.life = float(wall.life) - delta
		if float(wall.life) > 0.0:
			kept.append(wall)
	walls = kept


func _spawn_point(team: int, index: int) -> Vector3:
	var spawn := MapCatalog.spawn_at(map_id, team, index)
	return Vector3(spawn.x, 0.0, spawn.z)


func _resolve_collision(point: Vector3) -> Vector3:
	var edge := MapCatalog.bounds(map_id)
	point.x = clampf(point.x, -edge, edge)
	point.z = clampf(point.z, -edge, edge)
	var covers: Array = MapCatalog.covers(map_id)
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
