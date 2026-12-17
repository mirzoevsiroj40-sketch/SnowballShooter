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
		await process_frame

		if visual.rigged_model == null or visual.rigged_animation_tree == null:
			push_error("base.glb was not loaded into the character")
			quit(1)
			return
		if visual.mixamo_retarget_modifier == null or visual.mixamo_animation_player == null:
			push_error("Mixamo Run retargeting was not initialized")
			quit(1)
			return
		if visual.mixamo_mapped_bones < 15:
			push_error("Too few Mixamo humanoid bones mapped: %d" % visual.mixamo_mapped_bones)
			quit(1)
			return

		var skeleton := visual.rigged_target_skeleton as Skeleton3D
		if skeleton == null:
			push_error("base.glb Skeleton3D was not imported")
			quit(1)
			return
		if skeleton.get_bone_count() != 24:
			push_error("Expected base.glb skeleton (24 bones), got: %d" % skeleton.get_bone_count())
			quit(1)
			return

		if visual.rigged_animation_player.has_animation("Run"):
			push_error("Native base.glb Run clip must be removed from the runtime player")
			quit(1)
			return
		if visual.mixamo_run_clip.is_empty() or not visual.mixamo_animation_player.has_animation(visual.mixamo_run_clip):
			push_error("The external Mixamo Run clip is not available")
			quit(1)
			return
		for required_state in ["idle", "walk", "run", "jump", "fall", "throw"]:
			if not visual.rigged_states.has(required_state):
				push_error("Missing required character animation state: " + required_state)
				quit(1)
				return

		var imported_clips: PackedStringArray = visual.rigged_animation_player.get_animation_list()
		for required_clip in ["Idle", "Walk", "Jump", "Punch"]:
			if not imported_clips.has(required_clip):
				push_error("Missing required non-Run base.glb clip: " + required_clip + "; available=" + str(imported_clips))
				quit(1)
				return
		if not visual.rigged_animation_tree.active or visual.rigged_playback == null:
			push_error("base.glb AnimationTree is not active")
			quit(1)
			return

		visual.set_locomotion(0.3, 0.2)
		if visual.rigged_current_state != "walk":
			push_error("base.glb Walk animation did not activate")
			quit(1)
			return
		visual.set_locomotion(0.9, 0.2)
		if visual.rigged_current_state != "run":
			push_error("External Mixamo Run animation did not activate")
			quit(1)
			return
		if not visual.mixamo_retarget_modifier.active:
			push_error("RetargetModifier3D was not enabled for Run")
			quit(1)
			return
		if visual.mixamo_animation_player.current_animation != visual.mixamo_run_clip:
			push_error("Mixamo Run clip is not playing")
			quit(1)
			return

		visual.set_locomotion(0.0, 0.2)
		if visual.mixamo_retarget_modifier.active or not visual.rigged_animation_tree.active:
			push_error("Retargeting did not switch back to the base animation tree")
			quit(1)
			return
		if visual.rigged_current_state != "idle":
			push_error("base.glb Idle animation did not activate")
			quit(1)
			return
		visual.play_jump()
		if visual.rigged_current_state != "jump":
			push_error("base.glb Jump animation did not activate")
			quit(1)
			return
		visual.play_throw()
		if visual.rigged_current_state != "throw":
			push_error("base.glb Punch fallback did not activate for throw")
			quit(1)
			return

		visual.set_airborne(true)
		visual.set_locomotion(0.85, 0.16)
		visual.set_airborne(false)
		visual.play_throw()
		visual.set_jacket_tint(Color.WHITE)
		await process_frame
		visual.queue_free()

	print("CHARACTER_VISUAL_SMOKE_TEST_OK: base.glb Idle/Walk/Jump/Punch and external Mixamo Run verified for all 4 roles")
	quit(0)
