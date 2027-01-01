extends Node3D

# Shared, lightweight winter character assembled from primitive meshes.
# CharacterBody3D and collision remain owned by player.gd / bot.gd.

const WALK_SWING := 0.62
const RUN_ANIMATION_SPEED := 0.88
const RUN_ENTER_THRESHOLD := 0.78
const RUN_EXIT_THRESHOLD := 0.70
const THROW_ANGLE := 1.05
const RUN_BOB_HEIGHT := 0.045
const LANDING_ACTION_LOCK := 0.28
const THROW_ANIMATION_SPEED := 2.6
const THROW_HOLD_STANDING := 0.22
const THROW_HOLD_MOVING := 0.18
const LOCOMOTION_SPEED_SMOOTHING := 12.0
const VISUAL_TURN_RATE := 14.0
const VISUAL_SNAP_TURN_RADIANS := 2.094395  # 120 degrees
const LOCOMOTION_SPEED_SCALE_MIN := 0.5
const LOCOMOTION_SPEED_SCALE_MAX := 2.0
const CROUCH_BLEND_TIME := 0.18
const SLIDE_EXIT_BLEND_TIME := 0.20
const CROUCH_MOVE_THRESHOLD := 0.14
const HIT_REACT_LOCK := 0.35
const KO_REACT_LOCK := 1.8
const CLIMB_CLEARANCE := 0.12
const CLIMB_RISE_END := 0.78
const THROW_AIM_EASE_IN := 0.10
const THROW_AIM_EASE_OUT := 0.25
const THROW_AIM_MAX_YAW := 1.919862
const THROW_AIM_MAX_PITCH := 0.523599
const THROW_AIM_ROOT_MAX := 1.221730  # 70 degrees of visual-root assist
const THROW_RELEASE_CLIP_TIME := 0.367
const THROW_REVIEW_POSE_TIME := 0.16
const RIGHT_HAND_BONES := ["mixamorig6_RightHand", "mixamorig6:RightHand", "RightHand"]
const RIGHT_HAND_INDEX_BONES := ["mixamorig6_RightHandIndex1", "mixamorig6:RightHandIndex1"]
const MIXAMO_CHARACTER_PATH := "res://assets/characters/mixamo_character_work.glb"
const MIXAMO_CHARACTER_SCENE := preload("res://assets/characters/mixamo_character_work.glb")
const BREATHING_IDLE_SCENE := preload("res://assets/characters/animations/Breathing Idle.fbx")
const ASSIGNED_ANIMATION_CLIPS := [
	"Breathing Idle", "Climbing", "Happy Idle", "Idle (1)", "Idle",
	"Jump (1)", "Jumping Down (1)", "Jumping Down",
	"Running Arc", "Running Jump", "Running Slide", "Running Up Stairs",
	"Sad Idle", "Jump", "Slow Run", "Sneak Walk", "Walking",
	"Standard React Large From Front"
]
const EXTRA_GAMEPLAY_CLIPS := ["Run"]
const ASSIGNED_CLIP_ALIASES := {
	"Breathing Idle": ["external/breathing_idle"],
	"Jumping Down (1)": ["Jumping Down (1)", "Jumping Dowm (1)"]
}
const LOOPING_ANIMATION_CLIPS := [
	"Breathing Idle", "Happy Idle", "Idle (1)", "Idle", "Run",
	"Running Arc", "Running Up Stairs", "Sad Idle", "Slow Run",
	"Sneak Walk", "Walking"
]
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var jacket_material: StandardMaterial3D
var jacket_base_color := Color.WHITE
var gait_time := 0.0
var is_airborne := false
var throw_tween: Tween
var locomotion_amount := 0.0
var rigged_model: Node3D
var rigged_animation_player: AnimationPlayer
var mixamo_animation_player: AnimationPlayer
var mixamo_source_skeleton: Skeleton3D
var rigged_target_skeleton: Skeleton3D
var mixamo_retarget_modifier: RetargetModifier3D
var mixamo_run_clip := ""
var mixamo_mapped_bones := 0
var rigged_animation_tree: AnimationTree
var rigged_playback: AnimationNodeStateMachinePlayback
var rigged_states: Array[String] = []
var assigned_clip_states: Dictionary = {}
var assigned_clip_sources: Dictionary = {}
var locomotion_speed_parameter_paths: Dictionary = {}
var rigged_current_state := ""
var rigged_animation_library: AnimationLibrary
var rigged_action_lock := 0.0
var rigged_throw_time := -1.0
var throw_pose_locked := false
var react_review_locked := false
var react_review_from := Vector3.ZERO
var cover_pose := false
var throw_clip_name := "Throw"
var rigged_material_instances: Array[StandardMaterial3D] = []
var rigged_material_base_colors: Array[Color] = []
var idle_time := 0.0
var clip_root_distance_m: Dictionary = {}
var clip_native_speed_mps: Dictionary = {}
var crouch_idle_source := ""
var fall_loop_source := ""
var sneak_idle_sample_time := 0.0
var climb_scale_active := false
var climb_obstacle_height := 0.0
var climb_peak_rise_m := 2.09
var climb_start_hips_z := -83.23
var climb_vertical_scale := 1.0
var climb_progress := 0.0
var climb_hips_curve: PackedFloat32Array = PackedFloat32Array()
var throw_aim_modifier: SkeletonModifier3D
var throw_aim_active := false
var throw_aim_releasing := false
var throw_aim_weight := 0.0
var throw_aim_yaw := 0.0
var throw_aim_pitch := 0.0
var throw_aim_root_yaw := 0.0
var throw_aim_world_dir := Vector3.FORWARD
var throw_aim_base_yaw := 0.0
var throw_aim_root_target := 0.0
var throw_aim_applied_frame := -1
var hit_flash_left := 0.0
var end_pose := ""
var ko_lean := 0.0
var ko_fall_sign := -1.0
var strafe_lean := 0.0
var hit_react_left := 0.0
var pose_overlay_frame := -1
var held_snowball: MeshInstance3D
var team_marker: MeshInstance3D
var held_snowball_visible := true
var invuln_blink := false
var blink_time := 0.0
var ko_locked := false
var team_look_id := -1
var jacket_shader_material: ShaderMaterial
var beanie_shader_material: ShaderMaterial
var outline_material: ShaderMaterial
var rim_shader_materials: Array[ShaderMaterial] = []
var jacket_mesh: MeshInstance3D
var beanie_mesh: MeshInstance3D
var outline_meshes: Array[MeshInstance3D] = []
var team_look_color := Color(0.20, 0.38, 0.72)
static var _shared_jacket_materials: Dictionary = {}
static var _shared_beanie_materials: Dictionary = {}
static var _shared_outline_materials: Dictionary = {}
const TEAM_JACKET_SHADER := preload("res://assets/ui/team_jacket.gdshader")
const TEAM_BEANIE_SHADER := preload("res://assets/ui/team_beanie.gdshader")
const CHARACTER_RIM_SHADER := preload("res://assets/ui/character_rim.gdshader")
const CHARACTER_OUTLINE_SHADER := preload("res://assets/ui/character_outline.gdshader")
const HELD_SNOWBALL_RADIUS := 0.075


func configure(jacket_color: Color, pants_color: Color, character_role: String = "standard") -> void:
	jacket_base_color = jacket_color
	jacket_material = _make_material(jacket_color)
	var pants_material := _make_material(pants_color)
	var glove_material := _make_material(Color(0.075, 0.09, 0.12))
	var boot_material := _make_material(Color(0.045, 0.055, 0.07))
	var skin_material := _make_material(Color(0.78, 0.58, 0.43))
	var scarf_color := Color(0.92, 0.69, 0.24)
	var body_width := 1.0
	var head_scale := Vector3.ONE

	match character_role:
		"tank":
			body_width = 1.16
			scarf_color = Color(0.95, 0.78, 0.28)
		"runner":
			body_width = 0.92
			scarf_color = Color(0.98, 0.48, 0.2)
		"sniper":
			body_width = 0.98
			head_scale = Vector3(0.94, 1.04, 1.0)
			scarf_color = Color(0.55, 0.76, 0.62)
		_:
			scarf_color = Color(0.95, 0.66, 0.24)

	var scarf_material := _make_material(scarf_color)
	var dark_material := _make_material(Color(0.055, 0.075, 0.095))
	var goggle_material := _make_material(Color(0.025, 0.045, 0.065), 0.15)
	var lens_material := _make_material(Color(0.23, 0.67, 0.82), 0.25)
	var zipper_material := _make_material(Color(0.76, 0.81, 0.82), 0.35)
	var hood_material := _make_material(jacket_color.darkened(0.18))

	# Legs and boots.
	_add_box(self, "HipSection", Vector3(0.0, 0.69, 0.0), Vector3(0.53 * body_width, 0.28, 0.34), pants_material)
	left_leg = _make_leg("LeftLeg", -0.17 * body_width, pants_material, boot_material)
	right_leg = _make_leg("RightLeg", 0.17 * body_width, pants_material, boot_material)

	# Winter jacket and shoulders.
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.34 * body_width
	torso_mesh.height = 0.92
	_add_mesh(self, "WinterJacket", torso_mesh, jacket_material, Vector3(0.0, 1.15, 0.0))
	_add_sphere(self, "LeftShoulder", Vector3(-0.34 * body_width, 1.39, 0.0), 0.17, jacket_material)
	_add_sphere(self, "RightShoulder", Vector3(0.34 * body_width, 1.39, 0.0), 0.17, jacket_material)

	# Neck, scarf and head.
	var neck_mesh := CylinderMesh.new()
	neck_mesh.top_radius = 0.11
	neck_mesh.bottom_radius = 0.12
	neck_mesh.height = 0.18
	_add_mesh(self, "Neck", neck_mesh, skin_material, Vector3(0.0, 1.57, 0.0))

	var scarf_mesh := CylinderMesh.new()
	scarf_mesh.top_radius = 0.22
	scarf_mesh.bottom_radius = 0.21
	scarf_mesh.height = 0.15
	_add_mesh(self, "WinterScarf", scarf_mesh, scarf_material, Vector3(0.0, 1.53, 0.0))

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.225
	head_mesh.height = 0.45
	var head := _add_mesh(self, "Head", head_mesh, skin_material, Vector3(0.0, 1.81, 0.0))
	head.scale = head_scale

	# Knit cap and protective goggles, facing local -Z.
	var hat_mesh := CylinderMesh.new()
	hat_mesh.top_radius = 0.18
	hat_mesh.bottom_radius = 0.235
	hat_mesh.height = 0.19
	_add_mesh(self, "WinterHat", hat_mesh, jacket_material, Vector3(0.0, 1.99, 0.0))
	if character_role == "runner" or character_role == "sniper" or character_role == "player":
		var hood := _add_sphere(self, "WinterHood", Vector3(0.0, 1.84, 0.075), 0.29, hood_material)
		hood.scale = Vector3(1.0, 1.12, 0.92)
		_add_box(self, "HoodRim", Vector3(0.0, 1.82, -0.205), Vector3(0.48, 0.09, 0.08), zipper_material)
	if character_role == "tank":
		_add_box(self, "BeanieBand", Vector3(0.0, 1.96, 0.0), Vector3(0.43, 0.07, 0.43), scarf_material)
	_add_box(self, "GoggleFrame", Vector3(0.0, 1.84, -0.205), Vector3(0.39, 0.105, 0.055), goggle_material)
	_add_box(self, "LeftGoggleLens", Vector3(-0.095, 1.84, -0.238), Vector3(0.12, 0.065, 0.018), lens_material)
	_add_box(self, "RightGoggleLens", Vector3(0.095, 1.84, -0.238), Vector3(0.12, 0.065, 0.018), lens_material)

	# Jacket details and backpack.
	_add_box(self, "JacketZipper", Vector3(0.0, 1.16, -0.337 * body_width), Vector3(0.025, 0.56, 0.018), zipper_material)
	_add_box(self, "LeftPocket", Vector3(-0.19 * body_width, 0.99, -0.315 * body_width), Vector3(0.16, 0.17, 0.035), dark_material)
	_add_box(self, "RightPocket", Vector3(0.19 * body_width, 0.99, -0.315 * body_width), Vector3(0.16, 0.17, 0.035), dark_material)
	_add_box(self, "BackPack", Vector3(0.0, 1.13, 0.29), Vector3(0.38, 0.48, 0.18), dark_material)
	_add_box(self, "ChestPatch", Vector3(0.22 * body_width, 1.33, -0.32 * body_width), Vector3(0.09, 0.11, 0.025), scarf_material)

	# Pivoted sleeves and insulated gloves.
	left_arm = _make_arm("LeftArm", -0.39 * body_width, jacket_material, glove_material)
	right_arm = _make_arm("RightArm", 0.39 * body_width, jacket_material, glove_material)
	_add_box(self, "LeftCollar", Vector3(-0.13, 1.49, -0.18), Vector3(0.13, 0.16, 0.08), jacket_material)
	_add_box(self, "RightCollar", Vector3(0.13, 1.49, -0.18), Vector3(0.13, 0.16, 0.08), jacket_material)

	_try_load_rigged_model()
	_enable_character_shadows()
	_ensure_blob_shadow()
	_ensure_held_snowball()
	_ensure_team_marker()


func _try_load_rigged_model() -> void:
	# The new Blender export contains the character mesh, Mixamo skeleton,
	# clothing and animation actions in one GLB. No external retarget FBX is needed.
	var model_path := MIXAMO_CHARACTER_PATH
	if not ResourceLoader.exists(model_path):
		push_warning("New Mixamo character GLB is missing: " + model_path)
		return

	var packed_model := MIXAMO_CHARACTER_SCENE
	if packed_model == null:
		packed_model = load(model_path) as PackedScene
	if packed_model == null:
		push_warning("Could not load the new Mixamo character GLB as a PackedScene.")
		return

	var instance := packed_model.instantiate() as Node3D
	if instance == null:
		push_warning("The new Mixamo GLB root is not Node3D.")
		return

	rigged_model = instance
	rigged_model.name = "MixamoCharacter"
	rigged_model.rotation.y = PI
	add_child(rigged_model)

	rigged_target_skeleton = _find_skeleton(rigged_model)
	rigged_animation_player = _find_animation_player(rigged_model)
	if rigged_target_skeleton == null:
		push_warning("The new Mixamo GLB contains no Skeleton3D.")
		_fallback_to_procedural()
		return
	if rigged_animation_player == null:
		push_warning("The new Mixamo GLB contains no AnimationPlayer.")
		_fallback_to_procedural()
		return

	_import_breathing_idle_fbx()
	_measure_clip_root_motion()
	_make_rigged_animations_in_place()
	_build_rigged_animation_tree()
	_cache_climb_hips_curve()
	_build_runtime_pose_states()
	_ensure_pose_corrector()
	_ensure_throw_aim_modifier()
	if rigged_model == null or not rigged_states.has("idle"):
		_fallback_to_procedural()
		return

	_apply_rigged_material_tint()
	_apply_character_look_shaders()
	_hide_procedural_meshes(self, rigged_model)
	_enable_character_shadows()
	_ensure_blob_shadow()
	_ensure_held_snowball()
	_ensure_team_marker()


func _fallback_to_procedural() -> void:
	if is_instance_valid(rigged_model):
		rigged_model.queue_free()
	rigged_model = null
	rigged_animation_player = null
	mixamo_animation_player = null
	mixamo_source_skeleton = null
	rigged_target_skeleton = null
	mixamo_retarget_modifier = null
	mixamo_run_clip = ""
	rigged_animation_tree = null
	rigged_playback = null
	rigged_states.clear()
	assigned_clip_states.clear()
	assigned_clip_sources.clear()
	locomotion_speed_parameter_paths.clear()
	clip_root_distance_m.clear()
	clip_native_speed_mps.clear()
	crouch_idle_source = ""
	fall_loop_source = ""
	rigged_current_state = ""
	_show_procedural_meshes(self)
	_enable_character_shadows()
	_ensure_blob_shadow()


func _prepare_mixamo_source(source_skeleton: Skeleton3D, source_player: AnimationPlayer) -> bool:
	var clips := source_player.get_animation_list()
	for clip_name in clips:
		var normalized_clip := String(clip_name).to_lower().replace(" ", "_")
		if normalized_clip.contains("mixamo") or normalized_clip == "run" or normalized_clip.ends_with("/run"):
			mixamo_run_clip = clip_name
			break
	if mixamo_run_clip.is_empty() and clips.size() == 1:
		mixamo_run_clip = clips[0]
	if mixamo_run_clip.is_empty():
		push_warning("Mixamo FBX has no identifiable Run clip: " + str(clips))
		return false

	var renamed := {}
	for bone_index in range(source_skeleton.get_bone_count()):
		var original_name := source_skeleton.get_bone_name(bone_index)
		var humanoid_name := _mixamo_bone_to_humanoid(original_name)
		if humanoid_name.is_empty():
			continue
		if renamed.has(humanoid_name):
			push_warning("Mixamo bone mapping collision for " + humanoid_name)
			return false
		renamed[humanoid_name] = original_name
		source_skeleton.set_bone_name(bone_index, humanoid_name)
		mixamo_mapped_bones += 1

	# FBX animation tracks address bones by their original imported names.
	# Rewrite only the mapped bone subnames after renaming the source skeleton.
	for clip_name in clips:
		var animation := source_player.get_animation(clip_name)
		if animation == null:
			continue
		for track_index in range(animation.get_track_count()):
			var track_path := str(animation.track_get_path(track_index))
			var separator := track_path.rfind(":")
			if separator < 0:
				continue
			var original_track_bone := track_path.substr(separator + 1)
			var humanoid_track_bone := _mixamo_bone_to_humanoid(original_track_bone)
			if not humanoid_track_bone.is_empty():
				animation.track_set_path(
					track_index,
					NodePath(track_path.substr(0, separator + 1) + humanoid_track_bone)
				)

	# Finger and helper bones are intentionally omitted because base.glb
	# does not contain corresponding bones.
	return mixamo_mapped_bones >= 15


func _mixamo_bone_to_humanoid(source_name: String) -> String:
	var normalized := source_name.to_lower()
	normalized = normalized.replace("mixamorig6:", "").replace("mixamorig:", "")
	normalized = normalized.replace("mixamorig6_", "").replace("mixamorig_", "")
	normalized = normalized.replace("mixamorig", "")
	normalized = normalized.replace("_", "").replace(" ", "")
	match normalized:
		"hips": return "Hips"
		"spine": return "Spine"
		"spine1": return "Chest"
		"neck": return "Neck"
		"head": return "Head"
		"leftshoulder": return "LeftShoulder"
		"leftarm": return "LeftUpperArm"
		"leftforearm": return "LeftLowerArm"
		"lefthand": return "LeftHand"
		"rightshoulder": return "RightShoulder"
		"rightarm": return "RightUpperArm"
		"rightforearm": return "RightLowerArm"
		"righthand": return "RightHand"
		"leftupleg": return "LeftUpperLeg"
		"leftleg": return "LeftLowerLeg"
		"leftfoot": return "LeftFoot"
		"lefttoebase": return "LeftToes"
		"rightupleg": return "RightUpperLeg"
		"rightleg": return "RightLowerLeg"
		"rightfoot": return "RightFoot"
		"righttoebase": return "RightToes"
		_:
			return ""


func _hide_procedural_meshes(node: Node, keep: Node) -> void:
	for child in node.get_children():
		if child == keep:
			continue
		if child is VisualInstance3D and child.name != "HeldSnowball" and child.name != "TeamMarker":
			child.visible = false
		_hide_procedural_meshes(child, keep)


func _show_procedural_meshes(node: Node) -> void:
	for child in node.get_children():
		if child is VisualInstance3D:
			child.visible = true
		_show_procedural_meshes(child)


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var found := _find_skeleton(child)
		if found != null:
			return found
	return null


func _normalize_clip_name(clip_name: String) -> String:
	var leaf := clip_name
	if leaf.contains("/"):
		var parts := leaf.split("/")
		leaf = String(parts[parts.size() - 1])
	if leaf.contains("|"):
		var pipe_parts := leaf.split("|")
		leaf = String(pipe_parts[pipe_parts.size() - 1])
	return leaf.to_lower().strip_edges().replace(" ", "_").replace("-", "_").replace("(", "").replace(")", "")


func _resolve_animation_clip(available: PackedStringArray, candidates: Array) -> String:
	for candidate in candidates:
		var exact_name := String(candidate)
		if available.has(exact_name):
			return exact_name
	for candidate in candidates:
		var normalized_candidate := _normalize_clip_name(String(candidate))
		for actual_name in available:
			if _normalize_clip_name(String(actual_name)) == normalized_candidate:
				return String(actual_name)
	return ""


func _set_animation_loop(animation_name: String, should_loop: bool) -> void:
	var animation := rigged_animation_player.get_animation(animation_name)
	if animation != null:
		animation.loop_mode = Animation.LOOP_LINEAR if should_loop else Animation.LOOP_NONE


func _import_breathing_idle_fbx() -> bool:
	const source_path := "res://assets/characters/animations/Breathing Idle.fbx"
	if not ResourceLoader.exists(source_path):
		push_warning("Breathing Idle FBX is missing; assigned breathing animation is unavailable.")
		return false
	var packed := BREATHING_IDLE_SCENE
	if packed == null:
		packed = load(source_path) as PackedScene
	if packed == null:
		push_warning("Could not load the Breathing Idle FBX scene.")
		return false
	var source_root := packed.instantiate()
	if source_root == null:
		push_warning("Could not instantiate the Breathing Idle FBX scene.")
		return false
	var source_player := _find_animation_player(source_root)
	var source_skeleton := _find_skeleton(source_root)
	if source_player == null or source_skeleton == null:
		push_warning("Breathing Idle FBX has no AnimationPlayer or Skeleton3D.")
		source_root.free()
		return false
	var source_clips: PackedStringArray = source_player.get_animation_list()
	var source_clip_name := _resolve_animation_clip(source_clips, ["mixamo_com"])
	if source_clip_name.is_empty():
		push_warning("Breathing Idle FBX does not expose its verified take mixamo_com: " + str(source_clips))
		source_root.free()
		return false
	var source_animation := source_player.get_animation(source_clip_name)
	if source_animation == null or source_animation.length <= 0.0:
		push_warning("Breathing Idle FBX contains an empty Breathing Idle clip.")
		source_root.free()
		return false
	var target_animation_root := rigged_animation_player.get_node_or_null(rigged_animation_player.root_node)
	var source_animation_root := source_player.get_node_or_null(source_player.root_node)
	if target_animation_root == null or source_animation_root == null:
		push_warning("Could not resolve the FBX or GLB AnimationPlayer root node.")
		source_root.free()
		return false
	var copied := source_animation.duplicate(true) as Animation
	if copied == null:
		source_root.free()
		return false
	var old_prefix := str(source_animation_root.get_path_to(source_skeleton)) + ":"
	var new_prefix := str(target_animation_root.get_path_to(rigged_target_skeleton)) + ":"
	var remapped_tracks := 0
	for track_index in range(copied.get_track_count() - 1, -1, -1):
		var track_path := String(copied.track_get_path(track_index))
		if not track_path.begins_with(old_prefix):
			copied.remove_track(track_index)
			continue
		var source_bone := track_path.substr(old_prefix.length())
		var target_bone := _find_compatible_bone(source_bone)
		if target_bone.is_empty():
			copied.remove_track(track_index)
			continue
		copied.track_set_path(track_index, NodePath(new_prefix + target_bone))
		remapped_tracks += 1
	source_root.free()
	if remapped_tracks == 0:
		push_warning("Breathing Idle FBX has no compatible bone tracks.")
		return false
	copied.resource_name = "Breathing Idle"
	copied.loop_mode = Animation.LOOP_LINEAR
	var library := AnimationLibrary.new()
	var add_error := library.add_animation("breathing_idle", copied)
	if add_error != OK:
		push_warning("Could not register the Breathing Idle animation: " + str(add_error))
		return false
	var library_error := rigged_animation_player.add_animation_library("external", library)
	if library_error != OK:
		push_warning("Could not attach the Breathing Idle animation library: " + str(library_error))
		return false
	print("BREATHING_IDLE_FBX_IMPORTED=", source_clip_name, " remapped_bones=", remapped_tracks)
	return true


func _find_compatible_bone(source_name: String) -> String:
	var exact_index := rigged_target_skeleton.find_bone(source_name)
	if exact_index >= 0:
		return rigged_target_skeleton.get_bone_name(exact_index)
	var humanoid_name := _mixamo_bone_to_humanoid(source_name)
	var humanoid_index := rigged_target_skeleton.find_bone(humanoid_name)
	if humanoid_index >= 0:
		return rigged_target_skeleton.get_bone_name(humanoid_index)
	var normalized_source := source_name.to_lower().replace("mixamorig6:", "").replace("mixamorig:", "").replace("mixamorig6_", "").replace("mixamorig_", "").replace("_", "").replace(" ", "")
	for bone_index in range(rigged_target_skeleton.get_bone_count()):
		var candidate := rigged_target_skeleton.get_bone_name(bone_index)
		var normalized_candidate := candidate.to_lower().replace("mixamorig6:", "").replace("mixamorig:", "").replace("mixamorig6_", "").replace("mixamorig_", "").replace("_", "").replace(" ", "")
		if normalized_candidate == normalized_source:
			return candidate
	return ""


func get_assigned_clip_source_name(logical_name: String) -> String:
	return String(assigned_clip_sources.get(logical_name, ""))


func has_assigned_animation_clip(logical_name: String) -> bool:
	return assigned_clip_states.has(logical_name)


func get_assigned_clip_duration(logical_name: String) -> float:
	var source_name := get_assigned_clip_source_name(logical_name)
	if source_name.is_empty() or rigged_animation_player == null:
		return 0.0
	var animation := rigged_animation_player.get_animation(source_name)
	return animation.length if animation != null else 0.0


func play_assigned_clip(logical_name: String, lock_seconds: float = -1.0) -> bool:
	if not assigned_clip_states.has(logical_name) or rigged_playback == null:
		return false
	var duration := get_assigned_clip_duration(logical_name)
	rigged_action_lock = maxf(duration if lock_seconds < 0.0 else lock_seconds, 0.0)
	var state_name := String(assigned_clip_states[logical_name])
	if logical_name == "Running Slide":
		var speed_parameter_path := String(locomotion_speed_parameter_paths.get(state_name, ""))
		if not speed_parameter_path.is_empty() and duration > 0.0 and rigged_action_lock > 0.0:
			rigged_animation_tree.set(speed_parameter_path, duration / rigged_action_lock)
	_set_rigged_state(state_name)
	return true


func is_animation_action_locked() -> bool:
	return rigged_action_lock > 0.0


func cancel_animation_action() -> void:
	rigged_action_lock = 0.0

func begin_slide_exit() -> void:
	rigged_action_lock = 0.0

func _cache_climb_hips_curve() -> void:
	climb_hips_curve = PackedFloat32Array()
	var source_name := get_assigned_clip_source_name("Climbing")
	if source_name.is_empty():
		source_name = "Climbing"
	if rigged_animation_player == null or not rigged_animation_player.has_animation(source_name):
		return
	var animation := rigged_animation_player.get_animation(source_name)
	var track_index := _find_hips_position_track(animation)
	if animation == null or track_index < 0:
		return
	climb_start_hips_z = animation.position_track_interpolate(track_index, 0.0).z
	var peak_rise := 0.0
	var sample_count := 48
	for sample_index in range(sample_count + 1):
		var sample_time := animation.length * float(sample_index) / float(sample_count)
		var hips_z: float = animation.position_track_interpolate(track_index, sample_time).z
		# More negative local Z lifts the Mixamo hips in world space.
		var rise_m := (climb_start_hips_z - hips_z) * 0.01
		climb_hips_curve.append(rise_m)
		peak_rise = maxf(peak_rise, rise_m)
	climb_peak_rise_m = maxf(peak_rise, 0.05)

func get_climb_peak_rise() -> float:
	return climb_peak_rise_m

func begin_climb_playback(obstacle_height: float, duration: float) -> void:
	climb_obstacle_height = maxf(obstacle_height, 0.0)
	climb_vertical_scale = 1.0
	climb_progress = 0.0
	climb_scale_active = true
	play_assigned_clip("Climbing", duration)

func set_climb_progress(progress: float) -> void:
	climb_progress = clampf(progress, 0.0, 1.0)

func end_climb_playback() -> void:
	climb_scale_active = false
	climb_progress = 0.0
	rigged_action_lock = LANDING_ACTION_LOCK
	if rigged_states.has("land"):
		_set_rigged_state("land")

func get_climb_scaled_rise(progress: float = -1.0) -> float:
	# One continuous vault: ease-in-out up to obstacle height plus clearance,
	# then a short settle. The raw Climbing clip has a dip and a second lift.
	var sample_progress := climb_progress if progress < 0.0 else clampf(progress, 0.0, 1.0)
	var peak := climb_obstacle_height + CLIMB_CLEARANCE
	if sample_progress <= CLIMB_RISE_END:
		var rise_t := sample_progress / CLIMB_RISE_END
		return peak * _ease_in_out(rise_t)
	var settle_t := (sample_progress - CLIMB_RISE_END) / (1.0 - CLIMB_RISE_END)
	return lerpf(peak, 0.0, _ease_in_out(settle_t))

func _ease_in_out(t: float) -> float:
	var x := clampf(t, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)

func _ensure_pose_corrector() -> void:
	if get_node_or_null("ClimbPoseCorrector") != null:
		return
	var corrector := Node.new()
	corrector.name = "ClimbPoseCorrector"
	corrector.set_script(load("res://scripts/climb_pose_corrector.gd"))
	add_child(corrector)

func _ensure_throw_aim_modifier() -> void:
	if rigged_target_skeleton == null:
		return
	if rigged_target_skeleton.get_node_or_null("ThrowAimModifier") != null:
		throw_aim_modifier = rigged_target_skeleton.get_node("ThrowAimModifier") as SkeletonModifier3D
		return
	var modifier := SkeletonModifier3D.new()
	modifier.name = "ThrowAimModifier"
	modifier.set_script(load("res://scripts/throw_aim_modifier.gd"))
	rigged_target_skeleton.add_child(modifier)
	rigged_target_skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	throw_aim_modifier = modifier

func begin_throw_aim(world_direction: Vector3) -> void:
	var planar := Vector3(world_direction.x, 0.0, world_direction.z)
	if planar.length() < 0.05:
		planar = -global_basis.z
		planar.y = 0.0
	throw_aim_world_dir = world_direction.normalized() if world_direction.length() > 0.05 else planar.normalized()
	var facing := -global_basis.z
	facing.y = 0.0
	if facing.length() < 0.05:
		facing = Vector3.FORWARD
	facing = facing.normalized()
	planar = planar.normalized()
	var total_yaw := facing.signed_angle_to(planar, Vector3.UP)
	throw_aim_root_yaw = 0.0
	if absf(total_yaw) > THROW_AIM_MAX_YAW:
		throw_aim_root_yaw = clampf(total_yaw - signf(total_yaw) * THROW_AIM_MAX_YAW, -THROW_AIM_ROOT_MAX, THROW_AIM_ROOT_MAX)
	throw_aim_yaw = clampf(total_yaw - throw_aim_root_yaw, -THROW_AIM_MAX_YAW, THROW_AIM_MAX_YAW)
	var horiz := Vector3(world_direction.x, 0.0, world_direction.z).length()
	throw_aim_pitch = clampf(atan2(world_direction.y, maxf(horiz, 0.05)), -THROW_AIM_MAX_PITCH, THROW_AIM_MAX_PITCH)
	if throw_aim_weight <= 0.001:
		throw_aim_base_yaw = rotation.y
	throw_aim_root_target = throw_aim_base_yaw + throw_aim_root_yaw
	throw_aim_active = true
	throw_aim_releasing = false

func end_throw_aim() -> void:
	throw_aim_releasing = true

func get_spine_aim_yaw() -> float:
	var measured := _measure_spine_yaw()
	if absf(measured) > 0.05:
		return measured
	return throw_aim_yaw * throw_aim_weight

func _measure_spine_yaw() -> float:
	if rigged_target_skeleton == null:
		return 0.0
	var head_index := rigged_target_skeleton.find_bone("mixamorig6_Head")
	var hips_index := rigged_target_skeleton.find_bone("mixamorig6_Hips")
	if head_index < 0 or hips_index < 0:
		return throw_aim_yaw * throw_aim_weight
	rigged_target_skeleton.force_update_all_bone_transforms()
	var head_basis := rigged_target_skeleton.get_bone_global_pose(head_index).basis
	var hips_basis := rigged_target_skeleton.get_bone_global_pose(hips_index).basis
	var head_forward := -head_basis.z
	var hips_forward := -hips_basis.z
	head_forward.y = 0.0
	hips_forward.y = 0.0
	if head_forward.length() < 0.05 or hips_forward.length() < 0.05:
		return throw_aim_yaw * throw_aim_weight
	return hips_forward.normalized().signed_angle_to(head_forward.normalized(), Vector3.UP)

func _tick_throw_aim(delta: float) -> void:
	if throw_aim_active and not throw_aim_releasing:
		throw_aim_weight = move_toward(throw_aim_weight, 1.0, delta / THROW_AIM_EASE_IN)
		rotation.y = lerp_angle(rotation.y, throw_aim_root_target, 1.0 - exp(-18.0 * delta))
	elif throw_aim_releasing or (not throw_aim_active and throw_aim_weight > 0.0):
		throw_aim_weight = move_toward(throw_aim_weight, 0.0, delta / THROW_AIM_EASE_OUT)
		if throw_aim_weight <= 0.001:
			throw_aim_active = false
			throw_aim_releasing = false
			throw_aim_weight = 0.0
			throw_aim_root_yaw = 0.0
			throw_aim_root_target = rotation.y

func _apply_throw_aim_modifier() -> void:
	var frame := Engine.get_physics_frames()
	if throw_aim_applied_frame == frame:
		return
	throw_aim_applied_frame = frame
	# Write the twist onto the bones directly. SkeletonModifier3D is unreliable
	# on the Compatibility/web path, and the headless test only read the
	# requested yaw, so a modifier that never ran still passed.
	_apply_spine_twist_direct(throw_aim_yaw * throw_aim_weight, throw_aim_pitch * throw_aim_weight)
	if throw_aim_modifier != null and throw_aim_modifier.has_method("set_aim_twist"):
		throw_aim_modifier.call("set_aim_twist", 0.0, 0.0)

func _apply_spine_twist_direct(yaw_radians: float, pitch_radians: float) -> void:
	if rigged_target_skeleton == null:
		return
	if absf(yaw_radians) < 0.0005 and absf(pitch_radians) < 0.0005:
		return
	var bones := ["mixamorig6_Spine", "mixamorig6_Spine1", "mixamorig6_Spine2", "mixamorig6_Neck", "mixamorig6_Head"]
	var weights := [0.25, 0.30, 0.30, 0.08, 0.07]
	for index in range(bones.size()):
		var bone_index := rigged_target_skeleton.find_bone(bones[index])
		if bone_index < 0:
			continue
		var pose_rotation := rigged_target_skeleton.get_bone_pose_rotation(bone_index)
		var yaw_twist := Quaternion(Vector3.UP, yaw_radians * weights[index])
		var pitch_twist := Quaternion(Vector3.RIGHT, pitch_radians * weights[index])
		rigged_target_skeleton.set_bone_pose_rotation(bone_index, yaw_twist * pitch_twist * pose_rotation)
	rigged_target_skeleton.force_update_all_bone_transforms()

func apply_climb_pose_correction() -> void:
	if climb_scale_active:
		_apply_climb_hips_scale()
	_tick_throw_aim(get_process_delta_time())
	_apply_throw_aim_modifier()

func _process(_delta: float) -> void:
	if throw_pose_locked:
		_hold_throw_review_pose()
		return
	if react_review_locked:
		hold_react_review(react_review_from)
		return
	_apply_pose_overlays()


func _physics_process(delta: float) -> void:
	if throw_pose_locked:
		_hold_throw_review_pose()
		return
	if react_review_locked:
		hold_react_review(react_review_from)
		return
	if climb_scale_active:
		_apply_climb_hips_scale()
	_tick_throw_aim(delta)
	_apply_throw_aim_modifier()
	_update_held_snowball()
	_update_invuln_blink(delta)
	_tick_hit_flash(delta)
	if hit_react_left > 0.0:
		hit_react_left = maxf(0.0, hit_react_left - delta)
		if hit_react_left <= 0.0 and not ko_locked:
			rotation.x = 0.0
			rotation.z = 0.0
	_apply_pose_overlays()


func set_strafe_lean(amount: float) -> void:
	strafe_lean = clampf(amount, -1.0, 1.0)


func _apply_pose_overlays() -> void:
	if rigged_target_skeleton == null or ko_locked:
		return
	var wants_cover := cover_pose
	var wants_strafe := absf(strafe_lean) >= 0.04 and end_pose.is_empty()
	var wants_react := hit_react_left > 0.0 and not ko_locked and end_pose.is_empty()
	var wants_end := not end_pose.is_empty()
	if not wants_cover and not wants_strafe and not wants_react and not wants_end:
		return
	if not _claim_pose_overlay():
		return
	_reapply_animation_pose()
	if wants_cover:
		_apply_cover_pose()
	if wants_strafe:
		_apply_strafe_lean()
	if wants_react:
		_apply_hit_react_pose()
	if wants_end:
		_apply_end_pose()


func _reapply_animation_pose() -> void:
	if throw_pose_locked or rigged_animation_tree == null or not rigged_animation_tree.active:
		return
	rigged_animation_tree.advance(0.0)


func _apply_cover_pose() -> void:
	position.y = 0.0
	rotation.x = 0.0
	var hips := rigged_target_skeleton.find_bone("mixamorig6_Hips")
	if hips >= 0:
		var hips_origin := rigged_target_skeleton.get_bone_pose_position(hips)
		hips_origin.z -= 18.0
		rigged_target_skeleton.set_bone_pose_position(hips, hips_origin)
	var head := rigged_target_skeleton.find_bone("mixamorig6_Head")
	if head >= 0:
		var head_pose := rigged_target_skeleton.get_bone_pose_rotation(head)
		rigged_target_skeleton.set_bone_pose_rotation(head, head_pose * Quaternion(Vector3.UP, 0.55))
	rigged_target_skeleton.force_update_all_bone_transforms()


func _apply_strafe_lean() -> void:
	rotation.z = strafe_lean * -0.38
	var spine := rigged_target_skeleton.find_bone("mixamorig6_Spine1")
	if spine < 0:
		spine = rigged_target_skeleton.find_bone("mixamorig6_Spine")
	if spine < 0:
		return
	var pose := rigged_target_skeleton.get_bone_pose_rotation(spine)
	# Mixamo spine local Z follows the bone, so a Z roll reads as a side lean.
	rigged_target_skeleton.set_bone_pose_rotation(spine, pose * Quaternion(Vector3.BACK, strafe_lean * 0.46))
	rigged_target_skeleton.force_update_all_bone_transforms()


func play_hit_react(from_world: Vector3) -> void:
	note_hit_direction(from_world)
	flash_hit()
	hit_react_left = 0.55
	_apply_hit_react_pose()


func hold_hit_flash() -> void:
	hit_flash_left = 8.0
	_apply_hit_flash_look(true)


func hold_react_review(from_world: Vector3) -> void:
	react_review_locked = true
	react_review_from = from_world
	note_hit_direction(from_world)
	hold_hit_flash()
	hit_react_left = 8.0
	ko_locked = false
	var source_name := get_assigned_clip_source_name("Standard React Large From Front")
	if rigged_animation_player != null and not source_name.is_empty() and rigged_animation_player.has_animation(source_name):
		if rigged_animation_tree != null:
			rigged_animation_tree.active = false
		rigged_animation_player.play(source_name)
		rigged_animation_player.seek(0.22, true)
		rigged_animation_player.advance(0.0)
		rigged_animation_player.pause()
		rigged_current_state = String(assigned_clip_states.get("Standard React Large From Front", "idle"))
		rigged_action_lock = 8.0
	_apply_hit_react_pose()


func _apply_hit_react_pose() -> void:
	if rigged_target_skeleton == null:
		return
	rotation.z = ko_lean * 0.48
	rotation.x = 0.22 * ko_fall_sign
	var spine := rigged_target_skeleton.find_bone("mixamorig6_Spine")
	if spine >= 0:
		var pose := rigged_target_skeleton.get_bone_pose_rotation(spine)
		rigged_target_skeleton.set_bone_pose_rotation(
			spine,
			pose * Quaternion(Vector3.RIGHT, 0.34 * ko_fall_sign) * Quaternion(Vector3.FORWARD, ko_lean * 0.72)
		)
	var head := rigged_target_skeleton.find_bone("mixamorig6_Head")
	if head >= 0:
		var head_pose := rigged_target_skeleton.get_bone_pose_rotation(head)
		rigged_target_skeleton.set_bone_pose_rotation(head, head_pose * Quaternion(Vector3.RIGHT, 0.28 * ko_fall_sign))
	rigged_target_skeleton.force_update_all_bone_transforms()


func _claim_pose_overlay() -> bool:
	var frame := Engine.get_process_frames()
	if pose_overlay_frame == frame:
		return false
	pose_overlay_frame = frame
	return true


func _tick_hit_flash(delta: float) -> void:
	if hit_flash_left <= 0.0:
		return
	hit_flash_left = maxf(0.0, hit_flash_left - delta)
	if hit_flash_left <= 0.0:
		_restore_team_look()


func _apply_end_pose() -> void:
	if end_pose.is_empty() or rigged_target_skeleton == null:
		return
	var spine := rigged_target_skeleton.find_bone("mixamorig6_Spine")
	if spine < 0:
		return
	var pose := rigged_target_skeleton.get_bone_pose_rotation(spine)
	if end_pose == "victory":
		rotation.x = 0.0
		rigged_target_skeleton.set_bone_pose_rotation(spine, pose * Quaternion(Vector3.RIGHT, -0.22))
		_raise_arm("mixamorig6_LeftArm", -1.85)
		_raise_arm("mixamorig6_RightArm", -1.85)
		_raise_arm("mixamorig6_LeftForeArm", -0.35)
		_raise_arm("mixamorig6_RightForeArm", -0.35)
	elif end_pose == "defeat":
		rotation.x = 0.0
		position.y = 0.0
		rigged_target_skeleton.set_bone_pose_rotation(spine, pose * Quaternion(Vector3.RIGHT, 0.28))
		_raise_arm("mixamorig6_LeftArm", 0.18)
		_raise_arm("mixamorig6_RightArm", 0.18)
		var head := rigged_target_skeleton.find_bone("mixamorig6_Head")
		if head >= 0:
			var head_pose := rigged_target_skeleton.get_bone_pose_rotation(head)
			rigged_target_skeleton.set_bone_pose_rotation(head, head_pose * Quaternion(Vector3.RIGHT, 0.42))
		var neck := rigged_target_skeleton.find_bone("mixamorig6_Neck")
		if neck >= 0:
			var neck_pose := rigged_target_skeleton.get_bone_pose_rotation(neck)
			rigged_target_skeleton.set_bone_pose_rotation(neck, neck_pose * Quaternion(Vector3.RIGHT, 0.22))
	rigged_target_skeleton.force_update_all_bone_transforms()

func _raise_arm(bone_name: String, angle: float) -> void:
	var bone := rigged_target_skeleton.find_bone(bone_name)
	if bone < 0:
		return
	var pose := rigged_target_skeleton.get_bone_pose_rotation(bone)
	rigged_target_skeleton.set_bone_pose_rotation(bone, pose * Quaternion(Vector3.RIGHT, angle))


func _apply_climb_hips_scale() -> void:
	if rigged_target_skeleton == null:
		return
	var hips_index := rigged_target_skeleton.find_bone("mixamorig6_Hips")
	if hips_index < 0:
		return
	# The CharacterBody already follows the scaled climb curve, so cancel the
	# clip's baked vertical hips travel and keep the standing hips height.
	var pose := rigged_target_skeleton.get_bone_pose(hips_index)
	pose.origin.z = climb_start_hips_z
	rigged_target_skeleton.set_bone_pose_position(hips_index, pose.origin)

func get_right_hand_global_position() -> Vector3:
	if rigged_target_skeleton == null or not rigged_target_skeleton.is_inside_tree():
		return Vector3.INF
	_apply_throw_aim_modifier()
	rigged_target_skeleton.force_update_all_bone_transforms()
	var hand_index := _find_named_bone(RIGHT_HAND_BONES)
	if hand_index < 0:
		return Vector3.INF
	var hand_position := rigged_target_skeleton.global_transform * rigged_target_skeleton.get_bone_global_pose(hand_index).origin
	var index_bone := _find_named_bone(RIGHT_HAND_INDEX_BONES)
	if index_bone >= 0:
		var index_position := rigged_target_skeleton.global_transform * rigged_target_skeleton.get_bone_global_pose(index_bone).origin
		return hand_position.lerp(index_position, 0.45)
	return hand_position


func get_right_palm_global_position() -> Vector3:
	if rigged_target_skeleton == null or not rigged_target_skeleton.is_inside_tree():
		return Vector3.INF
	_apply_throw_aim_modifier()
	rigged_target_skeleton.force_update_all_bone_transforms()
	var hand_index := _find_named_bone(RIGHT_HAND_BONES)
	if hand_index < 0:
		return Vector3.INF
	var skeleton_xform := rigged_target_skeleton.global_transform
	var hand_pose := rigged_target_skeleton.get_bone_global_pose(hand_index)
	var palm_local := hand_pose.origin
	var index_bone := _find_named_bone(RIGHT_HAND_INDEX_BONES)
	if index_bone >= 0:
		var index_origin := rigged_target_skeleton.get_bone_global_pose(index_bone).origin
		palm_local = hand_pose.origin.lerp(index_origin, 0.78)
	# Mixamo bones live in centimetres under a 0.01 armature. Push the ball
	# into the palm and slightly off the glove so the full sphere reads.
	var finger_dir := (palm_local - hand_pose.origin)
	if finger_dir.length() > 0.01:
		palm_local += finger_dir.normalized() * 2.4
	palm_local += hand_pose.basis.z.normalized() * 2.2
	return skeleton_xform * palm_local

func _find_named_bone(candidates: Array) -> int:
	if rigged_target_skeleton == null:
		return -1
	for bone_name in candidates:
		var bone_index := rigged_target_skeleton.find_bone(String(bone_name))
		if bone_index >= 0:
			return bone_index
	return -1

func get_throw_release_time() -> float:
	return THROW_RELEASE_CLIP_TIME / THROW_ANIMATION_SPEED

func is_throw_release_ready() -> bool:
	if rigged_model == null or rigged_playback == null:
		return true
	# Only the Throw clip's own playhead counts. Using the previous locomotion
	# clip made a late idle/run position look like the release frame and spawned
	# the snowball from the hip on the first physics tick.
	if String(rigged_playback.get_current_node()) != "throw":
		return false
	return rigged_playback.get_current_play_position() >= get_throw_release_time()

func is_throw_playing() -> bool:
	if throw_pose_locked:
		return true
	if rigged_playback == null:
		return false
	return String(rigged_playback.get_current_node()) == "throw" or rigged_current_state == "throw"


func lock_throw_pose() -> void:
	throw_pose_locked = true
	rigged_throw_time = 0.0
	rigged_action_lock = 2.0
	throw_aim_active = true
	throw_aim_releasing = false
	_hold_throw_review_pose()


func _hold_throw_review_pose() -> void:
	if rigged_animation_player == null or not rigged_animation_player.has_animation(throw_clip_name):
		return
	if rigged_animation_tree != null:
		rigged_animation_tree.active = false
	rigged_animation_player.play(throw_clip_name)
	rigged_animation_player.seek(THROW_REVIEW_POSE_TIME, true)
	rigged_animation_player.advance(0.0)
	rigged_animation_player.pause()
	rigged_current_state = "throw"
	held_snowball_visible = false
	if held_snowball != null:
		held_snowball.visible = false
	if rigged_target_skeleton != null:
		rigged_target_skeleton.force_update_all_bone_transforms()


func set_cover_pose(enabled: bool) -> void:
	var starting := enabled and not cover_pose
	cover_pose = enabled
	if not enabled:
		position.y = 0.0
		return
	position.y = 0.0
	if starting and rigged_model != null:
		cover_pose = false
		set_player_locomotion("Crouch Idle", 0.0, 0.05, 0.0)
		cover_pose = true
	_apply_pose_overlays()


# The Mixamo clips carry root motion on the hips. The hips bone's parent space is
# the armature space (centimetres, Z-up): local X and local Y are the horizontal
# axes in the game world, and local Z is vertical. Left untouched, Run, Walking,
# Throw, Jump, Slide and most other clips slide the mesh away from the logical
# root and snap back when the clip loops or ends.
# Pin the horizontal components of every hips position key to the Idle clip's
# first key (the body stays centred over the root, as it does at idle) and keep
# local Z so bobbing, crouching and jumping keep their vertical motion.
const HIPS_BONE_NAMES := ["mixamorig6_Hips", "mixamorig6:Hips"]

func _find_hips_position_track(animation: Animation) -> int:
	for track_index in range(animation.get_track_count()):
		if animation.track_get_type(track_index) != Animation.TYPE_POSITION_3D:
			continue
		var track_path := String(animation.track_get_path(track_index))
		var separator := track_path.rfind(":")
		if separator < 0:
			continue
		if HIPS_BONE_NAMES.has(track_path.substr(separator + 1)):
			return track_index
	return -1

func _make_rigged_animations_in_place() -> void:
	if rigged_animation_player == null or rigged_target_skeleton == null:
		return
	var anchor := Vector2.ZERO
	var have_anchor := false
	var idle_animation := rigged_animation_player.get_animation("Idle")
	if idle_animation != null:
		var idle_track := _find_hips_position_track(idle_animation)
		if idle_track >= 0 and idle_animation.track_get_key_count(idle_track) > 0:
			var idle_first: Vector3 = idle_animation.position_track_interpolate(idle_track, 0.0)
			anchor = Vector2(idle_first.x, idle_first.y)
			have_anchor = true
	if not have_anchor:
		for bone_name in HIPS_BONE_NAMES:
			var bone_index := rigged_target_skeleton.find_bone(bone_name)
			if bone_index >= 0:
				var rest_origin := rigged_target_skeleton.get_bone_rest(bone_index).origin
				anchor = Vector2(rest_origin.x, rest_origin.y)
				have_anchor = true
				break
	if not have_anchor:
		push_warning("Could not find the hips bone; keeping root motion in the imported clips.")
		return
	for clip_name in rigged_animation_player.get_animation_list():
		var animation := rigged_animation_player.get_animation(clip_name)
		if animation == null or animation.has_meta("in_place_hips"):
			continue
		var track_index := _find_hips_position_track(animation)
		if track_index < 0 or animation.track_get_key_count(track_index) == 0:
			continue
		var first_key: Vector3 = animation.track_get_key_value(track_index, 0)
		# Only clips stored in the armature's Z-up centimetre space. The external
		# Breathing Idle clip uses a different space and is already in place.
		if absf(first_key.z) < 20.0:
			continue
		for key_index in range(animation.track_get_key_count(track_index)):
			var value: Vector3 = animation.track_get_key_value(track_index, key_index)
			value.x = anchor.x
			value.y = anchor.y
			animation.track_set_key_value(track_index, key_index, value)
		animation.set_meta("in_place_hips", true)

func _measure_clip_root_motion() -> void:
	clip_root_distance_m.clear()
	clip_native_speed_mps.clear()
	if rigged_animation_player == null:
		return
	for clip_name in rigged_animation_player.get_animation_list():
		var animation := rigged_animation_player.get_animation(clip_name)
		if animation == null or animation.length <= 0.0:
			continue
		var track_index := _find_hips_position_track(animation)
		if track_index < 0 or animation.track_get_key_count(track_index) == 0:
			continue
		var first_key: Vector3 = animation.position_track_interpolate(track_index, 0.0)
		if absf(first_key.z) < 20.0:
			continue
		var last_key: Vector3 = animation.position_track_interpolate(track_index, animation.length)
		var distance_m := Vector2(last_key.x - first_key.x, last_key.y - first_key.y).length() * 0.01
		clip_root_distance_m[String(clip_name)] = distance_m
		clip_native_speed_mps[String(clip_name)] = distance_m / animation.length

func _refresh_native_clip_speeds() -> void:
	if rigged_animation_player == null:
		return
	for clip_name in clip_root_distance_m.keys():
		var animation := rigged_animation_player.get_animation(String(clip_name))
		if animation == null or animation.length <= 0.0:
			continue
		clip_native_speed_mps[String(clip_name)] = float(clip_root_distance_m[clip_name]) / animation.length

func get_clip_native_speed(logical_name: String) -> float:
	var source_name := logical_name
	if assigned_clip_sources.has(logical_name):
		source_name = String(assigned_clip_sources[logical_name])
	elif logical_name == "Walk":
		source_name = "Walking"
	return float(clip_native_speed_mps.get(source_name, clip_native_speed_mps.get(logical_name, 0.0)))

func get_clip_root_distance(logical_name: String) -> float:
	var source_name := logical_name
	if assigned_clip_sources.has(logical_name):
		source_name = String(assigned_clip_sources[logical_name])
	return float(clip_root_distance_m.get(source_name, clip_root_distance_m.get(logical_name, 0.0)))

func face_horizontal_velocity(horizontal_velocity: Vector3, delta: float) -> void:
	var planar := Vector3(horizontal_velocity.x, 0.0, horizontal_velocity.z)
	if planar.length() < 0.08:
		return
	var desired_world_yaw := atan2(-planar.x, -planar.z)
	var current_world_yaw := global_rotation.y
	var yaw_error := absf(angle_difference(current_world_yaw, desired_world_yaw))
	var next_world_yaw := desired_world_yaw
	if yaw_error <= VISUAL_SNAP_TURN_RADIANS:
		next_world_yaw = rotate_toward(current_world_yaw, desired_world_yaw, VISUAL_TURN_RATE * delta)
	var parent_node := get_parent() as Node3D
	if parent_node != null:
		rotation.y = next_world_yaw - parent_node.global_rotation.y
	else:
		rotation.y = next_world_yaw

func get_current_locomotion_speed_scale() -> float:
	if rigged_animation_tree == null:
		return 1.0
	var speed_parameter_path := String(locomotion_speed_parameter_paths.get(rigged_current_state, ""))
	if speed_parameter_path.is_empty():
		return 1.0
	return float(rigged_animation_tree.get(speed_parameter_path))

func _build_rigged_animation_tree() -> void:
	var available_clips: PackedStringArray = rigged_animation_player.get_animation_list()
	var base_aliases := {
		"idle": ["Idle"],
		"walk": ["Walking"],
		"run": ["Run"],
		"jump": ["Jump"],
		"throw": ["Throw"]
	}
	var resolved: Dictionary = {}
	for state_name in base_aliases:
		var source_name := _resolve_animation_clip(available_clips, base_aliases[state_name])
		if not source_name.is_empty():
			resolved[state_name] = source_name
	if not resolved.has("idle"):
		push_warning("Mixamo character has no exact Idle clip. Available clips: " + str(available_clips))
		_fallback_to_procedural()
		return
	for state_name in ["idle", "walk", "run"]:
		if resolved.has(state_name):
			_set_animation_loop(String(resolved[state_name]), true)
	if resolved.has("run"):
		_scale_animation_duration(rigged_animation_player.get_animation(resolved["run"]), RUN_ANIMATION_SPEED)
	if resolved.has("throw"):
		throw_clip_name = String(resolved["throw"])
		_set_animation_loop(throw_clip_name, false)
		var throw_animation := rigged_animation_player.get_animation(throw_clip_name)
		if not throw_animation.has_meta("throw_scaled"):
			throw_animation.set_meta("throw_scaled", true)
			_scale_animation_duration(throw_animation, THROW_ANIMATION_SPEED)
	_add_idle_leg_stance_tracks(rigged_animation_player.get_animation(resolved["idle"]))
	_refresh_native_clip_speeds()

	locomotion_speed_parameter_paths.clear()
	var machine := AnimationNodeStateMachine.new()
	rigged_states.clear()
	for state_name in base_aliases:
		if not resolved.has(state_name):
			continue
		var uses_speed_scale: bool = state_name in ["walk", "run"]
		var base_node := _make_animation_state(String(resolved[state_name]), uses_speed_scale)
		machine.add_node(state_name, base_node)
		rigged_states.append(state_name)
		if uses_speed_scale:
			locomotion_speed_parameter_paths[state_name] = "parameters/%s/Speed/scale" % state_name

	assigned_clip_states.clear()
	assigned_clip_sources.clear()
	var gameplay_clips: Array = ASSIGNED_ANIMATION_CLIPS.duplicate()
	gameplay_clips.append_array(EXTRA_GAMEPLAY_CLIPS)
	for logical_name in gameplay_clips:
		var clip_name := String(logical_name)
		var candidates: Array = ASSIGNED_CLIP_ALIASES.get(clip_name, [clip_name])
		var source_name := _resolve_animation_clip(available_clips, candidates)
		if source_name.is_empty():
			push_warning("Assigned animation is missing from the GLB/FBX library: " + clip_name)
			continue
		var state_name := "clip_" + clip_name.to_snake_case()
		var suffix := 2
		while machine.has_node(state_name):
			state_name = "clip_" + clip_name.to_snake_case() + "_" + str(suffix)
			suffix += 1
		var uses_speed_scale: bool = clip_name in ["Walking", "Slow Run", "Sneak Walk", "Running Arc", "Running Up Stairs", "Running Slide"]
		var clip_node := _make_animation_state(source_name, uses_speed_scale)
		machine.add_node(state_name, clip_node)
		rigged_states.append(state_name)
		assigned_clip_states[clip_name] = state_name
		assigned_clip_sources[clip_name] = source_name
		if uses_speed_scale:
			locomotion_speed_parameter_paths[state_name] = "parameters/%s/Speed/scale" % state_name
		_set_animation_loop(source_name, LOOPING_ANIMATION_CLIPS.has(clip_name))

	# The source GLB has no dedicated Falling or Landing clips. Reuse verified
	# imported clips as logical phase states without inventing animation names.
	var falling_source := String(assigned_clip_sources.get("Jumping Down", ""))
	if not falling_source.is_empty():
		var falling_node := AnimationNodeAnimation.new()
		falling_node.animation = falling_source
		machine.add_node("fall", falling_node)
		rigged_states.append("fall")
	var landing_source := String(assigned_clip_sources.get("Idle (1)", ""))
	if not landing_source.is_empty():
		var landing_node := AnimationNodeAnimation.new()
		landing_node.animation = landing_source
		machine.add_node("land", landing_node)
		rigged_states.append("land")

	set_meta("assigned_clip_states", assigned_clip_states)
	if rigged_states.is_empty():
		push_warning("No supported animation names found in Mixamo character.")
		_fallback_to_procedural()
		return
	_connect_rigged_transitions(machine)
	var start_transition := AnimationNodeStateMachineTransition.new()
	start_transition.xfade_time = 0.0
	machine.add_transition("Start", "idle", start_transition)
	rigged_animation_tree = AnimationTree.new()
	rigged_animation_tree.name = "RiggedAnimationTree"
	rigged_animation_tree.tree_root = machine
	add_child(rigged_animation_tree)
	rigged_animation_tree.anim_player = rigged_animation_tree.get_path_to(rigged_animation_player)
	rigged_animation_tree.active = true
	rigged_playback = rigged_animation_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	rigged_playback.start("idle", true)
	rigged_current_state = "idle"

func _connect_rigged_transitions(machine: AnimationNodeStateMachine) -> void:
	for from_state in rigged_states:
		for to_state in rigged_states:
			if from_state == to_state:
				continue
			if machine.has_transition(from_state, to_state):
				continue
			var transition := AnimationNodeStateMachineTransition.new()
			transition.xfade_time = _transition_blend_time(from_state, to_state)
			machine.add_transition(from_state, to_state, transition)

func _transition_blend_time(from_state: String, to_state: String) -> float:
	if to_state == "throw":
		return 0.08
	if from_state.begins_with("clip_running_slide") or to_state.begins_with("clip_running_slide"):
		return SLIDE_EXIT_BLEND_TIME
	if from_state in ["idle", "crouch_idle", "clip_sneak_walk"] or to_state in ["idle", "crouch_idle", "clip_sneak_walk"]:
		return CROUCH_BLEND_TIME
	if from_state in ["jump", "fall", "land", "clip_jump", "clip_jump_1", "clip_running_jump"] or to_state in ["jump", "fall", "land"]:
		return 0.16
	if (from_state in ["idle", "walk", "run"] and to_state in ["idle", "walk", "run"]):
		return 0.22
	return 0.18

func _build_runtime_pose_states() -> void:
	if rigged_animation_player == null or rigged_target_skeleton == null or rigged_animation_tree == null:
		return
	var machine := rigged_animation_tree.tree_root as AnimationNodeStateMachine
	if machine == null:
		return
	var tree_was_active := rigged_animation_tree.active
	rigged_animation_tree.active = false
	sneak_idle_sample_time = _choose_sneak_idle_sample_time()
	crouch_idle_source = _capture_pose_animation("Sneak Walk", sneak_idle_sample_time, "crouch_idle", true, true)
	var jump_source := get_assigned_clip_source_name("Jump")
	if jump_source.is_empty():
		jump_source = "Jump"
	var jump_animation := rigged_animation_player.get_animation(jump_source)
	var fall_sample := 0.5
	if jump_animation != null:
		fall_sample = clampf(jump_animation.length * 0.19, 0.35, 0.55)
	fall_loop_source = _capture_pose_animation(jump_source, fall_sample, "fall_loop", true, true)
	rigged_animation_tree.active = tree_was_active
	if not crouch_idle_source.is_empty() and not machine.has_node("crouch_idle"):
		var crouch_node := AnimationNodeAnimation.new()
		crouch_node.animation = crouch_idle_source
		machine.add_node("crouch_idle", crouch_node)
		rigged_states.append("crouch_idle")
	if not fall_loop_source.is_empty() and machine.has_node("fall"):
		var falling_node := machine.get_node("fall") as AnimationNodeAnimation
		if falling_node != null:
			falling_node.animation = fall_loop_source
	_connect_rigged_transitions(machine)
	rigged_animation_tree.tree_root = machine
	rigged_animation_tree.active = true
	rigged_playback = rigged_animation_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	if rigged_playback != null:
		rigged_playback.start("idle", true)
		rigged_current_state = "idle"

func _choose_sneak_idle_sample_time() -> float:
	var source_name := get_assigned_clip_source_name("Sneak Walk")
	if source_name.is_empty():
		source_name = "Sneak Walk"
	var animation := rigged_animation_player.get_animation(source_name)
	if animation == null:
		return 0.0
	var best_time := 0.0
	var best_score := INF
	var sample_time := 0.0
	while sample_time <= animation.length:
		var clamped_time := minf(sample_time, maxf(animation.length - 0.0001, 0.0))
		rigged_animation_player.play(source_name)
		rigged_animation_player.seek(clamped_time, true)
		rigged_animation_player.advance(0.0)
		rigged_target_skeleton.force_update_all_bone_transforms()
		var left_foot := _bone_world_origin("mixamorig6_LeftFoot")
		var right_foot := _bone_world_origin("mixamorig6_RightFoot")
		var left_toe := _bone_world_origin("mixamorig6_LeftToeBase")
		var right_toe := _bone_world_origin("mixamorig6_RightToeBase")
		var level := absf(left_foot.y - right_foot.y) + absf(left_toe.y - right_toe.y)
		var together := Vector2(left_foot.x - right_foot.x, left_foot.z - right_foot.z).length()
		var planted := maxf(left_toe.y, 0.0) + maxf(right_toe.y, 0.0)
		var score := level * 3.0 + together + planted * 1.5
		if score < best_score:
			best_score = score
			best_time = clamped_time
		sample_time += 1.0 / 30.0
	return best_time

func _bone_world_origin(bone_name: String) -> Vector3:
	var bone_index := rigged_target_skeleton.find_bone(bone_name)
	if bone_index < 0:
		return Vector3.ZERO
	return rigged_target_skeleton.get_bone_global_pose(bone_index).origin

func _capture_pose_animation(source_clip: String, sample_time: float, runtime_name: String, should_loop: bool, breathe: bool) -> String:
	if source_clip.is_empty() or not rigged_animation_player.has_animation(source_clip):
		return ""
	rigged_animation_player.play(source_clip)
	rigged_animation_player.seek(sample_time, true)
	rigged_animation_player.advance(0.0)
	rigged_target_skeleton.force_update_all_bone_transforms()
	var animation := Animation.new()
	animation.length = 1.2 if breathe else 0.12
	animation.loop_mode = Animation.LOOP_LINEAR if should_loop else Animation.LOOP_NONE
	var animation_root := rigged_animation_player.get_node_or_null(rigged_animation_player.root_node)
	if animation_root == null:
		return ""
	var skeleton_path := str(animation_root.get_path_to(rigged_target_skeleton))
	var hips_index := rigged_target_skeleton.find_bone("mixamorig6_Hips")
	for bone_index in range(rigged_target_skeleton.get_bone_count()):
		var bone_name := rigged_target_skeleton.get_bone_name(bone_index)
		var track_path := NodePath(skeleton_path + ":" + bone_name)
		var bone_pose := rigged_target_skeleton.get_bone_pose(bone_index)
		var rotation_track := animation.add_track(Animation.TYPE_ROTATION_3D)
		animation.track_set_path(rotation_track, track_path)
		var bone_rotation := bone_pose.basis.get_rotation_quaternion()
		animation.track_insert_key(rotation_track, 0.0, bone_rotation)
		animation.track_insert_key(rotation_track, animation.length, bone_rotation)
		var bone_position := bone_pose.origin
		if bone_index == hips_index or bone_name.ends_with("Hips"):
			var position_track := animation.add_track(Animation.TYPE_POSITION_3D)
			animation.track_set_path(position_track, track_path)
			animation.track_insert_key(position_track, 0.0, bone_position)
			if breathe:
				var raised := bone_position
				raised.z += 1.1
				animation.track_insert_key(position_track, animation.length * 0.5, raised)
			animation.track_insert_key(position_track, animation.length, bone_position)
	animation.resource_name = runtime_name
	var library: AnimationLibrary = null
	if rigged_animation_player.has_animation_library("runtime"):
		library = rigged_animation_player.get_animation_library("runtime")
	else:
		library = AnimationLibrary.new()
		var library_error := rigged_animation_player.add_animation_library("runtime", library)
		if library_error != OK:
			push_warning("Could not attach runtime animation library: " + str(library_error))
			return ""
	if library.has_animation(runtime_name):
		library.remove_animation(runtime_name)
	var add_error := library.add_animation(runtime_name, animation)
	if add_error != OK:
		push_warning("Could not register runtime animation " + runtime_name)
		return ""
	return "runtime/" + runtime_name

func _make_animation_state(animation_name: String, use_speed_scale: bool) -> AnimationRootNode:
	var animation_node := AnimationNodeAnimation.new()
	animation_node.animation = animation_name
	if not use_speed_scale:
		return animation_node
	var blend_tree := AnimationNodeBlendTree.new()
	var speed_node := AnimationNodeTimeScale.new()
	blend_tree.add_node("Speed", speed_node, Vector2.ZERO)
	blend_tree.add_node("Animation", animation_node, Vector2(220.0, 0.0))
	blend_tree.connect_node("Speed", 0, "Animation")
	blend_tree.connect_node("output", 0, "Speed")
	return blend_tree


func _scale_animation_duration(animation: Animation, playback_speed: float) -> void:
	if animation == null or playback_speed <= 0.0 or is_equal_approx(playback_speed, 1.0):
		return
	var time_multiplier := 1.0 / playback_speed
	for track_index in range(animation.get_track_count()):
		for key_index in range(animation.track_get_key_count(track_index)):
			var key_time := animation.track_get_key_time(track_index, key_index)
			animation.track_set_key_time(track_index, key_index, key_time * time_multiplier)
	animation.length *= time_multiplier

func _add_idle_leg_stance_tracks(animation: Animation) -> void:
	if animation == null:
		return
	var animation_root := rigged_animation_player.get_node_or_null(rigged_animation_player.root_node)
	if animation_root == null:
		push_warning("Could not resolve the AnimationPlayer root; keeping the imported Idle clip unchanged.")
		return
	var skeleton := _find_skeleton(rigged_model)
	if skeleton == null:
		push_warning("Could not find the imported skeleton; keeping the imported Idle clip unchanged.")
		return
	var skeleton_path := animation_root.get_path_to(skeleton)
	for bone_name in ["LeftUpperLeg", "RightUpperLeg"]:
		var bone_index := skeleton.find_bone(bone_name)
		if bone_index < 0:
			continue
		var track_path := NodePath(str(skeleton_path) + ":" + bone_name)
		var track_exists := false
		for track_index in animation.get_track_count():
			if animation.track_get_path(track_index) == track_path:
				track_exists = true
				break
		if track_exists:
			continue
		# Idle has no leg channels in the source GLB. Put the neutral correction
		# directly into the clip so AnimationTree cannot overwrite a runtime pose.
		var rest_rotation := skeleton.get_bone_rest(bone_index).basis.get_rotation_quaternion()
		var neutral_rotation := rest_rotation.inverse()
		var track_index := animation.add_track(Animation.TYPE_ROTATION_3D)
		animation.track_set_path(track_index, track_path)
		animation.track_insert_key(track_index, 0.0, neutral_rotation)
		animation.track_insert_key(track_index, animation.length, neutral_rotation)


func _set_rigged_state(state_name: String) -> void:
	if not rigged_states.has(state_name) or rigged_current_state == state_name:
		return
	if rigged_playback == null:
		return
	rigged_current_state = state_name
	rigged_playback.travel(state_name)


func play_animation_clip(clip_name: String, lock_seconds: float = -1.0) -> bool:
	return play_assigned_clip(clip_name, lock_seconds)

func play_jump() -> void:
	play_assigned_clip("Jump")

func play_throw() -> void:
	if rigged_model != null and rigged_states.has("throw"):
		# Landing and locomotion locks must not swallow the throw clip, or the
		# snowball leaves from the idle hip pose.
		if rigged_action_lock > 0.0 and rigged_current_state in ["clip_climbing", "clip_running_slide"]:
			rigged_action_lock = 0.0
		rigged_action_lock = 0.0
		rigged_throw_time = 0.0
		if rigged_playback != null:
			rigged_playback.start("throw", true)
			rigged_current_state = "throw"
		throw_aim_active = true
		throw_aim_releasing = false
		return
	if not is_instance_valid(right_arm):
		return
	if throw_tween != null and throw_tween.is_running():
		throw_tween.kill()
	throw_tween = create_tween()
	throw_tween.tween_property(right_arm, "rotation:x", THROW_ANGLE, 0.11)
	throw_tween.tween_property(right_arm, "rotation:x", 0.0, 0.2)


func flash_hit() -> void:
	hit_flash_left = 0.1
	_apply_hit_flash_look(true)
	if DisplayServer.get_name() != "headless":
		var outline := _outline_for_team(Color(1.0, 0.82, 0.2))
		for mesh_instance in outline_meshes:
			if is_instance_valid(mesh_instance):
				mesh_instance.material_overlay = outline


func _bind_jacket_material() -> void:
	if jacket_mesh == null:
		return
	var active := jacket_mesh.get_active_material(0)
	if active is StandardMaterial3D:
		jacket_material = active as StandardMaterial3D
		if hit_flash_left <= 0.0 and jacket_material.albedo_color.a >= 0.99:
			var current := jacket_material.albedo_color
			if current.r + current.g + current.b < 2.4:
				jacket_base_color = current


func _hit_flash_materials() -> Array[StandardMaterial3D]:
	var materials: Array[StandardMaterial3D] = []
	_bind_jacket_material()
	if is_instance_valid(jacket_material):
		materials.append(jacket_material)
	for material in rigged_material_instances:
		if material != null and not materials.has(material):
			materials.append(material)
	if rigged_model == null:
		return materials
	for node in rigged_model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		for surface_index in mesh_instance.mesh.get_surface_count():
			var active := mesh_instance.get_active_material(surface_index)
			if active is StandardMaterial3D and not materials.has(active):
				materials.append(active as StandardMaterial3D)
	return materials


func _apply_hit_flash_look(enabled: bool) -> void:
	_bind_jacket_material()
	if enabled:
		_refresh_rigged_material_tint(Color(1.55, 1.55, 1.55))
		if is_instance_valid(jacket_material):
			jacket_material.albedo_color = jacket_base_color.lerp(Color(1.0, 1.0, 1.0), 0.62)
	else:
		_refresh_rigged_material_tint(Color.WHITE)
		if is_instance_valid(jacket_material):
			jacket_material.albedo_color = jacket_base_color
	for material in _hit_flash_materials():
		material.emission_enabled = enabled
		material.emission = Color(0.92, 0.96, 1.0) if enabled else Color(0.0, 0.0, 0.0)
		material.emission_energy_multiplier = 0.42 if enabled else 1.0


func play_victory() -> void:
	end_pose = "victory"
	if throw_aim_modifier != null:
		throw_aim_modifier.set("end_pose", "victory")
	ko_locked = false
	rigged_action_lock = 6.0
	if not play_assigned_clip("Happy Idle", 6.0) and rigged_states.has("idle"):
		_set_rigged_state("idle")
	_apply_end_pose()


func play_hit() -> void:
	flash_hit()
	play_ko()


func note_hit_direction(from_world: Vector3) -> void:
	var local := global_transform.basis.inverse() * (from_world - global_position)
	ko_lean = clampf(local.x * 0.95, -1.05, 1.05)
	# Fall away from the incoming snowball: a front hit tips backward.
	ko_fall_sign = -1.0 if local.z >= 0.0 else 1.0
	rotation.z = ko_lean


func play_ko() -> void:
	ko_locked = true
	rotation.z = ko_lean
	held_snowball_visible = false
	if rigged_model == null:
		return
	if assigned_clip_states.has("Standard React Large From Front"):
		rigged_action_lock = KO_REACT_LOCK
		_set_rigged_state(String(assigned_clip_states["Standard React Large From Front"]))
		return
	if rigged_states.has("hit"):
		rigged_action_lock = KO_REACT_LOCK
		_set_rigged_state("hit")


func clear_ko() -> void:
	ko_locked = false
	held_snowball_visible = true
	rigged_action_lock = 0.0
	position.y = 0.0
	rotation.x = 0.0
	rotation.z = 0.0
	ko_lean = 0.0
	ko_fall_sign = -1.0
	_set_rigged_alpha(1.0)
	hit_flash_left = 0.0
	_restore_team_look()


func play_defeat() -> void:
	clear_ko()
	end_pose = "defeat"
	rotation = Vector3.ZERO
	position.y = 0.0
	if throw_aim_modifier != null:
		throw_aim_modifier.set("end_pose", "defeat")
	rigged_action_lock = 6.0
	if not play_assigned_clip("Idle", 6.0) and rigged_states.has("idle"):
		_set_rigged_state("idle")
	_apply_end_pose()



func set_player_locomotion(clip_name: String, speed_ratio: float, delta: float, horizontal_speed: float = -1.0) -> void:
	if rigged_model == null:
		set_locomotion(speed_ratio, delta)
		return
	rigged_action_lock = maxf(0.0, rigged_action_lock - delta)
	if ko_locked:
		return
	if throw_pose_locked:
		return
	if cover_pose:
		position.y = 0.0
		_apply_pose_overlays()
		return
	if rigged_action_lock > 0.0:
		if rigged_throw_time < 0.0:
			return
		rigged_action_lock = 0.0
	if rigged_throw_time >= 0.0:
		rigged_throw_time += delta
		var hold := THROW_HOLD_MOVING if speed_ratio > 0.08 else THROW_HOLD_STANDING
		if rigged_current_state == "throw" and rigged_throw_time < hold:
			_apply_throw_aim_modifier()
			return
		rigged_throw_time = -1.0
		end_throw_aim()
	var resolved_speed := horizontal_speed
	if resolved_speed < 0.0:
		resolved_speed = maxf(speed_ratio, 0.0) * 8.04
	var state_name := ""
	match clip_name:
		"Idle": state_name = "idle"
		"Walk", "Walking": state_name = "walk"
		"Run": state_name = "run"
		"Jump": state_name = "jump"
		"Falling": state_name = "fall"
		"Landing": state_name = "land"
		"Crouch Idle": state_name = "crouch_idle"
	if state_name.is_empty():
		state_name = String(assigned_clip_states.get(clip_name, ""))
	if state_name.is_empty() or not rigged_states.has(state_name):
		state_name = "run" if speed_ratio > RUN_ENTER_THRESHOLD else "walk" if speed_ratio > 0.08 else "idle"
	var speed_parameter_path := String(locomotion_speed_parameter_paths.get(state_name, ""))
	if not speed_parameter_path.is_empty():
		var current_scale: float = float(rigged_animation_tree.get(speed_parameter_path))
		var target_scale := _get_locomotion_speed_scale(clip_name, speed_ratio, resolved_speed)
		var blend_weight := 1.0 - exp(-LOCOMOTION_SPEED_SMOOTHING * delta)
		rigged_animation_tree.set(speed_parameter_path, lerpf(current_scale, target_scale, blend_weight))
	if rigged_states.has(state_name):
		_set_rigged_state(state_name)


func _get_locomotion_speed_scale(clip_name: String, speed_ratio: float, horizontal_speed: float = -1.0) -> float:
	var native_speed := get_clip_native_speed(clip_name)
	if native_speed <= 0.05:
		native_speed = get_clip_native_speed("Walking")
	if horizontal_speed >= 0.0 and native_speed > 0.05:
		return clampf(horizontal_speed / native_speed, LOCOMOTION_SPEED_SCALE_MIN, LOCOMOTION_SPEED_SCALE_MAX)
	var ratio := clampf(speed_ratio, 0.0, 1.0)
	match clip_name:
		"Walking":
			return lerpf(0.65, 1.0, clampf(ratio / 0.32, 0.0, 1.0))
		"Slow Run":
			return lerpf(0.78, 1.0, clampf((ratio - 0.30) / 0.52, 0.0, 1.0))
		"Run":
			return lerpf(0.92, 1.18, clampf((ratio - 0.78) / 0.22, 0.0, 1.0))
		"Sneak Walk":
			return lerpf(0.70, 0.92, ratio)
		"Running Arc":
			return lerpf(0.88, 1.08, ratio)
		"Running Up Stairs":
			return lerpf(0.82, 1.05, ratio)
		_:
			return 1.0

func set_locomotion(speed_ratio: float, delta: float, horizontal_speed: float = -1.0) -> void:
	if rigged_model != null:
		var actual_speed := horizontal_speed
		if actual_speed < 0.0:
			actual_speed = maxf(speed_ratio, 0.0) * 3.2
		var walk_speed := get_clip_native_speed("Walking")
		var run_speed := get_clip_native_speed("Run")
		var next_clip := "Idle"
		if actual_speed > 0.12:
			var switch_speed := (walk_speed + run_speed) * 0.5 if walk_speed > 0.0 and run_speed > 0.0 else 2.4
			next_clip = "Run" if actual_speed >= switch_speed else "Walking"
		set_player_locomotion(next_clip, speed_ratio, delta, actual_speed)
		return
	locomotion_amount = move_toward(locomotion_amount, clampf(speed_ratio, 0.0, 1.0), delta * 5.5)
	var amount := locomotion_amount
	if is_airborne:
		position.y = lerpf(position.y, 0.0, 1.0 - exp(-8.0 * delta))
		return

	if amount < 0.03:
		idle_time += delta
		var breathing := sin(idle_time * 2.0)
		position.y = lerpf(position.y, breathing * 0.012, 1.0 - exp(-5.0 * delta))
		rotation.x = lerpf(rotation.x, breathing * 0.012, 1.0 - exp(-5.0 * delta))
	else:
		idle_time = 0.0
		rotation.x = lerpf(rotation.x, 0.0, 1.0 - exp(-8.0 * delta))
	gait_time += delta * (5.0 + amount * 7.0)
	var phase := gait_time
	var stride := sin(phase) * WALK_SWING * amount
	var arm_swing := -stride * 0.78
	var secondary_arm := stride * 0.78
	var bob := absf(cos(phase)) * RUN_BOB_HEIGHT * amount
	var lateral_lean := -sin(phase) * 0.035 * amount

	position.y = lerpf(position.y, bob, 1.0 - exp(-14.0 * delta))
	rotation.z = lerpf(rotation.z, lateral_lean, 1.0 - exp(-10.0 * delta))
	if is_instance_valid(left_leg):
		left_leg.rotation.x = lerpf(left_leg.rotation.x, stride, 1.0 - exp(-16.0 * delta))
	if is_instance_valid(right_leg):
		right_leg.rotation.x = lerpf(right_leg.rotation.x, -stride, 1.0 - exp(-16.0 * delta))
	if is_instance_valid(left_arm):
		left_arm.rotation.x = lerpf(left_arm.rotation.x, arm_swing, 1.0 - exp(-13.0 * delta))
	if is_instance_valid(right_arm) and (throw_tween == null or not throw_tween.is_running()):
		right_arm.rotation.x = lerpf(right_arm.rotation.x, secondary_arm, 1.0 - exp(-13.0 * delta))


func set_airborne(value: bool, descending: bool = false) -> void:
	if rigged_model != null:
		if value:
			is_airborne = true
			if descending and rigged_states.has("fall"):
				if rigged_action_lock > 0.0 and rigged_current_state in ["jump", "clip_jump", "clip_jump_1", "clip_running_jump"]:
					rigged_action_lock = 0.0
				if rigged_action_lock <= 0.0:
					_set_rigged_state("fall")
		else:
			if not is_airborne:
				return
			is_airborne = false
			if rigged_states.has("land"):
				_set_rigged_state("land")
				rigged_action_lock = LANDING_ACTION_LOCK
				scale = Vector3.ONE
		return
	if value == is_airborne:
		return
	is_airborne = value
	if is_airborne:
		position.y = 0.0
		rotation.z = 0.0
		left_arm.rotation.x = -0.48
		right_arm.rotation.x = 0.48
		left_leg.rotation.x = -0.32
		right_leg.rotation.x = -0.18
	else:
		left_arm.rotation.x = 0.0
		right_arm.rotation.x = 0.0
		left_leg.rotation.x = 0.0
		right_leg.rotation.x = 0.0


func _enable_character_shadows() -> void:
	for node in find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance == null or mesh_instance.name == "BlobShadow":
			continue
		if mesh_instance.name == "HeldSnowball":
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mesh_instance.extra_cull_margin = maxf(mesh_instance.extra_cull_margin, 0.4)
		mesh_instance.lod_bias = 1.0
		mesh_instance.visibility_range_end = 96.0
		mesh_instance.visibility_range_end_margin = 6.0
		mesh_instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

func _wants_blob_shadow() -> bool:
	# Real directional shadows stay on for phone web. Godot caps
	# OS.get_processor_count() at 2 on every web export, so the old
	# low-core check hid the real shadow on the user's device.
	return false

func _ensure_blob_shadow() -> void:
	if get_node_or_null("BlobShadow") != null:
		return
	var blob := MeshInstance3D.new()
	blob.name = "BlobShadow"
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.38
	mesh.bottom_radius = 0.38
	mesh.height = 0.02
	blob.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.07, 0.1, 0.38)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blob.material_override = mat
	blob.position = Vector3(0.0, 0.03, 0.0)
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blob.visible = _wants_blob_shadow()
	add_child(blob)

func _apply_rigged_material_tint() -> void:
	if rigged_model == null:
		return
	rigged_material_instances.clear()
	rigged_material_base_colors.clear()
	for node in rigged_model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		if String(mesh_instance.name) == "Jacket":
			continue
		for surface_index in mesh_instance.mesh.get_surface_count():
			var source_material := mesh_instance.get_active_material(surface_index)
			if not source_material is StandardMaterial3D:
				continue
			var tinted_material := (source_material as StandardMaterial3D).duplicate() as StandardMaterial3D
			mesh_instance.set_surface_override_material(surface_index, tinted_material)
			rigged_material_instances.append(tinted_material)
			rigged_material_base_colors.append(tinted_material.albedo_color)
	_refresh_rigged_material_tint(Color.WHITE)


func _apply_character_look_shaders() -> void:
	if rigged_model == null:
		return
	rim_shader_materials.clear()
	outline_meshes.clear()
	outline_material = _shared_outline()
	var outline := outline_material
	for node in rigged_model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		if String(mesh_instance.name) == "Jacket":
			var source := mesh_instance.get_active_material(0) as StandardMaterial3D
			if source == null:
				source = mesh_instance.mesh.surface_get_material(0) as StandardMaterial3D
			jacket_mesh = mesh_instance
			jacket_shader_material = null
			var jacket_tint := StandardMaterial3D.new()
			if source != null:
				jacket_tint = source.duplicate() as StandardMaterial3D
			jacket_tint.albedo_texture = null
			jacket_tint.albedo_color = team_look_color
			mesh_instance.set_surface_override_material(0, jacket_tint)
			mesh_instance.material_overlay = null
			outline_meshes.append(mesh_instance)
			continue
		for surface_index in mesh_instance.mesh.get_surface_count():
			var active := mesh_instance.get_active_material(surface_index)
			if active is StandardMaterial3D:
				var standard := active as StandardMaterial3D
				standard.rim_enabled = true
				standard.rim = 0.42
				standard.rim_tint = 0.35
		mesh_instance.material_overlay = null
		outline_meshes.append(mesh_instance)
		if String(mesh_instance.name) == "Helmet":
			beanie_mesh = mesh_instance
	if team_look_id >= 0:
		apply_team_look(team_look_id)
	else:
		_apply_team_instance_params(team_look_color, 1.0)
	_bind_jacket_material()
	if hit_flash_left > 0.0:
		_apply_hit_flash_look(true)


func _apply_beanie_shader(helmet: MeshInstance3D) -> void:
	if helmet.mesh == null:
		return
	for surface_index in helmet.mesh.get_surface_count():
		var source := helmet.mesh.surface_get_material(surface_index) as StandardMaterial3D
		if source == null or String(source.resource_name) != "WS_Beanie":
			continue
		beanie_mesh = helmet
		beanie_shader_material = _shared_beanie(source)
		helmet.set_surface_override_material(surface_index, beanie_shader_material)
		return


func _shared_outline() -> ShaderMaterial:
	return _outline_for_team(team_look_color)


func _outline_for_team(team_color: Color) -> ShaderMaterial:
	var key := team_color.to_html()
	if _shared_outline_materials.has(key):
		return _shared_outline_materials[key]
	var material := ShaderMaterial.new()
	material.shader = CHARACTER_OUTLINE_SHADER
	material.set_shader_parameter("outline_width", 0.022)
	material.set_shader_parameter("outline_color", team_color)
	_shared_outline_materials[key] = material
	return material


func _shared_jacket(source: StandardMaterial3D) -> ShaderMaterial:
	var key := "jacket"
	if source != null:
		key += str(source.albedo_texture) + str(source.normal_texture) + str(source.roughness_texture)
	if _shared_jacket_materials.has(key):
		return _shared_jacket_materials[key]
	var material := ShaderMaterial.new()
	material.shader = TEAM_JACKET_SHADER
	material.set_shader_parameter("team_amount", 1.0)
	if source != null:
		if source.albedo_texture != null:
			material.set_shader_parameter("albedo_tex", source.albedo_texture)
		if source.normal_texture != null:
			material.set_shader_parameter("normal_tex", source.normal_texture)
		if source.roughness_texture != null:
			material.set_shader_parameter("roughness_tex", source.roughness_texture)
	_shared_jacket_materials[key] = material
	return material


func _shared_beanie(source: StandardMaterial3D) -> ShaderMaterial:
	var key := "beanie"
	if source != null:
		key += str(source.albedo_texture)
	if _shared_beanie_materials.has(key):
		return _shared_beanie_materials[key]
	var material := ShaderMaterial.new()
	material.shader = TEAM_BEANIE_SHADER
	if source != null and source.albedo_texture != null:
		material.set_shader_parameter("albedo_tex", source.albedo_texture)
	_shared_beanie_materials[key] = material
	return material


func get_team_look_color() -> Color:
	return team_look_color


func _tint_named_mesh(mesh_name: String, team_color: Color) -> void:
	if rigged_model == null:
		return
	var mesh_instance := rigged_model.find_child(mesh_name, true, false) as MeshInstance3D
	_tint_mesh_surfaces(mesh_instance, team_color, mesh_name != "Helmet")


func _tint_mesh_surfaces(mesh_instance: MeshInstance3D, team_color: Color, clear_texture: bool) -> void:
	if mesh_instance == null or mesh_instance.mesh == null:
		return
	for surface_index in mesh_instance.mesh.get_surface_count():
		var source := mesh_instance.get_active_material(surface_index) as StandardMaterial3D
		if source == null:
			source = mesh_instance.mesh.surface_get_material(surface_index) as StandardMaterial3D
		if source == null:
			continue
		if mesh_instance.name == "Helmet" and String(source.resource_name) != "WS_Beanie" and not String(source.resource_name).contains("Beanie"):
			continue
		var tinted := source.duplicate() as StandardMaterial3D
		if clear_texture:
			tinted.albedo_texture = null
		tinted.albedo_color = team_color
		tinted.rim_enabled = true
		tinted.rim = 0.35
		mesh_instance.set_surface_override_material(surface_index, tinted)


func _apply_team_instance_params(team_color: Color, fade: float) -> void:
	team_look_color = team_color
	var outline := _outline_for_team(team_color)
	for mesh_instance in outline_meshes:
		if is_instance_valid(mesh_instance):
			mesh_instance.material_overlay = null


func _refresh_rigged_material_tint(tint: Color) -> void:
	for index in rigged_material_instances.size():
		# White is the neutral tint: it must preserve imported material colors.
		# Keep each imported surface's own material and texture color; only apply explicit runtime tint.
		rigged_material_instances[index].albedo_color = rigged_material_base_colors[index] * tint


func set_jacket_tint(tint: Color) -> void:
	if is_instance_valid(jacket_material):
		# Apply damage/death tint multiplicatively so Color.WHITE restores the original jacket color.
		jacket_material.albedo_color = jacket_base_color * tint
	_refresh_rigged_material_tint(tint)


func set_team_marker(team_id: int) -> void:
	apply_team_look(team_id)
	_ensure_team_marker()
	if team_marker == null:
		return
	var material := team_marker.material_override as StandardMaterial3D
	if material == null:
		return
	if team_id == 0:
		material.albedo_color = Color(0.10, 0.42, 1.0)
	elif team_id == 1:
		material.albedo_color = Color(1.0, 0.16, 0.18)
	else:
		material.albedo_color = Color(0.95, 0.55, 0.16)
	# Jacket colors already identify the team. The old shoulder disc read as a stray blue blob.
	team_marker.visible = false


func apply_team_look(team_id: int) -> void:
	team_look_id = team_id
	if jacket_mesh == null:
		_apply_character_look_shaders()
	var team_color := Color(0.08, 0.36, 0.98)
	if team_id == 1:
		team_color = Color(0.95, 0.12, 0.14)
	elif team_id < 0:
		team_color = Color(0.20, 0.38, 0.72)
	team_look_id = team_id
	team_look_color = team_color
	_tint_mesh_surfaces(jacket_mesh, team_color, true)
	_tint_named_mesh("Hood", team_color)
	_tint_named_mesh("Helmet", team_color)
	_apply_team_instance_params(team_color, 1.0)
	_bind_jacket_material()
	if hit_flash_left > 0.0:
		_apply_hit_flash_look(true)


func set_held_snowball_visible(visible_now: bool) -> void:
	held_snowball_visible = visible_now
	if held_snowball != null:
		held_snowball.visible = visible_now


func set_invulnerable_blink(enabled: bool) -> void:
	# Spawn protection stays hittable-immune, but the body keeps its team colors.
	invuln_blink = false
	blink_time = 0.0
	visible = true
	_set_rigged_alpha(1.0)
	if not enabled and hit_flash_left <= 0.0:
		_restore_team_look()


func hold_ko_review(progress: float) -> void:
	ko_locked = true
	held_snowball_visible = false
	if held_snowball != null:
		held_snowball.visible = false
	if rigged_states.has("idle"):
		_set_rigged_state("idle")
	set_ko_progress(progress)


func set_ko_progress(progress: float) -> void:
	var fade := clampf(progress, 0.0, 1.0)
	var fallen := -1.57 * ko_fall_sign
	if fade < 0.12:
		rotation.x = lerpf(0.0, 0.28 * ko_fall_sign, fade / 0.12)
		rotation.z = ko_lean * 0.7
		position.y = 0.0
		_set_rigged_alpha(1.0)
	elif fade < 0.58:
		var fall := (fade - 0.12) / 0.46
		rotation.x = lerpf(0.28 * ko_fall_sign, fallen, fall)
		rotation.z = lerpf(ko_lean * 0.7, ko_lean * 0.18, fall)
		position.y = lerpf(0.0, -0.42, fall)
		_set_rigged_alpha(1.0)
	else:
		rotation.x = fallen
		rotation.z = ko_lean * 0.18
		position.y = -0.42
		_set_rigged_alpha(1.0 - (fade - 0.58) / 0.42 * 0.55)
	visible = fade < 0.98


func _ensure_held_snowball() -> void:
	if held_snowball != null:
		return
	held_snowball = MeshInstance3D.new()
	held_snowball.name = "HeldSnowball"
	var mesh := SphereMesh.new()
	mesh.radius = HELD_SNOWBALL_RADIUS
	mesh.height = HELD_SNOWBALL_RADIUS * 2.0
	mesh.radial_segments = 16
	mesh.rings = 10
	held_snowball.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.98, 0.99, 1.0)
	material.roughness = 0.38
	material.emission_enabled = true
	material.emission = Color(0.92, 0.96, 1.0)
	material.emission_energy_multiplier = 0.18
	held_snowball.material_override = material
	held_snowball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(held_snowball)
	_update_held_snowball()


func _ensure_team_marker() -> void:
	if team_marker != null:
		return
	team_marker = MeshInstance3D.new()
	team_marker.name = "TeamMarker"
	var mesh := SphereMesh.new()
	mesh.radius = 0.07
	mesh.height = 0.14
	team_marker.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.95, 0.55, 0.16)
	team_marker.material_override = material
	team_marker.position = Vector3(0.20, 1.46, 0.08)
	team_marker.visible = false
	add_child(team_marker)


func _update_held_snowball() -> void:
	if held_snowball == null:
		return
	var throwing := is_throw_playing()
	var released := throwing and has_method("is_throw_release_ready") and is_throw_release_ready()
	held_snowball.visible = held_snowball_visible and not released and not ko_locked
	if not held_snowball.visible:
		return
	var hand := get_right_hand_global_position()
	if hand == Vector3.INF:
		held_snowball.position = Vector3(0.28, 1.15, -0.22)
		return
	var away := hand - global_position
	away.y = 0.0
	if away.length() < 0.04:
		away = global_basis.x
	# Pull the ball out of the glove toward the camera so the sphere stays visible.
	var toward_camera := global_basis.z
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		toward_camera = camera.global_position - hand
	if toward_camera.length() < 0.001:
		toward_camera = global_basis.z
	held_snowball.global_position = hand + toward_camera.normalized() * 0.09 + Vector3.UP * 0.02


func _restore_team_look() -> void:
	_apply_hit_flash_look(false)
	for mesh_instance in outline_meshes:
		if is_instance_valid(mesh_instance):
			mesh_instance.material_overlay = null
	if team_look_id >= 0:
		apply_team_look(team_look_id)
	_set_rigged_alpha(1.0)
	_apply_hit_flash_look(false)


func _update_invuln_blink(_delta: float) -> void:
	if invuln_blink:
		invuln_blink = false
		_set_rigged_alpha(1.0)


func _set_rigged_alpha(alpha: float) -> void:
	for material in rigged_material_instances:
		if alpha >= 0.99:
			material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			material.albedo_color.a = 1.0
		else:
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			material.albedo_color.a = alpha
	if rigged_model != null:
		for node in rigged_model.find_children("*", "MeshInstance3D", true, false):
			var mesh_instance := node as MeshInstance3D
			if mesh_instance == null or mesh_instance.mesh == null:
				continue
			for surface_index in mesh_instance.mesh.get_surface_count():
				var active := mesh_instance.get_active_material(surface_index)
				if active is StandardMaterial3D:
					var standard := active as StandardMaterial3D
					if alpha >= 0.99:
						standard.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
						standard.albedo_color.a = 1.0
					else:
						standard.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						standard.albedo_color.a = alpha
				elif active is ShaderMaterial:
					(active as ShaderMaterial).set_shader_parameter("fade", alpha)
	for rim_material in rim_shader_materials:
		rim_material.set_shader_parameter("fade", alpha)
	if beanie_shader_material != null:
		beanie_shader_material.set_shader_parameter("fade", alpha)
	if jacket_shader_material != null:
		jacket_shader_material.set_shader_parameter("fade", alpha)
	if is_instance_valid(jacket_material):
		jacket_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 0.99 else BaseMaterial3D.TRANSPARENCY_DISABLED
		jacket_material.albedo_color.a = alpha


func _make_leg(part_name: String, x_position: float, pants_material: StandardMaterial3D, boot_material: StandardMaterial3D) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = part_name
	pivot.position = Vector3(x_position, 0.66, 0.0)
	add_child(pivot)

	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.125
	leg_mesh.height = 0.68
	_add_mesh(pivot, "TrouserLeg", leg_mesh, pants_material, Vector3(0.0, -0.29, 0.0))
	_add_box(pivot, "Boot", Vector3(0.0, -0.62, -0.055), Vector3(0.27, 0.17, 0.37), boot_material)
	return pivot


func _make_arm(part_name: String, x_position: float, jacket_mat: StandardMaterial3D, glove_mat: StandardMaterial3D) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = part_name
	pivot.position = Vector3(x_position, 1.38, 0.0)
	add_child(pivot)

	var arm_mesh := CapsuleMesh.new()
	arm_mesh.radius = 0.125
	arm_mesh.height = 0.62
	_add_mesh(pivot, "Sleeve", arm_mesh, jacket_mat, Vector3(0.0, -0.27, 0.0))

	var cuff_mesh := CylinderMesh.new()
	cuff_mesh.top_radius = 0.125
	cuff_mesh.bottom_radius = 0.125
	cuff_mesh.height = 0.12
	_add_mesh(pivot, "Cuff", cuff_mesh, glove_mat, Vector3(0.0, -0.53, 0.0))
	_add_sphere(pivot, "Glove", Vector3(0.0, -0.64, -0.015), 0.13, glove_mat)
	return pivot


func _make_material(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	material.metallic = metallic
	return material


func _add_mesh(parent: Node3D, part_name: String, mesh: Mesh, material: Material, local_position: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = local_position
	parent.add_child(instance)
	return instance


func _add_box(parent: Node3D, part_name: String, local_position: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add_mesh(parent, part_name, mesh, material, local_position)


func _add_sphere(parent: Node3D, part_name: String, local_position: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return _add_mesh(parent, part_name, mesh, material, local_position)
