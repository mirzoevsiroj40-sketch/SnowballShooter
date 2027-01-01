extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		_fail("Compatibility smoke did not start on the Compatibility renderer.")
		return
	if change_scene_to_file("res://scenes/main.tscn") != OK:
		_fail("Could not open the main scene.")
		return
	var scene: Node = null
	for _frame in range(90):
		await process_frame
		if current_scene != null:
			scene = current_scene
			break
	if scene == null:
		_fail("Main scene did not become current.")
		return
	for map_id in ["yard", "village", "port", "park", "base"]:
		scene.call("load_map", map_id)
		for _frame in range(4):
			await process_frame
		var arena := scene.get_node_or_null("ArenaRoot")
		if arena == null or arena.get_child_count() == 0:
			_fail("Map %s did not build." % map_id)
			return
		if _has_broken_material(arena):
			_fail("Map %s has a missing material or shader." % map_id)
			return
	var water := scene.find_child("Water", true, false) as MeshInstance3D
	scene.call("load_map", "port")
	await process_frame
	water = scene.find_child("Water", true, false) as MeshInstance3D
	if water == null or water.material_override == null:
		_fail("Port water has no material.")
		return
	scene.call("load_map", "park")
	await process_frame
	var ice := scene.find_child("IceRink", true, false) as MeshInstance3D
	if ice == null or ice.material_override == null:
		_fail("Park ice has no material.")
		return
	print("PHASE6_COMPAT_MAPS_OK")
	quit(0)


func _has_broken_material(node: Node) -> bool:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.visible and mesh.mesh != null and mesh.material_override == null and mesh.get_surface_override_material_count() == 0:
			var mesh_material := mesh.mesh.surface_get_material(0) if mesh.mesh.get_surface_count() > 0 else null
			if mesh_material == null:
				return true
		var shader_material := mesh.material_override as ShaderMaterial
		if shader_material != null and shader_material.shader == null:
			return true
	for child in node.get_children():
		if _has_broken_material(child):
			return true
	return false


func _fail(text: String) -> void:
	print("FAIL %s" % text)
	quit(1)
