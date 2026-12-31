extends CanvasLayer

signal throw_requested
signal quick_run_toggled(enabled: bool)
signal mode_selected(mode_name: String)
signal restart_requested
signal menu_requested

const UiKit = preload("res://scripts/ui_kit.gd")
const FONT_PATH := "res://assets/fonts/Nunito-ExtraBold.ttf"
const SKULL_PATH := "res://assets/ui/skull.svg"
const SNOWBALL_ICON := "res://assets/ui/icon_snowball.svg"
const RUN_ICON := "res://assets/ui/icon_run.svg"
const MENU_ICON := "res://assets/ui/icon_menu.svg"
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
	_load_settings()
	_create_settings_ui(root_control)
	_create_banner(root_control)
	_create_menu(root_control)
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
	_update_offscreen_indicators()
	_place_idle_joystick()
	if hit_marker_timer > 0.0:
		hit_marker_timer = maxf(0.0, hit_marker_timer - delta)
		if hit_marker != null:
			hit_marker.visible = hit_marker_timer > 0.0 and match_hud_visible
			hit_marker.modulate.a = clampf(hit_marker_timer / 0.18, 0.0, 1.0)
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
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		camera_sensitivity_multiplier = clampf(
			float(config.get_value("controls", "camera_sensitivity", 1.5)),
			0.5,
			3.0
		)
		god_mode = bool(config.get_value("controls", "god_mode", false))


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("controls", "camera_sensitivity", camera_sensitivity_multiplier)
	config.set_value("controls", "god_mode", god_mode)
	config.save(SETTINGS_PATH)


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


func _create_settings_ui(root: Control) -> void:
	menu_button = _make_icon_button("", MENU_ICON, Vector2(-86, 12), Vector2(70, 64), Color(0.16, 0.34, 0.58), Control.PRESET_TOP_RIGHT)
	menu_button.pressed.connect(_toggle_settings)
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

	god_badge = _make_label("БЕССМЕРТИЕ", 14)
	god_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place_anchored(god_badge, Control.PRESET_CENTER_TOP, Vector2(-70, 132), Vector2(140, 22))
	god_badge.visible = false
	root.add_child(god_badge)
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

	var logo := _make_label("SNOWBALL\nSHOOTER", 40)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	logo.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0))
	logo.add_theme_color_override("font_outline_color", Color(0.05, 0.16, 0.36, 1.0))
	logo.add_theme_constant_override("outline_size", 14)
	_place_anchored(logo, Control.PRESET_CENTER_TOP, Vector2(-170, 64), Vector2(340, 108))
	menu_panel.add_child(logo)

	var subtitle := _make_label("Зимняя аркада", 18)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place_anchored(subtitle, Control.PRESET_CENTER_TOP, Vector2(-140, 176), Vector2(280, 28))
	menu_panel.add_child(subtitle)

	var waves := _make_button("Волны", Vector2(-150, -20), Vector2(300, 78), Color(0.16, 0.46, 0.82), Control.PRESET_CENTER)
	waves.pressed.connect(func(): mode_selected.emit("waves"))
	menu_panel.add_child(waves)
	ui_action_buttons.append(waves)

	var waves_desc := _make_label("Переживи волны ботов", 16)
	waves_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place_anchored(waves_desc, Control.PRESET_CENTER, Vector2(-150, 62), Vector2(300, 24))
	menu_panel.add_child(waves_desc)

	var tdm := _make_button("Команда на команду", Vector2(-150, 100), Vector2(300, 78), Color(0.72, 0.22, 0.28), Control.PRESET_CENTER)
	tdm.pressed.connect(func(): mode_selected.emit("tdm"))
	menu_panel.add_child(tdm)
	ui_action_buttons.append(tdm)

	var tdm_desc := _make_label("Синие против красных, 25 KO", 16)
	tdm_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place_anchored(tdm_desc, Control.PRESET_CENTER, Vector2(-150, 182), Vector2(300, 24))
	menu_panel.add_child(tdm_desc)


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
	_place_anchored(end_card, Control.PRESET_CENTER, Vector2(-160, -190), Vector2(320, 380))
	end_card.add_theme_stylebox_override("panel", UiKit.icy_button_style(Color(0.10, 0.22, 0.40, 0.94)))
	end_panel.add_child(end_card)

	end_title = _make_hit_label("ПОБЕДА", 32)
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_title.position = Vector2(16, 28)
	end_title.size = Vector2(288, 70)
	end_card.add_child(end_title)

	end_detail = _make_label("", 20)
	end_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_detail.position = Vector2(16, 112)
	end_detail.size = Vector2(288, 56)
	end_card.add_child(end_detail)

	var again := _make_button("Играть снова", Vector2(24, 190), Vector2(272, 68), Color(0.16, 0.46, 0.82), Control.PRESET_TOP_LEFT)
	again.pressed.connect(func(): restart_requested.emit())
	end_card.add_child(again)
	ui_action_buttons.append(again)

	var menu := _make_button("Меню", Vector2(24, 274), Vector2(272, 68), Color(0.18, 0.34, 0.56), Control.PRESET_TOP_LEFT)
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
		god_button.text = "Бессмертие ✓" if god_mode else "Бессмертие"
	if god_badge != null:
		god_badge.visible = god_mode and match_hud_visible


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
	_add_hit_x(hit_marker, 28.0)
	_add_hit_x(hit_marker, -28.0)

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


func _add_hit_x(parent: Control, angle: float) -> void:
	var arm := ColorRect.new()
	arm.color = Color(1.0, 0.95, 0.55, 0.98)
	arm.size = Vector2(28, 4)
	arm.position = Vector2(34, 46)
	arm.pivot_offset = Vector2(14, 2)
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


func show_hit_marker() -> void:
	hit_marker_timer = 0.22
	if hit_marker != null:
		hit_marker.visible = match_hud_visible
		hit_marker.modulate.a = 1.0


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
	if not match_hud_visible:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed and _touch_hits_action_ui(event.position):
			return
		if event.pressed and event.position.x < viewport_size.x * 0.48 and active_touch == -1:
			active_touch = event.index
			joystick_center = event.position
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
	quick_run_button.text = "БЕГ ✓" if enabled else "БЕГ"
	quick_run_toggled.emit(enabled)


func set_quick_run_active(enabled: bool) -> void:
	if not is_instance_valid(quick_run_button):
		return
	quick_run_button.set_pressed_no_signal(enabled)
	quick_run_button.text = "БЕГ ✓" if enabled else "БЕГ"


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
	joystick_home = Vector2(86.0, viewport_size.y - 118.0)
	joystick_center = joystick_home
	joystick_base.position = joystick_home - Vector2(joystick_radius, joystick_radius)
	joystick_base.visible = true
	_reset_joystick_knob()


func _on_viewport_resized() -> void:
	_apply_safe_area()
	_place_idle_joystick()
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
	if tdm_panel:
		_place_anchored(tdm_panel, Control.PRESET_CENTER_TOP, Vector2(-108, top + 74), Vector2(216, 44))
		_fit_scoreboard_fonts()
	if menu_button:
		_place_anchored(menu_button, Control.PRESET_TOP_RIGHT, Vector2(-86 - right, top + 8), Vector2(70, 64))
	if settings_panel:
		_place_anchored(settings_panel, Control.PRESET_TOP_RIGHT, Vector2(-292 - right, top + 80), Vector2(276, 312))
	if throw_button:
		_place_anchored(throw_button, Control.PRESET_BOTTOM_RIGHT, Vector2(-128 - right, -136 - bottom), Vector2(112, 112))
	if quick_run_button:
		_place_anchored(quick_run_button, Control.PRESET_BOTTOM_LEFT, Vector2(18 + left, -248 - bottom), Vector2(92, 78))
	if kill_row:
		_place_anchored(kill_row, Control.PRESET_CENTER_BOTTOM, Vector2(-54, -86 - bottom), Vector2(108, 40))


func show_menu() -> void:
	mode_name = "menu"
	if menu_panel:
		menu_panel.visible = true
	if end_panel:
		end_panel.visible = false
	if settings_panel:
		settings_panel.visible = false
	set_match_hud_visible(false)


func hide_menu() -> void:
	if menu_panel:
		menu_panel.visible = false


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
		status_label.visible = visible_now and mode_name != "tdm"
	if objective_label:
		objective_label.visible = visible_now and mode_name != "tdm"
	if score_label:
		score_label.visible = visible_now and mode_name != "tdm"
	if tdm_panel:
		tdm_panel.visible = visible_now and mode_name == "tdm"
	if kill_row:
		kill_row.visible = visible_now and mode_name == "tdm"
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
	_refresh_god_ui()
	if not visible_now:
		set_aim_locked(false)
		if hit_marker:
			hit_marker.visible = false
		if settings_panel:
			settings_panel.visible = false


func set_mode(value: String) -> void:
	mode_name = value
	set_match_hud_visible(value != "menu")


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


func _get_offscreen_dot(index: int) -> ColorRect:
	while offscreen_dots.size() <= index:
		var dot := ColorRect.new()
		dot.size = Vector2(22, 22)
		dot.color = Color(1.0, 0.38, 0.08, 0.98)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root_control.add_child(dot)
		offscreen_dots.append(dot)
	return offscreen_dots[index]
