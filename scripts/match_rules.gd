extends RefCounted

const MULTI_KILL_WINDOW := 3.0
const TDM_KILL_LIMIT := 25
const TDM_DURATION := 300.0
const THROW_COOLDOWN := 0.35
const PLAYER_RESPAWN := 2.0
const PLAYER_INVULN := 1.5
const KO_FADE := 1.8
const TEAM_BLUE := 0
const TEAM_RED := 1


static func kill_banner(streak: int) -> String:
	if streak >= 3:
		return "TRIPLE HIT"
	if streak == 2:
		return "DOUBLE HIT"
	return "ONESHOT"


static func next_streak(previous_streak: int, seconds_since_last_kill: float) -> int:
	if previous_streak <= 0 or seconds_since_last_kill > MULTI_KILL_WINDOW:
		return 1
	return previous_streak + 1


static func tdm_result(blue_score: int, red_score: int, time_left: float, kill_limit: int = TDM_KILL_LIMIT) -> String:
	if blue_score >= kill_limit:
		return "blue"
	if red_score >= kill_limit:
		return "red"
	if time_left <= 0.0:
		if blue_score > red_score:
			return "blue"
		if red_score > blue_score:
			return "red"
		return "draw"
	return ""


static func format_timer(time_left: float) -> String:
	var total := maxi(0, int(ceil(time_left)))
	var minutes := int(total / 60)
	var seconds := total % 60
	return "%d:%02d" % [minutes, seconds]


static func tdm_scoreboard(blue_score: int, red_score: int, time_left: float, kill_limit: int = TDM_KILL_LIMIT) -> String:
	return "СИНИЕ %d | %s | %d КРАСНЫЕ" % [blue_score, format_timer(time_left), kill_limit]
