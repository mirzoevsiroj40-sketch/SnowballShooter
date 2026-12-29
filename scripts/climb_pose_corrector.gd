extends Node

# Runs after AnimationTree so climb hips scaling is not overwritten.

func _process(_delta: float) -> void:
	var visual := get_parent()
	if visual != null and visual.has_method("apply_climb_pose_correction"):
		visual.call("apply_climb_pose_correction")
