extends Control

const UiKit = preload("res://scripts/ui_kit.gd")
const NetProtocol = preload("res://scripts/net_protocol.gd")
const BotDifficulty = preload("res://scripts/bot_difficulty.gd")

signal quick_pressed
signal create_pressed(spec: Dictionary)
signal code_create_pressed
signal code_join_pressed(code: String)
signal refresh_pressed
signal join_pressed(room_id: int, password: String)
signal ready_pressed
signal team_pressed
signal start_pressed
signal leave_pressed
signal kick_pressed(peer_id: int)
signal retry_pressed
signal nickname_confirmed(nick: String)
signal lan_pressed
signal lan_host_pressed
signal lan_join_pressed(address: String)

var status_label: Label
var ping_bars: Array[ColorRect] = []
var ping_label: Label
var room_list: VBoxContainer
var empty_box: Control
var lobby_screen: Control
var create_dialog: Control
var code_dialog: Control
var nick_dialog: Control
var lan_dialog: Control
var retry_button: Button
var blue_slots: VBoxContainer
var red_slots: VBoxContainer
var code_label: Label
var start_button: Button
var ready_button: Button
var code_boxes: Array[LineEdit] = []
var name_edit: LineEdit
var password_edit: LineEdit
var nick_edit: LineEdit
var lan_ip_edit: LineEdit
var team_size := 4
var bots_fill := true
var private_room := false
var difficulty := "normal"
var local_peer := 0
var is_host := false
var menu_root: Control


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	menu_root = Control.new()
	menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(menu_root)
	var title := _label("Онлайн", 28)
	title.position = Vector2(24, 10)
	title.size = Vector2(180, 36)
	menu_root.add_child(title)
	status_label = _label("Подключение…", 16)
	status_label.position = Vector2(200, 16)
	status_label.size = Vector2(360, 24)
	menu_root.add_child(status_label)
	retry_button = _button("Повторить", Vector2(560, 10), Vector2(130, 36), Color(0.18, 0.40, 0.66))
	retry_button.visible = false
	retry_button.pressed.connect(func(): retry_pressed.emit())
	menu_root.add_child(retry_button)
	_build_ping()
	var quick := _button("Быстрый матч", Vector2(24, 56), Vector2(170, 44), Color(0.16, 0.46, 0.82))
	quick.pressed.connect(func(): quick_pressed.emit())
	menu_root.add_child(quick)
	var create := _button("Создать", Vector2(204, 56), Vector2(130, 44), Color(0.18, 0.40, 0.66))
	create.pressed.connect(show_create)
	menu_root.add_child(create)
	var code := _button("По коду", Vector2(344, 56), Vector2(130, 44), Color(0.18, 0.38, 0.62))
	code.pressed.connect(show_code)
	menu_root.add_child(code)
	var refresh := _button("Обновить", Vector2(484, 56), Vector2(130, 44), Color(0.16, 0.36, 0.58))
	refresh.pressed.connect(func(): refresh_pressed.emit())
	menu_root.add_child(refresh)
	if not OS.has_feature("web"):
		var lan := _button("LAN", Vector2(624, 56), Vector2(196, 44), Color(0.22, 0.36, 0.52))
		lan.pressed.connect(_on_lan)
		menu_root.add_child(lan)
	room_list = VBoxContainer.new()
	room_list.position = Vector2(24, 112)
	room_list.size = Vector2(796, 220)
	room_list.add_theme_constant_override("separation", 8)
	menu_root.add_child(room_list)
	empty_box = Control.new()
	empty_box.position = Vector2(24, 150)
	empty_box.size = Vector2(796, 140)
	menu_root.add_child(empty_box)
	var empty := _label("Пока нет открытых комнат", 20)
	empty.position = Vector2(0, 8)
	empty.size = Vector2(796, 32)
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_box.add_child(empty)
	var cta := _button("Создать комнату", Vector2(278, 56), Vector2(240, 52), Color(0.16, 0.46, 0.82))
	cta.pressed.connect(show_create)
	empty_box.add_child(cta)
	var back := _button("Назад", Vector2(24, 342), Vector2(140, 40), Color(0.18, 0.34, 0.56))
	back.pressed.connect(func(): leave_pressed.emit())
	menu_root.add_child(back)
	_build_create()
	_build_code()
	_build_nick()
	_build_lan()
	_build_lobby()


func set_status(text: String, failed: bool = false) -> void:
	if status_label:
		status_label.text = text
	if retry_button:
		retry_button.visible = failed


func set_ping(ping_ms: int) -> void:
	if ping_label == null:
		return
	ping_label.text = "" if ping_ms <= 0 else "%d мс" % ping_ms
	var bars := 0
	if ping_ms > 0 and ping_ms < 80:
		bars = 4
	elif ping_ms < 140:
		bars = 3
	elif ping_ms < 220:
		bars = 2
	elif ping_ms > 0:
		bars = 1
	var color := Color(0.35, 0.86, 0.42) if bars >= 3 else Color(0.95, 0.78, 0.28) if bars == 2 else Color(0.90, 0.32, 0.28)
	for i in ping_bars.size():
		ping_bars[i].color = color if i < bars else Color(1, 1, 1, 0.22)


func show_rooms(rooms: Array) -> void:
	if lobby_screen and lobby_screen.visible:
		return
	for child in room_list.get_children():
		child.queue_free()
	empty_box.visible = rooms.is_empty()
	room_list.visible = not rooms.is_empty()
	for room in rooms:
		room_list.add_child(_room_card(room))


func show_lobby(state: Dictionary, peer_id: int) -> void:
	local_peer = peer_id
	is_host = int(state.get("host", 0)) == peer_id
	menu_root.visible = false
	lobby_screen.visible = true
	code_label.text = String(state.get("code", ""))
	var title := lobby_screen.get_node_or_null("LobbyCount") as Label
	if title == null:
		title = _label("", 16)
		title.name = "LobbyCount"
		title.position = Vector2(24, 36)
		title.size = Vector2(200, 20)
		lobby_screen.add_child(title)
	title.text = "Игроки: %d" % state.get("players", []).size()
	_fill_slots(blue_slots, state, 0)
	_fill_slots(red_slots, state, 1)
	var all_ready := true
	for player in state.get("players", []):
		if bool(player.get("connected", true)) and not bool(player.get("ready", false)):
			all_ready = false
	start_button.visible = is_host
	start_button.disabled = not all_ready
	set_status("Лобби")


func show_menu() -> void:
	if lobby_screen:
		lobby_screen.visible = false
	if menu_root:
		menu_root.visible = true
	_hide_dialogs()


func show_create() -> void:
	_hide_dialogs()
	create_dialog.visible = true


func show_code() -> void:
	_hide_dialogs()
	code_dialog.visible = true
	if not code_boxes.is_empty():
		code_boxes[0].grab_focus()


func ask_nickname(current: String) -> void:
	nick_edit.text = current
	nick_dialog.visible = true


func show_lan_hint() -> void:
	set_status("Доступно в приложении для Android")


func current_code() -> String:
	var code := ""
	for box in code_boxes:
		code += box.text
	return code.to_upper()


func _build_ping() -> void:
	var holder := Control.new()
	holder.position = Vector2(700, 12)
	holder.size = Vector2(120, 28)
	menu_root.add_child(holder)
	for i in 4:
		var bar := ColorRect.new()
		bar.position = Vector2(i * 8, 16 - i * 4)
		bar.size = Vector2(6, 8 + i * 4)
		bar.color = Color(1, 1, 1, 0.22)
		holder.add_child(bar)
		ping_bars.append(bar)
	ping_label = _label("", 14)
	ping_label.position = Vector2(36, 2)
	ping_label.size = Vector2(80, 22)
	holder.add_child(ping_label)


func _room_card(room: Dictionary) -> Control:
	var card := Panel.new()
	card.custom_minimum_size = Vector2(796, 62)
	card.add_theme_stylebox_override("panel", UiKit.icy_button_style(Color(0.12, 0.28, 0.48, 0.94)))
	var map := _label("%s  ·  %s" % [String(room.get("name", "Комната")), NetProtocol.map_label(String(room.get("map", "yard")))], 18)
	map.position = Vector2(16, 6)
	map.size = Vector2(420, 26)
	card.add_child(map)
	var mode := _label(NetProtocol.mode_label(String(room.get("mode", "tdm"))), 14)
	mode.position = Vector2(16, 32)
	mode.size = Vector2(280, 22)
	card.add_child(mode)
	var players := _label("%d/%d" % [int(room.get("players", 0)), int(room.get("max", 10))], 18)
	players.position = Vector2(320, 16)
	players.size = Vector2(80, 28)
	card.add_child(players)
	if bool(room.get("locked", false)):
		var lock := _label("Закрыта", 14)
		lock.position = Vector2(410, 18)
		lock.size = Vector2(90, 24)
		card.add_child(lock)
	var join := _button("Войти", Vector2(640, 10), Vector2(140, 42), Color(0.16, 0.46, 0.78))
	var room_id := int(room.get("id", 0))
	join.pressed.connect(func(): join_pressed.emit(room_id, password_edit.text.strip_edges() if password_edit else ""))
	card.add_child(join)
	return card


func _build_create() -> void:
	create_dialog = _dialog()
	var card := create_dialog.get_child(1) as Panel
	var title := _label("Создать комнату", 22)
	title.position = Vector2(20, 10)
	title.size = Vector2(300, 30)
	card.add_child(title)
	name_edit = _edit("Название", Vector2(20, 48), Vector2(250, 36))
	name_edit.text = "Двор"
	card.add_child(name_edit)
	password_edit = _edit("Пароль", Vector2(284, 48), Vector2(180, 36))
	card.add_child(password_edit)
	var mode := _label("Команда на команду", 16)
	mode.position = Vector2(20, 92)
	mode.size = Vector2(240, 24)
	card.add_child(mode)
	var map := _button("Промышленный двор", Vector2(270, 88), Vector2(220, 36), Color(0.18, 0.40, 0.62))
	card.add_child(map)
	for i in 5:
		var size_button := _button("%dv%d" % [i + 1, i + 1], Vector2(20 + i * 92, 136), Vector2(84, 36), Color(0.18, 0.38, 0.60))
		var chosen := i + 1
		size_button.pressed.connect(func(): team_size = chosen)
		card.add_child(size_button)
	var bots := _button("Боты: вкл", Vector2(20, 184), Vector2(140, 36), Color(0.16, 0.40, 0.62))
	bots.pressed.connect(func():
		bots_fill = not bots_fill
		bots.text = "Боты: вкл" if bots_fill else "Боты: выкл"
	)
	card.add_child(bots)
	var diffs := ["easy", "normal", "hard", "expert"]
	for i in diffs.size():
		var diff := _button(BotDifficulty.label(diffs[i]), Vector2(168 + i * 90, 184), Vector2(84, 36), Color(0.20, 0.36, 0.58))
		var key := String(diffs[i])
		diff.pressed.connect(func(): difficulty = key)
		card.add_child(diff)
	var private_button := _button("Закрытая", Vector2(20, 232), Vector2(140, 36), Color(0.28, 0.32, 0.48))
	private_button.pressed.connect(func():
		private_room = not private_room
		private_button.text = "Закрытая ✓" if private_room else "Закрытая"
	)
	card.add_child(private_button)
	var confirm := _button("Создать", Vector2(180, 232), Vector2(150, 40), Color(0.16, 0.46, 0.82))
	confirm.pressed.connect(_emit_create)
	card.add_child(confirm)
	var close := _button("Закрыть", Vector2(344, 232), Vector2(140, 40), Color(0.18, 0.34, 0.56))
	close.pressed.connect(func(): create_dialog.visible = false)
	card.add_child(close)


func _build_code() -> void:
	code_dialog = _dialog()
	var card := code_dialog.get_child(1) as Panel
	var title := _label("Вход по коду", 22)
	title.position = Vector2(20, 12)
	title.size = Vector2(280, 30)
	card.add_child(title)
	for i in 6:
		var box := _edit("", Vector2(28 + i * 72, 64), Vector2(60, 64))
		box.max_length = 1
		box.alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_theme_font_size_override("font_size", 28)
		var index := i
		box.text_changed.connect(func(value: String): _on_code_box(index, value))
		card.add_child(box)
		code_boxes.append(box)
	var join := _button("Войти", Vector2(28, 150), Vector2(160, 44), Color(0.16, 0.46, 0.82))
	join.pressed.connect(func(): code_join_pressed.emit(current_code()))
	card.add_child(join)
	var host := _button("Создать игру", Vector2(204, 150), Vector2(180, 44), Color(0.18, 0.40, 0.66))
	host.pressed.connect(func(): code_create_pressed.emit())
	card.add_child(host)
	var close := _button("Закрыть", Vector2(400, 150), Vector2(140, 44), Color(0.18, 0.34, 0.56))
	close.pressed.connect(func(): code_dialog.visible = false)
	card.add_child(close)


func _build_nick() -> void:
	nick_dialog = _dialog()
	var card := nick_dialog.get_child(1) as Panel
	var title := _label("Как вас зовут?", 22)
	title.position = Vector2(20, 24)
	title.size = Vector2(300, 32)
	card.add_child(title)
	nick_edit = _edit("Ник", Vector2(20, 80), Vector2(280, 44))
	card.add_child(nick_edit)
	var ok := _button("Продолжить", Vector2(20, 150), Vector2(180, 44), Color(0.16, 0.46, 0.82))
	ok.pressed.connect(func():
		nickname_confirmed.emit(nick_edit.text.strip_edges())
		nick_dialog.visible = false
	)
	card.add_child(ok)


func _build_lan() -> void:
	lan_dialog = _dialog()
	var card := lan_dialog.get_child(1) as Panel
	var host := _button("Создать LAN", Vector2(20, 40), Vector2(170, 44), Color(0.16, 0.46, 0.82))
	host.pressed.connect(func(): lan_host_pressed.emit())
	card.add_child(host)
	lan_ip_edit = _edit("IP", Vector2(210, 40), Vector2(180, 44))
	lan_ip_edit.text = "127.0.0.1"
	card.add_child(lan_ip_edit)
	var join := _button("Войти по IP", Vector2(20, 110), Vector2(170, 44), Color(0.18, 0.40, 0.66))
	join.pressed.connect(func(): lan_join_pressed.emit(lan_ip_edit.text.strip_edges()))
	card.add_child(join)
	var close := _button("Закрыть", Vector2(210, 110), Vector2(140, 44), Color(0.18, 0.34, 0.56))
	close.pressed.connect(func(): lan_dialog.visible = false)
	card.add_child(close)


func _build_lobby() -> void:
	lobby_screen = Control.new()
	lobby_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lobby_screen.visible = false
	add_child(lobby_screen)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.10, 0.18, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lobby_screen.add_child(dim)
	var title := _label("Лобби", 26)
	title.position = Vector2(24, 8)
	title.size = Vector2(160, 32)
	lobby_screen.add_child(title)
	code_label = _label("", 32)
	code_label.position = Vector2(250, 6)
	code_label.size = Vector2(220, 40)
	lobby_screen.add_child(code_label)
	var copy := _button("Копировать", Vector2(480, 8), Vector2(150, 40), Color(0.16, 0.40, 0.66))
	copy.pressed.connect(_copy_code)
	lobby_screen.add_child(copy)
	var blue_title := _label("Синие", 18)
	blue_title.position = Vector2(24, 56)
	blue_title.size = Vector2(200, 24)
	blue_title.add_theme_color_override("font_color", Color(0.55, 0.78, 1.0))
	lobby_screen.add_child(blue_title)
	var red_title := _label("Красные", 18)
	red_title.position = Vector2(430, 56)
	red_title.size = Vector2(200, 24)
	red_title.add_theme_color_override("font_color", Color(1.0, 0.55, 0.52))
	lobby_screen.add_child(red_title)
	blue_slots = VBoxContainer.new()
	blue_slots.position = Vector2(24, 84)
	blue_slots.size = Vector2(380, 200)
	lobby_screen.add_child(blue_slots)
	red_slots = VBoxContainer.new()
	red_slots.position = Vector2(430, 84)
	red_slots.size = Vector2(390, 200)
	lobby_screen.add_child(red_slots)
	var team := _button("Сменить команду", Vector2(24, 300), Vector2(180, 40), Color(0.42, 0.24, 0.28))
	team.pressed.connect(func(): team_pressed.emit())
	lobby_screen.add_child(team)
	ready_button = _button("Готов", Vector2(214, 300), Vector2(120, 40), Color(0.16, 0.46, 0.70))
	ready_button.pressed.connect(func(): ready_pressed.emit())
	lobby_screen.add_child(ready_button)
	start_button = _button("Старт", Vector2(344, 300), Vector2(120, 40), Color(0.16, 0.50, 0.78))
	start_button.pressed.connect(func(): start_pressed.emit())
	lobby_screen.add_child(start_button)
	var leave := _button("Выйти", Vector2(474, 300), Vector2(120, 40), Color(0.18, 0.34, 0.56))
	leave.pressed.connect(func(): leave_pressed.emit())
	lobby_screen.add_child(leave)


func _fill_slots(column: VBoxContainer, state: Dictionary, team: int) -> void:
	for child in column.get_children():
		child.queue_free()
	var members: Array = []
	for player in state.get("players", []):
		if int(player.get("team", 0)) == team:
			members.append(player)
	var slots := int(state.get("team_size", 5))
	for i in slots:
		var row := Panel.new()
		row.custom_minimum_size = Vector2(370, 34)
		row.add_theme_stylebox_override("panel", UiKit.pill_style(Color(0.10, 0.24, 0.42, 0.92) if team == 0 else Color(0.36, 0.14, 0.16, 0.92)))
		var text := "Свободно"
		if i < members.size():
			var player: Dictionary = members[i]
			var crown := "Хост · " if bool(player.get("host", false)) else ""
			var ready := "  готов" if bool(player.get("ready", false)) else ""
			text = "%s%s%s   %d мс" % [crown, player.get("nick", ""), ready, int(player.get("ping", 0))]
			if is_host and int(player.get("id", 0)) != local_peer:
				var kick := _button("Кик", Vector2(292, 2), Vector2(70, 30), Color(0.46, 0.22, 0.24))
				var target := int(player.get("id", 0))
				kick.pressed.connect(func(): kick_pressed.emit(target))
				row.add_child(kick)
		elif bool(state.get("bots", true)):
			text = "Бот"
		var label := _label(text, 15)
		label.position = Vector2(12, 4)
		label.size = Vector2(270, 26)
		row.add_child(label)
		column.add_child(row)


func _emit_create() -> void:
	create_pressed.emit({
		"name": name_edit.text.strip_edges() if not name_edit.text.strip_edges().is_empty() else "Двор",
		"team_size": team_size,
		"private": private_room or not password_edit.text.strip_edges().is_empty(),
		"password": password_edit.text.strip_edges(),
		"bots": bots_fill,
		"difficulty": difficulty,
		"mode": "tdm",
		"map": "yard",
		"relay": false,
	})
	create_dialog.visible = false


func _on_code_box(index: int, value: String) -> void:
	var cleaned := value.to_upper()
	if cleaned.length() > 1:
		_paste_code(cleaned)
		return
	if code_boxes[index].text != cleaned:
		code_boxes[index].text = cleaned
	if cleaned.length() == 1 and index < 5:
		code_boxes[index + 1].grab_focus()


func _paste_code(value: String) -> void:
	var cleaned := ""
	for ch in value.to_upper():
		if ch.strip_edges() != "":
			cleaned += ch
	for i in code_boxes.size():
		code_boxes[i].text = cleaned.substr(i, 1) if i < cleaned.length() else ""


func _copy_code() -> void:
	DisplayServer.clipboard_set(code_label.text)
	if OS.get_name() == "Android":
		_share_android(code_label.text)


func _share_android(code: String) -> void:
	if not Engine.has_singleton("JavaClassWrapper"):
		return
	var wrapper = Engine.get_singleton("JavaClassWrapper")
	if wrapper == null:
		return
	var intent_class = wrapper.wrap("android.content.Intent")
	if intent_class == null:
		return
	# Clipboard already holds the code; Android share is best-effort.
	DisplayServer.clipboard_set(code)


func _on_lan() -> void:
	if OS.has_feature("web"):
		show_lan_hint()
		return
	lan_dialog.visible = true
	lan_pressed.emit()


func _hide_dialogs() -> void:
	for dialog in [create_dialog, code_dialog, nick_dialog, lan_dialog]:
		if dialog:
			dialog.visible = false


func _dialog() -> Control:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.06, 0.12, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var card := Panel.new()
	card.position = Vector2(150, 48)
	card.size = Vector2(544, 290)
	card.add_theme_stylebox_override("panel", UiKit.icy_button_style(Color(0.10, 0.22, 0.40, 0.96)))
	overlay.add_child(card)
	return overlay


func _label(text: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	UiKit.apply_label(label, size)
	return label


func _button(text: String, pos: Vector2, size: Vector2, fill: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = size
	UiKit.style_button(button, fill, 16)
	return button


func _edit(placeholder: String, pos: Vector2, size: Vector2) -> LineEdit:
	var edit := LineEdit.new()
	edit.placeholder_text = placeholder
	edit.position = pos
	edit.size = size
	edit.add_theme_font_size_override("font_size", 18)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.12, 0.22, 0.95)
	style.border_color = Color(0.86, 0.94, 1.0, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	edit.add_theme_stylebox_override("normal", style)
	edit.add_theme_stylebox_override("focus", style)
	edit.add_theme_color_override("font_color", Color(0.97, 0.99, 1.0))
	return edit
