extends CanvasLayer

signal throw_requested
signal quick_run_toggled(enabled: bool)
signal mode_selected(mode_name: String)
signal restart_requested
signal menu_requested

const FONT_PATH := "res://assets/fonts/Nunito-ExtraBold.ttf"
const SKULL_PATH := "res://assets/ui/skull.svg"

var move_vector := Vector2.ZERO
var status_label: Label
var score_label: Label
var wave_label: Label
var tdm_score_label: Label
var kill_label: Label
var kill_icon: TextureRect
var active_touch := -1
var joystick_radius := 72.0
var joystick_center := Vector2.ZERO
var joystick_base: Panel
var joystick_knob: Panel
var crosshair_root: Control
var reticle_ring: Panel
var reticle_dot: Panel
var bracket_nodes: Array[ColorRect] = []
var camera_sensitivity_multiplier := 1.5
var sensitivity_slider: HSlider
var sensitivity_value_label: Label
var quick_run_button: Button
var throw_button: Button
var ui_action_buttons: Array[Control] = []
var settings_panel: Panel
var menu_panel: Control
var end_panel: Control
var end_title: Label
var end_detail: Label
var banner_label: Label
var banner_tween: Tween
var hud_font: Font
var root_control: Control
var match_hud_visible := false
var aim_locked := false
var throw_cooldown_ratio := 0.0
var offscreen_dots: Array[ColorRect] = []
var mode_name := "menu"
const SETTINGS_PATH := "user://snowball_shooter_settings.cfg"


func _ready() -> void:
	add_to_group("hud")
	hud_font = load(FONT_PATH) as Font

	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_control)

	status_label = _make_label("SNOWBALL SHOOTER", 26)
	status_label.position = Vector2(20, 18)
	root_control.add_child(status_label)

	score_label = _make_label("Очки: 0", 24)
	score_label.position = Vector2(20, 52)
	root_control.add_child(score_label)

	wave_label = null

	var tdm_panel := Panel.new()
	tdm_panel.name = "TdmScoreboard"
	tdm_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tdm_panel.position = Vector2(-210, 14)
	tdm_panel.size = Vector2(420, 44)
	tdm_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tdm_style := StyleBoxFlat.new()
	tdm_style.bg_color = Color(0.05, 0.08, 0.12, 0.62)
	tdm_style.set_corner_radius_all(10)
	tdm_panel.add_theme_stylebox_override("panel", tdm_style)
	tdm_panel.visible = false
	root_control.add_child(tdm_panel)
	tdm_score_label = _make_label("", 22)
	tdm_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tdm_score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tdm_score_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tdm_panel.add_child(tdm_score_label)

	kill_icon = TextureRect.new()
	kill_icon.texture = load(SKULL_PATH) as Texture2D
	kill_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	kill_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	kill_icon.size = Vector2(28, 28)
	kill_icon.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	kill_icon.position = Vector2(-52, -78)
	kill_icon.visible = false
	kill_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_control.add_child(kill_icon)

	kill_label = _make_label("0", 26)
	kill_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	kill_label.position = Vector2(-16, -78)
	kill_label.size = Vector2(70, 32)
	kill_label.visible = false
	root_control.add_child(kill_label)

	_create_joystick(root_control)
	_create_crosshair(root_control)
	_load_settings()
	_create_settings_ui(root_control)
	_create_banner(root_control)
	_create_menu(root_control)
	_create_end_screen(root_control)

	quick_run_button = _make_button(
		"БЕГ",
		Vector2(18, -168),
		Vector2(156, 64),
		Control.PRESET_BOTTOM_LEFT
	)
	quick_run_button.toggle_mode = true
	quick_run_button.toggled.connect(_on_quick_run_toggled)
	root_control.add_child(quick_run_button)
	ui_action_buttons.append(quick_run_button)

	throw_button = _make_button("БРОСОК", Vector2(-196, -148), Vector2(176, 112))
	throw_button.add_theme_font_size_override("font_size", 28)
	throw_button.button_down.connect(func(): throw_requested.emit())
	root_control.add_child(throw_button)
	ui_action_buttons.append(throw_button)

	var hint := _make_label("Слева — движение | Справа — камера", 14)
	hint.position = Vector2(20, -34)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	root_control.add_child(hint)

	set_match_hud_visible(false)
	show_menu()


func _process(_delta: float) -> void:
	_update_offscreen_indicators()
	if throw_button != null:
		var ready := throw_cooldown_ratio <= 0.02
		throw_button.modulate = Color(1, 1, 1, 1) if ready else Color(0.75, 0.82, 0.9, 0.72)


func _make_label(text_value: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	if hud_font != null:
		label.add_theme_font_override("font", hud_font)
	label.add_theme_color_override("font_color", Color(0.96, 0.99, 1.0))
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.16, 0.24, 0.9))
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		camera_sensitivity_multiplier = clampf(
			float(config.get_value("controls", "camera_sensitivity", 1.5)),
			0.5,
			3.0
		)


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("controls", "camera_sensitivity", camera_sensitivity_multiplier)
	config.save(SETTINGS_PATH)


func _create_settings_ui(root: Control) -> void:
	var settings_button := _make_button("МЕНЮ", Vector2(-108, 18), Vector2(90, 48))
	settings_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	settings_button.add_theme_font_size_override("font_size", 20)
	settings_button.pressed.connect(_toggle_settings)
	root.add_child(settings_button)
	ui_action_buttons.append(settings_button)

	settings_panel = Panel.new()
	settings_panel.position = Vector2(-300, 76)
	settings_panel.size = Vector2(280, 168)
	settings_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	settings_panel.visible = false
	root.add_child(settings_panel)

	var panel_title := _make_label("Чувствительность камеры", 16)
	panel_title.position = Vector2(12, 8)
	settings_panel.add_child(panel_title)

	sensitivity_value_label = _make_label("", 15)
	sensitivity_value_label.position = Vector2(220, 8)
	sensitivity_value_label.size = Vector2(50, 24)
	sensitivity_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	settings_panel.add_child(sensitivity_value_label)

	sensitivity_slider = HSlider.new()
	sensitivity_slider.position = Vector2(12, 48)
	sensitivity_slider.size = Vector2(252, 28)
	sensitivity_slider.min_value = 0.5
	sensitivity_slider.max_value = 3.0
	sensitivity_slider.step = 0.1
	sensitivity_slider.value = camera_sensitivity_multiplier
	sensitivity_slider.value_changed.connect(_on_sensitivity_changed)
	settings_panel.add_child(sensitivity_slider)
	_update_sensitivity_label()

	var menu_button := _make_button("В меню", Vector2(12, 96), Vector2(252, 48), Control.PRESET_TOP_LEFT)
	menu_button.pressed.connect(func(): menu_requested.emit())
	settings_panel.add_child(menu_button)


func _create_menu(root: Control) -> void:
	menu_panel = Control.new()
	menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(menu_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.12, 0.2, 0.42)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_panel.add_child(dim)

	var title := _make_label("SNOWBALL SHOOTER", 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.set_anchors_preset(Control.PRESET_CENTER)
	title.position = Vector2(-220, -150)
	title.size = Vector2(440, 50)
	menu_panel.add_child(title)

	var waves := _make_button("Волны", Vector2(-140, -40), Vector2(280, 64), Control.PRESET_CENTER)
	waves.pressed.connect(func(): mode_selected.emit("waves"))
	menu_panel.add_child(waves)
	ui_action_buttons.append(waves)

	var tdm := _make_button("Команда на команду", Vector2(-140, 40), Vector2(280, 64), Control.PRESET_CENTER)
	tdm.pressed.connect(func(): mode_selected.emit("tdm"))
	menu_panel.add_child(tdm)
	ui_action_buttons.append(tdm)


func _create_end_screen(root: Control) -> void:
	end_panel = Control.new()
	end_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_panel.visible = false
	end_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(end_panel)

	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.08, 0.14, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_panel.add_child(dim)

	end_title = _make_label("ПОБЕДА", 40)
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_title.set_anchors_preset(Control.PRESET_CENTER)
	end_title.position = Vector2(-200, -120)
	end_title.size = Vector2(400, 52)
	end_panel.add_child(end_title)

	end_detail = _make_label("", 24)
	end_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_detail.set_anchors_preset(Control.PRESET_CENTER)
	end_detail.position = Vector2(-200, -60)
	end_detail.size = Vector2(400, 36)
	end_panel.add_child(end_detail)

	var again := _make_button("Играть снова", Vector2(-140, 10), Vector2(280, 60), Control.PRESET_CENTER)
	again.pressed.connect(func(): restart_requested.emit())
	end_panel.add_child(again)
	ui_action_buttons.append(again)

	var menu := _make_button("Меню", Vector2(-140, 84), Vector2(280, 60), Control.PRESET_CENTER)
	menu.pressed.connect(func(): menu_requested.emit())
	end_panel.add_child(menu)
	ui_action_buttons.append(menu)


func _create_banner(root: Control) -> void:
	banner_label = _make_label("", 54)
	banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner_label.set_anchors_preset(Control.PRESET_CENTER)
	banner_label.position = Vector2(-220, -40)
	banner_label.size = Vector2(440, 80)
	banner_label.pivot_offset = Vector2(220, 40)
	banner_label.visible = false
	banner_label.add_theme_color_override("font_color", Color(0.9, 0.97, 1.0))
	banner_label.add_theme_color_override("font_outline_color", Color(0.18, 0.48, 0.82))
	banner_label.add_theme_constant_override("outline_size", 12)
	banner_label.add_theme_color_override("font_shadow_color", Color(0.05, 0.12, 0.22, 0.85))
	banner_label.add_theme_constant_override("shadow_offset_x", 0)
	banner_label.add_theme_constant_override("shadow_offset_y", 4)
	root.add_child(banner_label)


func _toggle_settings() -> void:
	settings_panel.visible = not settings_panel.visible


func _on_sensitivity_changed(value: float) -> void:
	camera_sensitivity_multiplier = value
	_update_sensitivity_label()
	_save_settings()


func _update_sensitivity_label() -> void:
	if is_instance_valid(sensitivity_value_label):
		sensitivity_value_label.text = "%.1fx" % camera_sensitivity_multiplier


func _create_crosshair(root: Control) -> void:
	crosshair_root = Control.new()
	crosshair_root.set_anchors_preset(Control.PRESET_CENTER)
	crosshair_root.position = Vector2(-48, -48)
	crosshair_root.size = Vector2(96, 96)
	crosshair_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crosshair_root)

	reticle_ring = Panel.new()
	reticle_ring.position = Vector2(28, 28)
	reticle_ring.size = Vector2(40, 40)
	reticle_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle_ring.add_theme_stylebox_override("panel", _circle_style(Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.95), 3))
	crosshair_root.add_child(reticle_ring)

	reticle_dot = Panel.new()
	reticle_dot.position = Vector2(44, 44)
	reticle_dot.size = Vector2(8, 8)
	reticle_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle_dot.add_theme_stylebox_override("panel", _circle_style(Color(1, 1, 1, 0.95), Color(1, 1, 1, 0.95), 1))
	crosshair_root.add_child(reticle_dot)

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


func get_aim_position() -> Vector2:
	return get_viewport().get_visible_rect().size * 0.5


func set_aim_locked(locked: bool) -> void:
	aim_locked = locked
	for bracket in bracket_nodes:
		bracket.visible = locked and match_hud_visible


func set_throw_cooldown(remaining: float, duration: float) -> void:
	throw_cooldown_ratio = 0.0 if duration <= 0.0 else clampf(remaining / duration, 0.0, 1.0)


func _create_joystick(root: Control) -> void:
	joystick_base = Panel.new()
	joystick_base.size = Vector2(joystick_radius * 2.0, joystick_radius * 2.0)
	joystick_base.visible = false
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_theme_stylebox_override(
		"panel",
		_circle_style(Color(0.12, 0.18, 0.23, 0.42), Color(0.75, 0.88, 0.96, 0.65), 3)
	)
	root.add_child(joystick_base)

	joystick_knob = Panel.new()
	joystick_knob.size = Vector2(58, 58)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_knob.add_theme_stylebox_override(
		"panel",
		_circle_style(Color(0.55, 0.82, 0.95, 0.88), Color(1, 1, 1, 0.9), 2)
	)
	joystick_base.add_child(joystick_knob)


func _circle_style(fill: Color, outline: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(100)
	return style


func _make_button(
	text_value: String,
	button_offset: Vector2,
	size_value: Vector2,
	anchor_preset: int = Control.PRESET_BOTTOM_RIGHT
) -> Button:
	var button := Button.new()
	button.text = text_value
	button.size = size_value
	button.position = button_offset
	button.set_anchors_preset(anchor_preset)
	button.add_theme_font_size_override("font_size", 24)
	if hud_font != null:
		button.add_theme_font_override("font", hud_font)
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
			joystick_base.visible = false
			_reset_joystick_knob()
	elif event is InputEventScreenDrag and event.index == active_touch:
		_update_joystick(event.position)


func _touch_hits_action_ui(position: Vector2) -> bool:
	for control in ui_action_buttons:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(position):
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


func show_menu() -> void:
	mode_name = "menu"
	if menu_panel:
		menu_panel.visible = true
	if end_panel:
		end_panel.visible = false
	set_match_hud_visible(false)


func hide_menu() -> void:
	if menu_panel:
		menu_panel.visible = false


func show_end_screen(title: String, detail: String) -> void:
	if end_panel:
		end_panel.visible = true
	if end_title:
		end_title.text = title
	if end_detail:
		end_detail.text = detail
	set_match_hud_visible(false)


func set_match_hud_visible(visible_now: bool) -> void:
	match_hud_visible = visible_now
	if status_label:
		status_label.visible = visible_now and mode_name != "tdm"
	if score_label:
		score_label.visible = visible_now and mode_name != "tdm"
	var tdm_panel := root_control.get_node_or_null("TdmScoreboard") as CanvasItem
	if tdm_panel:
		tdm_panel.visible = visible_now and mode_name == "tdm"
	if tdm_score_label:
		tdm_score_label.visible = visible_now and mode_name == "tdm"
	if kill_label:
		kill_label.visible = visible_now and mode_name == "tdm"
	if kill_icon:
		kill_icon.visible = visible_now and mode_name == "tdm"
	if throw_button:
		throw_button.visible = visible_now
	if quick_run_button:
		quick_run_button.visible = visible_now
	if crosshair_root:
		crosshair_root.visible = visible_now
	if not visible_now:
		set_aim_locked(false)


func set_mode(value: String) -> void:
	mode_name = value
	set_match_hud_visible(value != "menu")


func set_status(value: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = value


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


func set_player_kills(value: int) -> void:
	if is_instance_valid(kill_label):
		kill_label.text = str(value)


func show_hit_banner(text_value: String) -> void:
	if banner_label == null:
		return
	if banner_tween != null and banner_tween.is_running():
		banner_tween.kill()
	banner_label.text = text_value
	banner_label.visible = true
	banner_label.scale = Vector2(0.55, 0.55)
	banner_label.modulate = Color(1, 1, 1, 1)
	banner_tween = create_tween()
	banner_tween.tween_property(banner_label, "scale", Vector2(1.12, 1.12), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	banner_tween.tween_property(banner_label, "scale", Vector2.ONE, 0.08)
	banner_tween.tween_interval(0.7)
	banner_tween.tween_property(banner_label, "modulate:a", 0.0, 0.28)
	banner_tween.tween_callback(func(): banner_label.visible = false)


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
	var margin := 22.0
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
