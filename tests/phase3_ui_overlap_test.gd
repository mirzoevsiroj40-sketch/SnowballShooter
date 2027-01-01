extends SceneTree

var failed := 0


func _initialize() -> void:
	_run.call_deferred()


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
			"score":
				ui.score_panel.visible = true
				ui.chat_log.visible = false
			"chat":
				ui.chat_panel.visible = true
				ui.chat_log.visible = false
			"vote":
				ui.show_vote([{"id": "yard", "label": "Промышленный двор"}, {"id": "yard", "label": "Повторить"}], 15)
			"end":
				ui.show_end("ПОБЕДА СИНИХ", "Счёт 7:4")
			"kick":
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
		if child is Control and (child as Control).is_visible_in_tree() and (child as Control).size.x > 1.0 and (child as Control).size.y > 1.0:
			kids.append(child)
	for i in kids.size():
		for j in range(i + 1, kids.size()):
			var hit := kids[i].get_global_rect().intersection(kids[j].get_global_rect())
			if hit.size.x > 1.0 and hit.size.y > 1.0:
				_fail("%s %s overlap %s at %s" % [screen, kids[i].name, kids[j].name, size])


func _fail(text: String) -> void:
	failed += 1
	push_error(text)
