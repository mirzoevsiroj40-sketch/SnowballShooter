extends SceneTree

const CharacterVisualScript = preload("res://scripts/character_visual.gd")
const REQUIRED_STATES := ["idle", "walk", "run", "jump"]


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
			push_error("Mixamo GLB was not loaded into the character")
			quit(1)
			return
		if visual.rigged_target_skeleton == null or visual.rigged_target_skeleton.get_bone_count() < 20:
			push_error("Mixamo GLB skeleton is missing or incomplete")
			quit(1)
			return
		if visual.rigged_animation_player == null:
			push_error("Mixamo GLB AnimationPlayer was not initialized")
			quit(1)
			return
		if not visual.rigged_animation_tree.active or visual.rigged_playback == null:
			push_error("Mixamo AnimationTree is not active")
			quit(1)
			return

		var state_machine: AnimationNodeStateMachine = visual.rigged_animation_tree.tree_root as AnimationNodeStateMachine
		for state_name in REQUIRED_STATES:
			if not visual.rigged_states.has(state_name):
				push_error("Missing required Mixamo animation state: " + state_name)
				quit(1)
				return
			var state_node: AnimationNodeAnimation = state_machine.get_node(state_name) as AnimationNodeAnimation
			if state_node == null:
				push_error("Missing AnimationTree node: " + state_name)
				quit(1)
				return
			var clip: Animation = visual.rigged_animation_player.get_animation(state_node.animation)
			if clip == null or clip.length <= 0.0 or clip.get_track_count() == 0:
				push_error("Invalid or empty Mixamo animation clip: " + state_name)
				quit(1)
				return

		visual.set_locomotion(0.3, 0.2)
		if visual.rigged_current_state != "walk":
			push_error("Mixamo Walk animation did not activate")
			quit(1)
			return
		visual.set_locomotion(0.9, 0.2)
		if visual.rigged_current_state != "run":
			push_error("Mixamo Run animation did not activate")
			quit(1)
			return
		visual.set_locomotion(0.0, 0.2)
		if visual.rigged_current_state != "idle":
			push_error("Mixamo Idle animation did not activate")
			quit(1)
			return
		visual.play_jump()
		if visual.rigged_current_state != "jump":
			push_error("Mixamo Jump animation did not activate")
			quit(1)
			return

		visual.set_airborne(true)
		visual.set_airborne(false)
		visual.set_jacket_tint(Color.WHITE)
		await process_frame
		visual.queue_free()

	print("CHARACTER_VISUAL_SMOKE_TEST_OK: Mixamo Idle/Walk/Run/Jump verified for all 4 roles")
	quit(0)
