extends RefCounted

var move := Vector2.ZERO
var look := Vector2.ZERO
var throw_pressed := false
var run := false
var aim_point := Vector3.ZERO


func clear() -> void:
	move = Vector2.ZERO
	look = Vector2.ZERO
	throw_pressed = false
	run = false
	aim_point = Vector3.ZERO
