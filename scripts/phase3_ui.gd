extends Control

const UiKit = preload("res://scripts/ui_kit.gd")
const Phase3Balance = preload("res://scripts/phase3_balance.gd")
const Phase3Rules = preload("res://scripts/phase3_rules.gd")

signal buy_requested(item_id: String)
signal chat_requested(channel: String, text: String)
signal map_vote_requested(map_id: String)
signal kick_requested(peer_id: int)
signal vote_kick_requested(peer_id: int)
signal spectate_step(direction: int)
signal use_requested(item_id: String)

var buy_panel: Control
var score_panel: Control
var chat_panel: Control
var chat_log: VBoxContainer
var chat_edit: LineEdit
var vote_panel: Control
var end_panel: Control
var kick_panel: Control
var spectate_bar: Control
var banner: Label
var buy_button: Button
var score_button: Button
var chat_button: Button
var money_label: Label
var phase_label: Label
var channel := "all"
var filter_on := true
var local_team := 0
var local_id := 0
var is_host := false
var pending_kick := 0
var chat_lines: Array = []


func build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	phase_label = _label("", 18)
	phase_label.position = Vector2(250, 8)
	phase_label.size = Vector2(340, 24)
	phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(phase_label)
	money_label = _label("", 16)
	money_label.position = Vector2(680, 8)
	money_label.size = Vector2(160, 22)
	add_child(money_label)
	banner = _label("", 26)
	banner.position = Vector2(80, 128)
	banner.size = Vector2(684, 36)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.visible = false
	add_child(banner)
	buy_button = _button("КУПИТЬ", Vector2(16, 344), Vector2(110, 40))
	buy_button.pressed.connect(toggle_buy)
	add_child(buy_button)
	score_button = _button("СЧЁТ", Vector2(132, 344), Vector2(100, 40))
	score_button.pressed.connect(toggle_score)
	add_child(score_button)
	chat_button = _button("ЧАТ", Vector2(238, 344), Vector2(90, 40))
	chat_button.pressed.connect(toggle_chat)
	add_child(chat_button)
	_build_buy()
	_build_score()
	_build_chat()
	_build_vote()
	_build_end()
	_build_kick()
	_build_spectate()
	visible = false


func show_match(active: bool) -> void:
	visible = active
	if not active:
		hide_overlays()


func hide_overlays() -> void:
	for panel in [buy_panel, score_panel, chat_panel, vote_panel, end_panel, kick_panel]:
		if panel != null:
			panel.visible = false


func toggle_buy() -> void:
	buy_panel.visible = not buy_panel.visible
	if buy_panel.visible:
		score_panel.visible = false


func toggle_score() -> void:
	score_panel.visible = not score_panel.visible
	chat_log.visible = not score_panel.visible


func toggle_chat() -> void:
	chat_panel.visible = not chat_panel.visible
	chat_log.visible = not chat_panel.visible
	if chat_panel.visible and chat_edit != null:
		chat_edit.grab_focus()


func open_buy() -> void:
	buy_panel.visible = true


func set_phase(text: String, money: int, banner_text: String) -> void:
	phase_label.text = text
	money_label.text = "$%d" % money
	banner.text = banner_text
	banner.visible = not banner_text.is_empty()


func refresh_buy(money: int, phase: String, owned: Dictionary) -> void:
	if buy_panel == null:
		return
	for child in buy_panel.get_node("Grid").get_children():
		var item_id := String(child.get_meta("item", ""))
		var spec := Phase3Balance.item(item_id)
		var blocked := not Phase3Rules.buy_error(item_id, money, phase, owned).is_empty()
		child.disabled = blocked
		child.modulate = Color(1, 1, 1, 0.45) if blocked else Color.WHITE
		child.tooltip_text = "%s %d" % [String(spec.get("name", "")), int(spec.get("price", 0))]


func refresh_score(rows: Array, local_peer: int, team: int, host: bool) -> void:
	local_id = local_peer
	local_team = team
	is_host = host
	var blue: VBoxContainer = score_panel.get_node("Blue")
	var red: VBoxContainer = score_panel.get_node("Red")
	_clear(blue)
	_clear(red)
	blue.add_child(_label("Ник  У С П  $  Пинг  MVP", 12))
	red.add_child(_label("Ник  У С П  Пинг  MVP", 12))
	for row in rows:
		var line := HBoxContainer.new()
		line.custom_minimum_size = Vector2(380, 28)
		var mine := int(row.get("id", 0)) == local_peer
		var money_text := ""
		if int(row.get("team", 0)) == team:
			money_text = "  %d" % int(row.get("money", 0))
		var text := "%s  %d %d %d%s  %d  %d" % [
			String(row.get("nick", "")),
			int(row.get("kills", 0)),
			int(row.get("deaths", 0)),
			int(row.get("assists", 0)),
			money_text,
			int(row.get("ping", 0)),
			int(row.get("mvp", 0)),
		]
		var label := _label(text, 14)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if mine:
			label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
		line.add_child(label)
		if host and int(row.get("id", 0)) != local_peer and not bool(row.get("bot", false)):
			var kick := _button("Кик", Vector2.ZERO, Vector2(52, 26))
			var target := int(row.get("id", 0))
			kick.pressed.connect(func(): ask_kick(target, String(row.get("nick", ""))))
			line.add_child(kick)
		elif int(row.get("team", 0)) == team and int(row.get("id", 0)) != local_peer and not bool(row.get("bot", false)):
			var vote := _button("Голос", Vector2.ZERO, Vector2(64, 26))
			var voted := int(row.get("id", 0))
			vote.pressed.connect(func(): vote_kick_requested.emit(voted))
			line.add_child(vote)
		if int(row.get("team", 0)) == 0:
			blue.add_child(line)
		else:
			red.add_child(line)


func push_chat(nick: String, text: String, channel_name: String) -> void:
	chat_lines.append({"nick": nick, "text": text, "channel": channel_name, "age": 0.0})
	while chat_lines.size() > 6:
		chat_lines.pop_front()
	_redraw_chat()


func tick_chat(delta: float) -> void:
	var changed := false
	for line in chat_lines:
		line.age = float(line.age) + delta
		if float(line.age) > 8.0:
			changed = true
	if changed:
		var kept: Array = []
		for line in chat_lines:
			if float(line.age) <= 8.0:
				kept.append(line)
		chat_lines = kept
		_redraw_chat()


func show_vote(cards: Array, seconds: int) -> void:
	vote_panel.visible = true
	var row: HBoxContainer = vote_panel.get_node("Cards")
	_clear(row)
	vote_panel.get_node("Timer").text = "Голосование: %d" % seconds
	for card in cards:
		var button := _button(String(card.label), Vector2.ZERO, Vector2(180, 72))
		var map_id := String(card.id)
		button.pressed.connect(func(): map_vote_requested.emit(map_id))
		row.add_child(button)


func show_end(title: String, detail: String) -> void:
	end_panel.visible = true
	end_panel.get_node("Title").text = title
	end_panel.get_node("Detail").text = detail


func show_spectate(active: bool, nick: String) -> void:
	spectate_bar.visible = active
	if active:
		spectate_bar.get_node("Who").text = "Смотрим: %s" % nick


func ask_kick(peer_id: int, nick: String) -> void:
	pending_kick = peer_id
	kick_panel.visible = true
	kick_panel.get_node("Text").text = "Исключить %s?" % nick


func _build_buy() -> void:
	buy_panel = _panel(Vector2(150, 36), Vector2(544, 250))
	buy_panel.name = "BuyPanel"
	var title := _label("Покупка", 20)
	title.position = Vector2(16, 8)
	title.size = Vector2(200, 26)
	buy_panel.add_child(title)
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = 3
	grid.position = Vector2(16, 40)
	grid.size = Vector2(512, 196)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	buy_panel.add_child(grid)
	for spec in Phase3Balance.ITEMS:
		var button := _button("%s\n%d" % [String(spec.name), int(spec.price)], Vector2.ZERO, Vector2(160, 88))
		button.set_meta("item", String(spec.id))
		var item_id := String(spec.id)
		button.pressed.connect(func(): buy_requested.emit(item_id))
		grid.add_child(button)
	buy_panel.visible = false
	add_child(buy_panel)


func _build_score() -> void:
	score_panel = _panel(Vector2(16, 48), Vector2(812, 200))
	score_panel.clip_contents = true
	score_panel.name = "ScorePanel"
	var blue := VBoxContainer.new()
	blue.name = "Blue"
	blue.position = Vector2(12, 12)
	blue.size = Vector2(390, 230)
	score_panel.add_child(blue)
	var red := VBoxContainer.new()
	red.name = "Red"
	red.position = Vector2(412, 12)
	red.size = Vector2(390, 230)
	score_panel.add_child(red)
	score_panel.visible = false
	add_child(score_panel)


func _build_chat() -> void:
	chat_log = VBoxContainer.new()
	chat_log.name = "ChatLog"
	chat_log.position = Vector2(12, 300)
	chat_log.size = Vector2(270, 40)
	chat_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(chat_log)
	chat_panel = _panel(Vector2(12, 160), Vector2(420, 170))
	chat_panel.name = "ChatPanel"
	var all_button := _button("Всем", Vector2(8, 8), Vector2(80, 32))
	all_button.pressed.connect(func(): channel = "all")
	chat_panel.add_child(all_button)
	var team_button := _button("Команда", Vector2(96, 8), Vector2(110, 32))
	team_button.pressed.connect(func(): channel = "team")
	chat_panel.add_child(team_button)
	chat_edit = LineEdit.new()
	chat_edit.position = Vector2(8, 48)
	chat_edit.size = Vector2(300, 36)
	chat_edit.max_length = Phase3Balance.CHAT_MAX_LEN
	chat_edit.placeholder_text = "Сообщение"
	chat_panel.add_child(chat_edit)
	var send := _button("Отпр.", Vector2(316, 48), Vector2(92, 36))
	send.pressed.connect(_send_chat)
	chat_panel.add_child(send)
	var quick := HBoxContainer.new()
	quick.position = Vector2(8, 96)
	quick.size = Vector2(400, 36)
	quick.add_theme_constant_override("separation", 4)
	chat_panel.add_child(quick)
	for phrase in Phase3Balance.QUICK_MESSAGES:
		var chip := _button(phrase, Vector2.ZERO, Vector2(76, 32))
		var text := String(phrase)
		chip.pressed.connect(func(): chat_requested.emit(channel, text))
		quick.add_child(chip)
	chat_panel.visible = false
	add_child(chat_panel)


func _build_vote() -> void:
	vote_panel = _panel(Vector2(122, 78), Vector2(600, 200))
	vote_panel.name = "VotePanel"
	var timer := _label("Голосование", 20)
	timer.name = "Timer"
	timer.position = Vector2(16, 12)
	timer.size = Vector2(400, 28)
	vote_panel.add_child(timer)
	var cards := HBoxContainer.new()
	cards.name = "Cards"
	cards.position = Vector2(16, 56)
	cards.size = Vector2(568, 140)
	cards.add_theme_constant_override("separation", 12)
	vote_panel.add_child(cards)
	vote_panel.visible = false
	add_child(vote_panel)


func _build_end() -> void:
	end_panel = _panel(Vector2(172, 78), Vector2(500, 200))
	end_panel.name = "EndPanel"
	var title := _label("", 24)
	title.name = "Title"
	title.position = Vector2(16, 16)
	title.size = Vector2(468, 36)
	end_panel.add_child(title)
	var detail := _label("", 16)
	detail.name = "Detail"
	detail.position = Vector2(16, 64)
	detail.size = Vector2(468, 130)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_panel.add_child(detail)
	end_panel.visible = false
	add_child(end_panel)


func _build_kick() -> void:
	kick_panel = _panel(Vector2(222, 110), Vector2(400, 150))
	kick_panel.name = "KickPanel"
	var text := _label("", 18)
	text.name = "Text"
	text.position = Vector2(16, 16)
	text.size = Vector2(368, 40)
	kick_panel.add_child(text)
	var yes := _button("Исключить", Vector2(16, 84), Vector2(170, 44))
	yes.pressed.connect(func():
		kick_requested.emit(pending_kick)
		kick_panel.visible = false
	)
	kick_panel.add_child(yes)
	var no := _button("Отмена", Vector2(210, 84), Vector2(170, 44))
	no.pressed.connect(func(): kick_panel.visible = false)
	kick_panel.add_child(no)
	kick_panel.visible = false
	add_child(kick_panel)


func _build_spectate() -> void:
	spectate_bar = _panel(Vector2(300, 292), Vector2(250, 40))
	spectate_bar.name = "SpectateBar"
	var prev := _button("<", Vector2(4, 2), Vector2(40, 36))
	prev.pressed.connect(func(): spectate_step.emit(-1))
	spectate_bar.add_child(prev)
	var who := _label("", 16)
	who.name = "Who"
	who.position = Vector2(48, 6)
	who.size = Vector2(154, 28)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spectate_bar.add_child(who)
	var next := _button(">", Vector2(206, 2), Vector2(40, 36))
	next.pressed.connect(func(): spectate_step.emit(1))
	spectate_bar.add_child(next)
	spectate_bar.visible = false
	add_child(spectate_bar)


func _send_chat() -> void:
	if chat_edit == null:
		return
	var text := Phase3Rules.clean_chat(chat_edit.text, filter_on)
	chat_edit.text = ""
	if not text.is_empty():
		chat_requested.emit(channel, text)


func _redraw_chat() -> void:
	_clear(chat_log)
	for line in chat_lines:
		var prefix := "[К] " if String(line.channel) == "team" else ""
		var label := _label("%s%s: %s" % [prefix, String(line.nick), String(line.text)], 14)
		label.modulate.a = clampf(1.0 - float(line.age) / 8.0, 0.25, 1.0)
		chat_log.add_child(label)


func _panel(pos: Vector2, size_value: Vector2) -> Panel:
	var panel := Panel.new()
	panel.position = pos
	panel.size = size_value
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", UiKit.icy_button_style(Color(0.08, 0.16, 0.30, 0.94)))
	return panel


func _button(text_value: String, pos: Vector2, size_value: Vector2) -> Button:
	var button := Button.new()
	button.text = text_value
	button.position = pos
	button.size = size_value
	button.custom_minimum_size = size_value
	UiKit.style_button(button, Color(0.16, 0.40, 0.66), 14)
	return button


func _label(text_value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	var face := UiKit.font()
	if face != null:
		label.add_theme_font_override("font", face)
	label.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	return label


func _clear(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()
