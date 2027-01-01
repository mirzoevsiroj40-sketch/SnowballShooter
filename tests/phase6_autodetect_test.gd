extends SceneTree

const DeviceDetect = preload("res://scripts/device_detect.gd")


func _initialize() -> void:
	var weak := DeviceDetect.pick_preset({
		"cores": 2,
		"memory_mb": 1500,
		"bench_ms": 34.0,
		"renderer": "gl_compatibility",
		"adapter": "Mali-T720",
		"web": true,
	})
	var mid := DeviceDetect.pick_preset({
		"cores": 6,
		"memory_mb": 4096,
		"bench_ms": 15.0,
		"renderer": "mobile",
		"adapter": "Adreno 618",
		"web": false,
	})
	var strong := DeviceDetect.pick_preset({
		"cores": 8,
		"memory_mb": 8192,
		"bench_ms": 8.0,
		"renderer": "mobile",
		"adapter": "Adreno 740",
		"web": false,
	})
	if weak != "very_low" and weak != "low":
		_fail("Weak device mapped to %s." % weak)
		return
	if mid != "medium" and mid != "high":
		_fail("Mid device mapped to %s." % mid)
		return
	if strong != "high" and strong != "ultra":
		_fail("Strong device mapped to %s." % strong)
		return
	var targets := DeviceDetect.supported_fps_targets(60.0)
	if targets.has(90) or targets.has(120) or not targets.has(30) or not targets.has(60):
		_fail("60 Hz display exposed an unsupported FPS target.")
		return
	var fast := DeviceDetect.supported_fps_targets(120.0)
	if not fast.has(90) or not fast.has(120):
		_fail("120 Hz display hid 90 or 120.")
		return
	print("PHASE6_AUTODETECT_OK")
	quit(0)


func _fail(text: String) -> void:
	print("FAIL %s" % text)
	quit(1)
