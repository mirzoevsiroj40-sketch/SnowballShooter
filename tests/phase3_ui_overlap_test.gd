extends SceneTree

var failed := 0


func _initialize() -> void:
	_check_font_glyphs()
	_run.call_deferred()


func _check_font_glyphs() -> void:
	var font := load("res://assets/fonts/Nunito-ExtraBold.ttf") as Font
	if font == null or not font.has_char("$".unicode_at(0)) or not font.has_char("x".unicode_at(0)):
		_fail("Nunito is missing $ or x")
	for sample in ["ЗАКУПКА", "КОНЕЦ РАУНДА", "Исключить игрока «Ира»?", "все противники выбиты", "время вышло", "+3250", "Далее", "В меню"]:
		for index in sample.length():
			var code: int = sample.unicode_at(index)
			if code == 32:
				continue
			if font != null and not font.has_char(code):
				_fail("missing glyph U+%04X in %s" % [code, sample])


func _run() -> void:
	for size in [Vector2i(844, 390), Vector2i(915, 412)]:
		await _check_size(size)
	if failed > 0:
		print("PHASE3_UI_OVERLAP_FAIL %d" % failed)
		quit(1)
		return
	print("PHASE3_UI_OVERLAP_OK")
	quit(0)


func _check_size(size: Vector2i) -> void:
	root.size = size
	var ui_script := load("res://scripts/phase3_ui.gd") as Script
	var ui: Control = ui_script.new()
	root.add_child(ui)
	ui.build()
	ui.show_match(true)
	await process_frame
	await process_frame
	for shot in ["buy", "score", "chat", "vote", "end", "kick", "spectate"]:
		ui.hide_overlays()
		ui.spectate_bar.visible = false
		match shot:
			"buy":
				ui.open_buy()
				ui.chat_log.visible = false
			"score":
				ui.score_panel.visible = true
				ui.chat_log.visible = false
				ui.refresh_score([
					{"id": 1, "team": 0, "nick": "Вы", "kills": 8, "deaths": 3, "assists": 2, "money": 4200, "ping": 40, "mvp": 2, "alive": true, "round_wins": 4},
					{"id": 3, "team": 0, "nick": "Маша", "kills": 6, "deaths": 4, "assists": 3, "money": 3100, "ping": 48, "mvp": 1, "alive": true, "round_wins": 4},
					{"id": 2, "team": 1, "nick": "Ира", "kills": 7, "deaths": 4, "assists": 2, "money": 2800, "ping": 55, "mvp": 1, "alive": true, "round_wins": 3},
				], 1, 0, true)
				if ui.score_panel.get_node("Blue").get_child_count() < 4:
					_fail("scoreboard rows missing at %s" % size)
				var red_row := ui.score_panel.get_node("Red").get_child(2) as Control
				if red_row == null or red_row.find_children("*", "Button", true, false).is_empty():
					_fail("host kick button missing from score row at %s" % size)
			"chat":
				ui.chat_panel.visible = true
				ui.chat_log.visible = false
			"vote":
				ui.chat_log.visible = false
				ui.show_vote([{"id": "yard", "label": "Промышленный двор"}, {"id": "yard", "label": "Повторить"}], 15)
			"end":
				ui.chat_log.visible = false
				ui.show_end("ПОБЕДА СИНИХ", "Счёт 7:4")
			"kick":
				ui.chat_log.visible = false
				ui.ask_kick(2, "Ира")
			"spectate":
				ui.show_spectate(true, "Маша")
				ui.chat_log.visible = false
		await process_frame
		await process_frame
		_check_tree(ui, shot, size)
	ui.queue_free()
	await process_frame


func _check_tree(node: Node, screen: String, size: Vector2i) -> void:
	if node is Control and (node as Control).is_visible_in_tree():
		_check_siblings(node as Control, screen, size)
	for child in node.get_children():
		_check_tree(child, screen, size)


func _check_siblings(parent: Control, screen: String, size: Vector2i) -> void:
	var kids: Array[Control] = []
	for child in parent.get_children():
		if child is Control and (child as Control).is_visible_in_tree() and (child as Control).size.x > 1.0 and (child as Control).size.y > 1.0 and String(child.name) != "Dim":
			kids.append(child)
	for i in kids.size():
		for j in range(i + 1, kids.size()):
			var hit := kids[i].get_global_rect().intersection(kids[j].get_global_rect())
			if hit.size.x > 1.0 and hit.size.y > 1.0:
				_fail("%s %s overlap %s at %s" % [screen, kids[i].name, kids[j].name, size])


func _fail(text: String) -> void:
	failed += 1
	push_error(text)
