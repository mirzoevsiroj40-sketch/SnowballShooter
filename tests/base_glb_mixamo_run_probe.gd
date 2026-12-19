extends SceneTree

const CharacterVisualScript = preload("res://scripts/character_visual.gd")


func _initialize() -> void:
	_run_probe.call_deferred()


func _run_probe() -> void:
	var visual = CharacterVisualScript.new()
	root.add_child(visual)
	visual.configure(Color.WHITE, Color(0.12, 0.16, 0.2), "player")
	await process_frame

	if visual.rigged_model == null or visual.rigged_target_skeleton == null:
		_fail("The custom Mixamo character or its skeleton did not load.")
		return
	if visual.rigged_animation_player == null:
		_fail("The custom Mixamo AnimationPlayer did not load.")
		return
	for clip_name in ["Idle", "Walk", "Run", "Jump"]:
		if not visual.rigged_animation_player.has_animation(clip_name):
			_fail("Required Mixamo animation is missing: " + clip_name)
			return
	if not visual.rigged_states.has("run"):
		_fail("The Mixamo Run state is not mapped.")
		return

	print("MIXAMO_FOUR_CLIPS_OK: Idle, Walk, Run, Jump")
	print("MIXAMO_BONE_COUNT=", visual.rigged_target_skeleton.get_bone_count())
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
