extends SceneTree

const CharacterVisualScript = preload("res://scripts/character_visual.gd")
const ASSIGNED_CLIPS := ["Breathing Idle","Climbing","Happy Idle","Idle (1)","Idle","Jump (1)","Jumping Down (1)","Jumping Down","Run Look Back","Running Arc","Running Jump","Running Slide","Running Up Stairs","Sad Idle","Jump","Slow Run","Sneak Walk","Walking","Standard React Large From Front","Run"]
const PRESERVED_UNASSIGNED_CLIPS := ["Standard Walk","Warrior Idle","Walk","Action_Idle_To_Standing","Armature_001|mixamo_com|Layer0"]
const EXPECTED_EMBEDDED_CLIPS := 24


func _initialize() -> void:
	_run_probe.call_deferred()


func _run_probe() -> void:
	var visual = CharacterVisualScript.new()
	root.add_child(visual)
	visual.configure(Color.WHITE, Color(0.12, 0.16, 0.2), "player")
	await process_frame

	if visual.rigged_model == null or visual.rigged_target_skeleton == null:
		_fail("The combined Mixamo character or its skeleton did not load.")
		return
	if visual.rigged_animation_player == null:
		_fail("The custom Mixamo AnimationPlayer did not load.")
		return
	var clips: PackedStringArray = visual.rigged_animation_player.get_animation_list()
	var embedded_count := 0
	for clip_name in clips:
		if not String(clip_name).begins_with("external/"):
			embedded_count += 1
	if embedded_count < EXPECTED_EMBEDDED_CLIPS:
		_fail("Combined GLB has fewer than 24 embedded clips: " + str(clips))
		return
	for clip_name in ASSIGNED_CLIPS:
		if not visual.has_assigned_animation_clip(clip_name):
			_fail("Assigned gameplay clip is unavailable: " + clip_name)
			return
		var source_name: String = visual.get_assigned_clip_source_name(clip_name)
		var animation: Animation = visual.rigged_animation_player.get_animation(source_name)
		if source_name.is_empty() or animation == null or animation.length <= 0.0 or animation.get_track_count() <= 0:
			_fail("Assigned clip has no usable bone animation: " + clip_name + " -> " + source_name)
			return
	for clip_name in PRESERVED_UNASSIGNED_CLIPS:
		if not clips.has(clip_name):
			_fail("Preserved source clip was removed: " + clip_name)
			return
		if visual.has_assigned_animation_clip(clip_name):
			_fail("Clip must remain imported but unassigned: " + clip_name)
			return
	if visual.get_assigned_clip_source_name("Jumping Down (1)") != "Jumping Dowm (1)":
		_fail("The known GLB typo for Jumping Down (1) is not explicitly mapped.")
		return
	if visual.get_assigned_clip_source_name("Breathing Idle") != "external/breathing_idle":
		_fail("Breathing Idle was not imported from its FBX library.")
		return
	if not visual.rigged_states.has("idle") or not visual.rigged_states.has("walk") or not visual.rigged_states.has("run") or not visual.rigged_states.has("jump"):
		_fail("The legacy idle/walk/run/jump state interface is incomplete.")
		return

	print("MIXAMO_CLIP_NAMES=", clips)
	print("MIXAMO_EMBEDDED_CLIPS_OK=", embedded_count)
	print("MIXAMO_ASSIGNED_CLIPS_OK=%d" % ASSIGNED_CLIPS.size())
	print("MIXAMO_BONE_COUNT=", visual.rigged_target_skeleton.get_bone_count())
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
