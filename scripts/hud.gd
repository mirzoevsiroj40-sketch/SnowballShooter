extends CanvasLayer

signal throw_requested
signal jump_requested
signal jump_started
signal jump_released
signal quick_run_toggled(enabled: bool)
signal crouch_toggled(enabled: bool)
signal slide_requested
signal climb_requested

var move_vector := Vector2.ZERO
var status_label: Label
var score_label: Label
var ammo_label: Label
var health_label: Label
var wave_label: Label
var active_touch := -1
var joystick_radius := 72.0
var joystick_center := Vector2.ZERO
var joystick_base: Panel
var joystick_knob: Panel
var crosshair: Label
var camera_sensitivity_multiplier := 1.5
var sensitivity_slider: HSlider
var sensitivity_value_label: Label
var quick_run_button: Button
var crouch_button: Button
var climb_button: Button
var ui_action_buttons: Array[Control] = []
var settings_panel: Panel
const SETTINGS_PATH := "user://snowball_shooter_settings.cfg"


func _ready() -> void:
	add_to_group("hud")

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	status_label = Label.new()
	status_label.position = Vector2(20, 18)
	status_label.add_theme_font_size_override("font_size", 22)
	status_label.text = "SNOWBALL SHOOTER"
	root.add_child(status_label)

	score_label = Label.new()
	score_label.position = Vector2(20, 52)
	score_label.add_theme_font_size_override("font_size", 20)
	score_label.text = "Очки: 0"
	root.add_child(score_label)

	health_label = Label.new()
	health_label.position = Vector2(20, 82)
	health_label.add_theme_font_size_override("font_size", 18)
	health_label.text = "Здоровье: 5/5"
	root.add_child(health_label)

	ammo_label = Label.new()
	ammo_label.position = Vector2(20, 112)
	ammo_label.add_theme_font_size_override("font_size", 18)
	ammo_label.text = "Снежки: 8"
	root.add_child(ammo_label)

	# Wave is shown once in the status line to avoid a second "Волна" label
	# overlapping the ammo row on short mobile viewports.
	wave_label = null

	_create_joystick(root)
	_create_crosshair(root)
	_load_settings()
	_create_settings_ui(root)

	quick_run_button = _make_button(
		"БЕГ",
		Vector2(18, -302),
		Vector2(144, 54),
		Control.PRESET_BOTTOM_LEFT
	)
	quick_run_button.toggle_mode = true
	quick_run_button.toggled.connect(_on_quick_run_toggled)
	root.add_child(quick_run_button)
	ui_action_buttons.append(quick_run_button)

	# Two compact columns stay within narrow mobile viewports.
	var action_button_size := Vector2(112, 54)
	var left_action_x := -242.0
	var right_action_x := -122.0
	var throw_button := _make_button("БРОСОК", Vector2(left_action_x, -108), action_button_size)
	throw_button.pressed.connect(func(): throw_requested.emit())
	root.add_child(throw_button)
	ui_action_buttons.append(throw_button)

	var crouch_button_offset := Vector2(right_action_x, -108)
	crouch_button = _make_button("ПРИСЕСТЬ", crouch_button_offset, action_button_size)
	crouch_button.toggle_mode = true
	crouch_button.toggled.connect(_on_crouch_toggled)
	root.add_child(crouch_button)
	ui_action_buttons.append(crouch_button)

	var jump_button := _make_button("ПРЫЖОК", Vector2(left_action_x, -170), action_button_size)
	jump_button.button_down.connect(_on_jump_button_down)
	jump_button.button_up.connect(_on_jump_button_up)
	root.add_child(jump_button)
	ui_action_buttons.append(jump_button)

	var slide_button := _make_button("ПОДКАТ", Vector2(right_action_x, -170), action_button_size)
	slide_button.pressed.connect(func(): slide_requested.emit())
	root.add_child(slide_button)
	ui_action_buttons.append(slide_button)

	climb_button = _make_button("ПЕРЕЛЕЗТЬ", Vector2(left_action_x, -232), action_button_size)
	climb_button.visible = false
	climb_button.pressed.connect(func(): climb_requested.emit())
	root.add_child(climb_button)
	ui_action_buttons.append(climb_button)

	var hint := Label.new()
	hint.text = "Слева — движение | Справа — камера"
	hint.position = Vector2(20, -34)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.add_theme_font_size_override("font_size", 14)
	root.add_child(hint)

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
	var settings_button := _make_button("⚙", Vector2(-76, 18), Vector2(58, 48))
	settings_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	settings_button.add_theme_font_size_override("font_size", 24)
	settings_button.pressed.connect(_toggle_settings)
	root.add_child(settings_button)

	settings_panel = Panel.new()
	settings_panel.position = Vector2(-300, 76)
	settings_panel.size = Vector2(280, 112)
	settings_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	settings_panel.visible = false
	root.add_child(settings_panel)

	var panel_title := Label.new()
	panel_title.text = "Чувствительность камеры"
	panel_title.position = Vector2(12, 8)
	panel_title.add_theme_font_size_override("font_size", 16)
	settings_panel.add_child(panel_title)

	sensitivity_value_label = Label.new()
	sensitivity_value_label.position = Vector2(220, 8)
	sensitivity_value_label.size = Vector2(50, 24)
	sensitivity_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sensitivity_value_label.add_theme_font_size_override("font_size", 15)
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
	crosshair = Label.new()
	crosshair.text = "+"
	crosshair.add_theme_font_size_override("font_size", 34)
	crosshair.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.95))
	crosshair.add_theme_color_override("font_shadow_color", Color(0.05, 0.1, 0.15, 0.9))
	crosshair.add_theme_constant_override("shadow_offset_x", 1)
	crosshair.add_theme_constant_override("shadow_offset_y", 1)
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.size = Vector2(40, 40)
	crosshair.position = Vector2(-20, -20)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crosshair)


func get_aim_position() -> Vector2:
	return get_viewport().get_visible_rect().size * 0.5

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
	button.add_theme_font_size_override("font_size", 20)
	return button

func _input(event: InputEvent) -> void:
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
		if is_instance_valid(control) and control.visible and control.get_global_rect().has_point(position):
			return true
	return false


func _on_jump_button_down() -> void:
	jump_started.emit()


func _on_jump_button_up() -> void:
	jump_released.emit()
	jump_requested.emit()


func _on_quick_run_toggled(enabled: bool) -> void:
	quick_run_button.text = "БЕГ ✓" if enabled else "БЕГ"
	quick_run_toggled.emit(enabled)


func _on_crouch_toggled(enabled: bool) -> void:
	crouch_button.text = "ВСТАТЬ" if enabled else "ПРИСЕСТЬ"
	crouch_toggled.emit(enabled)


func set_quick_run_active(enabled: bool) -> void:
	if not is_instance_valid(quick_run_button):
		return
	quick_run_button.set_pressed_no_signal(enabled)
	quick_run_button.text = "БЕГ ✓" if enabled else "БЕГ"


func set_crouch_active(enabled: bool) -> void:
	if not is_instance_valid(crouch_button):
		return
	crouch_button.set_pressed_no_signal(enabled)
	crouch_button.text = "ВСТАТЬ" if enabled else "ПРИСЕСТЬ"


func set_climb_available(enabled: bool) -> void:
	if is_instance_valid(climb_button):
		climb_button.visible = enabled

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


func set_status(value: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = value


func set_score(value: int) -> void:
	if is_instance_valid(score_label):
		score_label.text = "Очки: %d" % value


func set_wave(value: int) -> void:
	# Status text already includes the wave number; keep this API for callers.
	if is_instance_valid(wave_label):
		wave_label.text = "Волна: %d" % value


func set_ammo(value: int) -> void:
	if is_instance_valid(ammo_label):
		ammo_label.text = "Снежки: %d" % value


func set_health(value: int, maximum: int = 5) -> void:
	if is_instance_valid(health_label):
		health_label.text = "Здоровье: %d/%d" % [value, maximum]
