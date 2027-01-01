extends RefCounted

const FONT_PATH := "res://assets/fonts/Nunito-ExtraBold.ttf"

static var _font: Font


static func font() -> Font:
	if _font == null:
		_font = load(FONT_PATH) as Font
	return _font


static func icy_button_style(fill_top: Color, pressed: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill_top.darkened(0.08) if pressed else fill_top
	style.border_color = Color(0.96, 0.99, 1.0, 0.95)
	style.set_border_width_all(3)
	style.set_corner_radius_all(22)
	style.shadow_color = Color(0.04, 0.10, 0.18, 0.38)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0, 4)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


static func pill_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color(1, 1, 1, 0.88)
	style.set_border_width_all(2)
	style.set_corner_radius_all(28)
	style.shadow_color = Color(0.03, 0.08, 0.14, 0.32)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	return style


static func circle_style(fill: Color, outline: Color, border_width: int, radius: int = 100) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = outline
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0.04, 0.10, 0.18, 0.28)
	style.shadow_size = 6
	style.shadow_offset = Vector2(0, 3)
	return style


static func apply_label(label: Label, font_size: int, color: Color = Color(0.97, 0.99, 1.0)) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	var face := font()
	if face != null:
		label.add_theme_font_override("font", face)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0.07, 0.16, 0.28, 0.92))
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


static func selected_button_style(fill: Color) -> StyleBoxFlat:
	var style := icy_button_style(fill.lightened(0.10), false)
	style.border_color = Color(1.0, 0.86, 0.32, 1.0)
	style.set_border_width_all(4)
	style.shadow_color = Color(1.0, 0.82, 0.28, 0.35)
	return style


static func style_choice(button: Button, fill: Color, selected: bool, font_size: int = 18) -> void:
	style_button(button, fill, font_size)
	if selected:
		button.add_theme_stylebox_override("normal", selected_button_style(fill))
		button.add_theme_stylebox_override("hover", selected_button_style(fill.lightened(0.04)))
		button.add_theme_stylebox_override("pressed", selected_button_style(fill))
		button.add_theme_stylebox_override("focus", selected_button_style(fill))
	button.set_meta("choice_selected", selected)
	button.set_meta("choice_fill", fill)


static func style_button(button: Button, fill: Color, font_size: int = 22) -> void:
	button.add_theme_stylebox_override("normal", icy_button_style(fill, false))
	button.add_theme_stylebox_override("hover", icy_button_style(fill.lightened(0.06), false))
	button.add_theme_stylebox_override("pressed", icy_button_style(fill, true))
	button.add_theme_stylebox_override("focus", icy_button_style(fill.lightened(0.04), false))
	button.add_theme_stylebox_override("disabled", icy_button_style(fill.darkened(0.2), false))
	button.add_theme_font_size_override("font_size", font_size)
	var face := font()
	if face != null:
		button.add_theme_font_override("font", face)
	button.add_theme_color_override("font_color", Color(0.98, 0.995, 1.0))
	button.add_theme_color_override("font_outline_color", Color(0.08, 0.18, 0.32, 0.85))
	button.add_theme_constant_override("outline_size", 4)
	button.pivot_offset = button.size * 0.5
	if not button.button_down.is_connected(_press_down.bind(button)):
		button.button_down.connect(_press_down.bind(button))
		button.button_up.connect(_press_up.bind(button))


static func _press_down(button: Button) -> void:
	if is_instance_valid(button):
		button.pivot_offset = button.size * 0.5
		button.scale = Vector2(0.94, 0.94)


static func _press_up(button: Button) -> void:
	if is_instance_valid(button):
		button.scale = Vector2.ONE
