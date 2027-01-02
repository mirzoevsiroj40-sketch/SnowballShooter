extends CanvasLayer

## Client builds open the game. The dedicated server export opens only the room host.

const FONT_PATH := "res://assets/fonts/Nunito-ExtraBold.ttf"
const MAIN_SCENE := "res://scenes/main.tscn"
const SERVER_SCENE := "res://scenes/server.tscn"

@onready var status_label: Label = $Panel/Status
@onready var progress_bar: ProgressBar = $Panel/Progress
@onready var title_label: Label = $Panel/Title


func _ready() -> void:
	_apply_font()
	_set_progress(8.0, "Загрузка...")
	call_deferred("_open")


func _open() -> void:
	var scene_path := SERVER_SCENE if OS.has_feature("dedicated_server") else MAIN_SCENE
	# Draw the loading screen before the main scene blocks the first frames.
	_set_progress(35.0, "Загрузка сцены...")
	await get_tree().process_frame
	await get_tree().process_frame
	_set_progress(70.0, "Запускаем...")
	await get_tree().process_frame
	var change_error := get_tree().change_scene_to_file(scene_path)
	if change_error != OK:
		_show_failure("Не удалось открыть игру.")


func _apply_font() -> void:
	var font := load(FONT_PATH) as Font
	if font == null:
		return
	title_label.add_theme_font_override("font", font)
	status_label.add_theme_font_override("font", font)


func _set_progress(amount: float, text: String) -> void:
	progress_bar.value = clampf(amount, 0.0, 100.0)
	status_label.text = text


func _show_failure(text: String) -> void:
	progress_bar.value = 100.0
	status_label.text = text
	push_error(text)
