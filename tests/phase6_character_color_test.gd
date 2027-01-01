extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if change_scene_to_file("res://scenes/main.tscn") != OK:
		_fail("Could not open the main scene.")
		return
	var scene: Node = null
	for _frame in range(90):
		await process_frame
		if current_scene != null:
			scene = current_scene
			break
	if scene == null:
		_fail("Main scene did not become current.")
		return
	if scene.get("match_state") != null:
		scene.get("match_state").mode_name = "tdm"
		scene.get("match_state").team_size = 2
	scene.call("start_tdm")
	for _frame in range(12):
		await process_frame
	var bot: Node = null
	for node in scene.get_tree().get_nodes_in_group("combatant"):
		if String(node.name) != "Player":
			bot = node
			break
	if bot == null:
		_fail("No bot spawned for the color check.")
		return
	bot.set("invulnerable", false)
	bot.set("invuln_timer", 0.0)
	bot.set_physics_process(false)
	var visual := bot.get_node_or_null("CharacterVisual")
	if visual == null:
		_fail("Bot visual is missing.")
		return
	visual.call("set_invulnerable_blink", false)
	var team_id := int(bot.get("team_id"))
	var expected := Color(0.08, 0.36, 0.98) if team_id == 0 else Color(0.95, 0.12, 0.14)
	if not _looks_normal(visual, expected):
		_fail("Character color was already off before the hit flash.")
		return
	visual.call("flash_hit")
	await create_timer(0.25).timeout
	if float(visual.get("hit_flash_left")) > 0.0:
		_fail("Hit flash stayed active longer than the brief flash.")
		return
	if not _looks_normal(visual, expected):
		_fail("Character color did not return to normal after the hit flash.")
		return
	visual.call("set_invulnerable_blink", true)
	await create_timer(0.2).timeout
	visual.call("set_invulnerable_blink", false)
	if not _looks_normal(visual, expected):
		_fail("Character color did not return to normal after spawn protection.")
		return
	if visual.has_method("play_ko"):
		visual.call("flash_hit")
		visual.call("play_ko")
		await create_timer(0.25).timeout
		visual.call("clear_ko")
		if not _looks_normal(visual, expected):
			_fail("Character color did not return to normal after a KO flash.")
			return
	print("PHASE6_CHARACTER_COLOR_OK")
	quit(0)


func _looks_normal(visual: Node, expected: Color) -> bool:
	var jacket := visual.get("jacket_material") as StandardMaterial3D
	if jacket == null:
		return false
	if jacket.albedo_color.a < 0.99:
		return false
	if jacket.emission_enabled:
		return false
	var delta := absf(jacket.albedo_color.r - expected.r) + absf(jacket.albedo_color.g - expected.g) + absf(jacket.albedo_color.b - expected.b)
	if delta > 0.08:
		return false
	if visual.has_method("_hit_flash_materials"):
		var materials: Array = visual.call("_hit_flash_materials")
		for material in materials:
			var standard := material as StandardMaterial3D
			if standard != null and standard.emission_enabled:
				return false
	return true


func _fail(text: String) -> void:
	print("FAIL %s" % text)
	quit(1)
