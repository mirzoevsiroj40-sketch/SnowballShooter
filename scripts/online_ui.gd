extends Control

const UiKit = preload("res://scripts/ui_kit.gd")
const NetProtocol = preload("res://scripts/net_protocol.gd")
const BotDifficulty = preload("res://scripts/bot_difficulty.gd")
const MapCatalog = preload("res://scripts/map_catalog.gd")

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
var mode_id := "tdm"
var map_id := "yard"
var size_buttons: Array[Button] = []
var diff_buttons: Array[Button] = []
var privacy_buttons: Array[Button] = []
var mode_button: Button
var rounds_mode_button: Button
var map_button: Button
var bots_button: Button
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
	status_label.position = Vector2(214, 16)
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
	room_list.visible = false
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
	_hide_dialogs()
	lobby_screen.visible = true
	code_label.text = String(state.get("code", ""))
	var lobby_map_id := MapCatalog.sanitize(String(state.get("map", "yard")))
	var lobby_preview := lobby_screen.get_node_or_null("LobbyMapPreview") as TextureRect
	if lobby_preview != null:
		lobby_preview.texture = load(MapCatalog.preview_path(lobby_map_id)) as Texture2D
	var lobby_map := lobby_screen.get_node_or_null("LobbyMapName") as Label
	if lobby_map != null:
		lobby_map.text = MapCatalog.label_for(lobby_map_id)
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
	if menu_root:
		menu_root.visible = false
	create_dialog.visible = true
	_refresh_create_choices()


func show_code() -> void:
	_hide_dialogs()
	if menu_root:
		menu_root.visible = false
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
	create_dialog = _dialog(Vector2(800, 378))
	var card := create_dialog.get_child(1) as Panel
	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 16)
	pad.add_theme_constant_override("margin_right", 16)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 14)
	card.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	pad.add_child(col)
	col.add_child(_label("Создать комнату", 22))
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	col.add_child(name_row)
	name_edit = _edit("Название", Vector2.ZERO, Vector2(280, 32))
	name_edit.text = "Двор"
	name_edit.custom_minimum_size = Vector2(180, 32)
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(name_edit)
	password_edit = _edit("Пароль", Vector2.ZERO, Vector2(280, 32))
	password_edit.custom_minimum_size = Vector2(180, 32)
	password_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(password_edit)
	col.add_child(_label("Режим", 14))
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	col.add_child(mode_row)
	mode_button = _choice("Команда на команду", Vector2.ZERO, Vector2(220, 34), Color(0.72, 0.22, 0.28))
	mode_button.custom_minimum_size = Vector2(160, 34)
	mode_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_button.pressed.connect(func():
		mode_id = "tdm"
		_refresh_create_choices()
	)
	mode_row.add_child(mode_button)
	var rounds_button := _choice("Раунды", Vector2.ZERO, Vector2(140, 34), Color(0.46, 0.28, 0.62))
	rounds_button.custom_minimum_size = Vector2(110, 34)
	rounds_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rounds_button.pressed.connect(func():
		mode_id = "rounds"
		_refresh_create_choices()
	)
	mode_row.add_child(rounds_button)
	rounds_mode_button = rounds_button
	map_button = _choice("Промышленный двор", Vector2.ZERO, Vector2(220, 34), Color(0.18, 0.40, 0.62))
	map_button.custom_minimum_size = Vector2(160, 34)
	map_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_button.pressed.connect(func():
		_cycle_map()
		_refresh_create_choices()
	)
	mode_row.add_child(map_button)
	var map_preview := TextureRect.new()
	map_preview.name = "CreateMapPreview"
	map_preview.custom_minimum_size = Vector2(72, 34)
	map_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	mode_row.add_child(map_preview)
	col.add_child(_label("Состав", 14))
	var size_row := HBoxContainer.new()
	size_row.add_theme_constant_override("separation", 8)
	col.add_child(size_row)
	for i in 5:
		var size_button := _choice("%dv%d" % [i + 1, i + 1], Vector2.ZERO, Vector2(80, 34), Color(0.18, 0.38, 0.60))
		size_button.custom_minimum_size = Vector2(64, 34)
		size_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var chosen := i + 1
		size_button.pressed.connect(func():
			team_size = chosen
			_refresh_create_choices()
		)
		size_row.add_child(size_button)
		size_buttons.append(size_button)
	col.add_child(_label("Сложность ботов", 14))
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 8)
	col.add_child(diff_row)
	bots_button = _choice("Боты: вкл", Vector2.ZERO, Vector2(110, 34), Color(0.16, 0.40, 0.62))
	bots_button.custom_minimum_size = Vector2(88, 34)
	bots_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bots_button.pressed.connect(func():
		bots_fill = not bots_fill
		bots_button.text = "Боты: вкл" if bots_fill else "Боты: выкл"
		_refresh_create_choices()
	)
	diff_row.add_child(bots_button)
	var diffs := ["easy", "normal", "hard", "expert"]
	for key_name in diffs:
		var diff := _choice(BotDifficulty.label(key_name), Vector2.ZERO, Vector2(110, 34), Color(0.20, 0.36, 0.58))
		diff.custom_minimum_size = Vector2(88, 34)
		diff.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key := String(key_name)
		diff.pressed.connect(func():
			difficulty = key
			_refresh_create_choices()
		)
		diff_row.add_child(diff)
		diff_buttons.append(diff)
	col.add_child(_label("Доступ", 14))
	var access_row := HBoxContainer.new()
	access_row.add_theme_constant_override("separation", 8)
	col.add_child(access_row)
	var open_button := _choice("Открытая", Vector2.ZERO, Vector2(140, 34), Color(0.18, 0.38, 0.60))
	open_button.custom_minimum_size = Vector2(120, 34)
	open_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_button.pressed.connect(func():
		private_room = false
		_refresh_create_choices()
	)
	var private_button := _choice("Закрытая", Vector2.ZERO, Vector2(140, 34), Color(0.28, 0.32, 0.48))
	private_button.custom_minimum_size = Vector2(120, 34)
	private_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	private_button.pressed.connect(func():
		private_room = true
		_refresh_create_choices()
	)
	access_row.add_child(open_button)
	access_row.add_child(private_button)
	privacy_buttons = [open_button, private_button]
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	access_row.add_child(spacer)
	var confirm := _button("Создать", Vector2.ZERO, Vector2(140, 34), Color(0.16, 0.46, 0.82))
	confirm.custom_minimum_size = Vector2(130, 34)
	confirm.pressed.connect(_emit_create)
	access_row.add_child(confirm)
	var close := _button("Закрыть", Vector2.ZERO, Vector2(140, 34), Color(0.18, 0.34, 0.56))
	close.custom_minimum_size = Vector2(130, 34)
	close.pressed.connect(_close_create)
	access_row.add_child(close)
	_refresh_create_choices()


func _build_code() -> void:
	code_dialog = _dialog(Vector2(680, 248))
	var card := code_dialog.get_child(1) as Panel
	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 20)
	pad.add_theme_constant_override("margin_right", 20)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 16)
	card.add_child(pad)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	pad.add_child(col)
	col.add_child(_label("Вход по коду", 22))
	var box_row := HBoxContainer.new()
	box_row.alignment = BoxContainer.ALIGNMENT_CENTER
	box_row.add_theme_constant_override("separation", 12)
	col.add_child(box_row)
	for i in 6:
		var box := _edit("", Vector2.ZERO, Vector2(52, 56))
		box.custom_minimum_size = Vector2(52, 56)
		box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.max_length = 1
		box.alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_theme_font_size_override("font_size", 28)
		box.add_theme_constant_override("minimum_character_width", 1)
		var face := UiKit.font()
		if face != null:
			box.add_theme_font_override("font", face)
		var index := i
		box.text_changed.connect(func(value: String): _on_code_box(index, value))
		box_row.add_child(box)
		code_boxes.append(box)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 16)
	col.add_child(actions)
	var join := _button("Войти", Vector2.ZERO, Vector2(150, 42), Color(0.16, 0.46, 0.82))
	join.custom_minimum_size = Vector2(150, 42)
	join.pressed.connect(func(): code_join_pressed.emit(current_code()))
	actions.add_child(join)
	var host := _button("Создать игру", Vector2.ZERO, Vector2(170, 42), Color(0.18, 0.40, 0.66))
	host.custom_minimum_size = Vector2(170, 42)
	host.pressed.connect(func(): code_create_pressed.emit())
	actions.add_child(host)
	var close := _button("Закрыть", Vector2.ZERO, Vector2(140, 42), Color(0.18, 0.34, 0.56))
	close.custom_minimum_size = Vector2(140, 42)
	close.pressed.connect(_close_code)
	actions.add_child(close)


func _build_nick() -> void:
	nick_dialog = _dialog(Vector2(544, 290))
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
	lan_dialog = _dialog(Vector2(544, 290))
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
	var lobby_preview := TextureRect.new()
	lobby_preview.name = "LobbyMapPreview"
	lobby_preview.position = Vector2(640, 6)
	lobby_preview.size = Vector2(88, 42)
	lobby_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lobby_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	lobby_screen.add_child(lobby_preview)
	var lobby_map := _label("", 14)
	lobby_map.name = "LobbyMapName"
	lobby_map.position = Vector2(732, 10)
	lobby_map.size = Vector2(100, 36)
	lobby_map.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lobby_screen.add_child(lobby_map)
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
	blue_slots.size = Vector2(388, 206)
	blue_slots.add_theme_constant_override("separation", 4)
	lobby_screen.add_child(blue_slots)
	red_slots = VBoxContainer.new()
	red_slots.position = Vector2(432, 84)
	red_slots.size = Vector2(388, 206)
	red_slots.add_theme_constant_override("separation", 4)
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
		row.custom_minimum_size = Vector2(388, 38)
		row.clip_contents = true
		row.add_theme_stylebox_override("panel", UiKit.pill_style(Color(0.10, 0.24, 0.42, 0.92) if team == 0 else Color(0.36, 0.14, 0.16, 0.92)))
		var line := HBoxContainer.new()
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		line.offset_left = 10
		line.offset_right = -6
		line.offset_top = 3
		line.offset_bottom = -3
		line.add_theme_constant_override("separation", 6)
		row.add_child(line)
		if i < members.size():
			var player: Dictionary = members[i]
			if bool(player.get("host", false)):
				line.add_child(_icon_rect("crown"))
			var label := _label(String(player.get("nick", "")), 15)
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			line.add_child(label)
			if bool(player.get("ready", false)):
				line.add_child(_icon_rect("check"))
			var ping := _label("%d мс" % int(player.get("ping", 0)), 13)
			ping.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			line.add_child(ping)
			if is_host and int(player.get("id", 0)) != local_peer:
				var kick := _compact_button("Кик", Vector2(58, 32), Color(0.46, 0.22, 0.24))
				kick.size_flags_vertical = Control.SIZE_EXPAND_FILL
				var target := int(player.get("id", 0))
				kick.pressed.connect(func(): kick_pressed.emit(target))
				line.add_child(kick)
		else:
			var empty := _label("Бот" if bool(state.get("bots", true)) else "Свободно", 15)
			empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			line.add_child(empty)
		column.add_child(row)


func _emit_create() -> void:
	create_pressed.emit({
		"name": name_edit.text.strip_edges() if not name_edit.text.strip_edges().is_empty() else "Двор",
		"team_size": team_size,
		"private": private_room or not password_edit.text.strip_edges().is_empty(),
		"password": password_edit.text.strip_edges(),
		"bots": bots_fill,
		"difficulty": difficulty,
		"mode": mode_id,
		"wins": 7,
		"map": map_id,
		"relay": false,
	})
	_close_create()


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


func _dialog(card_size: Vector2 = Vector2(544, 290)) -> Control:
	var overlay := Control.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	add_child(overlay)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.05, 0.10, 1.0)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(shade)
	var card := Panel.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -card_size.x * 0.5
	card.offset_top = -card_size.y * 0.5
	card.offset_right = card_size.x * 0.5
	card.offset_bottom = card_size.y * 0.5
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", UiKit.icy_button_style(Color(0.10, 0.22, 0.40, 1.0)))
	overlay.add_child(card)
	return overlay


func _close_create() -> void:
	create_dialog.visible = false
	if lobby_screen == null or not lobby_screen.visible:
		menu_root.visible = true


func _close_code() -> void:
	code_dialog.visible = false
	if lobby_screen == null or not lobby_screen.visible:
		menu_root.visible = true


func _compact_button(text: String, size: Vector2, fill: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = size
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := UiKit.icy_button_style(fill, false)
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	style.set_corner_radius_all(12)
	style.shadow_size = 0
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_stylebox_override("focus", style)
	button.add_theme_font_size_override("font_size", 14)
	var face := UiKit.font()
	if face != null:
		button.add_theme_font_override("font", face)
	button.add_theme_color_override("font_color", Color(0.98, 0.995, 1.0))
	return button


func _choice(text: String, pos: Vector2, size: Vector2, fill: Color) -> Button:
	var button := _button(text, pos, size, fill)
	button.set_meta("choice_fill", fill)
	return button


func _cycle_map() -> void:
	var maps: Array = MapCatalog.all_maps()
	var index := 0
	for i in maps.size():
		if String(maps[i].id) == map_id:
			index = i
			break
	map_id = String(maps[(index + 1) % maps.size()].id)


func _refresh_create_choices() -> void:
	if mode_button:
		UiKit.style_choice(mode_button, Color(0.72, 0.22, 0.28), mode_id == "tdm", 16)
		if rounds_mode_button != null:
			UiKit.style_choice(rounds_mode_button, Color(0.46, 0.28, 0.62), mode_id == "rounds", 16)
	if map_button:
		map_button.text = MapCatalog.label_for(map_id)
		UiKit.style_choice(map_button, Color(0.18, 0.40, 0.62), true, 14)
		var preview := create_dialog.find_child("CreateMapPreview", true, false) as TextureRect
		if preview != null:
			preview.texture = load(MapCatalog.preview_path(map_id)) as Texture2D
	for i in size_buttons.size():
		UiKit.style_choice(size_buttons[i], Color(0.18, 0.38, 0.60), team_size == i + 1, 16)
	if bots_button:
		UiKit.style_choice(bots_button, Color(0.16, 0.40, 0.62), bots_fill, 15)
	var diffs := ["easy", "normal", "hard", "expert"]
	for i in diff_buttons.size():
		UiKit.style_choice(diff_buttons[i], Color(0.20, 0.36, 0.58), difficulty == diffs[i], 15)
	if privacy_buttons.size() == 2:
		UiKit.style_choice(privacy_buttons[0], Color(0.18, 0.38, 0.60), not private_room, 16)
		UiKit.style_choice(privacy_buttons[1], Color(0.28, 0.32, 0.48), private_room, 16)


func _icon_rect(kind: String) -> TextureRect:
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(22, 22)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = _icon_texture(kind)
	return icon


func _icon_texture(kind: String) -> Texture2D:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	if kind == "crown":
		for x in range(4, 28):
			for y in range(18, 26):
				image.set_pixel(x, y, Color(1.0, 0.84, 0.28))
		for point in [Vector2i(6, 16), Vector2i(16, 8), Vector2i(26, 16)]:
			for dx in range(-3, 4):
				for dy in range(-3, 4):
					if dx * dx + dy * dy <= 9:
						image.set_pixel(clampi(point.x + dx, 0, 31), clampi(point.y + dy, 0, 31), Color(1.0, 0.84, 0.28))
	else:
		for i in range(8):
			image.set_pixel(6 + i, 16 + i, Color(0.35, 0.90, 0.42))
			image.set_pixel(6 + i, 17 + i, Color(0.35, 0.90, 0.42))
		for i in range(14):
			image.set_pixel(14 + i, 24 - i, Color(0.35, 0.90, 0.42))
			image.set_pixel(14 + i, 25 - i, Color(0.35, 0.90, 0.42))
	return ImageTexture.create_from_image(image)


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
