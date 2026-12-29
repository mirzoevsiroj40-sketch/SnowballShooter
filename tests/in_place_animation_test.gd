extends SceneTree

# Verifies that the hips of the runtime character stay over the logical root
# (no horizontal root-motion drift) in every embedded clip, while the vertical
# hips motion is preserved.

const CharacterVisualScript = preload("res://scripts/character_visual.gd")
const DRIFT_LIMIT_M := 0.02
const SAMPLE_STEP := 1.0 / 60.0
const LOCOMOTION_AND_THROW := ["Idle", "Walking", "Run", "Slow Run", "Sneak Walk", "Throw", "Jump", "Running Slide"]

func _initialize() -> void:
	_run_test.call_deferred()

func _hips_track(animation: Animation) -> int:
	for track_index in range(animation.get_track_count()):
		if animation.track_get_type(track_index) != Animation.TYPE_POSITION_3D:
			continue
		var path := String(animation.track_get_path(track_index))
		if path.ends_with(":mixamorig6_Hips") or path.ends_with(":mixamorig6:Hips"):
			return track_index
	return -1

func _run_test() -> void:
	var visual = CharacterVisualScript.new()
	root.add_child(visual)
	visual.configure(Color(0.16, 0.43, 0.62), Color(0.12, 0.17, 0.22), "player")
	await process_frame
	if visual.rigged_model == null or visual.rigged_animation_player == null or visual.rigged_target_skeleton == null:
		_fail("Rigged Mixamo character did not load.")
		return
	var skeleton: Skeleton3D = visual.rigged_target_skeleton
	var player: AnimationPlayer = visual.rigged_animation_player
	var hips := skeleton.find_bone("mixamorig6_Hips")
	if hips < 0:
		_fail("Hips bone mixamorig6_Hips not found.")
		return
	if skeleton.get_bone_count() != 65:
		_fail("Skeleton bone count changed: %d" % skeleton.get_bone_count())
		return

	# Reference: where the hips sit horizontally at the start of Idle.
	var idle: Animation = player.get_animation("Idle")
	var idle_track := _hips_track(idle)
	var reference: Vector3 = idle.position_track_interpolate(idle_track, 0.0)

	var worst := 0.0
	var checked := 0
	for clip_name in player.get_animation_list():
		var animation: Animation = player.get_animation(clip_name)
		var track := _hips_track(animation)
		if track < 0:
			continue
		var first: Vector3 = animation.track_get_key_value(track, 0)
		if absf(first.z) < 20.0:
			continue # Not stored in the armature's Z-up centimetre space.
		var max_drift := 0.0
		var min_z := INF
		var max_z := -INF
		var t := 0.0
		while true:
			var sample_time: float = minf(t, animation.length)
			var value: Vector3 = animation.position_track_interpolate(track, sample_time)
			# Armature space: local X and local Y are horizontal, 1 unit = 0.01 m.
			var drift := Vector2(value.x - reference.x, value.y - reference.y).length() * 0.01
			max_drift = maxf(max_drift, drift)
			if sample_time >= animation.length:
				break
			t += SAMPLE_STEP
		for key_index in range(animation.track_get_key_count(track)):
			var key_value: Vector3 = animation.track_get_key_value(track, key_index)
			min_z = minf(min_z, key_value.z)
			max_z = maxf(max_z, key_value.z)
		checked += 1
		worst = maxf(worst, max_drift)
		print("HIPS_DRIFT clip=%s max_horizontal_m=%.4f vertical_range_m=%.4f" % [clip_name, max_drift, (max_z - min_z) * 0.01])
		if max_drift > DRIFT_LIMIT_M:
			_fail("Clip %s moves the hips %.3f m horizontally away from the idle root (limit %.3f m)." % [clip_name, max_drift, DRIFT_LIMIT_M])
			return

	for required in LOCOMOTION_AND_THROW:
		if not player.has_animation(required):
			_fail("Required clip missing: " + required)
			return

	# Vertical motion must survive: Run still bobs, Jump still rises, Slide still drops.
	var vertical_expectations := {"Run": 0.03, "Jump": 0.3, "Running Slide": 0.3, "Sneak Walk": 0.01}
	for clip_name in vertical_expectations:
		var animation: Animation = player.get_animation(clip_name)
		var track := _hips_track(animation)
		var min_z := INF
		var max_z := -INF
		for key_index in range(animation.track_get_key_count(track)):
			var value: Vector3 = animation.track_get_key_value(track, key_index)
			min_z = minf(min_z, value.z)
			max_z = maxf(max_z, value.z)
		if (max_z - min_z) * 0.01 < float(vertical_expectations[clip_name]):
			_fail("Clip %s lost its vertical hips motion (range %.3f m)." % [clip_name, (max_z - min_z) * 0.01])
			return

	# Playback check through the skeleton pose: sample Run and Throw on the actual bones.
	if visual.rigged_animation_tree != null:
		visual.rigged_animation_tree.active = false
	for clip_name in ["Run", "Walking", "Throw", "Jump", "Running Slide"]:
		var animation: Animation = player.get_animation(clip_name)
		player.play(clip_name)
		var steps := 40
		for i in range(steps + 1):
			var sample_time := animation.length * float(i) / float(steps)
			if i == steps:
				sample_time = maxf(animation.length - 0.0001, 0.0)
			player.seek(sample_time, true)
			var world := skeleton.global_transform * skeleton.get_bone_global_pose(hips).origin
			var local: Vector3 = visual.global_transform.affine_inverse() * world
			var ref_world := skeleton.global_transform * Vector3(reference.x, reference.y, reference.z)
			var ref_local: Vector3 = visual.global_transform.affine_inverse() * ref_world
			var drift := Vector2(local.x - ref_local.x, local.z - ref_local.z).length()
			if drift > DRIFT_LIMIT_M:
				_fail("Played clip %s puts the hips %.3f m horizontally off the root at t=%.3f." % [clip_name, drift, sample_time])
				return
	player.stop()

	print("IN_PLACE_CLIPS_CHECKED=", checked)
	print("IN_PLACE_WORST_HIPS_DRIFT_M=%.4f" % worst)
	print("IN_PLACE_ANIMATIONS_OK")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
