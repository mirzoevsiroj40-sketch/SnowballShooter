extends SceneTree

const Phase3Rules = preload("res://scripts/phase3_rules.gd")
const Phase3Balance = preload("res://scripts/phase3_balance.gd")
const MapCatalog = preload("res://scripts/map_catalog.gd")

var failed := 0


func _initialize() -> void:
	_test_economy()
	_test_rounds()
	_test_buy()
	_test_chat()
	_test_vote()
	_test_kick()
	if failed > 0:
		print("PHASE3_RULES_FAIL %d" % failed)
		quit(1)
		return
	print("PHASE3_ECONOMY_OK")
	print("PHASE3_ROUNDS_OK")
	print("PHASE3_BUY_OK")
	print("PHASE3_CHAT_OK")
	print("PHASE3_VOTE_OK")
	print("PHASE3_KICK_OK")
	print("PHASE3_RULES_OK")
	quit(0)


func _test_economy() -> void:
	_expect(Phase3Balance.MONEY_START == 800, "start money")
	_expect(Phase3Balance.loss_reward(1) == 1400, "first loss")
	_expect(Phase3Balance.loss_reward(2) == 1900, "second loss")
	_expect(Phase3Balance.loss_reward(5) == 3400, "loss cap")
	_expect(Phase3Balance.loss_reward(8) == 3400, "loss stays capped")
	_expect(Phase3Rules.credit(15800, 3250) == 16000, "money cap")
	_expect(Phase3Rules.credit(800, 300) == 1100, "kill reward")


func _test_rounds() -> void:
	_expect(Phase3Rules.round_result(0, 2, false) == "red", "eliminate blue")
	_expect(Phase3Rules.round_result(3, 0, false) == "blue", "eliminate red")
	_expect(Phase3Rules.round_result(2, 1, true) == "blue", "more alive")
	_expect(Phase3Rules.round_result(1, 1, true) == "draw", "timer tie")
	_expect(Phase3Rules.round_result(2, 2, false) == "", "round continues")
	_expect(Phase3Rules.match_winner(7, 4, 7) == "blue", "first to 7")
	_expect(Phase3Rules.match_winner(4, 5, 5) == "red", "first to 5")
	_expect(Phase3Rules.match_winner(6, 6, 7) == "", "match continues")
	var mvp := Phase3Rules.round_mvp([
		{"nick": "A", "kills": 2, "deaths": 1},
		{"nick": "B", "kills": 2, "deaths": 0},
	])
	_expect(String(mvp.get("nick", "")) == "B", "mvp tie break")


func _test_buy() -> void:
	var owned := {}
	_expect(Phase3Rules.buy_error("vest", 800, "live", owned) != "", "buy only in buy phase")
	_expect(Phase3Rules.buy_error("quick", 800, "buy", owned) != "", "unaffordable")
	var bought := Phase3Rules.apply_buy("vest", 800, "buy", owned)
	_expect(bool(bought.ok), "vest purchase")
	_expect(int(bought.money) == 150, "vest price")
	_expect(Phase3Rules.buy_error("vest", 150, "buy", bought.owned) != "", "already owned")
	var ice := Phase3Rules.apply_buy("ice", 800, "buy", {})
	_expect(int(ice.owned.get("ice", 0)) == 3, "ice charges")
	var plan := Phase3Rules.bot_buy_plan(800, "normal", {})
	_expect(plan.has("vest"), "normal bot buys vest")
	var easy := Phase3Rules.bot_buy_plan(800, "easy", {})
	_expect(not easy.has("quick"), "easy bot skips expensive gear")


func _test_chat() -> void:
	_expect(Phase3Rules.clean_chat("  Привет!  ", false) == "Привет!", "trim")
	var long_text := "я".repeat(140)
	_expect(Phase3Rules.clean_chat(long_text, false).length() == 100, "length limit")
	_expect(Phase3Rules.clean_chat("fuck this", true) == "", "profanity filter")
	_expect(Phase3Rules.clean_chat("fuck this", false) == "fuck this", "filter off")
	_expect(Phase3Rules.chat_allowed([1.0, 2.0, 3.0], 4.0), "under rate limit")
	_expect(not Phase3Rules.chat_allowed([1.0, 2.0, 3.0, 3.5], 4.0), "rate limit")


func _test_vote() -> void:
	var cards := MapCatalog.vote_cards("yard")
	_expect(cards.size() == 5, "vote lists every registered map")
	_expect(String(cards[0].label) == "Промышленный двор", "yard stays first")
	_expect(Phase3Rules.tally_vote({1: "yard", 2: "yard", 3: "snow"}, "snow") == "yard", "majority")
	_expect(Phase3Rules.tally_vote({1: "yard", 2: "snow"}, "snow") == "snow", "host breaks tie")
	_expect(Phase3Rules.tally_vote({}, "yard") == "yard", "no votes uses host")


func _test_kick() -> void:
	_expect(Phase3Rules.kick_banned({"Маша": 100.0}, "Маша", 40.0), "ban active")
	_expect(not Phase3Rules.kick_banned({"Маша": 100.0}, "Маша", 140.0), "ban expired")
	_expect(Phase3Rules.vote_kick_passed(3, 4), "team majority")
	_expect(not Phase3Rules.vote_kick_passed(2, 4), "not majority")


func _expect(ok: bool, label: String) -> void:
	if ok:
		return
	failed += 1
	push_error("FAIL %s" % label)
