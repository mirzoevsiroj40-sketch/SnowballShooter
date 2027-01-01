extends SceneTree

var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_check_font_glyphs()
	for size in [Vector2i(844, 390), Vector2i(915, 412)]:
		await _check_size(size)
	if failed > 0:
		print("PHASE2_UI_OVERLAP_FAIL %d" % failed)
		quit(1)
		return
	print("PHASE2_UI_OVERLAP_OK")
	quit(0)


func _check_font_glyphs() -> void:
	var font := load("res://assets/fonts/Nunito-ExtraBold.ttf") as Font
	if font == null:
		_fail("Nunito font missing")
		return
	var samples := [
		"Онлайн", "Быстрый матч", "Создать", "По коду", "Обновить", "Назад",
		"Создать комнату", "Состав", "Сложность ботов", "Доступ", "Режим",
		"Команда на команду", "Промышленный двор", "Лёгкий", "Обычный", "Сложный", "Эксперт",
		"Открытая", "Закрытая", "Боты: вкл", "Боты: выкл", "Вход по коду", "Войти",
		"Создать игру", "Закрыть", "Лобби", "Копировать", "Синие", "Красные", "Кик",
		"Сменить команду", "Готов", "Старт", "Выйти", "Бот", "мс", ">",
		"Двор  ·  Промышленный двор", "Слева — движение", "Комнаты  ·  пинг",
	]
	for sample in samples:
		for index in sample.length():
			var code: int = sample.unicode_at(index)
			if code == 32:
				continue
			if not font.has_char(code):
				_fail("missing glyph U+%04X in %s" % [code, sample])


func _check_size(size: Vector2i) -> void:
	root.size = size
	var hud_script := load("res://scripts/hud.gd") as Script
	var hud: Node = hud_script.new()
	root.add_child(hud)
	await process_frame
	await process_frame
	# Layout only: show_online_screen() opens the placeholder WebSocket, and a 404
	# prints ERROR lines that fail the CI log scan.
	var screen: Control = hud.get("online_screen")
	if screen == null:
		_fail("online screen missing at %s" % size)
		hud.queue_free()
		await process_frame
		return
	screen.visible = true
	var ui: Node = hud.get("online_ui")
	if ui == null:
		_fail("online ui missing at %s" % size)
		hud.queue_free()
		await process_frame
		return
	ui.call("show_menu")
	await process_frame
	await process_frame
	if hud.get("net_session") != null:
		_fail("overlap check opened a network session at %s" % size)
	_check_tree(ui, "online_menu", size)
	hud.call("show_create_room")
	await process_frame
	await process_frame
	await process_frame
	_check_tree(ui, "create_room", size)
	_check_selected(ui, size)
	hud.call("show_code_panel")
	await process_frame
	await process_frame
	await process_frame
	_check_tree(ui, "join_code", size)
	_check_code_gaps(ui, size)
	ui.call("show_lobby", {
		"code": "ABC123",
		"team_size": 5,
		"bots": true,
		"host": 1,
		"players": [
			{"id": 1, "nick": "Хост", "team": 0, "ready": true, "host": true, "ping": 40},
			{"id": 2, "nick": "Маша", "team": 0, "ready": true, "host": false, "ping": 50},
			{"id": 3, "nick": "Олег", "team": 1, "ready": true, "host": false, "ping": 55},
			{"id": 4, "nick": "Ира", "team": 1, "ready": false, "host": false, "ping": 60},
		],
	}, 1)
	await process_frame
	await process_frame
	await process_frame
	_check_tree(ui, "lobby", size)
	_check_kicks_inside_rows(ui, size)
	hud.queue_free()
	await process_frame


func _check_tree(node: Node, screen: String, size: Vector2i) -> void:
	if node == null:
		_fail("%s missing at %s" % [screen, size])
		return
	if node is Control and (node as Control).is_visible_in_tree():
		_check_siblings(node as Control, screen, size)
	for child in node.get_children():
		_check_tree(child, screen, size)


func _check_siblings(parent: Control, screen: String, size: Vector2i) -> void:
	var kids: Array[Control] = []
	for child in parent.get_children():
		if child is ColorRect:
			continue
		if child is Control and (child as Control).is_visible_in_tree() and (child as Control).size.x > 1.0 and (child as Control).size.y > 1.0:
			if (child as Control).size.x >= parent.size.x - 1.0 and (child as Control).size.y >= parent.size.y - 1.0:
				continue
			kids.append(child)
	for i in kids.size():
		for j in range(i + 1, kids.size()):
			var a := kids[i].get_global_rect()
			var b := kids[j].get_global_rect()
			var hit := a.intersection(b)
			if hit.size.x > 1.0 and hit.size.y > 1.0:
				_fail("%s %s overlap %s %s at %s" % [screen, kids[i].name, kids[j].name, hit, size])


func _check_code_gaps(ui: Node, size: Vector2i) -> void:
	var boxes: Array = ui.get("code_boxes")
	if boxes == null or boxes.size() != 6:
		_fail("join_code boxes missing at %s" % size)
		return
	for i in range(boxes.size() - 1):
		var left: Control = boxes[i]
		var right: Control = boxes[i + 1]
		var gap := right.get_global_rect().position.x - left.get_global_rect().end.x
		if gap < 6.0:
			_fail("join_code gap %.1f at %s" % [gap, size])
		if absf(left.size.x - right.size.x) > 1.0 or absf(left.size.y - right.size.y) > 1.0:
			_fail("join_code boxes differ at %s" % size)


func _check_selected(ui: Node, size: Vector2i) -> void:
	var groups := [ui.get("size_buttons"), ui.get("diff_buttons"), ui.get("privacy_buttons")]
	for group in groups:
		var selected := 0
		for button in group:
			if bool(button.get_meta("choice_selected", false)):
				selected += 1
		if selected != 1:
			_fail("create_room selection count %d at %s" % [selected, size])
	var mode_button: Button = ui.get("mode_button")
	if mode_button == null or not bool(mode_button.get_meta("choice_selected", false)):
		_fail("create_room mode is not selected at %s" % size)


func _check_kicks_inside_rows(ui: Node, size: Vector2i) -> void:
	var lobby: Control = ui.get("lobby_screen")
	if lobby == null:
		_fail("lobby missing at %s" % size)
		return
	for button in lobby.find_children("*", "Button", true, false):
		if String(button.text) != "Кик":
			continue
		var row := button.get_parent()
		while row != null and not (row is Panel):
			row = row.get_parent()
		if row == null:
			_fail("kick has no row at %s" % size)
			continue
		var row_rect: Rect2 = (row as Control).get_global_rect()
		var kick_rect: Rect2 = (button as Control).get_global_rect()
		if not row_rect.grow(0.5).encloses(kick_rect):
			_fail("kick outside row %s vs %s at %s" % [kick_rect, row_rect, size])


func _fail(text: String) -> void:
	failed += 1
	push_error(text)
