extends CanvasLayer

signal throw_requested
signal jump_requested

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
var aim_screen_position := Vector2.ZERO\nvar aim_screen_position := Vector2.ZERO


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

	wave_label = Label.new()
	wave_label.position = Vector2(20, 142)
	wave_label.add_theme_font_size_override("font_size", 18)
	wave_label.text = "Волна: 1"
	root.add_child(wave_label)

	_create_joystick(root)
	_create_crosshair(root)

	var throw_button: Button = _make_button(
		"БРОСОК",
		Vector2(-170, -115),
		Vector2(145, 78)
	)
	throw_button.pressed.connect(func(): throw_requested.emit())
	root.add_child(throw_button)

	var jump_button: Button = _make_button(
		"ПРЫЖОК",
		Vector2(-170, -205),
		Vector2(145, 70)
	)
	jump_button.pressed.connect(func(): jump_requested.emit())
	root.add_child(jump_button)

	var hint := Label.new()
	hint.text = "Слева — движение | Справа — камера"
	hint.position = Vector2(20, -34)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.add_theme_font_size_override("font_size", 14)
	root.add_child(hint)


func _create_crosshair(root: Control) -> void:
	crosshair = Label.new()
	crosshair.text = "+"
	crosshair.add_theme_font_size_override("font_size", 34)
	crosshair.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.95))
	crosshair.add_theme_color_override("font_shadow_color", Color(0.05, 0.1, 0.15, 0.9))
	crosshair.add_theme_constant_override("shadow_offset_x", 1)
	crosshair.add_theme_constant_override("shadow_offset_y", 1)
	crosshair.set_anchors_preset(Control.PRESET_TOP_LEFT)
	crosshair.size = Vector2(40, 40)
	aim_screen_position = get_viewport().get_visible_rect().size * 0.5
	crosshair.position = aim_screen_position - crosshair.size * 0.5
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crosshair)



func move_crosshair(delta: Vector2) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	aim_screen_position += delta
	aim_screen_position.x = clampf(aim_screen_position.x, 24.0, viewport_size.x - 24.0)
	aim_screen_position.y = clampf(aim_screen_position.y, 24.0, viewport_size.y - 24.0)
	if is_instance_valid(crosshair):
		crosshair.position = aim_screen_position - crosshair.size * 0.5


func get_aim_position() -> Vector2:
	return aim_screen_position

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
	size_value: Vector2
) -> Button:
	var button := Button.new()
	button.text = text_value
	button.size = size_value
	button.position = button_offset
	button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	button.add_theme_font_size_override("font_size", 20)
	return button


func _input(event: InputEvent) -> void:
	var viewport_size := get_viewport().get_visible_rect().size

	if event is InputEventScreenTouch:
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
	if is_instance_valid(wave_label):
		wave_label.text = "Волна: %d" % value


func set_ammo(value: int) -> void:
	if is_instance_valid(ammo_label):
		ammo_label.text = "Снежки: %d" % value


func set_health(value: int, maximum: int = 5) -> void:
	if is_instance_valid(health_label):
		health_label.text = "Здоровье: %d/%d" % [value, maximum]
