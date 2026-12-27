extends SceneTree

const CharacterVisualScript = preload("res://scripts/character_visual.gd")
const ASSIGNED_CLIPS := ["Breathing Idle","Climbing","Happy Idle","Idle (1)","Idle","Jump (1)","Jumping Down (1)","Jumping Down","Run Look Back","Running Arc","Running Jump","Running Slide","Running Up Stairs","Sad Idle","Jump","Slow Run","Sneak Walk","Walking","Standard React Large From Front","Run"]
const PRESERVED_UNASSIGNED_CLIPS := ["Standard Walk","Warrior Idle","Walk","Action_Idle_To_Standing","Armature_001|mixamo_com|Layer0"]
const EXPECTED_EMBEDDED_CLIPS := 24


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var visual = CharacterVisualScript.new()
	root.add_child(visual)
	visual.configure(Color(0.16, 0.43, 0.62), Color(0.12, 0.17, 0.22), "player")
	await process_frame

	if visual.rigged_model == null:
		_fail("mixamo_character_work.glb did not load as the runtime character.")
		return
	if visual.rigged_target_skeleton == null:
		_fail("The Mixamo GLB Skeleton3D was not found.")
		return
	if visual.rigged_animation_player == null:
		_fail("The Mixamo GLB AnimationPlayer was not found.")
		return
	if visual.rigged_animation_tree == null or not visual.rigged_animation_tree.active:
		_fail("The Mixamo AnimationTree is missing or inactive.")
		return

	var imported_clips: PackedStringArray = visual.rigged_animation_player.get_animation_list()
	var embedded_count := 0
	for clip_name in imported_clips:
		if not String(clip_name).begins_with("external/"):
			embedded_count += 1
	if embedded_count < EXPECTED_EMBEDDED_CLIPS:
		_fail("Expected at least 24 embedded GLB clips, found %d: %s" % [embedded_count, str(imported_clips)])
		return
	if visual.assigned_clip_states.size() != ASSIGNED_CLIPS.size():
		_fail("Not every assigned clip has a distinct AnimationTree state: " + str(visual.assigned_clip_states))
		return

	for clip_name in ASSIGNED_CLIPS:
		if not visual.has_assigned_animation_clip(clip_name):
			_fail("Missing gameplay assignment: " + clip_name)
			return
		var source_name: String = visual.get_assigned_clip_source_name(clip_name)
		var animation: Animation = visual.rigged_animation_player.get_animation(source_name)
		if animation == null or animation.length <= 0.0 or animation.get_track_count() <= 0:
			_fail("Assigned clip is empty or has no compatible track: " + clip_name + " -> " + source_name)
			return
		if not visual.play_assigned_clip(clip_name, 0.0):
			_fail("AnimationTree rejected assigned clip: " + clip_name)
			return
		if visual.rigged_current_state != visual.assigned_clip_states[clip_name]:
			_fail("AnimationTree did not request assigned state: " + clip_name)
			return
		var expected_state := String(visual.assigned_clip_states[clip_name])
		for frame_index in range(30):
			await process_frame
			if visual.rigged_playback.get_current_node() == expected_state:
				break
		if visual.rigged_playback.get_current_node() != expected_state:
			_fail("AnimationTree playback did not reach assigned node: " + clip_name)
			return

	for clip_name in PRESERVED_UNASSIGNED_CLIPS:
		if not imported_clips.has(clip_name):
			_fail("Imported clip was not preserved: " + clip_name)
			return
		if visual.has_assigned_animation_clip(clip_name):
			_fail("Imported clip should remain unassigned: " + clip_name)
			return

	if visual.get_assigned_clip_source_name("Jumping Down (1)") != "Jumping Dowm (1)":
		_fail("Jumping Down (1) must explicitly map to the verified GLB spelling.")
		return
	if visual.get_assigned_clip_source_name("Breathing Idle") != "external/breathing_idle":
		_fail("Breathing Idle must be loaded from the external FBX library.")
		return

	visual.set_locomotion(0.0, 0.016)
	if visual.rigged_current_state != "idle":
		_fail("Legacy idle state did not activate.")
		return
	visual.set_player_locomotion("Walking", 0.3, 0.016)
	if visual.rigged_current_state != "walk":
		_fail("Normal walking did not select the legacy Walking.fbx state.")
		return
	visual.set_player_locomotion("Slow Run", 0.6, 0.016)
	if visual.rigged_current_state != visual.assigned_clip_states["Slow Run"]:
		_fail("Medium movement did not select Slow Run.fbx.")
		return
	visual.set_player_locomotion("Run", 1.0, 0.016)
	if visual.rigged_current_state != "run":
		_fail("Fast movement did not select the legacy Run state.")
		return
	visual.set_player_locomotion("Sneak Walk", 0.2, 0.016)
	if visual.rigged_current_state != visual.assigned_clip_states["Sneak Walk"]:
		_fail("Crouched movement did not select Sneak Walk.fbx.")
		return
	if not visual.rigged_states.has("fall") or not visual.rigged_states.has("land"):
		_fail("Logical Falling/Landing states were not created from verified source clips.")
		return

	visual.set_player_locomotion("Walking", 0.15, 1.0)
	var walk_animation_scale: float = float(visual.rigged_animation_tree.get("parameters/walk/Speed/scale"))
	visual.set_player_locomotion("Run", 1.0, 1.0)
	var fast_run_animation_scale: float = float(visual.rigged_animation_tree.get("parameters/run/Speed/scale"))
	if fast_run_animation_scale <= walk_animation_scale:
		_fail("Locomotion animation speed did not increase with actual movement speed.")
		return

	visual.set_airborne(true, true)
	if visual.rigged_current_state != "fall":
		_fail("Descending movement did not activate the Falling state.")
		return
	visual.set_airborne(false)
	if visual.rigged_current_state != "land":
		_fail("Landing did not activate the Landing state.")
		return

	print("MIXAMO_EMBEDDED_CLIPS_OK=", embedded_count)
	print("MIXAMO_ASSIGNED_CLIPS_OK=%d" % ASSIGNED_CLIPS.size())
	print("MIXAMO_BONE_COUNT=", visual.rigged_target_skeleton.get_bone_count())
	print("MIXAMO_ANIMATION_STATES=", visual.rigged_states)
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
