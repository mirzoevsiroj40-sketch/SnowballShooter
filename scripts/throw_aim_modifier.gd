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


func set_aim_twist(yaw_radians: float, pitch_radians: float) -> void:
	yaw = clampf(yaw_radians, -MAX_YAW, MAX_YAW)
	pitch = clampf(pitch_radians, -MAX_PITCH, MAX_PITCH)


func apply_now() -> void:
	_process_modification_with_delta(0.0)


func _process_modification_with_delta(_delta: float) -> void:
	if absf(yaw) < 0.0005 and absf(pitch) < 0.0005:
		return
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	for index in range(SPINE_BONES.size()):
		var bone_index := skeleton.find_bone(SPINE_BONES[index])
		if bone_index < 0:
			continue
		_twist_bone(skeleton, bone_index, yaw * BONE_WEIGHTS[index], pitch * BONE_WEIGHTS[index])


func _twist_bone(skeleton: Skeleton3D, bone_index: int, yaw_radians: float, pitch_radians: float) -> void:
	# Mixamo spine bones run along local Y, so yaw is local Y and pitch is local X.
	var pose_rotation := skeleton.get_bone_pose_rotation(bone_index)
	var yaw_twist := Quaternion(Vector3.UP, yaw_radians)
	var pitch_twist := Quaternion(Vector3.RIGHT, pitch_radians)
	skeleton.set_bone_pose_rotation(bone_index, yaw_twist * pitch_twist * pose_rotation)
