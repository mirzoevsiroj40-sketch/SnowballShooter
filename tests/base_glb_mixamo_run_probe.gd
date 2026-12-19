extends SceneTree

const CharacterVisualScript = preload("res://scripts/character_visual.gd")
const REQUIRED_STATES := ["idle", "walk", "run", "jump"]


func _initialize() -> void:
	_run_probe.call_deferred()


func _run_probe() -> void:
	var visual = CharacterVisualScript.new()
	root.add_child(visual)
	visual.configure(Color.WHITE, Color(0.12, 0.16, 0.2), "player")
	await process_frame

	if visual.rigged_model == null:
		_fail("The Mixamo GLB character did not load.")
		return
	if visual.rigged_target_skeleton == null:
		_fail("The Mixamo GLB Skeleton3D did not load.")
		return
	if visual.rigged_animation_player == null:
		_fail("The Mixamo GLB AnimationPlayer did not load.")
		return
	if visual.rigged_animation_tree == null or visual.rigged_playback == null:
		_fail("The Mixamo AnimationTree state machine did not initialize.")
		return

	var available_clips: PackedStringArray = visual.rigged_animation_player.get_animation_list()
	print("MIXAMO_AVAILABLE_CLIPS=", available_clips)
	for state_name in REQUIRED_STATES:
		if not visual.rigged_states.has(state_name):
			_fail("Required Mixamo animation state is missing: " + state_name + ". Resolved states: " + str(visual.rigged_states))
			return
		var state_machine: AnimationNodeStateMachine = visual.rigged_animation_tree.tree_root as AnimationNodeStateMachine
		var state_node: AnimationNodeAnimation = state_machine.get_node(state_name) as AnimationNodeAnimation
		if state_node == null:
			_fail("AnimationTree node is missing for state: " + state_name)
			return
		var animation: Animation = visual.rigged_animation_player.get_animation(state_node.animation)
		if animation == null or animation.length <= 0.0 or animation.get_track_count() == 0:
			_fail("Animation clip is empty or invalid for state: " + state_name)
			return
		print("MIXAMO_STATE=", state_name, " CLIP=", state_node.animation, " TRACKS=", animation.get_track_count())

	for state_name in REQUIRED_STATES:
		visual._set_rigged_state(state_name)
		await process_frame
		if visual.rigged_current_state != state_name:
			_fail("Could not activate animation state: " + state_name)
			return

	print("MIXAMO_CHARACTER_LOADED=true")
	print("MIXAMO_SKELETON_BONES=", visual.rigged_target_skeleton.get_bone_count())
	print("MIXAMO_REQUIRED_ANIMATIONS=Idle,Walk,Run,Jump")
	print("MIXAMO_ALL_FOUR_STATES_ACTIVATED=true")
	print("RETARGET_PROBE_COMPLETE: embedded Mixamo character and four animations are wired.")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
