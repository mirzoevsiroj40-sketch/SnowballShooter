extends RefCounted

const Phase3Balance = preload("res://scripts/phase3_balance.gd")
const MapCatalog = preload("res://scripts/map_catalog.gd")

const PROFANITY := ["блять", "сука", "хуй", "пизд", "ебан", "fuck", "shit"]


static func round_result(blue_alive: int, red_alive: int, time_up: bool) -> String:
	if blue_alive <= 0 and red_alive <= 0:
		return "draw"
	if blue_alive <= 0:
		return "red"
	if red_alive <= 0:
		return "blue"
	if not time_up:
		return ""
	if blue_alive > red_alive:
		return "blue"
	if red_alive > blue_alive:
		return "red"
	return "draw"


static func match_winner(blue_rounds: int, red_rounds: int, wins_needed: int) -> String:
	var need := Phase3Balance.clamp_wins(wins_needed)
	if blue_rounds >= need and blue_rounds > red_rounds:
		return "blue"
	if red_rounds >= need and red_rounds > blue_rounds:
		return "red"
	return ""


static func buy_error(item_id: String, money: int, phase: String, owned: Dictionary) -> String:
	var spec := Phase3Balance.item(item_id)
	if spec.is_empty():
		return "Нет такого предмета"
	if phase != "buy":
		return "Покупка только в начале раунда"
	if int(owned.get(item_id, 0)) > 0:
		return "Уже куплено"
	if money < int(spec.price):
		return "Не хватает денег"
	return ""


static func apply_buy(item_id: String, money: int, phase: String, owned: Dictionary) -> Dictionary:
	var err := buy_error(item_id, money, phase, owned)
	if not err.is_empty():
		return {"ok": false, "error": err, "money": money, "owned": owned.duplicate()}
	var spec := Phase3Balance.item(item_id)
	var next_owned := owned.duplicate()
	next_owned[item_id] = int(spec.charges)
	return {
		"ok": true,
		"error": "",
		"money": Phase3Balance.clamp_money(money - int(spec.price)),
		"owned": next_owned,
	}


static func credit(money: int, amount: int) -> int:
	return Phase3Balance.clamp_money(money + amount)


static func clean_chat(text: String, filter_on: bool) -> String:
	var cleaned := text.strip_edges()
	if cleaned.length() > Phase3Balance.CHAT_MAX_LEN:
		cleaned = cleaned.substr(0, Phase3Balance.CHAT_MAX_LEN)
	if filter_on:
		var lowered := cleaned.to_lower()
		for word in PROFANITY:
			if lowered.find(word) >= 0:
				return ""
	return cleaned


static func chat_allowed(stamps: Array, now: float) -> bool:
	var kept := 0
	for stamp in stamps:
		if now - float(stamp) <= Phase3Balance.CHAT_RATE_WINDOW:
			kept += 1
	return kept < Phase3Balance.CHAT_RATE_COUNT


static func tally_vote(votes: Dictionary, host_choice: String) -> String:
	var counts: Dictionary = {}
	for peer_id in votes.keys():
		var choice := String(votes[peer_id])
		if choice.is_empty():
			continue
		counts[choice] = int(counts.get(choice, 0)) + 1
	var best := ""
	var best_count := 0
	var tied := false
	for choice in counts.keys():
		var count := int(counts[choice])
		if count > best_count:
			best = String(choice)
			best_count = count
			tied = false
		elif count == best_count:
			tied = true
	if best.is_empty():
		return host_choice
	if tied and not host_choice.is_empty():
		return host_choice
	return best


static func vote_cards(current_map: String) -> Array:
	return MapCatalog.vote_cards(current_map)


static func kick_banned(bans: Dictionary, key: String, now: float) -> bool:
	if not bans.has(key):
		return false
	return now < float(bans[key])


static func vote_kick_passed(votes: int, team_size: int) -> bool:
	if team_size <= 0:
		return false
	return votes > team_size / 2


static func round_mvp(rows: Array) -> Dictionary:
	var best := {}
	for row in rows:
		if best.is_empty():
			best = row
			continue
		var kills := int(row.get("kills", 0))
		var best_kills := int(best.get("kills", 0))
		if kills > best_kills:
			best = row
		elif kills == best_kills and int(row.get("deaths", 0)) < int(best.get("deaths", 0)):
			best = row
	return best


static func bot_buy_plan(money: int, difficulty: String, owned: Dictionary) -> Array:
	var order: Array = ["vest", "boots", "quick", "ice", "big", "wall"]
	if difficulty == "easy":
		order = ["boots", "vest"]
	elif difficulty == "normal":
		order = ["vest", "boots", "ice"]
	elif difficulty == "hard":
		order = ["vest", "quick", "boots", "ice", "wall"]
	var plan: Array = []
	var left := money
	var held := owned.duplicate()
	for item_id in order:
		var spec := Phase3Balance.item(String(item_id))
		if spec.is_empty() or int(held.get(item_id, 0)) > 0:
			continue
		if left < int(spec.price):
			continue
		if difficulty == "easy" and left - int(spec.price) < 200:
			continue
		plan.append(String(item_id))
		held[item_id] = int(spec.charges)
		left -= int(spec.price)
	return plan
