extends Node

## Client builds open the game. The dedicated server export opens only the room host.


func _ready() -> void:
	call_deferred("_open")


func _open() -> void:
	if OS.has_feature("dedicated_server"):
		get_tree().change_scene_to_file("res://scenes/server.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/main.tscn")
