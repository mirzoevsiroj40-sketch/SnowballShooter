extends RefCounted

var scale := 1.0
var preset_scale := 1.0
var floor_scale := 0.5
var target_fps := 60.0
var enabled := true
var low_time := 0.0
var high_time := 0.0
const STEP := 0.05
const LOW_HOLD := 1.25
const HIGH_HOLD := 2.0


func configure(next_preset_scale: float, next_floor: float, next_target: float, next_enabled: bool) -> void:
	preset_scale = clampf(next_preset_scale, 0.4, 1.0)
	floor_scale = clampf(next_floor, 0.35, preset_scale)
	target_fps = maxf(next_target, 1.0)
	enabled = next_enabled
	scale = preset_scale
	low_time = 0.0
	high_time = 0.0


func step(delta: float, fps: float) -> float:
	if not enabled:
		scale = preset_scale
		low_time = 0.0
		high_time = 0.0
		return scale
	if fps < target_fps * 0.92:
		low_time += delta
		high_time = 0.0
		if low_time >= LOW_HOLD:
			scale = maxf(floor_scale, scale - STEP)
			low_time = 0.0
	elif fps > target_fps * 0.98 and scale < preset_scale - 0.001:
		high_time += delta
		low_time = 0.0
		if high_time >= HIGH_HOLD:
			scale = minf(preset_scale, scale + STEP)
			high_time = 0.0
	else:
		low_time = 0.0
		high_time = 0.0
	return scale
