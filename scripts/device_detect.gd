extends RefCounted

const GraphicsProfile = preload("res://scripts/graphics_profile.gd")


static func pick_preset(info: Dictionary) -> String:
	var cores := int(info.get("cores", 4))
	var memory_mb := int(info.get("memory_mb", 4096))
	var bench_ms := float(info.get("bench_ms", 16.0))
	var renderer := String(info.get("renderer", "")).to_lower()
	var adapter := String(info.get("adapter", "")).to_lower()
	var web := bool(info.get("web", false))
	var score := 0
	if cores <= 2:
		score += 3
	elif cores <= 4:
		score += 1
	if memory_mb > 0 and memory_mb < 1800:
		score += 3
	elif memory_mb > 0 and memory_mb < 3200:
		score += 1
	if bench_ms >= 30.0:
		score += 4
	elif bench_ms >= 22.0:
		score += 3
	elif bench_ms >= 16.5:
		score += 2
	elif bench_ms >= 12.0:
		score += 1
	if web:
		score += 1
	if renderer.contains("compatibility") or renderer.contains("opengl") or renderer.contains("gles"):
		score += 1
	for weak in ["mali-4", "mali-t", "adreno 3", "adreno (tm) 3", "adreno 4", "powervr", "videocore"]:
		if adapter.contains(weak):
			score += 2
			break
	if score >= 7:
		return "very_low"
	if score >= 5:
		return "low"
	if score >= 3:
		return "medium"
	if score >= 1:
		return "high"
	return "ultra"


static func supported_fps_targets(refresh_hz: float) -> Array[int]:
	var targets: Array[int] = [30, 60]
	if refresh_hz >= 85.0:
		targets.append(90)
	if refresh_hz >= 110.0:
		targets.append(120)
	return targets


static func read_refresh_hz() -> float:
	if DisplayServer.get_name() == "headless":
		return 60.0
	var hz := DisplayServer.screen_get_refresh_rate()
	if hz <= 1.0:
		return 60.0
	return hz


static func collect_info(bench_ms: float) -> Dictionary:
	var memory_mb := 0
	var info := OS.get_memory_info()
	if info.has("physical"):
		memory_mb = int(int(info["physical"]) / (1024 * 1024))
	elif info.has("available"):
		memory_mb = int(int(info["available"]) / (1024 * 1024))
	return {
		"cores": OS.get_processor_count(),
		"memory_mb": memory_mb,
		"bench_ms": bench_ms,
		"renderer": RenderingServer.get_current_rendering_method(),
		"adapter": RenderingServer.get_video_adapter_name(),
		"web": OS.has_feature("web"),
	}


static func preset_label(preset: String) -> String:
	return GraphicsProfile.label_for(preset)
