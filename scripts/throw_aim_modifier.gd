extends SkeletonModifier3D

# Applied after AnimationTree. Twists the upper body toward the throw aim
# without changing locomotion on the legs.

const SPINE_BONES := [
	"mixamorig6_Spine", "mixamorig6_Spine1", "mixamorig6_Spine2",
	"mixamorig6_Neck", "mixamorig6_Head"
]
const BONE_WEIGHTS := [0.25, 0.30, 0.30, 0.08, 0.07]
const MAX_YAW := 1.919862  # 110 degrees
const MAX_PITCH := 0.523599  # 30 degrees

var yaw := 0.0
var pitch := 0.0
var end_pose := ""


func set_aim_twist(yaw_radians: float, pitch_radians: float) -> void:
	yaw = clampf(yaw_radians, -MAX_YAW, MAX_YAW)
	pitch = clampf(pitch_radians, -MAX_PITCH, MAX_PITCH)


func apply_now() -> void:
	_process_modification_with_delta(0.0)


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	if not end_pose.is_empty():
		_apply_end_pose(skeleton)
	if absf(yaw) < 0.0005 and absf(pitch) < 0.0005:
		return
	for index in range(SPINE_BONES.size()):
		var bone_index := skeleton.find_bone(SPINE_BONES[index])
		if bone_index < 0:
			continue
		_twist_bone(skeleton, bone_index, yaw * BONE_WEIGHTS[index], pitch * BONE_WEIGHTS[index])


func _apply_end_pose(skeleton: Skeleton3D) -> void:
	var left := skeleton.find_bone("mixamorig6_LeftArm")
	var right := skeleton.find_bone("mixamorig6_RightArm")
	var spine := skeleton.find_bone("mixamorig6_Spine")
	if end_pose == "victory":
		_spin_bone(skeleton, left, Vector3.FORWARD, -2.45)
		_spin_bone(skeleton, right, Vector3.FORWARD, 2.45)
		_spin_bone(skeleton, spine, Vector3.RIGHT, -0.12)
	elif end_pose == "defeat":
		_spin_bone(skeleton, spine, Vector3.RIGHT, 0.82)
		_spin_bone(skeleton, left, Vector3.FORWARD, 0.28)
		_spin_bone(skeleton, right, Vector3.FORWARD, -0.28)
		var head := skeleton.find_bone("mixamorig6_Head")
		var neck := skeleton.find_bone("mixamorig6_Neck")
		_spin_bone(skeleton, neck, Vector3.RIGHT, 0.52)
		_spin_bone(skeleton, head, Vector3.RIGHT, 0.95)


func _spin_bone(skeleton: Skeleton3D, bone_index: int, axis: Vector3, angle: float) -> void:
	if bone_index < 0:
		return
	var pose := skeleton.get_bone_pose_rotation(bone_index)
	skeleton.set_bone_pose_rotation(bone_index, pose * Quaternion(axis, angle))


func _twist_bone(skeleton: Skeleton3D, bone_index: int, yaw_radians: float, pitch_radians: float) -> void:
	# Mixamo spine bones run along local Y, so yaw is local Y and pitch is local X.
	var pose_rotation := skeleton.get_bone_pose_rotation(bone_index)
	var yaw_twist := Quaternion(Vector3.UP, yaw_radians)
	var pitch_twist := Quaternion(Vector3.RIGHT, pitch_radians)
	skeleton.set_bone_pose_rotation(bone_index, yaw_twist * pitch_twist * pose_rotation)
