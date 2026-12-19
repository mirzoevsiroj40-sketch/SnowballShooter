extends SceneTree

const CharacterVisualScript = preload("res://scripts/character_visual.gd")
const REQUIRED_CLIPS := ["Idle", "Walk", "Run", "Jump"]


func _initialize() -> void:
	_run_test.call_deferred()


func _run_test() -> void:
	var visual = CharacterVisualScript.new()
	root.add_child(visual)
	visual.configure(Color(0.16, 0.43, 0.62), Color(0.12, 0.17, 0.22), "player")
	await process_frame

	if visual.rigged_model == null:
		_fail("mixamo_character_work 6.glb did not load as the runtime character.")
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
	for clip_name in REQUIRED_CLIPS:
		if not imported_clips.has(clip_name):
			_fail("Missing required Mixamo clip: " + clip_name + "; available=" + str(imported_clips))
			return
		var animation: Animation = visual.rigged_animation_player.get_animation(clip_name)
		if animation == null or animation.length <= 0.0 or animation.get_track_count() <= 0:
			_fail("Mixamo clip is empty or invalid: " + clip_name)
			return

	if not visual.rigged_animation_player.has_animation_library("external"):
		_fail("External FBX AnimationLibrary was not attached.")
		return
	var external_library: AnimationLibrary = visual.rigged_animation_player.get_animation_library("external")
	if external_library.get_animation_list().is_empty():
		_fail("No external FBX clips were imported.")
		return
	for clip_key in external_library.get_animation_list():
		var clip: Animation = external_library.get_animation(clip_key)
		if clip == null or clip.length <= 0.0 or clip.get_track_count() <= 0:
			_fail("Invalid external FBX clip: " + String(clip_key))
			return

	for required_state in ["idle", "walk", "run", "jump"]:
		if not visual.rigged_states.has(required_state):
			_fail("Missing runtime animation state: " + required_state)
			return

	visual.set_locomotion(0.0, 0.016)
	if visual.rigged_current_state != "idle":
		_fail("Idle state did not activate.")
		return
	visual.set_locomotion(0.3, 0.016)
	if visual.rigged_current_state != "walk":
		_fail("Walk state did not activate.")
		return
	visual.set_locomotion(0.9, 0.016)
	if visual.rigged_current_state != "run":
		_fail("Run state did not activate.")
		return
	visual.play_jump()
	if visual.rigged_current_state != "jump":
		_fail("Jump state did not activate.")
		return

	print("MIXAMO_FOUR_CLIPS_OK: Idle, Walk, Run, Jump")
	print("MIXAMO_BONE_COUNT=", visual.rigged_target_skeleton.get_bone_count())
	print("MIXAMO_ANIMATION_STATES=", visual.rigged_states)
	print("EXTERNAL_FBX_CLIPS=", external_library.get_animation_list())
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
