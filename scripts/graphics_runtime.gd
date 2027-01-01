extends Node

const GraphicsProfile = preload("res://scripts/graphics_profile.gd")
const DeviceDetect = preload("res://scripts/device_detect.gd")
const DynamicResolution = preload("res://scripts/dynamic_resolution.gd")
const SnowballPoolScript = preload("res://scripts/snowball_pool.gd")

var settings: RefCounted
var dynres = DynamicResolution.new()
var pool: Node
var fps_smooth := 60.0
var frame_ms := 16.7
var bench_ms := 16.7
var _bench_samples: Array[float] = []
var _bench_left := 0.0
var _applying := false


func setup(game_settings: RefCounted) -> void:
	settings = game_settings
	pool = SnowballPoolScript.new()
	pool.name = "SnowballPool"
	add_child(pool)
	if settings != null and String(settings.quality) == "auto" and not bool(settings.auto_done):
		_bench_left = 2.4
	apply_now()


func resolved_preset() -> String:
	if settings == null:
		return "medium"
	var quality := GraphicsProfile.normalize(String(settings.quality))
	if quality == "auto":
		var resolved := GraphicsProfile.normalize(String(settings.resolved_quality))
		if resolved == "auto":
			return "medium"
		return resolved
	return quality


func apply_now() -> void:
	if settings == null or _applying:
		return
	_applying = true
	var preset := resolved_preset()
	var data := GraphicsProfile.spec(preset)
	var target := int(settings.fps_limit)
	if target != 30 and target != 60 and target != 90 and target != 120:
		target = int(data.fps_default)
	Engine.max_fps = target
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	dynres.configure(float(data.render_scale), float(data.scale_floor), float(target), bool(settings.dynamic_resolution))
	_apply_scale(float(data.render_scale))
	GraphicsProfile.remember(preset, float(data.render_scale))
	_apply_viewport(data)
	_apply_world(data)
	_apply_particles(data)
	_apply_cameras(float(data.view_distance))
	_apply_character_lod(float(data.view_distance), float(data.lod_threshold))
	_apply_shader_quality(String(data.shader_quality))
	_applying = false


func current_scale() -> float:
	return dynres.scale


func _process(delta: float) -> void:
	if delta > 0.0:
		var instant := 1.0 / delta
		fps_smooth = lerpf(fps_smooth, instant, 0.12)
		frame_ms = lerpf(frame_ms, delta * 1000.0, 0.12)
	if _bench_left > 0.0:
		_bench_samples.append(delta * 1000.0)
		_bench_left -= delta
		if _bench_left <= 0.0:
			_finish_benchmark()
	if settings != null and bool(settings.dynamic_resolution) and DisplayServer.get_name() != "headless":
		var next_scale := dynres.step(delta, fps_smooth)
		if absf(next_scale - GraphicsProfile.render_scale) > 0.001:
			_apply_scale(next_scale)
			GraphicsProfile.render_scale = next_scale


func _finish_benchmark() -> void:
	if _bench_samples.is_empty() or settings == null:
		return
	var total := 0.0
	for sample in _bench_samples:
		total += sample
	bench_ms = total / float(_bench_samples.size())
	var picked := DeviceDetect.pick_preset(DeviceDetect.collect_info(bench_ms))
	settings.resolved_quality = picked
	settings.auto_done = true
	if int(settings.fps_limit) == 60 and picked == "very_low":
		settings.fps_limit = 30
	settings.save_to_disk()
	apply_now()
	var scene := get_parent()
	if scene != null and scene.get("hud") != null:
		var hud: Node = scene.get("hud")
		if hud != null and hud.has_method("refresh_graphics_labels"):
			hud.call("refresh_graphics_labels")


func _apply_scale(scale: float) -> void:
	var viewport := get_viewport()
	if viewport == null:
		return
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	viewport.scaling_3d_scale = clampf(scale, 0.35, 1.0)


func _apply_viewport(data: Dictionary) -> void:
	var viewport := get_viewport()
	if viewport == null:
		return
	var method := RenderingServer.get_current_rendering_method()
	var msaa := int(data.msaa)
	if method == "gl_compatibility":
		msaa = 0
	viewport.msaa_3d = msaa as Viewport.MSAA
	var fxaa_ok := method == "mobile" or method == "forward_plus"
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if bool(data.fxaa) and fxaa_ok else Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.mesh_lod_threshold = float(data.lod_threshold)
	viewport.texture_mipmap_bias = float(data.mipmap_bias)
	viewport.use_occlusion_culling = method == "mobile" or method == "forward_plus"


func _apply_world(data: Dictionary) -> void:
	var scene := get_parent()
	if scene == null:
		return
	var sun := scene.get("sun_light") as DirectionalLight3D
	var shadows_on := bool(data.shadows) and (settings == null or bool(settings.shadows))
	if sun != null:
		sun.shadow_enabled = shadows_on
		sun.directional_shadow_max_distance = float(data.shadow_distance)
		var splits := int(data.shadow_splits)
		if RenderingServer.get_current_rendering_method() == "gl_compatibility":
			splits = mini(splits, 2)
		if splits >= 4:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		elif splits >= 2:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		else:
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	var world := scene.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world == null or world.environment == null:
		return
	if scene.get("plain_look") == true:
		return
	var env := world.environment
	var compatibility := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	env.glow_enabled = bool(data.glow)
	env.fog_enabled = bool(data.fog)
	env.ssao_enabled = bool(data.ssao) and not compatibility and DisplayServer.get_name() != "headless"


func _apply_particles(data: Dictionary) -> void:
	var scene := get_parent()
	if scene == null:
		return
	var density := float(data.particle_density)
	var snowfall := scene.get("snowfall") as CPUParticles3D
	if snowfall != null:
		var base := 72 if OS.has_feature("web") else 180
		snowfall.amount = maxi(8, int(round(float(base) * density)))
		var show := density >= 0.35 and not OS.has_feature("web")
		snowfall.emitting = show
		snowfall.visible = show
	var sparkle := scene.get_node_or_null("SnowSparkle") as CPUParticles3D
	if sparkle != null:
		sparkle.amount = maxi(4, int(round(28.0 * density)))
		sparkle.emitting = density >= 0.4
		sparkle.visible = density >= 0.4


func _apply_cameras(view_distance: float) -> void:
	var scene := get_parent()
	if scene == null:
		return
	for node in scene.find_children("*", "Camera3D", true, false):
		var camera := node as Camera3D
		camera.far = view_distance


func _apply_character_lod(view_distance: float, lod_threshold: float) -> void:
	var scene := get_parent()
	if scene == null:
		return
	var lod_bias := clampf(1.35 - lod_threshold * 0.12, 0.7, 1.4)
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance == null:
			continue
		var owner_node := mesh_instance.owner
		var under_character := false
		var walk: Node = mesh_instance
		while walk != null:
			if walk.is_in_group("combatant") or String(walk.name) == "MixamoCharacter":
				under_character = true
				break
			walk = walk.get_parent()
		if not under_character and owner_node != null and owner_node.is_in_group("combatant"):
			under_character = true
		if not under_character:
			continue
		mesh_instance.lod_bias = lod_bias
		mesh_instance.visibility_range_end = view_distance
		mesh_instance.visibility_range_end_margin = 6.0


func _apply_shader_quality(quality: String) -> void:
	var scene := get_parent()
	if scene == null:
		return
	var simple := quality == "simple"
	_swap_named_shader(scene, "Water", "res://assets/fx/water_simple.gdshader" if simple else "res://assets/fx/water.gdshader")
	_swap_ice(scene, simple)


func _swap_named_shader(scene: Node, node_name: String, shader_path: String) -> void:
	var mesh := scene.find_child(node_name, true, false) as MeshInstance3D
	if mesh == null:
		return
	var material := ShaderMaterial.new()
	material.shader = load(shader_path) as Shader
	mesh.material_override = material


func _swap_ice(scene: Node, simple: bool) -> void:
	var mesh := scene.find_child("IceRink", true, false) as MeshInstance3D
	if mesh == null:
		return
	var shader_path := "res://assets/fx/ice_simple.gdshader" if simple else "res://assets/fx/ice.gdshader"
	var material := ShaderMaterial.new()
	material.shader = load(shader_path) as Shader
	mesh.material_override = material
