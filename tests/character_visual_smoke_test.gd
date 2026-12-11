extends SceneTree

const CharacterVisualScript = preload("res://scripts/character_visual.gd")


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var role_configs := [
		[Color(0.9, 0.25, 0.2), Color(0.12, 0.16, 0.2), "runner"],
		[Color(0.2, 0.5, 0.92), Color(0.12, 0.16, 0.2), "tank"],
		[Color(0.22, 0.72, 0.38), Color(0.12, 0.16, 0.2), "sniper"],
		[Color(0.16, 0.43, 0.62), Color(0.12, 0.17, 0.22), "player"]
	]

	for config in role_configs:
		var visual = CharacterVisualScript.new()
		root.add_child(visual)
		visual.configure(config[0], config[1], config[2])

		var mesh_parts := visual.find_children("*", "MeshInstance3D", true, false)
		if mesh_parts.size() < 25:
			push_error("Character visual has too few mesh parts: %d" % mesh_parts.size())
			quit(1)
			return

		if visual.find_child("LeftArm", true, false) == null:
			push_error("LeftArm pivot is missing")
			quit(1)
			return
		if visual.find_child("RightLeg", true, false) == null:
			push_error("RightLeg pivot is missing")
			quit(1)
			return

		visual.set_airborne(true)
		visual.set_locomotion(0.85, 0.16)
		visual.set_airborne(false)
		visual.play_throw()
		visual.set_jacket_tint(Color.WHITE)
		await process_frame
		visual.queue_free()

	print("CHARACTER_VISUAL_SMOKE_TEST_OK: all 4 roles built, animated and tinted")
	quit(0)
