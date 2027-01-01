extends SceneTree

const DynamicResolution = preload("res://scripts/dynamic_resolution.gd")


func _initialize() -> void:
	var dynres = DynamicResolution.new()
	dynres.configure(0.85, 0.62, 60.0, true)
	for _i in range(40):
		dynres.step(0.05, 42.0)
	if dynres.scale >= 0.85:
		_fail("Sustained low FPS did not lower the render scale.")
		return
	var lowered: float = dynres.scale
	for _i in range(80):
		dynres.step(0.05, 60.0)
	if dynres.scale <= lowered:
		_fail("Headroom did not raise the render scale again.")
		return
	if dynres.scale > 0.851:
		_fail("Render scale rose above the preset scale.")
		return
	dynres.configure(0.70, 0.50, 60.0, false)
	dynres.step(2.0, 20.0)
	if absf(dynres.scale - 0.70) > 0.001:
		_fail("Disabled dynamic resolution changed the scale.")
		return
	print("PHASE6_DYNRES_OK")
	quit(0)


func _fail(text: String) -> void:
	print("FAIL %s" % text)
	quit(1)
