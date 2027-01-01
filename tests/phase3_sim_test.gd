extends SceneTree

const MatchSim = preload("res://scripts/match_sim.gd")

var failed := 0


func _initialize() -> void:
	var sim = MatchSim.new()
	sim.configure_rounds(1, 5, 8.0, 2.0)
	sim.difficulty = "normal"
	sim.add_fighter(1, 0, "Синий", false)
	sim.add_fighter(2, 1, "Красный", false)
	_expect(sim.round_phase == "buy", "starts in buy")
	_expect(sim.buy_item(1, "vest") == "", "buy vest")
	_expect(sim.buy_item(1, "quick") != "", "cannot afford quick")
	_expect(sim.buy_item(1, "vest") != "", "duplicate buy")
	sim.fighters[1].input_move = Vector2(0, -1)
	for _i in 30:
		sim.step(1.0 / 30.0)
	_expect(float(sim.fighters[1].z) >= 5.0, "buy freeze holds spawn")
	for _j in 40:
		sim.step(1.0 / 30.0)
	_expect(sim.round_phase == "live", "live after buy")
	sim.fighters[2].alive = false
	sim.step(1.0 / 30.0)
	_expect(sim.round_phase == "end", "elimination ends round")
	_expect(sim.blue_rounds == 1, "blue wins round")
	_expect(String(sim.round_banner).contains("все противники выбиты"), "round banner reason")
	_expect(int(sim.fighters[1].get("round_earn", 0)) == 3250, "winner round payout")
	if failed > 0:
		print("PHASE3_SIM_FAIL %d" % failed)
		quit(1)
		return
	print("PHASE3_SIM_OK")
	quit(0)


func _expect(ok: bool, label: String) -> void:
	if ok:
		return
	failed += 1
	push_error("FAIL %s" % label)
