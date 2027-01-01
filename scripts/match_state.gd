extends Node

const MatchRules = preload("res://scripts/match_rules.gd")
const BotDifficulty = preload("res://scripts/bot_difficulty.gd")

var mode_name := "menu"
var map_id := "yard"
var team_size := 4
var difficulty := BotDifficulty.NORMAL
var kill_limit := MatchRules.TDM_KILL_LIMIT
var duration := MatchRules.TDM_DURATION
var wave_goal := 0
var blue_score := 0
var red_score := 0
var player_kills := 0
var time_left := MatchRules.TDM_DURATION
var match_over := false
var score := 0


func reset_for(mode: String) -> void:
	mode_name = mode
	blue_score = 0
	red_score = 0
	player_kills = 0
	score = 0
	match_over = false
	time_left = duration


func record_knockout(killer_team: int, victim_team: int, killer_is_player: bool) -> void:
	if match_over:
		return
	if mode_name == "tdm":
		if killer_team == MatchRules.TEAM_BLUE and victim_team == MatchRules.TEAM_RED:
			blue_score += 1
		elif killer_team == MatchRules.TEAM_RED and victim_team == MatchRules.TEAM_BLUE:
			red_score += 1
		if killer_is_player and victim_team == MatchRules.TEAM_RED:
			player_kills += 1


func tdm_winner() -> String:
	return MatchRules.tdm_result(blue_score, red_score, time_left, kill_limit)
