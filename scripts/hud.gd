extends CanvasLayer

signal throw_requested
signal quick_run_toggled(enabled: bool)
signal mode_selected(mode_name: String)
signal restart_requested
signal menu_requested

const UiKit = preload("res://scripts/ui_kit.gd")
const Phase3UiScript = preload("res://scripts/phase3_ui.gd")
const Phase3Rules = preload("res://scripts/phase3_rules.gd")
const MapCatalog = preload("res://scripts/map_catalog.gd")
const MatchRules = preload("res://scripts/match_rules.gd")
const GameSettingsScript = preload("res://scripts/game_settings.gd")
const BotDifficulty = preload("res://scripts/bot_difficulty.gd")
const FONT_PATH := "res://assets/fonts/Nunito-ExtraBold.ttf"
const SKULL_PATH := "res://assets/ui/skull.svg"
const SNOWBALL_ICON := "res://assets/ui/icon_snowball.svg"
const RUN_ICON := "res://assets/ui/icon_run.svg"
const MENU_ICON := "res://assets/ui/icon_menu.svg"
const BUY_ICON := "res://assets/ui/icon_buy.svg"
const SCORE_ICON := "res://assets/ui/icon_score.svg"
const CHAT_ICON := "res://assets/ui/icon_chat.svg"
const HIT_SHADER := preload("res://assets/ui/hit_text.gdshader")
const COOLDOWN_SHADER := preload("res://assets/ui/cooldown_fill.gdshader")
const SETTINGS_PATH := "user://snowball_shooter_settings.cfg"

var move_vector := Vector2.ZERO
var status_label: Label
var objective_label: Label
var score_label: Label
var wave_label: Label
var tdm_score_label: Label
var tdm_blue_label: Label
var tdm_timer_label: Label
var tdm_red_label: Label
var tdm_panel: Control
var kill_label: Label
var fps_counter: Label
var _fps_refresh := 0.0
var kill_icon: TextureRect
var kill_row: Control
var active_touch := -1
var joystick_radius := 68.0
var joystick_center := Vector2.ZERO
var joystick_home := Vector2.ZERO
var joystick_base: Panel
var joystick_knob: Panel
var crosshair_root: Control
var reticle_ring: Panel
var reticle_dot: Panel
var hit_marker: Control
var bracket_nodes: Array[ColorRect] = []
var camera_sensitivity_multiplier := 1.5
var god_mode := false
var god_button: Button
var god_badge: Label
var sensitivity_slider: HSlider
var sensitivity_value_label: Label
var sound_slider: HSlider
var sound_value_label: Label
var quick_run_button: Button
var throw_button: Button
var throw_cooldown_overlay: ColorRect
var ui_action_buttons: Array[Control] = []
var settings_panel: Panel
var menu_panel: Control
var end_panel: Control
var end_card: Panel
var end_title: Label
var end_detail: Label
var banner_label: Label
var banner_root: Control
var banner_tween: Tween
var flash_rect: ColorRect
var hud_font: Font
var root_control: Control
var safe_margin: MarginContainer
var match_hud_visible := false
var aim_locked := false
var throw_cooldown_ratio := 0.0
var offscreen_dots: Array[ColorRect] = []
var mode_name := "menu"
var hit_marker_timer := 0.0
var hint_label: Label
var menu_button: Button
var game_settings: RefCounted
var settings_screen: Control
var setup_screen: Control
var online_screen: Control
var custom_screen: Control
var editor_screen: Control
var graphics_tab: Control
var setup_mode := "tdm"
var setup_team_size := 4
var setup_difficulty := "normal"
var setup_kill_limit := 25
var setup_duration := 300.0
var setup_map := "yard"
var editor_target := "throw"
var editor_dragging := ""
var editor_panel: Panel
var editor_size_label: Label
var editor_opacity_label: Label
var editor_size_slider: HSlider
var editor_opacity_slider: HSlider
var editor_hint: Label
var editor_outline: Panel
var editor_chrome: Array[Control] = []
var settings_tab_buttons: Array[Button] = []
var settings_tab_ids: Array[String] = []
var active_settings_tab := "graphics"
var god_badge_panel: Panel
var online_status: Label
var online_rooms: Label
var online_code_label: Label
var lobby_list: Label
var ping_label: Label
var net_session: Node
var online_match := false
var online_lobby_controls: Array[Control] = []
var online_room_box: VBoxContainer
var online_name_edit: LineEdit
var online_password_edit: LineEdit
var online_code_edit: LineEdit
var online_ip_edit: LineEdit
var online_team_size := 4
var online_private := false
var online_create_panel: Control
var online_code_panel: Control
var online_lan_panel: Control
var lan_session: Node


func _ready() -> void:
	add_to_group("hud")
	hud_font = load(FONT_PATH) as Font

	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_control)

	safe_margin = MarginContainer.new()
	safe_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(safe_margin)

	status_label = _make_label("SNOWBALL SHOOTER", 20)
	status_label.position = Vector2(16, 12)
	status_label.size = Vector2(250, 26)
	status_label.clip_text = true
	root_control.add_child(status_label)

	objective_label = _make_label("", 16)
	objective_label.position = Vector2(16, 38)
	objective_label.size = Vector2(250, 22)
	objective_label.clip_text = true
	root_control.add_child(objective_label)

	score_label = _make_label("Очки: 0", 18)
	score_label.position = Vector2(16, 60)
	score_label.size = Vector2(200, 24)
	root_control.add_child(score_label)

	wave_label = null
	_create_tdm_scoreboard(root_control)
	_create_kill_row(root_control)
	_create_joystick(root_control)
	_create_crosshair(root_control)
	game_settings = GameSettingsScript.new()
	_load_settings()
	_create_settings_ui(root_control)
	_create_banner(root_control)
	phase3_ui = Phase3UiScript.new()
	phase3_ui.name = "Phase3Ui"
	root_control.add_child(phase3_ui)
	phase3_ui.build()
	phase3_buy_button = _make_icon_button("", BUY_ICON, Vector2.ZERO, Vector2(44, 40), Color(0.16, 0.46, 0.78), Control.PRESET_TOP_LEFT)
	phase3_buy_button.name = "BuyHudButton"
	phase3_buy_button.tooltip_text = "Купить"
	phase3_buy_button.pressed.connect(func(): phase3_ui.toggle_buy())
	root_control.add_child(phase3_buy_button)
	phase3_score_button = _make_icon_button("", SCORE_ICON, Vector2.ZERO, Vector2(44, 40), Color(0.18, 0.38, 0.62), Control.PRESET_TOP_LEFT)
	phase3_score_button.name = "ScoreHudButton"
	phase3_score_button.tooltip_text = "Счёт"
	phase3_score_button.pressed.connect(func(): phase3_ui.toggle_score())
	root_control.add_child(phase3_score_button)
	phase3_chat_button = _make_icon_button("", CHAT_ICON, Vector2.ZERO, Vector2(44, 40), Color(0.18, 0.38, 0.62), Control.PRESET_TOP_LEFT)
	phase3_chat_button.name = "ChatHudButton"
	phase3_chat_button.tooltip_text = "Чат"
	phase3_chat_button.pressed.connect(func(): phase3_ui.toggle_chat())
	root_control.add_child(phase3_chat_button)
	_refresh_round_buttons(false)
	phase3_ui.buy_requested.connect(_on_phase3_buy)
	phase3_ui.chat_requested.connect(_on_phase3_chat)
	phase3_ui.map_vote_requested.connect(_on_phase3_vote)
	phase3_ui.kick_requested.connect(_on_phase3_kick)
	phase3_ui.vote_kick_requested.connect(_on_phase3_vote_kick)
	_create_menu(root_control)
	_create_phase_screens(root_control)
	_create_end_screen(root_control)
	_create_flash(root_control)

	quick_run_button = _make_icon_button("БЕГ", RUN_ICON, Vector2(18, -248), Vector2(92, 78), Color(0.18, 0.46, 0.78), Control.PRESET_BOTTOM_LEFT)
	quick_run_button.toggle_mode = true
	quick_run_button.toggled.connect(_on_quick_run_toggled)
	root_control.add_child(quick_run_button)
	ui_action_buttons.append(quick_run_button)

	_create_throw_button(root_control)

	hint_label = _make_label("Слева — движение | Справа — камера", 16)
	hint_label.position = Vector2(16, -28)
	hint_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint_label.visible = false
	root_control.add_child(hint_label)

	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()
	_apply_safe_area()
	set_match_hud_visible(false)
	show_menu()


func _process(delta: float) -> void:
	_update_fps_counter(delta)
	_update_offscreen_indicators()
	_place_idle_joystick()
	_process_online()
	if phase3_ui != null and phase3_ui.visible:
		phase3_ui.tick_chat(delta)
		_refresh_round_buttons(match_hud_visible)
	if kill_feed_timer > 0.0:
		kill_feed_timer = maxf(0.0, kill_feed_timer - delta)
		if kill_feed != null and kill_feed_timer <= 0.0:
			kill_feed.visible = false
	_update_editor_outline()
	if hit_marker_timer > 0.0:
		hit_marker_timer = maxf(0.0, hit_marker_timer - delta)
		if hit_marker != null:
			hit_marker.visible = hit_marker_timer > 0.0 and match_hud_visible
			hit_marker.modulate.a = clampf(hit_marker_timer / 0.18, 0.0, 1.0)
	if hit_feedback_held and hit_marker != null:
		hit_marker.visible = true
		hit_marker.modulate.a = 1.0
	if throw_cooldown_overlay != null:
		var mat := throw_cooldown_overlay.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("remaining", throw_cooldown_ratio)


func _place_anchored(control: Control, preset: int, offset: Vector2, size_value: Vector2) -> void:
	control.set_anchors_preset(preset)
	control.offset_left = offset.x
	control.offset_top = offset.y
	control.offset_right = offset.x + size_value.x
	control.offset_bottom = offset.y + size_value.y


func _make_label(text_value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text_value
	UiKit.apply_label(label, font_size)
	return label


func _load_settings() -> void:
	if game_settings == null:
		game_settings = GameSettingsScript.new()
	camera_sensitivity_multiplier = float(game_settings.camera_sensitivity)
	god_mode = bool(game_settings.god_mode)


func _save_settings() -> void:
	if game_settings == null:
		return
	game_settings.camera_sensitivity = camera_sensitivity_multiplier
	game_settings.god_mode = god_mode
	game_settings.save_to_disk()
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("apply_runtime_settings"):
		scene.call("apply_runtime_settings")


func _create_tdm_scoreboard(root: Control) -> void:
	tdm_panel = Control.new()
	tdm_panel.name = "TdmScoreboard"
	_place_anchored(tdm_panel, Control.PRESET_CENTER_TOP, Vector2(-108, 78), Vector2(216, 44))
	tdm_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tdm_panel.visible = false
	root.add_child(tdm_panel)

	var blue := Panel.new()
	blue.name = "BlueChip"
	blue.position = Vector2(0, 2)
	blue.size = Vector2(64, 40)
	blue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blue.add_theme_stylebox_override("panel", UiKit.pill_style(Color(0.14, 0.40, 0.86, 0.94)))
	tdm_panel.add_child(blue)
	tdm_blue_label = _make_label("0", 22)
	tdm_blue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tdm_blue_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tdm_blue_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blue.add_child(tdm_blue_label)

	var timer_pill := Panel.new()
	timer_pill.name = "TimerChip"
	timer_pill.position = Vector2(68, 4)
	timer_pill.size = Vector2(80, 36)
	timer_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	timer_pill.add_theme_stylebox_override("panel", UiKit.pill_style(Color(0.97, 0.99, 1.0, 0.95)))
	tdm_panel.add_child(timer_pill)
	tdm_timer_label = _make_label("5:00", 20)
	tdm_timer_label.add_theme_color_override("font_color", Color(0.10, 0.18, 0.30))
	tdm_timer_label.add_theme_color_override("font_outline_color", Color(1, 1, 1, 0.0))
	tdm_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tdm_timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tdm_timer_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	timer_pill.add_child(tdm_timer_label)

	var red := Panel.new()
	red.name = "RedChip"
	red.position = Vector2(152, 2)
	red.size = Vector2(64, 40)
	red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	red.add_theme_stylebox_override("panel", UiKit.pill_style(Color(0.82, 0.18, 0.22, 0.94)))
	tdm_panel.add_child(red)
	tdm_red_label = _make_label("0", 22)
	tdm_red_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tdm_red_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tdm_red_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	red.add_child(tdm_red_label)

	# Hidden combined label kept for existing tests and debug reads.
	tdm_score_label = _make_label("", 18)
	tdm_score_label.visible = false
	tdm_panel.add_child(tdm_score_label)
	round_phase_label = _make_label("", 12)
	round_phase_label.position = Vector2(68, 42)
	round_phase_label.size = Vector2(144, 16)
	round_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	round_phase_label.visible = false
	tdm_panel.add_child(round_phase_label)
	round_alive_label = _make_label("", 12)
	round_alive_label.visible = false
	tdm_panel.add_child(round_alive_label)
	round_alive_blue = HBoxContainer.new()
	round_alive_blue.name = "AliveBlue"
	round_alive_blue.position = Vector2(4, 60)
	round_alive_blue.size = Vector2(110, 14)
	round_alive_blue.alignment = BoxContainer.ALIGNMENT_CENTER
	round_alive_blue.add_theme_constant_override("separation", 3)
	round_alive_blue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	round_alive_blue.visible = false
	tdm_panel.add_child(round_alive_blue)
	round_alive_red = HBoxContainer.new()
	round_alive_red.name = "AliveRed"
	round_alive_red.position = Vector2(166, 60)
	round_alive_red.size = Vector2(110, 14)
	round_alive_red.alignment = BoxContainer.ALIGNMENT_CENTER
	round_alive_red.add_theme_constant_override("separation", 3)
	round_alive_red.mouse_filter = Control.MOUSE_FILTER_IGNORE
	round_alive_red.visible = false
	tdm_panel.add_child(round_alive_red)


func _create_kill_row(root: Control) -> void:
	kill_row = Control.new()
	_place_anchored(kill_row, Control.PRESET_CENTER_BOTTOM, Vector2(-54, -86), Vector2(108, 40))
	kill_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kill_row.visible = false
	root.add_child(kill_row)

	kill_icon = TextureRect.new()
	kill_icon.texture = load(SKULL_PATH) as Texture2D
	kill_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	kill_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	kill_icon.position = Vector2(8, 4)
	kill_icon.size = Vector2(32, 32)
	kill_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kill_row.add_child(kill_icon)

	kill_label = _make_label("0", 26)
	kill_label.position = Vector2(46, 4)
	kill_label.size = Vector2(54, 32)
	kill_row.add_child(kill_label)
	fps_counter = _make_label("", 14)
	fps_counter.name = "FpsCounter"
	fps_counter.position = Vector2(16, 128)
	fps_counter.size = Vector2(220, 22)
	fps_counter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_counter.visible = false
	root.add_child(fps_counter)


func _create_settings_ui(root: Control) -> void:
	menu_button = _make_icon_button("", MENU_ICON, Vector2(-86, 12), Vector2(70, 64), Color(0.16, 0.34, 0.58), Control.PRESET_TOP_RIGHT)
	menu_button.pressed.connect(show_settings_screen)
	root.add_child(menu_button)
	ui_action_buttons.append(menu_button)

	settings_panel = Panel.new()
	_place_anchored(settings_panel, Control.PRESET_TOP_RIGHT, Vector2(-292, 84), Vector2(276, 312))
	settings_panel.visible = false
	settings_panel.add_theme_stylebox_override("panel", UiKit.icy_button_style(Color(0.12, 0.28, 0.48, 0.94)))
	root.add_child(settings_panel)

	var panel_title := _make_label("Настройки", 20)
	panel_title.position = Vector2(16, 10)
	settings_panel.add_child(panel_title)

	var sens_title := _make_label("Камера", 18)
	sens_title.position = Vector2(16, 44)
	settings_panel.add_child(sens_title)

	sensitivity_value_label = _make_label("", 18)
	sensitivity_value_label.position = Vector2(200, 44)
	sensitivity_value_label.size = Vector2(60, 24)
	sensitivity_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	settings_panel.add_child(sensitivity_value_label)

	sensitivity_slider = HSlider.new()
	sensitivity_slider.position = Vector2(16, 72)
	sensitivity_slider.size = Vector2(244, 28)
	sensitivity_slider.min_value = 0.5
	sensitivity_slider.max_value = 3.0
	sensitivity_slider.step = 0.1
	sensitivity_slider.value = camera_sensitivity_multiplier
	sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
	settings_panel.add_child(sensitivity_slider)
	_update_sensitivity_label()

	var sound_title := _make_label("Звук", 18)
	sound_title.position = Vector2(16, 108)
	settings_panel.add_child(sound_title)

	sound_value_label = _make_label("", 18)
	sound_value_label.position = Vector2(200, 108)
	sound_value_label.size = Vector2(60, 24)
	sound_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	settings_panel.add_child(sound_value_label)

	sound_slider = HSlider.new()
	sound_slider.position = Vector2(16, 136)
	sound_slider.size = Vector2(244, 28)
	sound_slider.min_value = 0.0
	sound_slider.max_value = 1.0
	sound_slider.step = 0.05
	sound_slider.value = 0.85
	sound_slider.value_changed.connect(_on_sound_changed)
	settings_panel.add_child(sound_slider)
	_update_sound_label()

	god_button = _make_button("Бессмертие", Vector2(16, 176), Vector2(244, 52), Color(0.22, 0.40, 0.62), Control.PRESET_TOP_LEFT)
	god_button.toggle_mode = true
	god_button.toggled.connect(_on_god_toggled)
	settings_panel.add_child(god_button)
	ui_action_buttons.append(god_button)

	var back := _make_button("В меню", Vector2(16, 240), Vector2(244, 52), Color(0.18, 0.42, 0.72), Control.PRESET_TOP_LEFT)
	back.pressed.connect(func(): menu_requested.emit())
	settings_panel.add_child(back)

	god_badge_panel = Panel.new()
	god_badge_panel.name = "GodBadge"
	god_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	god_badge_panel.add_theme_stylebox_override("panel", UiKit.pill_style(Color(0.16, 0.42, 0.28, 0.94)))
	god_badge_panel.visible = false
	root.add_child(god_badge_panel)
	god_badge = _make_label("БЕССМЕРТИЕ", 13)
	god_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	god_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	god_badge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	god_badge_panel.add_child(god_badge)
	_refresh_god_ui()


func _create_menu(root: Control) -> void:
	menu_panel = Control.new()
	menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(menu_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.12, 0.22, 0.28)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_panel.add_child(dim)

	var logo := _make_label("SNOWBALL SHOOTER", 36)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	logo.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0))
	logo.add_theme_constant_override("outline_size", 10)
	_place_anchored(logo, Control.PRESET_CENTER_LEFT, Vector2(36, -70), Vector2(420, 52))
	menu_panel.add_child(logo)

	var subtitle := _make_label("Снежки 5 на 5", 18)
	_place_anchored(subtitle, Control.PRESET_CENTER_LEFT, Vector2(38, -16), Vector2(280, 28))
	menu_panel.add_child(subtitle)

	var items := [
		["Играть", Color(0.16, 0.46, 0.82), "play"],
		["Онлайн", Color(0.18, 0.38, 0.62), "online"],
		["Настройки", Color(0.18, 0.34, 0.56), "settings"],
		["Кастомизация", Color(0.28, 0.32, 0.48), "custom"],
		["Выход", Color(0.42, 0.22, 0.26), "exit"],
	]
	for i in items.size():
		var button := _make_button(String(items[i][0]), Vector2(-280, -150 + i * 62), Vector2(240, 54), items[i][1], Control.PRESET_CENTER_RIGHT)
		var action := String(items[i][2])
		button.pressed.connect(_on_menu_action.bind(action))
		menu_panel.add_child(button)
		ui_action_buttons.append(button)


func _create_end_screen(root: Control) -> void:
	end_panel = Control.new()
	end_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_panel.visible = false
	end_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(end_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.08, 0.14, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_panel.add_child(dim)

	end_card = Panel.new()
	_place_anchored(end_card, Control.PRESET_CENTER, Vector2(-200, -150), Vector2(400, 300))
	end_card.add_theme_stylebox_override("panel", UiKit.icy_button_style(Color(0.10, 0.22, 0.40, 0.94)))
	end_panel.add_child(end_card)

	end_title = _make_hit_label("ПОБЕДА", 32)
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_title.position = Vector2(16, 12)
	end_title.size = Vector2(368, 56)
	end_card.add_child(end_title)

	end_detail = _make_label("", 20)
	end_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_detail.position = Vector2(16, 72)
	end_detail.size = Vector2(368, 40)
	end_card.add_child(end_detail)

	var again := _make_button("Играть снова", Vector2(24, 124), Vector2(352, 64), Color(0.16, 0.46, 0.82), Control.PRESET_TOP_LEFT)
	again.pressed.connect(func(): restart_requested.emit())
	end_card.add_child(again)
	ui_action_buttons.append(again)

	var menu := _make_button("Меню", Vector2(24, 200), Vector2(352, 64), Color(0.18, 0.34, 0.56), Control.PRESET_TOP_LEFT)
	menu.pressed.connect(func(): menu_requested.emit())
	end_card.add_child(menu)
	ui_action_buttons.append(menu)


func _create_banner(root: Control) -> void:
	banner_root = Control.new()
	_place_anchored(banner_root, Control.PRESET_CENTER, Vector2(-180, -130), Vector2(360, 120))
	banner_root.pivot_offset = Vector2(180, 60)
	banner_root.visible = false
	banner_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner_root)

	var banner_outline := _make_label("", 78)
	banner_outline.name = "BannerOutline"
	banner_outline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_outline.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner_outline.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	banner_outline.add_theme_color_override("font_color", Color(0.05, 0.14, 0.34, 1.0))
	banner_outline.add_theme_color_override("font_outline_color", Color(0.04, 0.10, 0.26, 1.0))
	banner_outline.add_theme_constant_override("outline_size", 18)
	banner_root.add_child(banner_outline)

	banner_label = _make_hit_label("", 78)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner_label.add_theme_constant_override("outline_size", 0)
	banner_root.add_child(banner_label)


func _create_flash(root: Control) -> void:
	flash_rect = ColorRect.new()
	flash_rect.color = Color(0.86, 0.95, 1.0, 0.0)
	flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash_rect)


func prewarm_hit_shader() -> void:
	if banner_label == null:
		return
	var previous := banner_label.text
	banner_label.text = "HIT"
	banner_root.visible = true
	banner_label.modulate.a = 0.02
	await get_tree().process_frame
	banner_label.text = previous
	banner_label.modulate.a = 1.0
	banner_root.visible = false


func _make_hit_label(text_value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text_value
	UiKit.apply_label(label, font_size, Color(0.95, 0.99, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.05, 0.14, 0.34, 1.0))
	label.add_theme_constant_override("outline_size", 16)
	label.add_theme_color_override("font_shadow_color", Color(0.04, 0.10, 0.22, 0.7))
	label.add_theme_constant_override("shadow_offset_y", 5)
	var material := ShaderMaterial.new()
	material.shader = HIT_SHADER
	material.set_shader_parameter("label_height", float(font_size) + 18.0)
	label.material = material
	return label


func _toggle_settings() -> void:
	settings_panel.visible = not settings_panel.visible


func set_god_mode(enabled: bool, persist: bool = true) -> void:
	if online_match:
		enabled = false
	god_mode = enabled
	if persist:
		_save_settings()
	_refresh_god_ui()


func is_god_mode() -> bool:
	return god_mode


func _on_god_toggled(enabled: bool) -> void:
	set_god_mode(enabled, true)


func _refresh_god_ui() -> void:
	if god_button != null:
		god_button.set_pressed_no_signal(god_mode)
		god_button.text = "Бессмертие: вкл" if god_mode else "Бессмертие"
	if god_badge_panel != null:
		var editor_open := editor_screen != null and editor_screen.visible
		god_badge_panel.visible = god_mode and match_hud_visible and not editor_open


func _on_sensitivity_changed(value: float) -> void:
	camera_sensitivity_multiplier = value
	_update_sensitivity_label()
	_save_settings()


func _on_sound_changed(value: float) -> void:
	_update_sound_label()
	var audio := get_tree().get_first_node_in_group("game_audio")
	if audio != null and audio.has_method("set_sfx_volume"):
		audio.call("set_sfx_volume", value)


func _update_sensitivity_label() -> void:
	if is_instance_valid(sensitivity_value_label):
		sensitivity_value_label.text = "%.1fx" % camera_sensitivity_multiplier


func _update_sound_label() -> void:
	if is_instance_valid(sound_value_label) and sound_slider != null:
		sound_value_label.text = "%d%%" % int(round(sound_slider.value * 100.0))


func _create_crosshair(root: Control) -> void:
	crosshair_root = Control.new()
	_place_anchored(crosshair_root, Control.PRESET_CENTER, Vector2(-48, -48), Vector2(96, 96))
	crosshair_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crosshair_root)

	reticle_ring = Panel.new()
	reticle_ring.position = Vector2(28, 28)
	reticle_ring.size = Vector2(40, 40)
	reticle_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle_ring.add_theme_stylebox_override("panel", UiKit.circle_style(Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.95), 3))
	crosshair_root.add_child(reticle_ring)

	reticle_dot = Panel.new()
	reticle_dot.position = Vector2(44, 44)
	reticle_dot.size = Vector2(8, 8)
	reticle_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle_dot.add_theme_stylebox_override("panel", UiKit.circle_style(Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.95), 1))
	crosshair_root.add_child(reticle_dot)

	hit_marker = Control.new()
	hit_marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit_marker.visible = false
	hit_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair_root.add_child(hit_marker)
	_add_hit_x(hit_marker, 28.0, Color(0.08, 0.04, 0.04, 0.95), Vector2(52, 10))
	_add_hit_x(hit_marker, -28.0, Color(0.08, 0.04, 0.04, 0.95), Vector2(52, 10))
	_add_hit_x(hit_marker, 28.0, Color(1.0, 0.18, 0.16, 1.0), Vector2(46, 7))
	_add_hit_x(hit_marker, -28.0, Color(1.0, 0.18, 0.16, 1.0), Vector2(46, 7))

	var offsets := [Vector2(6, 6), Vector2(70, 6), Vector2(6, 70), Vector2(70, 70)]
	for offset in offsets:
		var bracket := ColorRect.new()
		bracket.color = Color(0.95, 0.18, 0.2, 0.95)
		bracket.position = offset
		bracket.size = Vector2(20, 5)
		bracket.visible = false
		bracket.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crosshair_root.add_child(bracket)
		bracket_nodes.append(bracket)
		var vertical := ColorRect.new()
		vertical.color = Color(0.95, 0.18, 0.2, 0.95)
		vertical.position = offset
		vertical.size = Vector2(5, 20)
		vertical.visible = false
		vertical.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crosshair_root.add_child(vertical)
		bracket_nodes.append(vertical)


func _add_hit_x(parent: Control, angle: float, color: Color = Color(1.0, 1.0, 1.0, 1.0), size_value: Vector2 = Vector2(36, 6)) -> void:
	var arm := ColorRect.new()
	arm.color = color
	arm.size = size_value
	arm.position = Vector2(48.0 - size_value.x * 0.5, 48.0 - size_value.y * 0.5)
	arm.pivot_offset = size_value * 0.5
	arm.rotation_degrees = angle
	arm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(arm)


func get_aim_position() -> Vector2:
	return get_viewport().get_visible_rect().size * 0.5


func set_aim_locked(locked: bool) -> void:
	aim_locked = locked
	for bracket in bracket_nodes:
		bracket.visible = locked and match_hud_visible


func set_throw_cooldown(remaining: float, duration: float) -> void:
	throw_cooldown_ratio = 0.0 if duration <= 0.0 else clampf(remaining / duration, 0.0, 1.0)


var hit_flash: ColorRect
var hit_flash_tween: Tween
var hit_feedback_held := false
var hurt_vignette: ColorRect
var hurt_vignette_tween: Tween


func show_hit_marker() -> void:
	hit_marker_timer = 1.4
	if hit_marker != null:
		hit_marker.visible = match_hud_visible
		hit_marker.modulate.a = 1.0
	hit_feedback_held = false
	if hit_flash != null:
		hit_flash.visible = false


func hold_hit_feedback() -> void:
	hit_feedback_held = true
	hit_marker_timer = 8.0
	if hit_marker != null:
		hit_marker.visible = true
		hit_marker.modulate.a = 1.0
	if hit_flash != null:
		hit_flash.visible = false


func show_hurt_vignette() -> void:
	_ensure_hurt_vignette()
	if hurt_vignette == null:
		return
	if hurt_vignette_tween != null and hurt_vignette_tween.is_running():
		hurt_vignette_tween.kill()
	hurt_vignette.visible = true
	var material := hurt_vignette.material as ShaderMaterial
	if material != null:
		material.set_shader_parameter("strength", 1.0)
		hurt_vignette_tween = create_tween()
		hurt_vignette_tween.tween_method(func(value: float) -> void:
			if material != null:
				material.set_shader_parameter("strength", value)
		, 1.0, 0.0, 0.38)
		hurt_vignette_tween.tween_callback(func() -> void:
			if hurt_vignette != null:
				hurt_vignette.visible = false
		)


func _ensure_hurt_vignette() -> void:
	if hurt_vignette != null:
		return
	hurt_vignette = ColorRect.new()
	hurt_vignette.name = "HurtVignette"
	hurt_vignette.color = Color(1, 1, 1, 1)
	hurt_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hurt_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hurt_vignette.visible = false
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/ui/hurt_vignette.gdshader") as Shader
	material.set_shader_parameter("strength", 0.0)
	hurt_vignette.material = material
	if root_control != null:
		root_control.add_child(hurt_vignette)
	else:
		add_child(hurt_vignette)


func _ensure_hit_flash() -> void:
	if flash_rect != null:
		hit_flash = flash_rect
		hit_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return
	if hit_flash != null:
		return
	hit_flash = ColorRect.new()
	hit_flash.name = "HitFlash"
	hit_flash.color = Color(1, 1, 1, 0)
	hit_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hit_flash.visible = false
	if root_control != null:
		root_control.add_child(hit_flash)
	else:
		add_child(hit_flash)


func _create_joystick(root: Control) -> void:
	joystick_base = Panel.new()
	joystick_base.size = Vector2(joystick_radius * 2.0, joystick_radius * 2.0)
	joystick_base.visible = false
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_theme_stylebox_override(
		"panel",
		UiKit.circle_style(Color(0.82, 0.92, 0.98, 0.22), Color(0.95, 0.99, 1.0, 0.72), 4)
	)
	root.add_child(joystick_base)

	joystick_knob = Panel.new()
	joystick_knob.size = Vector2(58, 58)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_knob.add_theme_stylebox_override(
		"panel",
		UiKit.circle_style(Color(0.90, 0.96, 1.0, 0.78), Color(1, 1, 1, 0.92), 3)
	)
	joystick_base.add_child(joystick_knob)
	_reset_joystick_knob()


func _create_throw_button(root: Control) -> void:
	throw_button = Button.new()
	throw_button.text = "БРОСОК"
	_place_anchored(throw_button, Control.PRESET_BOTTOM_RIGHT, Vector2(-128, -136), Vector2(112, 112))
	throw_button.add_theme_stylebox_override("normal", UiKit.circle_style(Color(0.16, 0.48, 0.86, 0.94), Color(1, 1, 1, 0.95), 4, 80))
	throw_button.add_theme_stylebox_override("hover", UiKit.circle_style(Color(0.20, 0.54, 0.92, 0.96), Color(1, 1, 1, 0.98), 4, 80))
	throw_button.add_theme_stylebox_override("pressed", UiKit.circle_style(Color(0.12, 0.38, 0.72, 0.96), Color(1, 1, 1, 0.95), 4, 80))
	throw_button.add_theme_stylebox_override("focus", UiKit.circle_style(Color(0.16, 0.48, 0.86, 0.94), Color(1, 1, 1, 0.95), 4, 80))
	throw_button.button_down.connect(func(): throw_requested.emit())
	throw_button.button_down.connect(func(): throw_button.scale = Vector2(0.94, 0.94))
	throw_button.button_up.connect(func(): throw_button.scale = Vector2.ONE)
	throw_button.pivot_offset = Vector2(56, 56)
	throw_button.add_theme_font_size_override("font_size", 14)
	if hud_font != null:
		throw_button.add_theme_font_override("font", hud_font)
	throw_button.add_theme_color_override("font_color", Color(0.98, 0.995, 1.0, 0.0))
	throw_button.add_theme_color_override("font_pressed_color", Color(0.98, 0.995, 1.0, 0.0))
	throw_button.add_theme_color_override("font_hover_color", Color(0.98, 0.995, 1.0, 0.0))
	throw_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	throw_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_BOTTOM
	root.add_child(throw_button)
	ui_action_buttons.append(throw_button)

	var throw_icon := TextureRect.new()
	throw_icon.texture = load(SNOWBALL_ICON) as Texture2D
	throw_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	throw_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	throw_icon.position = Vector2(26, 10)
	throw_icon.size = Vector2(60, 60)
	throw_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	throw_button.add_child(throw_icon)

	var throw_caption := _make_label("БРОСОК", 13)
	throw_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	throw_caption.position = Vector2(8, 78)
	throw_caption.size = Vector2(96, 20)
	throw_button.add_child(throw_caption)

	throw_cooldown_overlay = ColorRect.new()
	throw_cooldown_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	throw_cooldown_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = COOLDOWN_SHADER
	throw_cooldown_overlay.material = mat
	throw_button.add_child(throw_cooldown_overlay)


func _make_icon_button(
	text_value: String,
	icon_path: String,
	button_offset: Vector2,
	size_value: Vector2,
	fill: Color,
	anchor_preset: int
) -> Button:
	var button := _make_button(text_value, button_offset, size_value, fill, anchor_preset)
	if icon_path.is_empty():
		return button
	var icon := TextureRect.new()
	icon.texture = load(icon_path) as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if text_value.is_empty():
		icon.position = Vector2(16, 12)
		icon.size = Vector2(38, 38)
	else:
		icon.position = Vector2((size_value.x - 28.0) * 0.5, 8)
		icon.size = Vector2(28, 28)
		button.add_theme_constant_override("align_to_largest_stylebox", 0)
	button.add_child(icon)
	return button


func _make_button(
	text_value: String,
	button_offset: Vector2,
	size_value: Vector2,
	fill: Color,
	anchor_preset: int = Control.PRESET_BOTTOM_RIGHT
) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = size_value
	_place_anchored(button, anchor_preset, button_offset, size_value)
	UiKit.style_button(button, fill, 22 if size_value.y >= 64.0 else 18)
	if not text_value.is_empty() and size_value.y >= 74.0:
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	return button


func _input(event: InputEvent) -> void:
	if editor_screen != null and editor_screen.visible:
		_handle_editor_input(event)
		return
	if not match_hud_visible:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed and _touch_hits_action_ui(event.position):
			return
		var floating := game_settings == null or bool(game_settings.joystick_floating)
		var near_stick: bool = event.position.distance_to(joystick_home) <= joystick_radius * 1.6
		if event.pressed and event.position.x < viewport_size.x * 0.48 and active_touch == -1 and (floating or near_stick):
			active_touch = event.index
			joystick_center = event.position if floating else joystick_home
			joystick_base.position = joystick_center - Vector2(joystick_radius, joystick_radius)
			joystick_base.visible = true
			_update_joystick(event.position)
		elif not event.pressed and event.index == active_touch:
			active_touch = -1
			move_vector = Vector2.ZERO
			_reset_joystick_knob()
			_place_idle_joystick()
	elif event is InputEventScreenDrag and event.index == active_touch:
		_update_joystick(event.position)


func _touch_hits_action_ui(position: Vector2) -> bool:
	for control in ui_action_buttons:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(position):
			return true
	if settings_panel != null and settings_panel.visible and settings_panel.get_global_rect().has_point(position):
		return true
	return false


func _on_quick_run_toggled(enabled: bool) -> void:
	quick_run_button.text = "БЕГ вкл" if enabled else "БЕГ"
	quick_run_toggled.emit(enabled)


func set_quick_run_active(enabled: bool) -> void:
	if not is_instance_valid(quick_run_button):
		return
	quick_run_button.set_pressed_no_signal(enabled)
	quick_run_button.text = "БЕГ вкл" if enabled else "БЕГ"


func _update_joystick(pos: Vector2) -> void:
	var offset := pos - joystick_center
	move_vector = (offset / joystick_radius).limit_length(1.0)
	if move_vector.length() < 0.08:
		move_vector = Vector2.ZERO

	var knob_offset := move_vector * (joystick_radius - joystick_knob.size.x / 2.0)
	joystick_knob.position = Vector2(joystick_radius, joystick_radius) + knob_offset - joystick_knob.size / 2.0


func _reset_joystick_knob() -> void:
	if is_instance_valid(joystick_knob):
		joystick_knob.position = (joystick_base.size - joystick_knob.size) / 2.0


func _place_idle_joystick() -> void:
	if joystick_base == null or not match_hud_visible:
		return
	if active_touch != -1:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var entry := _hud_entry("joystick")
	joystick_home = Vector2(float(entry.x) * viewport_size.x, float(entry.y) * viewport_size.y)
	joystick_center = joystick_home
	joystick_base.position = joystick_home - Vector2(joystick_radius, joystick_radius)
	joystick_base.visible = true
	_reset_joystick_knob()


func _on_viewport_resized() -> void:
	_apply_safe_area()
	_place_idle_joystick()
	_fit_settings_tabs()
	if banner_label != null:
		var width := get_viewport().get_visible_rect().size.x
		var font_size := int(clampf(width * 0.18, 64.0, 92.0))
		banner_label.add_theme_font_size_override("font_size", font_size)
		var mat := banner_label.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("label_height", float(font_size) + 18.0)


func _apply_safe_area() -> void:
	var win := Rect2(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var ui_size := get_viewport().get_visible_rect().size
	var left := 10
	var top := 10
	var right := 10
	var bottom := 12
	if win.has_area() and safe.has_area() and ui_size.x > 0.0 and ui_size.y > 0.0:
		var inner := safe.intersection(win)
		if inner.has_area():
			var units := ui_size / win.size
			left = maxi(left, ceili((inner.position.x - win.position.x) * units.x))
			top = maxi(top, ceili((inner.position.y - win.position.y) * units.y))
			right = maxi(right, ceili((win.end.x - inner.end.x) * units.x))
			bottom = maxi(bottom, ceili((win.end.y - inner.end.y) * units.y))
	if safe_margin != null:
		safe_margin.add_theme_constant_override("margin_left", left)
		safe_margin.add_theme_constant_override("margin_top", top)
		safe_margin.add_theme_constant_override("margin_right", right)
		safe_margin.add_theme_constant_override("margin_bottom", bottom)
	var text_width := maxf(180.0, get_viewport().get_visible_rect().size.x - 108.0 - float(left + right))
	if status_label:
		status_label.position = Vector2(left + 6, top + 8)
		status_label.size = Vector2(text_width, 26)
	if objective_label:
		objective_label.position = Vector2(left + 6, top + 34)
		objective_label.size = Vector2(text_width, 22)
	if score_label:
		score_label.position = Vector2(left + 6, top + 56)
		score_label.size = Vector2(minf(200.0, text_width), 24)
	if god_badge_panel:
		var badge_y := float(top + 84)
		if mode_name == "tdm":
			badge_y = float(top + 168)
		god_badge_panel.position = Vector2(left + 6, badge_y)
		god_badge_panel.size = Vector2(118, 24)
	if tdm_panel:
		_place_hud_item(tdm_panel, "scoreboard", Vector2(280, 86) if mode_name == "rounds" else Vector2(216, 44))
		_layout_scoreboard_chips()
		_fit_scoreboard_fonts()
	if phase3_buy_button:
		_place_hud_item(phase3_buy_button, "buy", Vector2(44, 40))
		_center_button_icon(phase3_buy_button)
	if phase3_score_button:
		_place_hud_item(phase3_score_button, "scorebtn", Vector2(44, 40))
		_center_button_icon(phase3_score_button)
	if phase3_chat_button:
		_place_hud_item(phase3_chat_button, "chatbtn", Vector2(44, 40))
		_center_button_icon(phase3_chat_button)
	if menu_button:
		_place_hud_item(menu_button, "menu", Vector2(70, 64))
	if settings_panel:
		settings_panel.visible = false
	if throw_button:
		_place_hud_item(throw_button, "throw", Vector2(112, 112))
	if quick_run_button:
		_place_hud_item(quick_run_button, "run", Vector2(92, 78))
	if kill_row:
		_place_anchored(kill_row, Control.PRESET_TOP_LEFT, Vector2(16 + left, top + 84), Vector2(108, 40))
	if fps_counter:
		fps_counter.position = Vector2(16 + left, top + 126)
	_apply_hud_opacity()


func show_menu() -> void:
	mode_name = "menu"
	if menu_panel:
		menu_panel.visible = true
	if end_panel:
		end_panel.visible = false
	if settings_panel:
		settings_panel.visible = false
	_hide_phase_screens()
	set_match_hud_visible(false)


func hide_menu() -> void:
	if menu_panel:
		menu_panel.visible = false
	_hide_phase_screens()
	_refresh_god_ui()


func show_end_screen(title: String, detail: String) -> void:
	if end_panel:
		end_panel.visible = true
	if end_title:
		end_title.text = title
		if title.find("КРАСН") >= 0:
			end_card.add_theme_stylebox_override("panel", UiKit.icy_button_style(Color(0.55, 0.14, 0.18, 0.95)))
		elif title.find("СИН") >= 0:
			end_card.add_theme_stylebox_override("panel", UiKit.icy_button_style(Color(0.12, 0.32, 0.68, 0.95)))
		else:
			end_card.add_theme_stylebox_override("panel", UiKit.icy_button_style(Color(0.16, 0.24, 0.36, 0.95)))
	if end_detail:
		end_detail.text = detail
	set_match_hud_visible(false)


func set_match_hud_visible(visible_now: bool) -> void:
	match_hud_visible = visible_now
	if status_label:
		status_label.visible = visible_now and mode_name != "tdm" and mode_name != "rounds"
	if objective_label:
		objective_label.visible = visible_now and mode_name != "tdm" and mode_name != "rounds"
	if score_label:
		score_label.visible = visible_now and mode_name != "tdm" and mode_name != "rounds"
	if tdm_panel:
		tdm_panel.visible = visible_now and (mode_name == "tdm" or mode_name == "rounds")
	if kill_row:
		kill_row.visible = visible_now and mode_name == "tdm"
	_refresh_fps_counter_visibility()
	_refresh_round_buttons(visible_now)
	if throw_button:
		throw_button.visible = visible_now
	if quick_run_button:
		quick_run_button.visible = visible_now
	if crosshair_root:
		crosshair_root.visible = visible_now
	if joystick_base:
		joystick_base.visible = visible_now
	if menu_button:
		menu_button.visible = visible_now
	_apply_safe_area()
	_refresh_god_ui()
	if not visible_now:
		set_aim_locked(false)
		if hit_marker:
			hit_marker.visible = false
		if settings_panel:
			settings_panel.visible = false


func set_mode(value: String) -> void:
	mode_name = value
	if round_phase_label:
		round_phase_label.visible = value == "rounds"
	if round_alive_blue:
		round_alive_blue.visible = value == "rounds"
	if round_alive_red:
		round_alive_red.visible = value == "rounds"
	set_match_hud_visible(value != "menu")
	_apply_safe_area()


func _layout_scoreboard_chips() -> void:
	if tdm_panel == null:
		return
	var shift := 32.0 if mode_name == "rounds" else 0.0
	var blue := tdm_panel.get_node_or_null("BlueChip") as Control
	var timer := tdm_panel.get_node_or_null("TimerChip") as Control
	var red := tdm_panel.get_node_or_null("RedChip") as Control
	if blue:
		blue.position.x = shift
	if timer:
		timer.position.x = 68.0 + shift
	if red:
		red.position.x = 152.0 + shift
	if round_phase_label:
		round_phase_label.position = Vector2(0, 42)
		round_phase_label.size = Vector2(280 if mode_name == "rounds" else 216, 16)
	if round_alive_blue:
		round_alive_blue.position = Vector2(shift, 62)
		round_alive_blue.size = Vector2(88, 18)
	if round_alive_red:
		round_alive_red.position = Vector2(140.0 + shift, 62)
		round_alive_red.size = Vector2(88, 18)


func set_status(value: String) -> void:
	if not is_instance_valid(status_label):
		return
	var split_at := value.find(":")
	if split_at > 0 and value.begins_with("Волна"):
		status_label.text = value.substr(0, split_at).strip_edges()
		if objective_label:
			objective_label.text = value.substr(split_at + 1).strip_edges()
	else:
		status_label.text = value
		if objective_label:
			objective_label.text = ""


func set_score(value: int) -> void:
	if is_instance_valid(score_label):
		score_label.text = "Очки: %d" % value


func set_wave(value: int) -> void:
	if is_instance_valid(wave_label):
		wave_label.text = "Волна: %d" % value


func set_ammo(_value: int) -> void:
	pass


func set_health(_value: int, _maximum: int = 1) -> void:
	pass


func set_round_hud(blue_wins: int, red_wins: int, timer_text: String, phase_text: String, blue_alive: int, red_alive: int, buy_open: bool) -> void:
	buy_phase_open = buy_open
	set_tdm_scoreboard("%d | %s | %d" % [blue_wins, timer_text, red_wins])
	if round_phase_label:
		round_phase_label.visible = true
		round_phase_label.text = phase_text
	if round_alive_label:
		round_alive_label.visible = false
	_fill_alive_icons(round_alive_blue, blue_alive, Color(0.28, 0.62, 1.0))
	_fill_alive_icons(round_alive_red, red_alive, Color(1.0, 0.38, 0.34))
	_refresh_round_buttons(match_hud_visible)


func _fill_alive_icons(row: HBoxContainer, alive: int, color: Color) -> void:
	if row == null:
		return
	row.visible = mode_name == "rounds"
	if row.get_child_count() != 5:
		for child in row.get_children():
			child.queue_free()
		for _index in 5:
			var pip := _alive_icon()
			row.add_child(pip)
	for index in 5:
		var pip := row.get_child(index) as Control
		if pip != null:
			var live := index < alive
			pip.set_meta("pip_color", color if live else Color(0.18, 0.22, 0.28, 0.85))
			pip.modulate = Color.WHITE
			pip.queue_redraw()


func _alive_icon() -> Control:
	var pip := Control.new()
	pip.custom_minimum_size = Vector2(12, 16)
	pip.size = Vector2(12, 16)
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip.draw.connect(func():
		var fill: Color = pip.get_meta("pip_color", Color.WHITE)
		var ink := Color(0.03, 0.06, 0.12, 0.95)
		pip.draw_circle(Vector2(6.0, 3.4), 3.6, ink)
		pip.draw_rect(Rect2(1.8, 6.4, 8.4, 9.0), ink)
		pip.draw_circle(Vector2(6.0, 3.4), 2.6, fill)
		pip.draw_rect(Rect2(2.8, 7.2, 6.4, 7.4), fill)
	)
	pip.ready.connect(func(): pip.queue_redraw())
	return pip


func _center_button_icon(button: Button) -> void:
	if button == null:
		return
	for child in button.get_children():
		if child is TextureRect:
			var icon := child as TextureRect
			icon.position = Vector2((button.size.x - 22.0) * 0.5, (button.size.y - 22.0) * 0.5)
			icon.size = Vector2(22, 22)


func _alive_marks(count: int) -> String:
	var marks := ""
	for _i in maxi(count, 0):
		marks += "●"
	return marks if not marks.is_empty() else "-"


func _refresh_round_buttons(visible_now: bool) -> void:
	var rounds := visible_now and mode_name == "rounds"
	var modal := false
	var spectate_open := false
	if phase3_ui != null:
		var buy_open: bool = phase3_ui.buy_panel != null and phase3_ui.buy_panel.visible
		var score_open: bool = phase3_ui.score_panel != null and phase3_ui.score_panel.visible
		var end_open: bool = phase3_ui.end_panel != null and phase3_ui.end_panel.visible
		var vote_open: bool = phase3_ui.vote_panel != null and phase3_ui.vote_panel.visible
		var kick_open: bool = phase3_ui.kick_panel != null and phase3_ui.kick_panel.visible
		var chat_open: bool = phase3_ui.chat_panel != null and phase3_ui.chat_panel.visible
		spectate_open = phase3_ui.spectate_bar != null and phase3_ui.spectate_bar.visible
		modal = buy_open or score_open or end_open or vote_open or kick_open or chat_open
		var hide_strip := buy_open or score_open or end_open or vote_open or kick_open
		if tdm_panel != null and match_hud_visible:
			tdm_panel.visible = (mode_name == "tdm" or mode_name == "rounds") and not hide_strip
	if phase3_buy_button:
		phase3_buy_button.visible = rounds and buy_phase_open and not modal
	if phase3_score_button:
		phase3_score_button.visible = rounds and not modal
	if phase3_chat_button:
		phase3_chat_button.visible = rounds and not modal
	if visible_now:
		var show_controls := not modal and not spectate_open
		if throw_button:
			throw_button.visible = show_controls
		if quick_run_button:
			quick_run_button.visible = show_controls
		if joystick_base:
			joystick_base.visible = show_controls
		if crosshair_root:
			crosshair_root.visible = show_controls


func set_tdm_scoreboard(text_value: String) -> void:
	if is_instance_valid(tdm_score_label):
		tdm_score_label.text = text_value
	var parts := text_value.split("|")
	if parts.size() >= 3:
		if tdm_blue_label:
			tdm_blue_label.text = parts[0].strip_edges()
		if tdm_timer_label:
			tdm_timer_label.text = parts[1].strip_edges()
		if tdm_red_label:
			tdm_red_label.text = _score_digits(parts[2])
		if tdm_blue_label:
			tdm_blue_label.text = _score_digits(parts[0])
		_fit_scoreboard_fonts()


func _score_digits(part: String) -> String:
	var digits := ""
	for character in part:
		if character >= "0" and character <= "9":
			digits += character
	return digits if not digits.is_empty() else "0"


func scoreboard_fits(view_width: float) -> bool:
	if tdm_panel == null or tdm_blue_label == null or tdm_red_label == null or tdm_timer_label == null:
		return false
	if tdm_panel.size.x > view_width - 24.0:
		return false
	return _label_fits(tdm_blue_label) and _label_fits(tdm_red_label) and _label_fits(tdm_timer_label)


func _label_fits(label: Label) -> bool:
	var font := label.get_theme_font("font")
	var font_size := label.get_theme_font_size("font_size")
	if font == null:
		return label.text.length() <= 5
	var text_width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var width := label.size.x
	if width < 8.0 and label.get_parent() is Control:
		width = (label.get_parent() as Control).size.x
	return text_width <= width - 6.0


func _fit_scoreboard_fonts() -> void:
	for label in [tdm_blue_label, tdm_red_label, tdm_timer_label]:
		if label == null:
			continue
		var font_size := 22 if label != tdm_timer_label else 20
		while font_size > 14 and not _label_fits_at(label, font_size):
			font_size -= 1
		label.add_theme_font_size_override("font_size", font_size)


func _label_fits_at(label: Label, font_size: int) -> bool:
	var font := label.get_theme_font("font")
	if font == null:
		return true
	var text_width := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	return text_width <= maxf(label.size.x, 48.0) - 6.0


var kill_feed: Label
var kill_feed_timer := 0.0
var phase3_ui: Control
var profanity_filter := true
var phase3_buy_button: Button
var phase3_score_button: Button
var phase3_chat_button: Button
var round_phase_label: Label
var round_alive_label: Label
var round_alive_blue: HBoxContainer
var round_alive_red: HBoxContainer
var buy_phase_open := false


func show_kill_feed(line: String) -> void:
	if kill_feed == null:
		kill_feed = _make_label("", 16)
		kill_feed.position = Vector2(250, 72)
		kill_feed.size = Vector2(340, 28)
		kill_feed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		root_control.add_child(kill_feed)
	kill_feed.text = line
	kill_feed.visible = true
	kill_feed_timer = 8.0


func set_player_kills(value: int) -> void:
	if is_instance_valid(kill_label):
		kill_label.text = str(value)


func show_hit_banner(text_value: String) -> void:
	if banner_label == null or banner_root == null:
		return
	if banner_tween != null and banner_tween.is_running():
		banner_tween.kill()
	banner_label.text = text_value
	var banner_outline := banner_root.get_node_or_null("BannerOutline") as Label
	if banner_outline != null:
		banner_outline.text = text_value
		banner_outline.add_theme_font_size_override("font_size", banner_label.get_theme_font_size("font_size"))
	banner_root.visible = true
	banner_root.scale = Vector2.ZERO
	banner_root.rotation_degrees = -8.0
	banner_root.modulate = Color(1, 1, 1, 1)
	var mat := banner_label.material as ShaderMaterial
	if mat != null:
		mat.set_shader_parameter("shine", 1.0)
	if flash_rect != null:
		flash_rect.color.a = 0.28
	banner_tween = create_tween()
	banner_tween.tween_property(banner_root, "scale", Vector2(1.2, 1.2), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	banner_tween.parallel().tween_property(banner_root, "rotation_degrees", 6.0, 0.14)
	banner_tween.tween_property(banner_root, "scale", Vector2.ONE, 0.10)
	banner_tween.parallel().tween_property(banner_root, "rotation_degrees", -3.0, 0.10)
	banner_tween.tween_property(banner_root, "rotation_degrees", 0.0, 0.08)
	if flash_rect != null:
		banner_tween.parallel().tween_property(flash_rect, "color:a", 0.0, 0.22)
	if mat != null:
		banner_tween.parallel().tween_method(func(value: float): mat.set_shader_parameter("shine", value), 1.0, 0.0, 0.28)
	banner_tween.tween_interval(0.62)
	banner_tween.tween_property(banner_root, "modulate:a", 0.0, 0.26)
	banner_tween.tween_callback(func(): banner_root.visible = false)


func _update_offscreen_indicators() -> void:
	if not match_hud_visible:
		for dot in offscreen_dots:
			dot.visible = false
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	var player := scene.get_node_or_null("Player")
	if player == null:
		return
	var camera: Camera3D = player.get("camera") as Camera3D
	if camera == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var margin := 28.0
	var needed := 0
	for node in get_tree().get_nodes_in_group("combatant"):
		if node == player or not (node is Node3D):
			continue
		if node.has_method("is_knocked_out") and bool(node.call("is_knocked_out")):
			continue
		if player.has_method("get_team_id") and node.has_method("get_team_id"):
			if int(player.call("get_team_id")) == int(node.call("get_team_id")):
				continue
		var world: Vector3 = (node as Node3D).global_position + Vector3.UP * 1.2
		var behind := camera.is_position_behind(world)
		var screen := camera.unproject_position(world)
		var on_screen := (not behind) and screen.x >= 0.0 and screen.y >= 0.0 and screen.x <= viewport_size.x and screen.y <= viewport_size.y
		if on_screen:
			continue
		var center := viewport_size * 0.5
		var direction := screen - center
		if behind:
			direction = -direction
		if direction.length() < 0.01:
			direction = Vector2.RIGHT
		direction = direction.normalized()
		var edge := center + direction * (minf(viewport_size.x, viewport_size.y) * 0.5 - margin)
		edge.x = clampf(edge.x, margin, viewport_size.x - margin)
		edge.y = clampf(edge.y, margin, viewport_size.y - margin)
		var dot := _get_offscreen_dot(needed)
		needed += 1
		dot.visible = true
		dot.position = edge - dot.size * 0.5
	for index in range(needed, offscreen_dots.size()):
		offscreen_dots[index].visible = false


func is_aim_assist_enabled() -> bool:
	return game_settings == null or bool(game_settings.aim_assist)


func _hud_entry(id: String) -> Dictionary:
	if game_settings == null:
		return {"x": 0.5, "y": 0.5, "scale": 1.0}
	return game_settings.hud_entry(id)


func _place_hud_item(control: Control, id: String, base_size: Vector2) -> void:
	if control == null:
		return
	var entry := _hud_entry(id)
	var scale_value := clampf(float(entry.get("scale", 1.0)), 0.5, 2.0)
	var size_value := base_size * scale_value
	var viewport_size := get_viewport().get_visible_rect().size
	var center := Vector2(float(entry.get("x", 0.5)) * viewport_size.x, float(entry.get("y", 0.5)) * viewport_size.y)
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.position = center - size_value * 0.5
	control.size = size_value
	control.custom_minimum_size = size_value


func _apply_hud_opacity() -> void:
	var opacity := 1.0 if game_settings == null else float(game_settings.hud_opacity)
	for control in [joystick_base, throw_button, quick_run_button, menu_button, tdm_panel, phase3_buy_button, phase3_score_button, phase3_chat_button]:
		if control != null:
			control.modulate.a = opacity


func _hide_phase_screens() -> void:
	for screen in [settings_screen, setup_screen, online_screen, custom_screen, editor_screen]:
		if screen != null:
			screen.visible = false
	if editor_outline:
		editor_outline.visible = false
	if throw_button:
		throw_button.mouse_filter = Control.MOUSE_FILTER_STOP
	if quick_run_button:
		quick_run_button.mouse_filter = Control.MOUSE_FILTER_STOP
	if menu_button:
		menu_button.mouse_filter = Control.MOUSE_FILTER_STOP


func _on_menu_action(action: String) -> void:
	match action:
		"play":
			show_match_setup()
		"online":
			show_online_screen()
		"settings":
			show_settings_screen()
		"custom":
			_hide_phase_screens()
			if menu_panel:
				menu_panel.visible = false
			if custom_screen:
				custom_screen.visible = true
		"exit":
			get_tree().quit()


func show_settings_screen() -> void:
	_hide_phase_screens()
	if menu_panel:
		menu_panel.visible = false
	if settings_screen:
		settings_screen.visible = true
		_show_settings_tab("graphics")


func show_match_setup() -> void:
	_hide_phase_screens()
	if menu_panel:
		menu_panel.visible = false
	if setup_screen:
		setup_screen.visible = true


func show_hud_editor() -> void:
	_hide_phase_screens()
	if menu_panel:
		menu_panel.visible = false
	set_match_hud_visible(true)
	if editor_screen:
		editor_screen.visible = true
	if tdm_panel:
		tdm_panel.visible = true
	if phase3_buy_button:
		phase3_buy_button.visible = true
		phase3_buy_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if phase3_score_button:
		phase3_score_button.visible = true
		phase3_score_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if phase3_chat_button:
		phase3_chat_button.visible = true
		phase3_chat_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if menu_button:
		menu_button.visible = true
		menu_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if status_label:
		status_label.visible = false
	if objective_label:
		objective_label.visible = false
	if score_label:
		score_label.visible = false
	if kill_row:
		kill_row.visible = false
	if throw_button:
		throw_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if quick_run_button:
		quick_run_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_select_editor_target("throw")
	_apply_safe_area()
	_refresh_settings_labels()
	_refresh_god_ui()


func _create_phase_screens(root: Control) -> void:
	settings_screen = _make_screen(root, "SettingsScreen")
	setup_screen = _make_screen(root, "MatchSetup")
	online_screen = _make_screen(root, "OnlineScreen")
	custom_screen = _make_screen(root, "CustomScreen")
	editor_screen = _make_screen(root, "HudEditor")
	_build_settings_screen()
	_build_setup_screen()
	_build_online_screen()
	_build_placeholder(custom_screen, "Кастомизация", "Скоро: внешний вид бойца.")
	_build_editor_screen()


func _make_screen(root: Control, screen_name: String) -> Control:
	var screen := Control.new()
	screen.name = screen_name
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	screen.visible = false
	root.add_child(screen)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.10, 0.18, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(dim)
	return screen


var online_ui: Control


func _build_online_screen() -> void:
	var ui_script := load("res://scripts/online_ui.gd") as Script
	online_ui = ui_script.new()
	online_ui.name = "OnlineUi"
	online_screen.add_child(online_ui)
	online_ui.build()
	online_ui.quick_pressed.connect(_online_quick)
	online_ui.create_pressed.connect(_online_create_spec)
	online_ui.code_create_pressed.connect(_online_create_code)
	online_ui.code_join_pressed.connect(_online_join_code_value)
	online_ui.refresh_pressed.connect(_online_refresh)
	online_ui.join_pressed.connect(_online_join_room)
	online_ui.ready_pressed.connect(_online_ready)
	online_ui.team_pressed.connect(_online_team)
	online_ui.start_pressed.connect(_online_start)
	online_ui.leave_pressed.connect(_online_leave)
	online_ui.kick_pressed.connect(_online_kick)
	online_ui.retry_pressed.connect(_online_retry)
	online_ui.nickname_confirmed.connect(_online_nickname)
	online_ui.lan_host_pressed.connect(_lan_host)
	online_ui.lan_join_pressed.connect(_lan_join_address)
	ping_label = _make_label("", 16)
	ping_label.position = Vector2(700, 12)
	ping_label.size = Vector2(120, 24)
	ping_label.visible = false
	root_control.add_child(ping_label)
	return
	var title := _make_label("Онлайн", 26)
	_place_anchored(title, Control.PRESET_TOP_LEFT, Vector2(24, 8), Vector2(180, 32))
	online_screen.add_child(title)
	online_status = _make_label("Сервер не подключён", 16)
	online_status.position = Vector2(200, 12)
	online_status.size = Vector2(420, 24)
	online_screen.add_child(online_status)
	var quick := _make_button("Быстрый матч", Vector2(16, 44), Vector2(168, 40), Color(0.16, 0.46, 0.82), Control.PRESET_TOP_LEFT)
	quick.pressed.connect(_online_quick)
	online_screen.add_child(quick)
	var create := _make_button("Создать", Vector2(192, 44), Vector2(120, 40), Color(0.18, 0.40, 0.66), Control.PRESET_TOP_LEFT)
	create.pressed.connect(_show_create_panel)
	online_screen.add_child(create)
	var code_btn := _make_button("По коду", Vector2(320, 44), Vector2(120, 40), Color(0.18, 0.38, 0.62), Control.PRESET_TOP_LEFT)
	code_btn.pressed.connect(show_code_panel)
	online_screen.add_child(code_btn)
	var lan := _make_button("LAN", Vector2(448, 44), Vector2(100, 40), Color(0.22, 0.36, 0.52), Control.PRESET_TOP_LEFT)
	lan.name = "LanButton"
	lan.pressed.connect(_online_lan)
	if OS.has_feature("web"):
		lan.text = "LAN нет"
		lan.disabled = true
	online_screen.add_child(lan)
	online_rooms = _make_label("Комнаты появятся после подключения", 15)
	online_rooms.position = Vector2(16, 92)
	online_rooms.size = Vector2(520, 22)
	online_screen.add_child(online_rooms)
	online_room_box = VBoxContainer.new()
	online_room_box.position = Vector2(16, 116)
	online_room_box.size = Vector2(520, 150)
	online_screen.add_child(online_room_box)
	online_code_label = _make_label("", 18)
	online_code_label.name = "JoinCodeLabel"
	online_code_label.position = Vector2(16, 268)
	online_code_label.size = Vector2(280, 24)
	online_code_label.visible = false
	online_screen.add_child(online_code_label)
	lobby_list = _make_label("", 15)
	lobby_list.position = Vector2(16, 292)
	lobby_list.size = Vector2(420, 48)
	lobby_list.visible = false
	online_screen.add_child(lobby_list)
	var ready := _make_button("Готов", Vector2(560, 250), Vector2(120, 40), Color(0.16, 0.46, 0.70), Control.PRESET_TOP_LEFT)
	ready.pressed.connect(_online_ready)
	ready.visible = false
	online_screen.add_child(ready)
	var team := _make_button("Команда", Vector2(688, 250), Vector2(130, 40), Color(0.42, 0.24, 0.28), Control.PRESET_TOP_LEFT)
	team.pressed.connect(_online_team)
	team.visible = false
	online_screen.add_child(team)
	var start := _make_button("Старт", Vector2(560, 298), Vector2(120, 40), Color(0.16, 0.50, 0.78), Control.PRESET_TOP_LEFT)
	start.pressed.connect(_online_start)
	start.visible = false
	online_screen.add_child(start)
	online_lobby_controls = [ready, team, start, online_code_label, lobby_list]
	_build_create_panel()
	_build_code_panel()
	_build_lan_panel()
	var back := _make_button("Назад", Vector2(16, -54), Vector2(120, 40), Color(0.18, 0.34, 0.56), Control.PRESET_BOTTOM_LEFT)
	back.pressed.connect(show_menu)
	online_screen.add_child(back)
	ping_label = _make_label("", 16)
	ping_label.position = Vector2(680, 12)
	ping_label.size = Vector2(140, 24)
	root_control.add_child(ping_label)


func _online_edit(placeholder: String, pos: Vector2, size_value: Vector2) -> LineEdit:
	var edit := LineEdit.new()
	edit.placeholder_text = placeholder
	edit.position = pos
	edit.size = size_value
	edit.add_theme_font_size_override("font_size", 16)
	return edit


func _build_create_panel() -> void:
	online_create_panel = Control.new()
	online_create_panel.visible = false
	online_create_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	online_screen.add_child(online_create_panel)
	online_name_edit = _online_edit("Название комнаты", Vector2(16, 96), Vector2(240, 36))
	online_name_edit.text = "Двор"
	online_create_panel.add_child(online_name_edit)
	online_password_edit = _online_edit("Пароль, если закрытая", Vector2(268, 96), Vector2(220, 36))
	online_create_panel.add_child(online_password_edit)
	for i in 5:
		var size_button := _make_button("%dv%d" % [i + 1, i + 1], Vector2(16 + i * 78, 144), Vector2(70, 36), Color(0.18, 0.38, 0.60), Control.PRESET_TOP_LEFT)
		size_button.pressed.connect(_set_online_team_size.bind(i + 1))
		online_create_panel.add_child(size_button)
	var private_button := _make_button("Закрытая", Vector2(420, 144), Vector2(140, 36), Color(0.28, 0.32, 0.48), Control.PRESET_TOP_LEFT)
	private_button.pressed.connect(_toggle_online_private)
	online_create_panel.add_child(private_button)
	var mode := _make_label("Режим: TDM    Карта: двор", 16)
	mode.position = Vector2(16, 190)
	mode.size = Vector2(360, 24)
	online_create_panel.add_child(mode)
	var confirm := _make_button("Создать комнату", Vector2(16, 224), Vector2(200, 40), Color(0.16, 0.46, 0.78), Control.PRESET_TOP_LEFT)
	confirm.pressed.connect(_online_create)
	online_create_panel.add_child(confirm)


func _build_code_panel() -> void:
	online_code_panel = Control.new()
	online_code_panel.visible = false
	online_code_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	online_screen.add_child(online_code_panel)
	var hint := _make_label("Создайте игру и передайте код друзьям", 16)
	hint.position = Vector2(16, 96)
	hint.size = Vector2(520, 24)
	online_code_panel.add_child(hint)
	online_code_edit = _online_edit("Код из 6 символов", Vector2(16, 132), Vector2(220, 40))
	online_code_edit.name = "JoinCodeEdit"
	online_code_edit.max_length = 6
	online_code_panel.add_child(online_code_edit)
	var join := _make_button("Войти", Vector2(248, 132), Vector2(120, 40), Color(0.16, 0.46, 0.78), Control.PRESET_TOP_LEFT)
	join.pressed.connect(_online_join_code)
	online_code_panel.add_child(join)
	var host := _make_button("Создать игру", Vector2(16, 188), Vector2(180, 40), Color(0.18, 0.40, 0.66), Control.PRESET_TOP_LEFT)
	host.pressed.connect(_online_create_code)
	online_code_panel.add_child(host)


func _build_lan_panel() -> void:
	online_lan_panel = Control.new()
	online_lan_panel.visible = false
	online_lan_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	online_screen.add_child(online_lan_panel)
	var host := _make_button("Создать LAN", Vector2(16, 96), Vector2(160, 40), Color(0.16, 0.46, 0.78), Control.PRESET_TOP_LEFT)
	host.pressed.connect(_lan_host)
	online_lan_panel.add_child(host)
	online_ip_edit = _online_edit("IP адрес", Vector2(188, 96), Vector2(180, 40))
	online_ip_edit.text = "127.0.0.1"
	online_lan_panel.add_child(online_ip_edit)
	var join := _make_button("Войти по IP", Vector2(380, 96), Vector2(150, 40), Color(0.18, 0.40, 0.66), Control.PRESET_TOP_LEFT)
	join.pressed.connect(_lan_join_ip)
	online_lan_panel.add_child(join)


func show_code_panel() -> void:
	if online_ui != null:
		online_ui.show_code()
		return
	_hide_online_panels()
	if online_code_panel:
		online_code_panel.visible = true
	if online_rooms:
		online_rooms.visible = false
	if online_room_box:
		online_room_box.visible = false


func show_online_screen() -> void:
	_hide_phase_screens()
	if menu_panel:
		menu_panel.visible = false
	if online_screen:
		online_screen.visible = true
	if online_ui != null:
		online_ui.show_menu()
		var shot := ""
		if OS.has_feature("web"):
			shot = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('shot') || ''", true))
		if game_settings != null and not bool(game_settings.nickname_chosen) and shot.is_empty():
			online_ui.ask_nickname(String(game_settings.nickname))
	_ensure_session()
	if net_session != null and not bool(net_session.connected):
		var url := ""
		var nick := "Игрок"
		if game_settings != null:
			url = String(game_settings.server_url)
			nick = String(game_settings.nickname)
		if url.is_empty() and OS.has_feature("web"):
			var local_flag := str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('local') || ''", true))
			if local_flag == "1":
				url = "ws://127.0.0.1:9080"
		net_session.connect_to(url, nick)


func _ensure_session() -> void:
	if net_session != null:
		return
	var session_script := load("res://scripts/net_session.gd") as Script
	net_session = session_script.new()
	net_session.name = "NetSession"
	add_child(net_session)
	net_session.status_changed.connect(_online_status)
	net_session.failed.connect(_online_failed)
	net_session.rooms_changed.connect(_on_rooms)
	net_session.lobby_changed.connect(_on_lobby)
	net_session.match_started.connect(_on_online_match_started)
	net_session.snapshot_received.connect(_on_online_snapshot)
	net_session.chat_received.connect(_on_phase3_chat_received)


func _process_online() -> void:
	var session := _active_session()
	if session != null:
		session.poll_session(get_process_delta_time())
		if online_ui != null:
			online_ui.set_ping(int(session.ping_ms))
			online_ui.visible = not online_match
		if ping_label != null:
			ping_label.text = "" if int(session.ping_ms) <= 0 else "%d мс" % int(session.ping_ms)
			ping_label.visible = online_match
	if lan_session != null and online_lan_panel != null and online_lan_panel.visible and online_rooms != null:
		var games: Array = lan_session.discovered_games()
		if not games.is_empty():
			var lines: PackedStringArray = []
			for game in games:
				lines.append("%s  %s" % [game.get("name", "LAN"), game.get("ip", "")])
			online_rooms.text = "\n".join(lines)
			online_rooms.visible = true


func _active_session() -> Node:
	if lan_session != null and bool(lan_session.connected):
		return lan_session
	return net_session


func _hide_online_panels() -> void:
	for panel in [online_create_panel, online_code_panel, online_lan_panel]:
		if panel != null:
			panel.visible = false
	if online_rooms:
		online_rooms.visible = true
	if online_room_box:
		online_room_box.visible = true


func _show_create_panel() -> void:
	_hide_online_panels()
	if online_create_panel:
		online_create_panel.visible = true
	if online_rooms:
		online_rooms.visible = false
	if online_room_box:
		online_room_box.visible = false


func _set_online_team_size(size_value: int) -> void:
	online_team_size = clampi(size_value, 1, 5)
	if online_status:
		online_status.text = "Команда %dv%d" % [online_team_size, online_team_size]


func _toggle_online_private() -> void:
	online_private = not online_private
	if online_status:
		online_status.text = "Закрытая комната" if online_private else "Открытая комната"


func _online_quick() -> void:
	_ensure_session()
	_hide_online_panels()
	net_session.send({"t": "quick", "nick": _nick()})


func _online_create() -> void:
	_ensure_session()
	var room_name := "Двор"
	var password := ""
	if online_name_edit != null and not online_name_edit.text.strip_edges().is_empty():
		room_name = online_name_edit.text.strip_edges()
	if online_password_edit != null:
		password = online_password_edit.text.strip_edges()
	net_session.send({
		"t": "create",
		"name": room_name,
		"nick": _nick(),
		"mode": "tdm",
		"map": "yard",
		"team_size": online_team_size,
		"private": online_private or not password.is_empty(),
		"password": password,
		"relay": false,
	})


func _online_create_code() -> void:
	_ensure_session()
	net_session.send({
		"t": "create",
		"name": "Код",
		"nick": _nick(),
		"team_size": online_team_size,
		"private": true,
		"relay": true,
	})


func _online_join_code() -> void:
	_ensure_session()
	var code := ""
	if online_code_edit != null:
		code = online_code_edit.text.strip_edges()
	if code.is_empty() and OS.has_feature("web"):
		code = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('code') || ''", true))
	if code.is_empty():
		online_status.text = "Введите код из 6 символов"
		return
	net_session.send({"t": "code", "code": code, "nick": _nick()})


func _online_lan() -> void:
	if OS.has_feature("web"):
		online_status.text = "LAN недоступен в браузере"
		return
	_hide_online_panels()
	if online_lan_panel:
		online_lan_panel.visible = true
	_ensure_lan()
	lan_session.poll_session(0.0)
	if lan_session.discovery != null:
		lan_session.discovery.start_listener()
	online_status.text = "LAN: игры рядом появятся сами"


func _ensure_lan() -> void:
	if lan_session != null:
		return
	var lan_script := load("res://scripts/lan_session.gd") as Script
	lan_session = lan_script.new()
	lan_session.name = "LanSession"
	add_child(lan_session)
	lan_session.status_changed.connect(func(text: String): online_status.text = text)
	lan_session.failed.connect(func(text: String): online_status.text = text)
	lan_session.lobby_changed.connect(_on_lobby)
	lan_session.match_started.connect(_on_online_match_started)
	lan_session.snapshot_received.connect(_on_online_snapshot)


func _lan_host() -> void:
	_ensure_lan()
	lan_session.host_game("LAN", _nick(), online_team_size)


func _lan_join_ip() -> void:
	_ensure_lan()
	var address := "127.0.0.1"
	if online_ip_edit != null and not online_ip_edit.text.strip_edges().is_empty():
		address = online_ip_edit.text.strip_edges()
	lan_session.join_game(address, _nick())


func _online_ready() -> void:
	var session := _active_session()
	if session != null:
		session.send({"t": "ready", "ready": true})


func _online_team() -> void:
	var session := _active_session()
	if session != null:
		session.send({"t": "team"})


func _online_start() -> void:
	var session := _active_session()
	if session != null:
		session.send({"t": "start"})


func _nick() -> String:
	if game_settings == null:
		return "Игрок"
	return String(game_settings.nickname)


func _on_rooms(rooms: Array) -> void:
	if online_ui != null:
		online_ui.show_rooms(rooms)
		return
	if online_rooms == null:
		return
	if online_room_box != null:
		for child in online_room_box.get_children():
			child.queue_free()
	if rooms.is_empty():
		online_rooms.text = "Публичных комнат нет"
		return
	online_rooms.text = "Комнаты  ·  пинг %d мс" % (0 if net_session == null else int(net_session.ping_ms))
	for room in rooms:
		var room_id := int(room.get("id", 0))
		var locked := "  пароль" if bool(room.get("locked", false)) else ""
		var label := "%s  %s  %s  %d/%d%s" % [room.get("name", ""), room.get("map", ""), room.get("mode", ""), int(room.get("players", 0)), int(room.get("max", 10)), locked]
		var button := _make_button(label, Vector2.ZERO, Vector2(500, 36), Color(0.16, 0.36, 0.58), Control.PRESET_TOP_LEFT)
		button.pressed.connect(_join_listed_room.bind(room_id))
		if online_room_box != null:
			online_room_box.add_child(button)


func _join_listed_room(room_id: int) -> void:
	_ensure_session()
	var password := ""
	if online_password_edit != null:
		password = online_password_edit.text.strip_edges()
	net_session.send({"t": "join", "room": room_id, "password": password, "nick": _nick()})


func _on_lobby(state: Dictionary) -> void:
	if String(state.get("phase", "")) == "vote" and phase3_ui != null:
		phase3_ui.show_match(true)
		var cards: Array = state.get("cards", [])
		if cards.is_empty():
			cards = MapCatalog.vote_cards(String(state.get("map", "yard")))
		phase3_ui.show_vote(cards, int(state.get("vote_left", 15)))
		set_match_hud_visible(false)
	if online_ui != null:
		var session := _active_session()
		online_ui.show_lobby(state, 0 if session == null else int(session.peer_id))
		return
	_hide_online_panels()
	for control in online_lobby_controls:
		control.visible = true
	if online_code_label != null:
		online_code_label.text = "Код: %s" % String(state.get("code", ""))
	var lines: PackedStringArray = []
	for player in state.get("players", []):
		var team := "синие" if int(player.get("team", 0)) == 0 else "красные"
		var ready_text := "  готов" if bool(player.get("ready", false)) else ""
		lines.append("%s  %s%s%s" % [player.get("nick", ""), team, "  хост" if bool(player.get("host", false)) else "", ready_text])
	if lobby_list != null:
		lobby_list.text = "\n".join(lines)
	if online_status != null:
		online_status.text = "Лобби: %s" % String(state.get("name", ""))


func _on_online_match_started() -> void:
	online_match = true
	set_god_mode(false, false)
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("start_online_match"):
		scene.call("start_online_match")


func _on_online_snapshot(snapshot: Dictionary) -> void:
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("apply_online_snapshot"):
		scene.call("apply_online_snapshot", snapshot)
	if phase3_ui != null and String(snapshot.get("mode", "tdm")) == "rounds":
		phase3_ui.show_match(true)
		var phase := String(snapshot.get("phase", "live"))
		phase3_ui.set_phase(phase, _own_money(snapshot), "")
		var board: Array = snapshot.get("board", [])
		var blue_alive := 0
		var red_alive := 0
		for row in board:
			if bool(row.get("alive", true)):
				if int(row.get("team", 0)) == 0:
					blue_alive += 1
				else:
					red_alive += 1
		var phase_text := "ЗАКУПКА"
		if phase == "live":
			phase_text = "РАУНД %d" % (int(snapshot.get("b", 0)) + int(snapshot.get("r", 0)) + 1)
		elif phase == "end":
			phase_text = "КОНЕЦ РАУНДА"
		set_round_hud(int(snapshot.get("b", 0)), int(snapshot.get("r", 0)), MatchRules.format_timer(float(snapshot.get("tm", 0))), phase_text, blue_alive, red_alive, phase == "buy")
		var banner := String(snapshot.get("banner", ""))
		if phase == "end" and not banner.contains("+"):
			var earned := _own_earn(snapshot)
			if earned > 0 and not banner.is_empty():
				banner = "%s. +%d" % [banner, earned]
		phase3_ui.set_phase(phase, _own_money(snapshot), banner)
		phase3_ui.refresh_score(board, int(session_peer()), _own_team(board), _local_is_host())
		if phase == "buy" and not phase3_ui.buy_panel.visible and not bool(phase3_ui.get_meta("buy_seen", false)):
			phase3_ui.open_buy()
			phase3_ui.set_meta("buy_seen", true)
		elif phase != "buy":
			phase3_ui.set_meta("buy_seen", false)
			phase3_ui.buy_panel.visible = false
		if bool(snapshot.get("over", false)):
			phase3_ui.show_end(String(snapshot.get("win", "")), "MVP: %s" % String(snapshot.get("mvp", "")))
			set_match_hud_visible(false)


func _on_phase3_chat_received(message: Dictionary) -> void:
	if phase3_ui == null:
		return
	var text := String(message.get("text", ""))
	if profanity_filter:
		text = Phase3Rules.clean_chat(text, true)
	if text.is_empty():
		return
	phase3_ui.push_chat(String(message.get("nick", "")), text, String(message.get("channel", "all")))


func _on_phase3_buy(item_id: String) -> void:
	var session := _active_session()
	if online_match and session != null:
		session.send({"t": "buy", "item": item_id})
		return
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("buy_offline"):
		scene.call("buy_offline", item_id)


func _on_phase3_chat(channel: String, text: String) -> void:
	var session := _active_session()
	if online_match and session != null:
		session.send({"t": "chat", "channel": channel, "text": text, "nick": _nick()})
		return
	if phase3_ui != null:
		phase3_ui.push_chat(_nick(), text, channel)


func _on_phase3_vote(map_id: String) -> void:
	var session := _active_session()
	if session != null:
		session.send({"t": "map_vote", "map": map_id})


func _on_phase3_kick(peer_id: int) -> void:
	var session := _active_session()
	if session != null:
		session.send({"t": "kick", "id": peer_id})


func _on_phase3_vote_kick(peer_id: int) -> void:
	var session := _active_session()
	if session != null:
		session.send({"t": "vote_kick", "id": peer_id})


func session_peer() -> int:
	var session := _active_session()
	if session == null:
		return 0
	return int(session.peer_id)


func _own_team(board: Array) -> int:
	var peer := session_peer()
	for row in board:
		if int(row.get("id", 0)) == peer:
			return int(row.get("team", 0))
	return 0


func _local_is_host() -> bool:
	var session := _active_session()
	if session == null:
		return false
	if session.get("relay_host") != null:
		return bool(session.get("relay_host"))
	return false


func _own_money(snapshot: Dictionary) -> int:
	var peer := session_peer()
	for row in snapshot.get("board", []):
		if int(row.get("id", 0)) == peer:
			return int(row.get("money", 0))
	return 0


func _own_earn(snapshot: Dictionary) -> int:
	var peer := session_peer()
	for row in snapshot.get("board", []):
		if int(row.get("id", 0)) == peer:
			return int(row.get("earn", 0))
	return 0


func active_net_session() -> Node:
	return _active_session()


func _online_status(text: String) -> void:
	var mapped := text
	if text == "На связи" or text == "Снова в комнате":
		mapped = "Онлайн"
	elif text.begins_with("Подключение"):
		mapped = "Подключение…"
	elif text.begins_with("Связь потеряна") or text.begins_with("Не удалось"):
		mapped = "Нет соединения с сервером"
	if online_ui != null:
		online_ui.set_status(mapped, mapped == "Нет соединения с сервером")
	elif online_status != null:
		online_status.text = mapped


func _online_failed(text: String) -> void:
	_online_status(text if not text.is_empty() else "Нет соединения с сервером")
	if online_ui != null:
		online_ui.set_status("Нет соединения с сервером", true)


func _online_create_spec(spec: Dictionary) -> void:
	_ensure_session()
	spec["t"] = "create"
	spec["nick"] = _nick()
	net_session.send(spec)


func _online_join_code_value(code: String) -> void:
	_ensure_session()
	if code.length() < 6:
		_online_status("Введите код из 6 символов")
		return
	net_session.send({"t": "code", "code": code, "nick": _nick()})


func _online_refresh() -> void:
	_ensure_session()
	net_session.send({"t": "list"})


func _online_join_room(room_id: int, password: String) -> void:
	_ensure_session()
	net_session.send({"t": "join", "room": room_id, "password": password, "nick": _nick()})


func _online_leave() -> void:
	var session := _active_session()
	if session != null and int(session.room_id) != 0:
		session.send({"t": "leave"})
		session.room_id = 0
	if online_ui != null:
		online_ui.show_menu()
	else:
		show_menu()


func _online_kick(peer_id: int) -> void:
	var session := _active_session()
	if session != null:
		session.send({"t": "kick", "id": peer_id})


func _online_retry() -> void:
	if net_session != null:
		var url := ""
		if game_settings != null:
			url = String(game_settings.server_url)
		if url.is_empty() and OS.has_feature("web"):
			url = "ws://127.0.0.1:9080"
		net_session.connect_to(url, _nick())


func _online_nickname(nick: String) -> void:
	if game_settings == null:
		return
	game_settings.nickname = nick if not nick.is_empty() else "Игрок"
	game_settings.nickname_chosen = true
	game_settings.save_to_disk()
	if net_session != null:
		net_session.nickname = game_settings.nickname


func _lan_join_address(address: String) -> void:
	_ensure_lan()
	lan_session.join_game(address if not address.is_empty() else "127.0.0.1", _nick())


func show_create_room() -> void:
	if online_ui != null:
		online_ui.show_create()


func _on_nickname_changed(value: String) -> void:
	if game_settings == null:
		return
	game_settings.nickname = value.strip_edges()
	game_settings.save_to_disk()


func _on_server_url_changed(value: String) -> void:
	if game_settings == null:
		return
	game_settings.server_url = value.strip_edges()
	game_settings.save_to_disk()


func _build_placeholder(screen: Control, title: String, detail: String) -> void:
	var title_label := _make_label(title, 28)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place_anchored(title_label, Control.PRESET_CENTER, Vector2(-220, -70), Vector2(440, 40))
	screen.add_child(title_label)
	var soon := _make_label("скоро", 22)
	soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	soon.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	_place_anchored(soon, Control.PRESET_CENTER, Vector2(-120, -24), Vector2(240, 32))
	screen.add_child(soon)
	var detail_label := _make_label(detail, 18)
	detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place_anchored(detail_label, Control.PRESET_CENTER, Vector2(-240, 12), Vector2(480, 28))
	screen.add_child(detail_label)
	var back := _make_button("Назад", Vector2(-110, 56), Vector2(220, 56), Color(0.18, 0.38, 0.62), Control.PRESET_CENTER)
	back.pressed.connect(show_menu)
	screen.add_child(back)


func _build_settings_screen() -> void:
	var title := _make_label("Настройки", 26)
	_place_anchored(title, Control.PRESET_TOP_LEFT, Vector2(24, 12), Vector2(220, 36))
	settings_screen.add_child(title)
	var tabs := [
		["Графика", "graphics", "SettingsTabGraphics"],
		["Звук", "sound", "SettingsTabSound"],
		["Управление", "controls", "SettingsTabControls"],
		["Интерфейс", "hud", "SettingsTabHud"],
		["Игра", "game", "SettingsTabGame"],
	]
	settings_tab_buttons.clear()
	settings_tab_ids.clear()
	for i in tabs.size():
		var tab := _make_button(String(tabs[i][0]), Vector2(24 + i * 128, 52), Vector2(140, 44), Color(0.16, 0.36, 0.60), Control.PRESET_TOP_LEFT)
		tab.name = String(tabs[i][2])
		tab.clip_text = false
		tab.pressed.connect(_show_settings_tab.bind(String(tabs[i][1])))
		settings_screen.add_child(tab)
		settings_tab_buttons.append(tab)
		settings_tab_ids.append(String(tabs[i][1]))
	graphics_tab = Control.new()
	graphics_tab.name = "GraphicsTab"
	graphics_tab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	graphics_tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_screen.add_child(graphics_tab)
	_add_tab_label(graphics_tab, "Качество", Vector2(24, 104))
	var qualities := [
		["Очень низко", "very_low", "QualityVeryLow"],
		["Низко", "low", "QualityLow"],
		["Средне", "medium", "QualityMedium"],
		["Высоко", "high", "QualityHigh"],
		["Ультра", "ultra", "QualityUltra"],
		["Авто", "auto", "QualityAuto"],
	]
	for i in qualities.size():
		var col := i % 3
		var row := int(i / 3)
		var button := _make_button(String(qualities[i][0]), Vector2(24 + col * 168, 140 + row * 46), Vector2(158, 42), Color(0.18, 0.42, 0.70), Control.PRESET_TOP_LEFT)
		button.name = String(qualities[i][2])
		button.pressed.connect(_set_quality.bind(String(qualities[i][1])))
		graphics_tab.add_child(button)
	var auto_label := _make_label("", 16)
	auto_label.name = "AutoPresetLabel"
	auto_label.position = Vector2(530, 144)
	auto_label.size = Vector2(280, 72)
	auto_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	graphics_tab.add_child(auto_label)
	var shadows_button := _make_button("Тени", Vector2(24, 242), Vector2(120, 40), Color(0.20, 0.38, 0.58), Control.PRESET_TOP_LEFT)
	shadows_button.name = "ShadowsButton"
	shadows_button.pressed.connect(_toggle_shadows)
	graphics_tab.add_child(shadows_button)
	var fps_caption := _make_label("Кадры", 18)
	fps_caption.name = "FpsCaption"
	fps_caption.position = Vector2(156, 248)
	fps_caption.size = Vector2(72, 28)
	fps_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	graphics_tab.add_child(fps_caption)
	var fps_x := 230
	for fps_value in [30, 60, 90, 120]:
		var fps_button := _make_button(str(fps_value), Vector2(fps_x, 242), Vector2(64, 40), Color(0.16, 0.40, 0.66), Control.PRESET_TOP_LEFT)
		fps_button.name = "Fps%d" % fps_value
		fps_button.pressed.connect(_set_fps.bind(fps_value))
		graphics_tab.add_child(fps_button)
		fps_x += 70
	var dyn_button := _make_button("Динамика: вкл", Vector2(24, 294), Vector2(168, 40), Color(0.16, 0.38, 0.58), Control.PRESET_TOP_LEFT)
	dyn_button.name = "DynResButton"
	dyn_button.pressed.connect(_toggle_dynamic_resolution)
	graphics_tab.add_child(dyn_button)
	var fps_toggle := _make_button("Счётчик FPS: выкл", Vector2(202, 294), Vector2(196, 40), Color(0.16, 0.38, 0.58), Control.PRESET_TOP_LEFT)
	fps_toggle.name = "FpsCounterButton"
	fps_toggle.pressed.connect(_toggle_fps_counter)
	graphics_tab.add_child(fps_toggle)
	var fps_details := _make_button("мс и масштаб", Vector2(408, 294), Vector2(160, 40), Color(0.16, 0.38, 0.58), Control.PRESET_TOP_LEFT)
	fps_details.name = "FpsDetailsButton"
	fps_details.pressed.connect(_toggle_fps_details)
	graphics_tab.add_child(fps_details)

	var sound_tab := Control.new()
	sound_tab.name = "SoundTab"
	sound_tab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_screen.add_child(sound_tab)
	_add_volume_slider(sound_tab, "Общая", 112, "master")
	_add_volume_slider(sound_tab, "Эффекты", 168, "sfx")
	_add_volume_slider(sound_tab, "Музыка", 224, "music")

	var controls_tab := Control.new()
	controls_tab.name = "ControlsTab"
	controls_tab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_screen.add_child(controls_tab)
	_add_tab_label(controls_tab, "Чувствительность камеры", Vector2(36, 112))
	var sens := HSlider.new()
	sens.position = Vector2(36, 148)
	sens.size = Vector2(360, 28)
	sens.min_value = 0.5
	sens.max_value = 3.0
	sens.step = 0.1
	sens.value = camera_sensitivity_multiplier
	sens.value_changed.connect(_on_sensitivity_changed)
	controls_tab.add_child(sens)
	var assist := _make_button("Помощь прицела", Vector2(36, 196), Vector2(220, 48), Color(0.18, 0.40, 0.64), Control.PRESET_TOP_LEFT)
	assist.name = "AimAssistButton"
	assist.pressed.connect(_toggle_aim_assist)
	controls_tab.add_child(assist)
	var stick := _make_button("Джойстик", Vector2(272, 196), Vector2(220, 48), Color(0.18, 0.40, 0.64), Control.PRESET_TOP_LEFT)
	stick.name = "JoystickButton"
	stick.pressed.connect(_toggle_joystick_mode)
	controls_tab.add_child(stick)

	var hud_tab := Control.new()
	hud_tab.name = "HudTab"
	hud_tab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_screen.add_child(hud_tab)
	var editor_button := _make_button("Редактор интерфейса", Vector2(36, 120), Vector2(280, 56), Color(0.16, 0.46, 0.78), Control.PRESET_TOP_LEFT)
	editor_button.pressed.connect(show_hud_editor)
	hud_tab.add_child(editor_button)

	var game_tab := Control.new()
	game_tab.name = "GameTab"
	game_tab.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_screen.add_child(game_tab)
	_add_tab_label(game_tab, "Сложность ботов", Vector2(36, 112))
	var diffs := ["easy", "normal", "hard", "expert"]
	for i in diffs.size():
		var diff_button := _make_button(BotDifficulty.label(diffs[i]), Vector2(36 + i * 130, 144), Vector2(122, 48), Color(0.20, 0.36, 0.58), Control.PRESET_TOP_LEFT)
		diff_button.pressed.connect(_set_difficulty.bind(diffs[i]))
		game_tab.add_child(diff_button)
	_add_tab_label(game_tab, "Ник", Vector2(36, 268))
	var nick_edit := LineEdit.new()
	nick_edit.name = "NicknameEdit"
	nick_edit.position = Vector2(90, 264)
	nick_edit.size = Vector2(180, 36)
	nick_edit.text = "Игрок" if game_settings == null else String(game_settings.nickname)
	nick_edit.text_changed.connect(_on_nickname_changed)
	game_tab.add_child(nick_edit)
	_add_tab_label(game_tab, "Сервер", Vector2(290, 268))
	var server_edit := LineEdit.new()
	server_edit.name = "ServerUrlEdit"
	server_edit.position = Vector2(370, 264)
	server_edit.size = Vector2(360, 36)
	server_edit.placeholder_text = "wss://…"
	server_edit.text = "" if game_settings == null else String(game_settings.server_url)
	server_edit.text_changed.connect(_on_server_url_changed)
	game_tab.add_child(server_edit)
	var filter_button := _make_button("Фильтр чата", Vector2(270, 212), Vector2(180, 52), Color(0.20, 0.38, 0.58), Control.PRESET_TOP_LEFT)
	filter_button.name = "ProfanityFilter"
	filter_button.pressed.connect(func():
		profanity_filter = not profanity_filter
		if phase3_ui != null:
			phase3_ui.filter_on = profanity_filter
		filter_button.text = "Фильтр чата" if profanity_filter else "Фильтр: выкл"
	)
	game_tab.add_child(filter_button)
	god_button = _make_button("Бессмертие", Vector2(36, 212), Vector2(220, 52), Color(0.22, 0.40, 0.62), Control.PRESET_TOP_LEFT)
	god_button.toggle_mode = true
	god_button.toggled.connect(_on_god_toggled)
	game_tab.add_child(god_button)
	ui_action_buttons.append(god_button)
	_refresh_god_ui()

	var close := _make_button("Назад", Vector2(-150, 12), Vector2(126, 44), Color(0.18, 0.34, 0.56), Control.PRESET_TOP_RIGHT)
	close.pressed.connect(_close_settings)
	settings_screen.add_child(close)
	_fit_settings_tabs()
	_show_settings_tab("graphics")
	_refresh_settings_labels()


func _add_tab_label(parent: Control, text_value: String, pos: Vector2) -> void:
	var label := _make_label(text_value, 18)
	label.position = pos
	label.size = Vector2(280, 28)
	parent.add_child(label)


func _add_volume_slider(parent: Control, title: String, y: float, kind: String) -> void:
	_add_tab_label(parent, title, Vector2(36, y))
	var slider := HSlider.new()
	slider.position = Vector2(180, y)
	slider.size = Vector2(320, 28)
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	if game_settings != null:
		if kind == "master":
			slider.value = float(game_settings.master_volume)
		elif kind == "music":
			slider.value = float(game_settings.music_volume)
		else:
			slider.value = float(game_settings.sfx_volume)
	slider.value_changed.connect(_on_volume_changed.bind(kind))
	parent.add_child(slider)


func _show_settings_tab(tab_name: String) -> void:
	if settings_screen == null:
		return
	active_settings_tab = tab_name
	for child in settings_screen.get_children():
		if child is Control and String(child.name).ends_with("Tab") and not String(child.name).begins_with("SettingsTab"):
			child.visible = String(child.name) == _tab_node_name(tab_name)
	_refresh_settings_labels()


func _fit_settings_tabs() -> void:
	if settings_tab_buttons.is_empty():
		return
	var view_width := get_viewport().get_visible_rect().size.x
	var left := 16.0
	var right := view_width - 16.0
	var gap := 8.0
	var count := settings_tab_buttons.size()
	var width := maxf(132.0, (right - left - gap * float(count - 1)) / float(count))
	for i in count:
		var tab := settings_tab_buttons[i]
		tab.set_anchors_preset(Control.PRESET_TOP_LEFT)
		tab.position = Vector2(left + float(i) * (width + gap), 66.0)
		tab.size = Vector2(width, 42)
		tab.custom_minimum_size = Vector2(width, 42)
		tab.add_theme_constant_override("h_separation", 8)
		var font_size := 18
		var face := tab.get_theme_font("font")
		if face != null:
			while font_size > 14 and face.get_string_size(tab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width - 36.0:
				font_size -= 1
		tab.add_theme_font_size_override("font_size", font_size)


func _tab_node_name(tab_name: String) -> String:
	match tab_name:
		"sound":
			return "SoundTab"
		"controls":
			return "ControlsTab"
		"hud":
			return "HudTab"
		"game":
			return "GameTab"
		_:
			return "GraphicsTab"


func _close_settings() -> void:
	if match_hud_visible:
		_hide_phase_screens()
		set_match_hud_visible(true)
	else:
		show_menu()


func _set_quality(value: String) -> void:
	if game_settings == null:
		return
	game_settings.quality = value
	if value == "very_low":
		game_settings.fps_limit = 30
	elif int(game_settings.fps_limit) == 30 and value != "very_low":
		game_settings.fps_limit = 60
	_save_settings()
	_refresh_settings_labels()


func _toggle_shadows() -> void:
	if game_settings == null:
		return
	game_settings.shadows = not bool(game_settings.shadows)
	_save_settings()
	_refresh_settings_labels()


func _set_fps(value: int) -> void:
	if game_settings == null:
		return
	game_settings.fps_limit = value
	_save_settings()
	_refresh_settings_labels()


func _toggle_dynamic_resolution() -> void:
	if game_settings == null:
		return
	game_settings.dynamic_resolution = not bool(game_settings.dynamic_resolution)
	_save_settings()
	_refresh_settings_labels()


func _toggle_fps_counter() -> void:
	if game_settings == null:
		return
	game_settings.show_fps = not bool(game_settings.show_fps)
	_save_settings()
	_refresh_settings_labels()
	_refresh_fps_counter_visibility()


func _toggle_fps_details() -> void:
	if game_settings == null:
		return
	game_settings.show_fps_details = not bool(game_settings.show_fps_details)
	_save_settings()
	_refresh_settings_labels()


func refresh_graphics_labels() -> void:
	_refresh_settings_labels()


func _refresh_fps_counter_visibility() -> void:
	if fps_counter == null:
		return
	var show := game_settings != null and bool(game_settings.show_fps) and match_hud_visible
	fps_counter.visible = show


func _update_fps_counter(delta: float) -> void:
	if fps_counter == null or not fps_counter.visible:
		return
	_fps_refresh -= delta
	if _fps_refresh > 0.0:
		return
	_fps_refresh = 0.5
	var fps := Engine.get_frames_per_second()
	var text := "FPS %d" % int(round(fps))
	if game_settings != null and bool(game_settings.show_fps_details):
		var frame_ms := 0.0 if fps <= 0.0 else 1000.0 / fps
		var scale := 1.0
		var scene := get_tree().current_scene
		if scene != null:
			var runtime := scene.get_node_or_null("GraphicsRuntime")
			if runtime != null and runtime.has_method("current_scale"):
				scale = float(runtime.call("current_scale"))
		text = "FPS %d  %.1fms  %.2f" % [int(round(fps)), frame_ms, scale]
	fps_counter.text = text


func _toggle_aim_assist() -> void:
	if game_settings == null:
		return
	game_settings.aim_assist = not bool(game_settings.aim_assist)
	_save_settings()
	_refresh_settings_labels()


func _toggle_joystick_mode() -> void:
	if game_settings == null:
		return
	game_settings.joystick_floating = not bool(game_settings.joystick_floating)
	_save_settings()
	_refresh_settings_labels()


func _set_difficulty(value: String) -> void:
	if game_settings == null:
		return
	game_settings.bot_difficulty = BotDifficulty.normalize(value)
	setup_difficulty = String(game_settings.bot_difficulty)
	_save_settings()


func _on_volume_changed(value: float, kind: String) -> void:
	if game_settings == null:
		return
	if kind == "master":
		game_settings.master_volume = value
	elif kind == "music":
		game_settings.music_volume = value
	else:
		game_settings.sfx_volume = value
	_save_settings()


func _refresh_settings_labels() -> void:
	if settings_screen == null or game_settings == null:
		return
	var shadows_button := settings_screen.find_child("ShadowsButton", true, false) as Button
	if shadows_button:
		shadows_button.text = "Тени: вкл" if bool(game_settings.shadows) else "Тени: выкл"
	var assist := settings_screen.find_child("AimAssistButton", true, false) as Button
	if assist:
		assist.text = "Прицел: вкл" if bool(game_settings.aim_assist) else "Прицел: выкл"
	var stick := settings_screen.find_child("JoystickButton", true, false) as Button
	if stick:
		stick.text = "Джойстик: плавающий" if bool(game_settings.joystick_floating) else "Джойстик: фикс."
	for i in settings_tab_buttons.size():
		var selected := settings_tab_ids[i] == active_settings_tab
		UiKit.style_choice(settings_tab_buttons[i], Color(0.16, 0.36, 0.60), selected, settings_tab_buttons[i].get_theme_font_size("font_size"))
	_mark_choice(settings_screen.find_child("QualityVeryLow", true, false) as Button, String(game_settings.quality) == "very_low", Color(0.18, 0.42, 0.70))
	_mark_choice(settings_screen.find_child("QualityLow", true, false) as Button, String(game_settings.quality) == "low", Color(0.18, 0.42, 0.70))
	_mark_choice(settings_screen.find_child("QualityMedium", true, false) as Button, String(game_settings.quality) == "medium", Color(0.18, 0.42, 0.70))
	_mark_choice(settings_screen.find_child("QualityHigh", true, false) as Button, String(game_settings.quality) == "high", Color(0.18, 0.42, 0.70))
	_mark_choice(settings_screen.find_child("QualityUltra", true, false) as Button, String(game_settings.quality) == "ultra", Color(0.18, 0.42, 0.70))
	_mark_choice(settings_screen.find_child("QualityAuto", true, false) as Button, String(game_settings.quality) == "auto", Color(0.18, 0.42, 0.70))
	var refresh_hz := 60.0
	var detect := load("res://scripts/device_detect.gd")
	if detect != null:
		refresh_hz = float(detect.read_refresh_hz())
		var supported: Array = detect.supported_fps_targets(refresh_hz)
		for fps_value in [30, 60, 90, 120]:
			var fps_button := settings_screen.find_child("Fps%d" % fps_value, true, false) as Button
			if fps_button != null:
				fps_button.visible = supported.has(fps_value)
	_mark_choice(settings_screen.find_child("Fps30", true, false) as Button, int(game_settings.fps_limit) == 30, Color(0.16, 0.40, 0.66))
	_mark_choice(settings_screen.find_child("Fps60", true, false) as Button, int(game_settings.fps_limit) == 60, Color(0.16, 0.40, 0.66))
	_mark_choice(settings_screen.find_child("Fps90", true, false) as Button, int(game_settings.fps_limit) == 90, Color(0.16, 0.40, 0.66))
	_mark_choice(settings_screen.find_child("Fps120", true, false) as Button, int(game_settings.fps_limit) == 120, Color(0.16, 0.40, 0.66))
	_mark_choice(shadows_button, bool(game_settings.shadows), Color(0.20, 0.38, 0.58))
	var dyn_button := settings_screen.find_child("DynResButton", true, false) as Button
	if dyn_button != null:
		dyn_button.text = "Динамика: вкл" if bool(game_settings.dynamic_resolution) else "Динамика: выкл"
	var fps_toggle := settings_screen.find_child("FpsCounterButton", true, false) as Button
	if fps_toggle != null:
		fps_toggle.text = "Счётчик FPS: вкл" if bool(game_settings.show_fps) else "Счётчик FPS: выкл"
	_mark_choice(dyn_button, bool(game_settings.dynamic_resolution), Color(0.16, 0.38, 0.58))
	_mark_choice(fps_toggle, bool(game_settings.show_fps), Color(0.16, 0.38, 0.58))
	_mark_choice(settings_screen.find_child("FpsDetailsButton", true, false) as Button, bool(game_settings.show_fps_details), Color(0.16, 0.38, 0.58))
	var auto_label := settings_screen.find_child("AutoPresetLabel", true, false) as Label
	if auto_label != null:
		var profile := load("res://scripts/graphics_profile.gd")
		var resolved := String(game_settings.resolved_quality)
		if String(game_settings.quality) == "auto":
			auto_label.text = "Авто: %s" % (profile.label_for(resolved) if profile != null else resolved)
		else:
			auto_label.text = profile.label_for(String(game_settings.quality)) if profile != null else String(game_settings.quality)


func _mark_choice(button: Button, selected: bool, fill: Color) -> void:
	if button == null:
		return
	UiKit.style_choice(button, fill, selected, button.get_theme_font_size("font_size"))


func choice_is_highlighted(node_name: String) -> bool:
	var button := find_child(node_name, true, false) as Button
	if button == null or not button.has_meta("choice_selected"):
		return false
	return bool(button.get_meta("choice_selected"))


func _build_setup_screen() -> void:
	var title := _make_label("Матч с ботами", 26)
	_place_anchored(title, Control.PRESET_TOP_LEFT, Vector2(24, 8), Vector2(320, 34))
	setup_screen.add_child(title)
	var waves := _make_button("Волны", Vector2(24, 42), Vector2(156, 64), Color(0.16, 0.46, 0.82), Control.PRESET_TOP_LEFT)
	waves.name = "SetupModeWaves"
	waves.pressed.connect(_set_setup_mode.bind("waves"))
	setup_screen.add_child(waves)
	ui_action_buttons.append(waves)
	var tdm := _make_button("Команда на команду", Vector2(188, 42), Vector2(200, 64), Color(0.72, 0.22, 0.28), Control.PRESET_TOP_LEFT)
	tdm.name = "SetupModeTdm"
	tdm.pressed.connect(_set_setup_mode.bind("tdm"))
	setup_screen.add_child(tdm)
	ui_action_buttons.append(tdm)
	var rounds := _make_button("Раунды", Vector2(456, 42), Vector2(120, 64), Color(0.46, 0.28, 0.62), Control.PRESET_TOP_LEFT)
	rounds.name = "SetupModeRounds"
	rounds.pressed.connect(_set_setup_mode.bind("rounds"))
	setup_screen.add_child(rounds)
	ui_action_buttons.append(rounds)
	var maps: Array = MapCatalog.all_maps()
	for i in maps.size():
		var row: Dictionary = maps[i]
		var map_card := _make_button(String(row.label), Vector2(16 + i * 164, 112), Vector2(156, 70), Color(0.18, 0.40, 0.62), Control.PRESET_TOP_LEFT)
		map_card.name = "SetupMap" if i == 0 else "SetupMap_%s" % String(row.id)
		var preview := TextureRect.new()
		var preview_path := String(row.preview)
		if ResourceLoader.exists(preview_path):
			preview.texture = load(preview_path) as Texture2D
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		preview.position = Vector2(6, 4)
		preview.size = Vector2(144, 38)
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		map_card.add_child(preview)
		map_card.text = ""
		var map_name := _make_label(String(row.label), 11)
		map_name.position = Vector2(4, 44)
		map_name.size = Vector2(148, 22)
		map_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		map_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		map_card.add_child(map_name)
		# Phase 1 setup check reads button text, so keep the yard name on that card.
		if String(row.id) == "yard":
			map_card.text = String(row.label)
			map_card.add_theme_color_override("font_color", Color(1, 1, 1, 0))
			map_card.add_theme_color_override("font_hover_color", Color(1, 1, 1, 0))
			map_card.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 0))
		var chosen := String(row.id)
		map_card.pressed.connect(_set_setup_map.bind(chosen))
		setup_screen.add_child(map_card)
	var size_label := _make_label("Состав", 18)
	size_label.name = "TeamSizeLabel"
	size_label.position = Vector2(24, 188)
	size_label.size = Vector2(220, 22)
	setup_screen.add_child(size_label)
	for i in range(1, 6):
		var size_button := _make_button("%dv%d" % [i, i], Vector2(24 + (i - 1) * 78, 210), Vector2(72, 36), Color(0.18, 0.38, 0.62), Control.PRESET_TOP_LEFT)
		size_button.name = "SetupSize%d" % i
		size_button.pressed.connect(_set_team_size.bind(i))
		setup_screen.add_child(size_button)
	var diff_label := _make_label("Сложность", 18)
	diff_label.position = Vector2(430, 188)
	diff_label.size = Vector2(180, 22)
	setup_screen.add_child(diff_label)
	var diffs := ["easy", "normal", "hard", "expert"]
	var diff_names := ["SetupDiffEasy", "SetupDiffNormal", "SetupDiffHard", "SetupDiffExpert"]
	for i in diffs.size():
		var diff_button := _make_button(BotDifficulty.label(diffs[i]), Vector2(430 + (i % 2) * 196, 210 + int(i / 2) * 38), Vector2(188, 34), Color(0.20, 0.36, 0.58), Control.PRESET_TOP_LEFT)
		diff_button.name = diff_names[i]
		diff_button.pressed.connect(_set_setup_difficulty.bind(diffs[i]))
		setup_screen.add_child(diff_button)
	var limit_label := _make_label("Лимит убийств", 18)
	limit_label.position = Vector2(24, 252)
	limit_label.size = Vector2(220, 22)
	setup_screen.add_child(limit_label)
	var limits := [10, 25, 50]
	for i in limits.size():
		var limit_button := _make_button(str(limits[i]), Vector2(24 + i * 78, 274), Vector2(72, 34), Color(0.18, 0.34, 0.56), Control.PRESET_TOP_LEFT)
		limit_button.name = "SetupLimit%d" % limits[i]
		limit_button.pressed.connect(_set_setup_limit.bind(limits[i]))
		setup_screen.add_child(limit_button)
	var time_label := _make_label("Время", 18)
	time_label.position = Vector2(430, 286)
	time_label.size = Vector2(160, 22)
	setup_screen.add_child(time_label)
	var times := [3, 5, 10]
	for i in times.size():
		var time_button := _make_button("%d мин" % times[i], Vector2(430 + i * 130, 308), Vector2(122, 32), Color(0.18, 0.34, 0.56), Control.PRESET_TOP_LEFT)
		time_button.name = "SetupTime%d" % times[i]
		time_button.pressed.connect(_set_setup_time.bind(float(times[i]) * 60.0))
		setup_screen.add_child(time_button)
	var start := _make_button("Начать", Vector2(-168, -46), Vector2(148, 40), Color(0.16, 0.50, 0.78), Control.PRESET_BOTTOM_RIGHT)
	start.pressed.connect(_start_setup_match)
	setup_screen.add_child(start)
	var back := _make_button("Назад", Vector2(24, -46), Vector2(128, 40), Color(0.18, 0.34, 0.56), Control.PRESET_BOTTOM_LEFT)
	back.pressed.connect(show_menu)
	setup_screen.add_child(back)
	_refresh_setup_labels()


func _set_setup_map(map_id: String) -> void:
	setup_map = MapCatalog.sanitize(map_id)
	_refresh_setup_labels()


func _set_setup_mode(mode: String) -> void:
	setup_mode = mode
	_refresh_setup_labels()


func _set_team_size(value: int) -> void:
	setup_team_size = value
	_refresh_setup_labels()


func _set_setup_difficulty(value: String) -> void:
	setup_difficulty = BotDifficulty.normalize(value)
	_refresh_setup_labels()


func _set_setup_limit(value: int) -> void:
	setup_kill_limit = value
	_refresh_setup_labels()


func _set_setup_time(value: float) -> void:
	setup_duration = value
	_refresh_setup_labels()


func _refresh_setup_labels() -> void:
	if setup_screen == null:
		return
	_mark_choice(setup_screen.find_child("SetupModeWaves", true, false) as Button, setup_mode == "waves", Color(0.16, 0.46, 0.82))
	_mark_choice(setup_screen.find_child("SetupModeTdm", true, false) as Button, setup_mode == "tdm", Color(0.72, 0.22, 0.28))
	_mark_choice(setup_screen.find_child("SetupModeRounds", true, false) as Button, setup_mode == "rounds", Color(0.46, 0.28, 0.62))
	for row in MapCatalog.all_maps():
		var node_name := "SetupMap" if String(row.id) == "yard" else "SetupMap_%s" % String(row.id)
		_mark_choice(setup_screen.find_child(node_name, true, false) as Button, setup_map == String(row.id), Color(0.18, 0.40, 0.62))
	for i in range(1, 6):
		_mark_choice(setup_screen.find_child("SetupSize%d" % i, true, false) as Button, setup_team_size == i, Color(0.18, 0.38, 0.62))
	_mark_choice(setup_screen.find_child("SetupDiffEasy", true, false) as Button, setup_difficulty == "easy", Color(0.20, 0.36, 0.58))
	_mark_choice(setup_screen.find_child("SetupDiffNormal", true, false) as Button, setup_difficulty == "normal", Color(0.20, 0.36, 0.58))
	_mark_choice(setup_screen.find_child("SetupDiffHard", true, false) as Button, setup_difficulty == "hard", Color(0.20, 0.36, 0.58))
	_mark_choice(setup_screen.find_child("SetupDiffExpert", true, false) as Button, setup_difficulty == "expert", Color(0.20, 0.36, 0.58))
	for limit_value in [10, 25, 50]:
		_mark_choice(setup_screen.find_child("SetupLimit%d" % limit_value, true, false) as Button, setup_kill_limit == limit_value, Color(0.18, 0.34, 0.56))
	_mark_choice(setup_screen.find_child("SetupTime3", true, false) as Button, setup_duration < 200.0, Color(0.18, 0.34, 0.56))
	_mark_choice(setup_screen.find_child("SetupTime5", true, false) as Button, setup_duration >= 200.0 and setup_duration < 400.0, Color(0.18, 0.34, 0.56))
	_mark_choice(setup_screen.find_child("SetupTime10", true, false) as Button, setup_duration >= 400.0, Color(0.18, 0.34, 0.56))


func _start_setup_match() -> void:
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method("start_configured_match"):
		return
	scene.call("start_configured_match", {
		"mode": setup_mode,
		"map": setup_map,
		"team_size": setup_team_size,
		"difficulty": setup_difficulty,
		"kill_limit": setup_kill_limit,
		"duration": setup_duration,
		"wave_goal": 5,
	})


func _build_editor_screen() -> void:
	var title := _make_label("Редактор", 20)
	_place_anchored(title, Control.PRESET_TOP_LEFT, Vector2(16, 8), Vector2(140, 28))
	editor_screen.add_child(title)
	editor_hint = _make_label("Перетащи кнопку, чтобы переместить", 16)
	editor_hint.name = "EditorHint"
	editor_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place_anchored(editor_hint, Control.PRESET_CENTER_BOTTOM, Vector2(-220, -36), Vector2(440, 24))
	editor_screen.add_child(editor_hint)
	var reset := _make_button("Сброс", Vector2(16, 88), Vector2(92, 42), Color(0.28, 0.32, 0.46), Control.PRESET_TOP_LEFT)
	reset.pressed.connect(_reset_hud_layout)
	editor_screen.add_child(reset)
	var save := _make_button("Сохранить", Vector2(114, 88), Vector2(128, 42), Color(0.16, 0.46, 0.78), Control.PRESET_TOP_LEFT)
	save.pressed.connect(_save_hud_layout)
	editor_screen.add_child(save)
	var back := _make_button("Назад", Vector2(248, 88), Vector2(92, 42), Color(0.18, 0.34, 0.56), Control.PRESET_TOP_LEFT)
	back.pressed.connect(show_settings_screen)
	editor_screen.add_child(back)
	editor_chrome = [reset, save, back]

	editor_panel = Panel.new()
	editor_panel.name = "EditorSelectionPanel"
	editor_panel.position = Vector2(356, 88)
	editor_panel.size = Vector2(228, 118)
	editor_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	editor_panel.add_theme_stylebox_override("panel", UiKit.icy_button_style(Color(0.10, 0.22, 0.38, 0.94)))
	editor_screen.add_child(editor_panel)
	editor_chrome.append(editor_panel)

	editor_size_label = _make_label("Размер 100%", 16)
	editor_size_label.name = "EditorSizeLabel"
	editor_size_label.position = Vector2(12, 8)
	editor_size_label.size = Vector2(200, 22)
	editor_panel.add_child(editor_size_label)
	editor_size_slider = HSlider.new()
	editor_size_slider.name = "EditorSize"
	editor_size_slider.position = Vector2(12, 32)
	editor_size_slider.size = Vector2(204, 22)
	editor_size_slider.min_value = 0.5
	editor_size_slider.max_value = 2.0
	editor_size_slider.step = 0.05
	editor_size_slider.value = 1.0
	editor_size_slider.value_changed.connect(_on_editor_size)
	editor_panel.add_child(editor_size_slider)

	editor_opacity_label = _make_label("Прозрачность 100%", 16)
	editor_opacity_label.name = "EditorOpacityLabel"
	editor_opacity_label.position = Vector2(12, 58)
	editor_opacity_label.size = Vector2(204, 22)
	editor_panel.add_child(editor_opacity_label)
	editor_opacity_slider = HSlider.new()
	editor_opacity_slider.name = "EditorOpacity"
	editor_opacity_slider.position = Vector2(12, 82)
	editor_opacity_slider.size = Vector2(204, 22)
	editor_opacity_slider.min_value = 0.25
	editor_opacity_slider.max_value = 1.0
	editor_opacity_slider.step = 0.05
	editor_opacity_slider.value = 1.0 if game_settings == null else float(game_settings.hud_opacity)
	editor_opacity_slider.value_changed.connect(_on_editor_opacity)
	editor_panel.add_child(editor_opacity_slider)

	editor_outline = Panel.new()
	editor_outline.name = "EditorOutline"
	editor_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var outline_style := StyleBoxFlat.new()
	outline_style.bg_color = Color(1, 1, 1, 0.0)
	outline_style.border_color = Color(1.0, 0.86, 0.28, 1.0)
	outline_style.set_border_width_all(4)
	outline_style.set_corner_radius_all(18)
	editor_outline.add_theme_stylebox_override("panel", outline_style)
	editor_outline.visible = false
	root_control.add_child(editor_outline)

	# The dim layer must not block dragging the HUD buttons underneath.
	var dim := editor_screen.get_child(0) as ColorRect
	if dim:
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dim.color = Color(0.04, 0.10, 0.18, 0.18)
	_refresh_editor_panel()


func _handle_editor_input(event: InputEvent) -> void:
	var point := Vector2.ZERO
	var pressed := false
	var released := false
	var dragging := false
	if event is InputEventScreenTouch:
		point = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		point = event.position
		pressed = event.pressed
		released = not event.pressed
	elif event is InputEventScreenDrag:
		point = event.position
		dragging = true
	elif event is InputEventMouseMotion and editor_dragging != "":
		point = event.position
		dragging = true
	else:
		return
	if pressed:
		if _editor_chrome_hit(point):
			editor_dragging = ""
			return
		editor_dragging = _editor_hit(point)
		if editor_dragging != "":
			_select_editor_target(editor_dragging)
	elif dragging and editor_dragging != "":
		_move_hud_item(editor_dragging, point)
	elif released:
		editor_dragging = ""


func _editor_chrome_hit(point: Vector2) -> bool:
	for control in editor_chrome:
		if control != null and control.visible and control.get_global_rect().has_point(point):
			return true
	return false


func _editor_hit(point: Vector2) -> String:
	var pairs := {
		"joystick": joystick_base,
		"throw": throw_button,
		"run": quick_run_button,
		"menu": menu_button,
		"scoreboard": tdm_panel,
		"buy": phase3_buy_button,
		"scorebtn": phase3_score_button,
		"chatbtn": phase3_chat_button,
	}
	for id in pairs:
		var control: Control = pairs[id]
		if control != null and control.visible and control.get_global_rect().grow(12.0).has_point(point):
			return String(id)
	return ""


func _editor_control(id: String) -> Control:
	match id:
		"joystick":
			return joystick_base
		"throw":
			return throw_button
		"run":
			return quick_run_button
		"menu":
			return menu_button
		"scoreboard":
			return tdm_panel
		"buy":
			return phase3_buy_button
		"scorebtn":
			return phase3_score_button
		"chatbtn":
			return phase3_chat_button
		_:
			return null


func _select_editor_target(id: String) -> void:
	editor_target = id
	_refresh_editor_panel()
	_update_editor_outline()


func _refresh_editor_panel() -> void:
	if editor_panel == null:
		return
	var selected := editor_target != "" and _editor_control(editor_target) != null
	editor_panel.visible = selected and editor_screen != null and editor_screen.visible
	if not selected or game_settings == null:
		return
	var entry: Dictionary = game_settings.hud_entry(editor_target)
	var scale_value := clampf(float(entry.get("scale", 1.0)), 0.5, 2.0)
	if editor_size_slider:
		editor_size_slider.set_value_no_signal(scale_value)
	if editor_size_label:
		editor_size_label.text = "Размер %d%%" % int(round(scale_value * 100.0))
	var opacity := clampf(float(game_settings.hud_opacity), 0.25, 1.0)
	if editor_opacity_slider:
		editor_opacity_slider.set_value_no_signal(opacity)
	if editor_opacity_label:
		editor_opacity_label.text = "Прозрачность %d%%" % int(round(opacity * 100.0))


func _update_editor_outline() -> void:
	if editor_outline == null:
		return
	var editor_open := editor_screen != null and editor_screen.visible
	var control := _editor_control(editor_target) if editor_open else null
	if control == null or not control.visible:
		editor_outline.visible = false
		return
	var rect := control.get_global_rect().grow(6.0)
	editor_outline.visible = true
	editor_outline.position = rect.position
	editor_outline.size = rect.size


func _move_hud_item(id: String, point: Vector2) -> void:
	if game_settings == null:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	var entry: Dictionary = game_settings.hud_entry(id)
	entry["x"] = clampf(point.x / maxf(viewport_size.x, 1.0), 0.04, 0.96)
	entry["y"] = clampf(point.y / maxf(viewport_size.y, 1.0), 0.06, 0.94)
	game_settings.hud_layout[id] = entry
	_apply_safe_area()
	_place_idle_joystick()


func _on_editor_size(value: float) -> void:
	if game_settings == null:
		return
	var entry: Dictionary = game_settings.hud_entry(editor_target)
	entry["scale"] = value
	game_settings.hud_layout[editor_target] = entry
	_apply_safe_area()
	_refresh_editor_panel()


func _on_editor_opacity(value: float) -> void:
	if game_settings == null:
		return
	game_settings.hud_opacity = value
	_apply_hud_opacity()
	_refresh_editor_panel()


func _reset_hud_layout() -> void:
	if game_settings == null:
		return
	game_settings.reset_hud_layout()
	_apply_safe_area()
	_place_idle_joystick()
	_refresh_editor_panel()


func _save_hud_layout() -> void:
	_save_settings()


func _get_offscreen_dot(index: int) -> ColorRect:
	while offscreen_dots.size() <= index:
		var dot := ColorRect.new()
		dot.size = Vector2(22, 22)
		dot.color = Color(1.0, 0.38, 0.08, 0.98)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_control.add_child(dot)
		offscreen_dots.append(dot)
	return offscreen_dots[index]
