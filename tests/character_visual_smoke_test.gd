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

		if visual.rigged_model == null or visual.rigged_animation_tree == null:
			push_error("Mannequin GLB was not loaded into the character")
			quit(1)
			return
		var skeleton := visual._find_skeleton(visual.rigged_model) as Skeleton3D
		if skeleton == null:
			push_error("Mannequin Skeleton3D was not imported")
			quit(1)
			return
		if skeleton.get_bone_count() < 60:
			push_error("Expected a full Mannequin skeleton (60+ bones), got: %d" % skeleton.get_bone_count())
			quit(1)
			return
		print("MANNEQUIN_SKELETON_OK: bones=", skeleton.get_bone_count())

		for required_state in ["idle", "walk", "walk_backward", "run", "jump", "throw", "hit", "defeat"]:
			if not visual.rigged_states.has(required_state):
				push_error("Missing imported Mannequin animation state: " + required_state)
				quit(1)
				return

		var imported_clips: PackedStringArray = visual.rigged_animation_player.get_animation_list()
		if imported_clips.size() < 30:
			push_error("Expected 30+ imported Mannequin clips, got: " + str(imported_clips))
			quit(1)
			return
		for clip_name in imported_clips:
			var clip: Animation = visual.rigged_animation_player.get_animation(clip_name)
			if clip == null or clip.length <= 0.0 or clip.get_track_count() == 0:
				push_error("Imported Mannequin clip has no usable animation tracks: " + str(clip_name))
				quit(1)
				return
			print("MANNEQUIN_CLIP_OK: ", clip_name, " duration=", clip.length, " tracks=", clip.get_track_count())
		if not visual.rigged_animation_tree.active or visual.rigged_playback == null:
			push_error("Mannequin AnimationTree is not active")
			quit(1)
			return

		visual.set_locomotion(0.3, 0.2)
		if visual.rigged_current_state != "walk":
			push_error("Mannequin Walk animation did not activate")
			quit(1)
			return
		visual.set_locomotion(0.9, 0.2)
		if visual.rigged_current_state != "run":
			push_error("Mannequin Run animation did not activate")
			quit(1)
			return
		visual.set_locomotion(0.0, 0.2)
		if visual.rigged_current_state != "idle":
			push_error("Mannequin Idle animation did not activate")
			quit(1)
			return
		visual.play_jump()
		if visual.rigged_current_state != "jump":
			push_error("Mannequin Jump animation did not activate")
			quit(1)
			return
		visual.play_throw()
		if visual.rigged_current_state != "throw":
			push_error("Mannequin Throw animation did not activate")
			quit(1)
			return
		visual.play_hit()
		if visual.rigged_current_state != "hit":
			push_error("Mannequin Hit Reaction animation did not activate")
			quit(1)
			return
		visual.play_defeat()
		if visual.rigged_current_state != "defeat":
			push_error("Mannequin Death animation did not activate for Defeat")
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
