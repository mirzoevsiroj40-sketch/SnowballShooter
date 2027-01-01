extends Control

const UiKit = preload("res://scripts/ui_kit.gd")
const Phase3Balance = preload("res://scripts/phase3_balance.gd")
const Phase3Rules = preload("res://scripts/phase3_rules.gd")
const MapCatalog = preload("res://scripts/map_catalog.gd")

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
var banner_back: Panel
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
	phase_label.visible = false
	add_child(phase_label)
	money_label = _label("", 16)
	money_label.visible = false
	add_child(money_label)
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.02, 0.05, 0.10, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.visible = false
	add_child(dim)
	banner_back = Panel.new()
	banner_back.name = "BannerBack"
	banner_back.position = Vector2(70, 118)
	banner_back.size = Vector2(704, 44)
	banner_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_back.add_theme_stylebox_override("panel", UiKit.icy_button_style(Color(0.06, 0.12, 0.22, 0.88)))
	banner_back.visible = false
	add_child(banner_back)
	banner = _label("", 18)
	banner.position = Vector2(78, 124)
	banner.size = Vector2(688, 32)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.visible = false
	add_child(banner)
	buy_button = null
	score_button = null
	chat_button = null
	_build_buy()
	_build_score()
	_build_chat()
	_build_vote()
	_build_end()
	_build_kick()
	_build_spectate()
	resized.connect(_layout_panels)
	visible = false
	call_deferred("_layout_panels")


func show_match(active: bool) -> void:
	visible = active
	if not active:
		hide_overlays()


func hide_overlays() -> void:
	for panel in [buy_panel, score_panel, chat_panel, vote_panel, end_panel, kick_panel]:
		if panel != null:
			panel.visible = false
	_sync_dim()


func _sync_dim() -> void:
	var dim := get_node_or_null("Dim") as ColorRect
	if dim == null:
		return
	var end_visible := end_panel != null and end_panel.visible
	dim.color = Color(0.02, 0.05, 0.10, 0.22 if end_visible else 0.78)
	dim.visible = (score_panel != null and score_panel.visible) or (vote_panel != null and vote_panel.visible) or (end_panel != null and end_panel.visible) or (kick_panel != null and kick_panel.visible)


func toggle_buy() -> void:
	buy_panel.visible = not buy_panel.visible
	if buy_panel.visible:
		score_panel.visible = false


func toggle_score() -> void:
	score_panel.visible = not score_panel.visible
	chat_log.visible = not score_panel.visible
	_sync_dim()
	_layout_panels()


func toggle_chat() -> void:
	chat_panel.visible = not chat_panel.visible
	chat_log.visible = not chat_panel.visible
	if chat_panel.visible and chat_edit != null:
		chat_edit.grab_focus()


func open_buy() -> void:
	buy_panel.visible = true


func set_phase(_text: String, money: int, banner_text: String) -> void:
	phase_label.visible = false
	money_label.text = "$%d" % money
	banner.text = banner_text
	banner.visible = not banner_text.is_empty()
	if banner_back != null:
		banner_back.visible = banner.visible
	if buy_panel != null:
		var money_header := buy_panel.get_node_or_null("Money") as Label
		if money_header != null:
			money_header.text = "$%d" % money


func refresh_buy(money: int, phase: String, owned: Dictionary, countdown: float = 0.0) -> void:
	if buy_panel == null:
		return
	var timer := buy_panel.get_node_or_null("Countdown") as Label
	if timer != null:
		timer.text = "Закупка %d" % int(ceil(countdown))
	for child in buy_panel.get_node("Grid").get_children():
		var item_id := String(child.get_meta("item", ""))
		var spec := Phase3Balance.item(item_id)
		var charges := int(owned.get(item_id, 0))
		var price := child.get_node_or_null("Price") as Label
		var mark := child.get_node_or_null("Mark") as Label
		var check := child.get_node_or_null("Check") as Control
		if check != null:
			check.visible = charges > 0
		if mark != null:
			mark.text = ("x%d" % charges) if charges > 1 else ""
		var unaffordable := money < int(spec.get("price", 0)) and charges <= 0
		if price != null:
			price.add_theme_color_override("font_color", Color(1.0, 0.35, 0.32) if unaffordable else Color(0.95, 0.98, 1.0))
		var blocked := not Phase3Rules.buy_error(item_id, money, phase, owned).is_empty()
		child.disabled = blocked
		child.modulate = Color(1, 1, 1, 0.55) if unaffordable else Color.WHITE


func refresh_score(rows: Array, local_peer: int, team: int, host: bool) -> void:
	local_id = local_peer
	local_team = team
	is_host = host
	var blue: VBoxContainer = score_panel.get_node("Blue")
	var red: VBoxContainer = score_panel.get_node("Red")
	_clear(blue)
	_clear(red)
	var blue_wins := 0
	var red_wins := 0
	for row in rows:
		if int(row.get("team", 0)) == 0:
			blue_wins = int(row.get("round_wins", blue_wins))
		else:
			red_wins = int(row.get("round_wins", red_wins))
	var dim := get_node_or_null("Dim") as ColorRect
	if dim != null:
		dim.visible = score_panel.visible or vote_panel.visible or end_panel.visible or kick_panel.visible
	blue.add_child(_team_header("СИНИЕ %d" % blue_wins, Color(0.14, 0.40, 0.86)))
	red.add_child(_team_header("КРАСНЫЕ %d" % red_wins, Color(0.82, 0.18, 0.22)))
	blue.add_child(_score_header())
	red.add_child(_score_header())
	for row in rows:
		var line := _score_row(row, local_peer, team, host)
		if int(row.get("team", 0)) == 0:
			blue.add_child(line)
		else:
			red.add_child(line)
	_layout_panels()


func _team_header(text: String, color: Color) -> Panel:
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(380, 26)
	panel.add_theme_stylebox_override("panel", UiKit.pill_style(color))
	var label := _label(text, 14)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	return panel


func _score_columns() -> Array:
	return [["Ник", 108], ["У", 28], ["С", 28], ["П", 28], ["$", 50], ["Пинг", 42], ["MVP", 40], ["", 30]]


func _score_header() -> HBoxContainer:
	var line := HBoxContainer.new()
	line.custom_minimum_size = Vector2(354, 20)
	line.add_theme_constant_override("separation", 0)
	for pair in _score_columns():
		var label := _label(String(pair[0]), 12)
		label.custom_minimum_size = Vector2(int(pair[1]), 20)
		line.add_child(label)
	return line


func _score_row(row: Dictionary, local_peer: int, _team: int, host: bool) -> Control:
	var line := HBoxContainer.new()
	line.custom_minimum_size = Vector2(354, 24)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_theme_constant_override("separation", 0)
	var mine := int(row.get("id", 0)) == local_peer
	var dead := not bool(row.get("alive", true))
	var color := Color(1.0, 0.92, 0.45) if mine else Color(0.95, 0.98, 1.0)
	if dead:
		color = Color(0.62, 0.66, 0.72)
	var values := [
		[String(row.get("nick", "")), 108],
		[str(int(row.get("kills", 0))), 28],
		[str(int(row.get("deaths", 0))), 28],
		[str(int(row.get("assists", 0))), 28],
		[str(int(row.get("money", 0))), 50],
		[str(int(row.get("ping", 0))), 42],
	]
	for pair in values:
		var label := _label(String(pair[0]), 13)
		label.custom_minimum_size = Vector2(int(pair[1]), 22)
		label.add_theme_color_override("font_color", color)
		line.add_child(label)
	var stars := HBoxContainer.new()
	stars.custom_minimum_size = Vector2(40, 22)
	stars.add_theme_constant_override("separation", 1)
	var mvp_count := int(row.get("mvp", 0))
	for _star_index in mini(mvp_count, 3):
		stars.add_child(_star_icon(color))
	line.add_child(stars)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(spacer)
	var kick_slot := Control.new()
	kick_slot.custom_minimum_size = Vector2(24, 22)
	kick_slot.clip_contents = true
	kick_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if host and int(row.get("id", 0)) != local_peer and not bool(row.get("bot", false)):
		var kick := _kick_button()
		var target := int(row.get("id", 0))
		var nick := String(row.get("nick", ""))
		kick.pressed.connect(func(): ask_kick(target, nick))
		kick_slot.add_child(kick)
	line.add_child(kick_slot)
	var row_box := Panel.new()
	row_box.custom_minimum_size = Vector2(354, 26)
	row_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_box.clip_contents = true
	var fill := Color(0.42, 0.34, 0.10, 0.55) if mine else Color(0.10, 0.18, 0.32, 0.42)
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(6)
	row_box.add_theme_stylebox_override("panel", style)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 4
	line.offset_right = -4
	row_box.add_child(line)
	return row_box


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


var own_vote := ""
var vote_counts := {}


func show_vote(cards: Array, seconds: int) -> void:
	vote_panel.visible = true
	_sync_dim()
	_layout_panels()
	var row: HBoxContainer = vote_panel.get_node("Cards")
	_clear(row)
	vote_panel.get_node("Timer").text = "Голосование: %d" % seconds
	var bar := vote_panel.get_node_or_null("Bar") as ColorRect
	if bar != null:
		bar.size.x = 788.0 * clampf(float(seconds) / 15.0, 0.0, 1.0)
	for card in cards:
		var map_id := String(card.id)
		var button := _button("", Vector2.ZERO, Vector2(156, 304))
		button.clip_contents = false
		var preview := TextureRect.new()
		preview.texture = _map_preview(map_id)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		preview.position = Vector2(6, 6)
		preview.size = Vector2(144, 196)
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if bool(card.get("repeat", false)):
			preview.modulate = Color(0.82, 0.90, 1.0)
		button.add_child(preview)
		var name_label := _label(String(card.label), 12)
		name_label.position = Vector2(8, 206)
		name_label.size = Vector2(140, 46)
		name_label.custom_minimum_size = Vector2(140, 46)
		_fit_map_name(name_label, String(card.label), 132.0)
		button.add_child(name_label)
		name_label.set_deferred("size", Vector2(140, 46))
		var count := _label("%d" % int(vote_counts.get(map_id, 0)), 18)
		count.position = Vector2(6, 256)
		count.size = Vector2(144, 32)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_child(count)
		if own_vote == String(card.get("key", map_id)):
			UiKit.style_button(button, Color(0.18, 0.52, 0.34), 14)
			button.modulate = Color.WHITE
		var count_key := String(card.get("key", map_id))
		count.text = "%d" % int(vote_counts.get(count_key, 0))
		button.pressed.connect(func():
			own_vote = String(card.get("key", map_id))
			map_vote_requested.emit(map_id)
		)
		row.add_child(button)


func show_end(title: String, detail: String) -> void:
	end_panel.visible = true
	_sync_dim()
	_layout_panels()
	end_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_panel.get_node("Title").text = title
	end_panel.get_node("Detail").text = detail
	var title_label := end_panel.get_node("Title") as Label
	if title.find("СИН") >= 0:
		title_label.add_theme_color_override("font_color", Color(0.55, 0.78, 1.0))
	elif title.find("КРАСН") >= 0:
		title_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.52))


func show_spectate(active: bool, nick: String) -> void:
	spectate_bar.visible = active
	if active:
		spectate_bar.get_node("Who").text = "Смотрим: %s" % nick
		_layout_panels()


func ask_kick(peer_id: int, nick: String) -> void:
	pending_kick = peer_id
	kick_panel.visible = true
	kick_panel.z_index = 4
	_sync_dim()
	kick_panel.get_node("Text").text = "Исключить игрока «%s»?" % nick


func _build_buy() -> void:
	buy_panel = _panel(Vector2(92, 48), Vector2(660, 318))
	buy_panel.name = "BuyPanel"
	var title := _label("Покупка", 20)
	title.position = Vector2(16, 8)
	title.size = Vector2(160, 26)
	buy_panel.add_child(title)
	var money_header := _label("$800", 18)
	money_header.name = "Money"
	money_header.position = Vector2(200, 8)
	money_header.size = Vector2(120, 26)
	buy_panel.add_child(money_header)
	var countdown := _label("Закупка 10", 16)
	countdown.name = "Countdown"
	countdown.position = Vector2(340, 8)
	countdown.size = Vector2(180, 26)
	buy_panel.add_child(countdown)
	var close := _button("Закрыть", Vector2(530, 6), Vector2(112, 30))
	close.size = Vector2(112, 30)
	close.pressed.connect(func(): buy_panel.visible = false)
	buy_panel.add_child(close)
	var grid := GridContainer.new()
	grid.name = "Grid"
	grid.columns = 3
	grid.position = Vector2(12, 48)
	grid.size = Vector2(636, 240)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	buy_panel.add_child(grid)
	for spec in Phase3Balance.ITEMS:
		var button := _button("", Vector2.ZERO, Vector2(204, 112))
		button.set_meta("item", String(spec.id))
		var icon := TextureRect.new()
		icon.name = "ItemIcon"
		icon.position = Vector2(8, 6)
		icon.size = Vector2(28, 28)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = load("res://assets/ui/icon_item_%s.svg" % String(spec.id)) as Texture2D
		button.add_child(icon)
		var check := _check_icon()
		check.name = "Check"
		check.position = Vector2(168, 8)
		check.visible = false
		button.add_child(check)
		var name_label := _label(String(spec.name), 14)
		name_label.position = Vector2(40, 8)
		name_label.size = Vector2(150, 20)
		button.add_child(name_label)
		var desc := _label(String(spec.desc), 12)
		desc.position = Vector2(8, 40)
		desc.size = Vector2(188, 32)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_child(desc)
		var price := _label("$%d" % int(spec.price), 16)
		price.name = "Price"
		price.position = Vector2(8, 80)
		price.size = Vector2(90, 22)
		button.add_child(price)
		var mark := _label("", 14)
		mark.name = "Mark"
		mark.position = Vector2(120, 80)
		mark.size = Vector2(70, 22)
		button.add_child(mark)
		var item_id := String(spec.id)
		button.pressed.connect(func(): buy_requested.emit(item_id))
		grid.add_child(button)
	buy_panel.visible = false
	add_child(buy_panel)


func _build_score() -> void:
	score_panel = _panel(Vector2(16, 86), Vector2(812, 292))
	score_panel.clip_contents = true
	score_panel.name = "ScorePanel"
	var blue := VBoxContainer.new()
	blue.name = "Blue"
	blue.position = Vector2(12, 8)
	blue.size = Vector2(390, 284)
	score_panel.add_child(blue)
	var red := VBoxContainer.new()
	red.name = "Red"
	red.position = Vector2(412, 8)
	red.size = Vector2(390, 284)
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
	chat_panel = _panel(Vector2(16, 108), Vector2(500, 156))
	chat_panel.name = "ChatPanel"
	var all_button := _button("Всем", Vector2(8, 8), Vector2(80, 32))
	all_button.pressed.connect(func(): channel = "all")
	chat_panel.add_child(all_button)
	var team_button := _button("Команда", Vector2(96, 8), Vector2(110, 32))
	team_button.pressed.connect(func(): channel = "team")
	chat_panel.add_child(team_button)
	chat_edit = LineEdit.new()
	chat_edit.position = Vector2(8, 48)
	chat_edit.size = Vector2(372, 36)
	chat_edit.max_length = Phase3Balance.CHAT_MAX_LEN
	chat_edit.placeholder_text = "Сообщение"
	chat_panel.add_child(chat_edit)
	var send := _button("Отпр.", Vector2(392, 48), Vector2(96, 36))
	send.pressed.connect(_send_chat)
	chat_panel.add_child(send)
	var quick := HBoxContainer.new()
	quick.position = Vector2(8, 96)
	quick.size = Vector2(484, 36)
	quick.add_theme_constant_override("separation", 4)
	chat_panel.add_child(quick)
	for phrase in Phase3Balance.QUICK_MESSAGES:
		var chip := _button(phrase, Vector2.ZERO, Vector2(92, 32))
		var text := String(phrase)
		chip.pressed.connect(func(): chat_requested.emit(channel, text))
		quick.add_child(chip)
	chat_panel.visible = false
	add_child(chat_panel)


func _build_vote() -> void:
	vote_panel = _panel(Vector2(8, 8), Vector2(828, 374))
	vote_panel.z_index = 2
	var bar := ColorRect.new()
	bar.name = "Bar"
	bar.color = Color(0.95, 0.82, 0.28)
	bar.position = Vector2(16, 42)
	bar.size = Vector2(788, 8)
	vote_panel.add_child(bar)
	vote_panel.name = "VotePanel"
	var timer := _label("Голосование", 20)
	timer.name = "Timer"
	timer.position = Vector2(16, 12)
	timer.size = Vector2(400, 28)
	vote_panel.add_child(timer)
	var cards := HBoxContainer.new()
	cards.name = "Cards"
	cards.position = Vector2(10, 52)
	cards.size = Vector2(808, 312)
	cards.add_theme_constant_override("separation", 6)
	vote_panel.add_child(cards)
	vote_panel.visible = false
	add_child(vote_panel)


func _build_end() -> void:
	end_panel = _panel(Vector2(0, 0), Vector2(844, 390))
	var end_style := UiKit.icy_button_style(Color(0.08, 0.16, 0.30, 0.04))
	end_style.shadow_size = 0
	end_style.shadow_color = Color(0, 0, 0, 0)
	end_panel.add_theme_stylebox_override("panel", end_style)
	end_panel.z_index = 3
	end_panel.name = "EndPanel"
	end_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := _label("", 26)
	title.name = "Title"
	title.position = Vector2(16, 4)
	title.size = Vector2(812, 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_panel.add_child(title)
	var detail := _label("", 16)
	detail.name = "Detail"
	detail.position = Vector2(16, 44)
	detail.size = Vector2(812, 36)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_panel.add_child(detail)
	var next := _button("Далее", Vector2(520, 338), Vector2(140, 40))
	next.pressed.connect(func():
		end_panel.visible = false
		show_vote(MapCatalog.vote_cards("yard"), 15)
	)
	end_panel.add_child(next)
	var menu := _button("В меню", Vector2(672, 338), Vector2(140, 40))
	menu.pressed.connect(func():
		var scene := get_tree().current_scene
		if scene != null and scene.has_method("return_to_menu"):
			scene.call("return_to_menu")
	)
	end_panel.add_child(menu)
	end_panel.visible = false
	add_child(end_panel)


func _build_kick() -> void:
	kick_panel = _panel(Vector2(222, 120), Vector2(400, 150))
	kick_panel.name = "KickPanel"
	var text := _label("", 18)
	text.name = "Text"
	text.position = Vector2(16, 16)
	text.size = Vector2(368, 52)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	kick_panel.add_child(text)
	var yes := _button("Исключить", Vector2(16, 84), Vector2(170, 44))
	UiKit.style_button(yes, Color(0.72, 0.16, 0.18), 16)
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
	spectate_bar = _panel(Vector2(297, 328), Vector2(250, 40))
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


func _kick_button() -> Button:
	var kick := Button.new()
	kick.name = "Kick"
	kick.text = ""
	kick.position = Vector2(2, 1)
	kick.size = Vector2(20, 20)
	kick.custom_minimum_size = Vector2(20, 20)
	kick.focus_mode = Control.FOCUS_NONE
	var kick_style := StyleBoxFlat.new()
	kick_style.bg_color = Color(0.62, 0.16, 0.18)
	kick_style.set_corner_radius_all(6)
	kick_style.content_margin_left = 0
	kick_style.content_margin_right = 0
	kick_style.content_margin_top = 0
	kick_style.content_margin_bottom = 0
	kick.add_theme_stylebox_override("normal", kick_style)
	kick.add_theme_stylebox_override("hover", kick_style)
	kick.add_theme_stylebox_override("pressed", kick_style)
	kick.add_theme_stylebox_override("focus", kick_style)
	kick.add_theme_stylebox_override("disabled", kick_style)
	var mark := Control.new()
	mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect(func():
		mark.draw_line(Vector2(6, 6), Vector2(14, 14), Color(1, 1, 1, 0.95), 1.8)
		mark.draw_line(Vector2(14, 6), Vector2(6, 14), Color(1, 1, 1, 0.95), 1.8)
	)
	mark.ready.connect(func(): mark.queue_redraw())
	kick.add_child(mark)
	return kick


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


func _fit_map_name(label: Label, text_value: String, width: float) -> void:
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.clip_text = false
	var face := UiKit.font()
	var chosen := 10
	var wrapped := text_value
	for font_size in [13, 12, 11, 10]:
		var candidate := _wrap_map_name(text_value, width, font_size, face)
		var fits := true
		if face != null:
			for line in candidate.split("\n"):
				if face.get_string_size(String(line), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
					fits = false
					break
		if fits:
			chosen = font_size
			wrapped = candidate
			break
		wrapped = candidate
	label.text = wrapped
	label.add_theme_font_size_override("font_size", chosen)


func _wrap_map_name(text_value: String, width: float, font_size: int, face: Font) -> String:
	if face == null:
		return text_value
	if face.get_string_size(text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= width:
		return text_value
	var words := text_value.split(" ")
	if words.size() < 2:
		return text_value
	var first := String(words[0])
	var rest := " ".join(words.slice(1))
	if face.get_string_size(first, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= width and face.get_string_size(rest, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= width:
		return first + "\n" + rest
	return text_value


func _map_preview(map_id: String) -> Texture2D:
	var path := "res://assets/maps/%s_preview.png" % map_id
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _check_icon() -> Control:
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(16, 16)
	mark.size = Vector2(16, 16)
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect(func():
		mark.draw_line(Vector2(2, 8), Vector2(6, 13), Color(0.55, 0.95, 0.62), 2.0)
		mark.draw_line(Vector2(6, 13), Vector2(14, 3), Color(0.55, 0.95, 0.62), 2.0)
	)
	mark.ready.connect(func(): mark.queue_redraw())
	return mark


func _star_icon(color: Color) -> Control:
	var star := Control.new()
	star.custom_minimum_size = Vector2(12, 12)
	star.size = Vector2(12, 12)
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star.draw.connect(func():
		var points := PackedVector2Array([
			Vector2(6, 0), Vector2(7.5, 4), Vector2(12, 4.2), Vector2(8.4, 7),
			Vector2(9.6, 12), Vector2(6, 9.2), Vector2(2.4, 12), Vector2(3.6, 7),
			Vector2(0, 4.2), Vector2(4.5, 4),
		])
		var ordered := PackedVector2Array()
		for index in 10:
			var angle := -PI * 0.5 + float(index) * PI / 5.0
			var radius := 6.0 if index % 2 == 0 else 2.5
			ordered.append(Vector2(6, 6) + Vector2(cos(angle), sin(angle)) * radius)
		star.draw_colored_polygon(ordered, color)
	)
	star.ready.connect(func(): star.queue_redraw())
	return star


func _layout_panels() -> void:
	var view := size
	if view.x < 32.0 or view.y < 32.0:
		view = get_viewport_rect().size
	if buy_panel != null:
		buy_panel.position = Vector2((view.x - buy_panel.size.x) * 0.5, maxf(36.0, (view.y - buy_panel.size.y) * 0.5))
	if score_panel != null:
		var score_w := minf(812.0, view.x - 24.0)
		var score_top := 84.0 if end_panel != null and end_panel.visible else 78.0
		var score_h := 246.0 if end_panel != null and end_panel.visible else minf(292.0, view.y - score_top - 12.0)
		score_panel.position = Vector2((view.x - score_w) * 0.5, score_top)
		score_panel.size = Vector2(score_w, score_h)
		var col_w := (score_w - 36.0) * 0.5
		var blue := score_panel.get_node_or_null("Blue") as Control
		var red := score_panel.get_node_or_null("Red") as Control
		if blue != null:
			blue.position = Vector2(12, 8)
			blue.size = Vector2(col_w, score_h - 16.0)
		if red != null:
			red.position = Vector2(24.0 + col_w, 8)
			red.size = Vector2(col_w, score_h - 16.0)
	if chat_panel != null:
		chat_panel.position = Vector2(16, 108)
	if vote_panel != null:
		vote_panel.position = Vector2((view.x - vote_panel.size.x) * 0.5, (view.y - vote_panel.size.y) * 0.5)
	if kick_panel != null:
		kick_panel.position = Vector2((view.x - kick_panel.size.x) * 0.5, (view.y - kick_panel.size.y) * 0.5)
	if spectate_bar != null:
		spectate_bar.position = Vector2((view.x - spectate_bar.size.x) * 0.5, view.y - 48.0)
	if banner_back != null:
		banner_back.position = Vector2((view.x - banner_back.size.x) * 0.5, 112.0)
	if banner != null:
		banner.position = Vector2((view.x - banner.size.x) * 0.5, 118.0)
	if end_panel != null:
		var next := end_panel.get_node_or_null("Далее") as Control
		var menu := end_panel.get_node_or_null("В меню") as Control
		# Buttons are unnamed; place the last two children that are buttons.
		var buttons: Array[Button] = []
		for child in end_panel.get_children():
			if child is Button:
				buttons.append(child)
		if buttons.size() >= 2:
			buttons[1].position = Vector2(view.x - 172.0, view.y - 52.0)
			buttons[0].position = Vector2(view.x - 324.0, view.y - 52.0)
		var title := end_panel.get_node_or_null("Title") as Control
		var detail := end_panel.get_node_or_null("Detail") as Control
		if title != null:
			title.size.x = view.x - 32.0
		if detail != null:
			detail.size.x = view.x - 32.0
		if next != null:
			next.position = Vector2(view.x - 324.0, view.y - 52.0)
		if menu != null:
			menu.position = Vector2(view.x - 172.0, view.y - 52.0)


func _clear(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()
