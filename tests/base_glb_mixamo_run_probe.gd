extends SceneTree

const BASE_MODEL_PATH := "res://assets/characters/base.glb"
const MIXAMO_ANIMATION_PATH := "res://assets/characters/Standard Run (1).fbx"


func _initialize() -> void:
	_run_probe.call_deferred()


func _run_probe() -> void:
	var base_scene := load(BASE_MODEL_PATH) as PackedScene
	if base_scene == null:
		_fail("Could not load base.glb as PackedScene: " + BASE_MODEL_PATH)
		return

	if not ResourceLoader.exists(MIXAMO_ANIMATION_PATH):
		_fail("Mixamo FBX is missing at its repository path: " + MIXAMO_ANIMATION_PATH)
		return

	var animation_scene := load(MIXAMO_ANIMATION_PATH) as PackedScene
	if animation_scene == null:
		_fail("Godot did not import the Mixamo FBX as a PackedScene.")
		return

	var base_instance := base_scene.instantiate()
	var animation_instance := animation_scene.instantiate()
	root.add_child(base_instance)
	root.add_child(animation_instance)
	await process_frame

	var base_skeleton := _find_skeleton(base_instance)
	var source_skeleton := _find_skeleton(animation_instance)
	var source_player := _find_animation_player(animation_instance)

	if base_skeleton == null:
		_fail("base.glb has no Skeleton3D. It cannot receive a skeletal animation.")
		return
	if source_skeleton == null:
		_fail("The imported Mixamo FBX has no Skeleton3D.")
		return
	if source_player == null:
		_fail("The imported Mixamo FBX has no AnimationPlayer.")
		return

	var base_bones := _bone_names(base_skeleton)
	var source_bones := _bone_names(source_skeleton)
	var base_bone_set := {}
	for bone_name in base_bones:
		base_bone_set[bone_name] = true

	var matched: Array[String] = []
	for source_name in source_bones:
		var normalized := _normalize_bone_name(source_name)
		if base_bone_set.has(normalized):
			matched.append(source_name)

	print("BASE_GLB_BONE_COUNT=", base_bones.size())
	print("MIXAMO_FBX_BONE_COUNT=", source_bones.size())
	print("NORMALIZED_BONE_MATCH_COUNT=", matched.size())
	print("BASE_GLB_BONES=", base_bones)
	print("MIXAMO_BONES=", source_bones)
	print("MIXAMO_ANIMATION_CLIPS=", source_player.get_animation_list())
	print("MIXAMO_BONE_MATCHES=", matched)
	print("RETARGET_PROBE_COMPLETE: this reports compatibility only; it does not modify base.glb.")

	quit(0)


func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node as Skeleton3D
	for child in node.get_children():
		var result := _find_skeleton(child)
		if result != null:
			return result
	return null


func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var result := _find_animation_player(child)
		if result != null:
			return result
	return null


func _bone_names(skeleton: Skeleton3D) -> Array[String]:
	var result: Array[String] = []
	for index in range(skeleton.get_bone_count()):
		result.append(_normalize_bone_name(skeleton.get_bone_name(index)))
	return result


func _normalize_bone_name(value: String) -> String:
	var normalized := value.to_lower()
	if ":" in normalized:
		normalized = normalized.get_slice(":", normalized.get_slice_count(":") - 1)
	return normalized.replace("mixamorig", "").replace("_", "").replace(" ", "")


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
