extends Node3D

# Shared, lightweight winter character assembled from primitive meshes.
# CharacterBody3D and collision remain owned by player.gd / bot.gd.

const WALK_SWING := 0.62
const THROW_ANGLE := 1.05
const RUN_BOB_HEIGHT := 0.045
const MIXAMO_RUN_PATH := "res://assets/characters/Standard Run (1).fbx"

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
var rigged_current_state := ""
var rigged_animation_library: AnimationLibrary
var rigged_action_lock := 0.0
var rigged_material_instances: Array[StandardMaterial3D] = []
var rigged_material_base_colors: Array[Color] = []
var idle_time := 0.0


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


func _try_load_rigged_model() -> void:
	var base_path := "res://assets/characters/base.glb"
	if not ResourceLoader.exists(base_path) or not ResourceLoader.exists(MIXAMO_RUN_PATH):
		push_warning("base.glb or the Mixamo Run FBX is missing; using procedural character.")
		return

	var base_packed := load(base_path) as PackedScene
	var mixamo_packed := load(MIXAMO_RUN_PATH) as PackedScene
	if base_packed == null or mixamo_packed == null:
		push_warning("Could not import base.glb or the Mixamo Run FBX as a PackedScene.")
		return

	var base_instance := base_packed.instantiate() as Node3D
	var mixamo_instance := mixamo_packed.instantiate() as Node3D
	if base_instance == null or mixamo_instance == null:
		push_warning("The character or Mixamo animation scene root is not Node3D.")
		if is_instance_valid(base_instance):
			base_instance.queue_free()
		if is_instance_valid(mixamo_instance):
			mixamo_instance.queue_free()
		return

	rigged_model = Node3D.new()
	rigged_model.name = "RiggedCharacter"
	# Both imported scenes share the same model-space origin. The source FBX is
	# hidden; its skeleton drives base.glb through RetargetModifier3D.
	rigged_model.rotation.y = PI
	add_child(rigged_model)
	rigged_model.add_child(mixamo_instance)

	var source_skeleton := _find_skeleton(mixamo_instance)
	mixamo_source_skeleton = source_skeleton
	mixamo_animation_player = _find_animation_player(mixamo_instance)
	var target_skeleton := _find_skeleton(base_instance)
	rigged_target_skeleton = target_skeleton
	rigged_animation_player = _find_animation_player(base_instance)
	if source_skeleton == null or mixamo_animation_player == null:
		push_warning("Mixamo FBX must contain a Skeleton3D and AnimationPlayer.")
		_fallback_to_procedural()
		return
	if target_skeleton == null or rigged_animation_player == null:
		push_warning("base.glb must contain a Skeleton3D and AnimationPlayer.")
		_fallback_to_procedural()
		return

	if not _prepare_mixamo_source(source_skeleton, mixamo_animation_player):
		_fallback_to_procedural()
		return

	mixamo_retarget_modifier = RetargetModifier3D.new()
	mixamo_retarget_modifier.name = "MixamoRunRetarget"
	mixamo_retarget_modifier.profile = SkeletonProfileHumanoid.new()
	mixamo_retarget_modifier.use_global_pose = false
	mixamo_retarget_modifier.active = false
	source_skeleton.add_child(mixamo_retarget_modifier)
	# The target skeleton must be a descendant of the source skeleton's
	# RetargetModifier3D so the modifier can transfer the humanoid pose.
	mixamo_retarget_modifier.add_child(base_instance)

	if target_skeleton.get_bone_count() != 24:
		push_warning("Unexpected base.glb skeleton size: " + str(target_skeleton.get_bone_count()))
		_fallback_to_procedural()
		return

	# Remove the model's built-in Run clip from the runtime player. Every run
	# state is now driven by the committed animation-only Mixamo FBX.
	var default_library := rigged_animation_player.get_animation_library("")
	if default_library != null and default_library.has_animation("Run"):
		var runtime_library := default_library.duplicate(true) as AnimationLibrary
		runtime_library.remove_animation("Run")
		rigged_animation_player.remove_animation_library("")
		rigged_animation_player.add_animation_library("", runtime_library)

	var target_clips := rigged_animation_player.get_animation_list()
	if not target_clips.has("Idle") or not target_clips.has("Walk") or not target_clips.has("Jump"):
		push_warning("base.glb is missing a required non-Run animation: " + str(target_clips))
		_fallback_to_procedural()
		return

	var mixamo_clips := mixamo_animation_player.get_animation_list()
	if mixamo_run_clip.is_empty() or not mixamo_clips.has(mixamo_run_clip):
		push_warning("Could not find the Mixamo Run clip in FBX: " + str(mixamo_clips))
		_fallback_to_procedural()
		return
	var run_animation := mixamo_animation_player.get_animation(mixamo_run_clip)
	if run_animation == null or run_animation.length <= 0.0 or run_animation.get_track_count() == 0:
		push_warning("The imported Mixamo Run animation is empty.")
		_fallback_to_procedural()
		return
	run_animation.loop_mode = Animation.LOOP_LINEAR

	# The source FBX contains only an armature, so hide it without disabling
	# its skeleton evaluation.
	mixamo_instance.visible = false
	_build_rigged_animation_tree()
	if not rigged_states.has("idle") or not rigged_states.has("walk") or not rigged_states.has("jump"):
		_fallback_to_procedural()
		return
	rigged_states.append("run")
	_apply_rigged_material_tint()
	_hide_procedural_meshes(self, rigged_model)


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
	rigged_current_state = ""
	_show_procedural_meshes(self)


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
		if child is VisualInstance3D:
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


func _build_rigged_animation_tree() -> void:
	var aliases := {
		"idle": ["idle", "stand", "standing"],
		"walk": ["walk", "walking"],
		"walk_backward": ["walk_backward", "walkbackward", "backward"],
		"jump": ["jump", "jump_start"],
		"fall": ["fall", "falling", "air"],
		"land": ["land", "landing"],
		"throw": ["throw", "snowball_throw", "throw_snowball", "shoot", "attack", "punch"],
		"hit": ["hit", "hurt", "damage"],
		"defeat": ["defeat", "death", "knockout"]
	}
	var resolved: Dictionary = {}
	var available_clips := rigged_animation_player.get_animation_list()
	for state_name in aliases:
		# GLB importers often prefix clip names with an armature or scene path.
		# Match the final clip token first, then use a conservative substring match.
		for clip_name in available_clips:
			var normalized := clip_name.to_lower().replace(" ", "_").replace("-", "_")
			var tokens := normalized.replace("|", "/").split("/")
			var clip_token: String = tokens[tokens.size() - 1]
			for alias_name in aliases[state_name]:
				if clip_token == alias_name:
					resolved[state_name] = clip_name
					break
			if resolved.has(state_name):
				break
		if resolved.has(state_name):
			continue
		for clip_name in available_clips:
			var normalized := clip_name.to_lower().replace(" ", "_").replace("-", "_")
			for alias_name in aliases[state_name]:
				if normalized.contains(alias_name):
					resolved[state_name] = clip_name
					break
			if resolved.has(state_name):
				break
	# A rig without an idle clip cannot provide the required standing state.
	# Keep the procedural character in that case; it has its own locomotion/idle motion.
	if not resolved.has("idle"):
		push_warning("KayKit Ranger has no idle/stand animation; using procedural character. Available clips: " + str(available_clips))
		rigged_model.queue_free()
		rigged_model = null
		rigged_animation_player = null
		_show_procedural_meshes(self)
		return
	# Locomotion clips must loop; imported GLB clips may default to one-shot.
	for state_name in ["idle", "walk", "run"]:
		if resolved.has(state_name):
			var loop_clip := rigged_animation_player.get_animation(resolved[state_name])
			loop_clip.loop_mode = Animation.LOOP_LINEAR
	_add_idle_leg_stance_tracks(rigged_animation_player.get_animation(resolved["idle"]))
	var machine := AnimationNodeStateMachine.new()
	for state_name in aliases:
		if not resolved.has(state_name):
			continue
		var anim_node := AnimationNodeAnimation.new()
		anim_node.animation = resolved[state_name]
		machine.add_node(state_name, anim_node)
		rigged_states.append(state_name)
	if rigged_states.is_empty():
		push_warning("No supported animation names found in KayKit Ranger. Available clips: " + str(rigged_animation_player.get_animation_list()))
		rigged_model.queue_free()
		rigged_model = null
		rigged_animation_player = null
		_show_procedural_meshes(self)
		return
	for from_state in rigged_states:
		for to_state in rigged_states:
			if from_state != to_state:
				var transition := AnimationNodeStateMachineTransition.new()
				transition.xfade_time = 0.20
				machine.add_transition(from_state, to_state, transition)
	var initial_state := "idle" if rigged_states.has("idle") else rigged_states[0]
	var start_transition := AnimationNodeStateMachineTransition.new()
	start_transition.xfade_time = 0.0
	machine.add_transition("Start", initial_state, start_transition)
	rigged_animation_tree = AnimationTree.new()
	rigged_animation_tree.name = "RiggedAnimationTree"
	rigged_animation_tree.tree_root = machine
	add_child(rigged_animation_tree)
	rigged_animation_tree.anim_player = rigged_animation_tree.get_path_to(rigged_animation_player)
	rigged_animation_tree.active = true
	rigged_playback = rigged_animation_tree.get("parameters/playback") as AnimationNodeStateMachinePlayback
	# Start explicitly: travel() may be ignored while the state machine is at Start.
	rigged_playback.start(initial_state, true)
	rigged_current_state = initial_state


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
	if state_name == "run":
		if mixamo_animation_player == null or mixamo_retarget_modifier == null or mixamo_run_clip.is_empty():
			return
		if rigged_animation_tree != null:
			rigged_animation_tree.active = false
		mixamo_retarget_modifier.active = true
		mixamo_animation_player.play(mixamo_run_clip)
		rigged_current_state = "run"
		return

	if rigged_current_state == "run":
		if mixamo_animation_player != null:
			mixamo_animation_player.stop()
		if mixamo_retarget_modifier != null:
			mixamo_retarget_modifier.active = false
		if rigged_animation_tree != null:
			rigged_animation_tree.active = true
	if rigged_playback == null:
		return
	rigged_current_state = state_name
	rigged_playback.travel(state_name)


func play_jump() -> void:
	if rigged_model != null and rigged_states.has("jump"):
		rigged_action_lock = 0.42
		_set_rigged_state("jump")


func play_throw() -> void:
	if rigged_model != null and rigged_states.has("throw"):
		rigged_action_lock = 0.42
		_set_rigged_state("throw")
		return
	if not is_instance_valid(right_arm):
		return
	if throw_tween != null and throw_tween.is_running():
		throw_tween.kill()
	throw_tween = create_tween()
	throw_tween.tween_property(right_arm, "rotation:x", THROW_ANGLE, 0.11)
	throw_tween.tween_property(right_arm, "rotation:x", 0.0, 0.2)


func play_hit() -> void:
	if rigged_model != null and rigged_states.has("hit"):
		rigged_action_lock = 0.35
		_set_rigged_state("hit")


func play_defeat() -> void:
	if rigged_model != null and rigged_states.has("defeat"):
		rigged_action_lock = 2.0
		_set_rigged_state("defeat")



func set_locomotion(speed_ratio: float, delta: float) -> void:
	if rigged_model != null:
		rigged_action_lock = maxf(0.0, rigged_action_lock - delta)
		if rigged_action_lock > 0.0:
			return
		var next_state := "run" if speed_ratio > 0.58 else "walk" if speed_ratio > 0.08 else "idle"
		if is_airborne:
			if rigged_states.has("fall"):
				next_state = "fall"
			else:
				# KayKit has a complete jump arc but no separate fall loop.
				# Keep the jump pose active until the landing transition fires.
				return
		if not rigged_states.has(next_state):
			next_state = "idle" if rigged_states.has("idle") else rigged_states[0]
		_set_rigged_state(next_state)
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


func set_airborne(value: bool) -> void:
	if value == is_airborne:
		return
	is_airborne = value
	if rigged_model != null:
		if value:
			if rigged_action_lock <= 0.0 and rigged_states.has("fall"):
				_set_rigged_state("fall")
		else:
			if rigged_states.has("land"):
				_set_rigged_state("land")
				rigged_action_lock = 0.18
		return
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


func _apply_rigged_material_tint() -> void:
	if rigged_model == null:
		return
	rigged_material_instances.clear()
	rigged_material_base_colors.clear()
	for node in rigged_model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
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


func _refresh_rigged_material_tint(tint: Color) -> void:
	for index in rigged_material_instances.size():
		rigged_material_instances[index].albedo_color = rigged_material_base_colors[index].lerp(jacket_base_color, 0.32).lerp(tint, 0.42)


func set_jacket_tint(tint: Color) -> void:
	if is_instance_valid(jacket_material):
		jacket_material.albedo_color = jacket_base_color.lerp(tint, 0.42)
	_refresh_rigged_material_tint(tint)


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
