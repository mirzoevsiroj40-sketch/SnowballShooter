extends SceneTree

const CharacterVisualScript = preload("res://scripts/character_visual.gd")


func _initialize() -> void:
	_run_probe.call_deferred()


func _run_probe() -> void:
	var visual = CharacterVisualScript.new()
	root.add_child(visual)
	visual.configure(Color.WHITE, Color(0.12, 0.16, 0.2), "player")
	await process_frame

	if visual.rigged_model == null:
		_fail("The base.glb character did not load.")
		return
	if visual.mixamo_animation_player == null:
		_fail("The Mixamo FBX AnimationPlayer did not load.")
		return
	if visual.mixamo_retarget_modifier == null:
		_fail("The Mixamo RetargetModifier3D was not created.")
		return
	if visual.mixamo_mapped_bones < 15:
		_fail("Insufficient humanoid bone mapping: " + str(visual.mixamo_mapped_bones))
		return
	if visual.rigged_animation_player.has_animation("Run"):
		_fail("The native base.glb Run clip is still present in the runtime AnimationPlayer.")
		return
	if visual.mixamo_run_clip.is_empty():
		_fail("No Run clip was identified in the Mixamo FBX.")
		return

	var source_skeleton := visual.mixamo_source_skeleton as Skeleton3D
	var target_skeleton := visual.rigged_target_skeleton as Skeleton3D
	if source_skeleton == null or target_skeleton == null:
		_fail("Source or target Skeleton3D is missing after setup.")
		return

	print("BASE_GLB_BONE_COUNT=", target_skeleton.get_bone_count())
	print("MIXAMO_FBX_BONE_COUNT=", source_skeleton.get_bone_count())
	print("MIXAMO_MAPPED_HUMANOID_BONES=", visual.mixamo_mapped_bones)
	print("MIXAMO_RUN_CLIP=", visual.mixamo_run_clip)
	print("BASE_GLB_NATIVE_RUN_REMOVED=true")
	print("RETARGET_PROBE_COMPLETE: external Mixamo Run is wired to base.glb through RetargetModifier3D.")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
