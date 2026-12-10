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


func _ready() -> void:
	add_to_group("hud")

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
	hint.text = "WASD + мышь (ПК) | Слева джойстик, справа камера (Android)"
	hint.position = Vector2(20, -34)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.add_theme_font_size_override("font_size", 14)
	root.add_child(hint)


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
		if event.pressed and event.position.x < viewport_size.x * 0.42 and active_touch == -1:
			active_touch = event.index
			_update_joystick(event.position, viewport_size)
		elif not event.pressed and event.index == active_touch:
			active_touch = -1
			move_vector = Vector2.ZERO

	elif event is InputEventScreenDrag and event.index == active_touch:
		_update_joystick(event.position, viewport_size)


func _update_joystick(pos: Vector2, viewport_size: Vector2) -> void:
	var center := Vector2(115.0, viewport_size.y - 125.0)
	var offset := pos - center
	move_vector = (offset / joystick_radius).limit_length(1.0)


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
