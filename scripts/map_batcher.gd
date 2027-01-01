extends RefCounted

const MIN_BATCH := 4


static func optimize(root: Node3D) -> void:
	if root == null:
		return
	_batch_boxes(root)
	_add_occluders(root)
	_apply_lod(root)


static func _batch_boxes(root: Node3D) -> void:
	var groups := {}
	_collect_boxes(root, groups)
	for key in groups.keys():
		var items: Array = groups[key]
		if items.size() < MIN_BATCH:
			continue
		var first := items[0] as MeshInstance3D
		var batch := MultiMeshInstance3D.new()
		batch.name = "Batch_%s" % str(key).substr(0, 24)
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = _unit_box()
		multi.instance_count = items.size()
		batch.multimesh = multi
		batch.material_override = first.material_override
		batch.cast_shadow = first.cast_shadow
		root.add_child(batch)
		for i in items.size():
			var mesh_instance := items[i] as MeshInstance3D
			var box := mesh_instance.mesh as BoxMesh
			var basis := mesh_instance.global_transform.basis.scaled(box.size)
			multi.set_instance_transform(i, Transform3D(basis, mesh_instance.global_position))
			mesh_instance.visible = false
			mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _collect_boxes(node: Node, groups: Dictionary) -> void:
	if node is MultiMeshInstance3D:
		return
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.visible and mesh_instance.mesh is BoxMesh and mesh_instance.get_child_count() == 0:
			var material := mesh_instance.material_override
			if material != null:
				var key := "%s|%s" % [material.get_instance_id(), mesh_instance.cast_shadow]
				if not groups.has(key):
					groups[key] = []
				groups[key].append(mesh_instance)
	for child in node.get_children():
		_collect_boxes(child, groups)


static func _unit_box() -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE
	return mesh


static func _add_occluders(root: Node3D) -> void:
	# The web Compatibility template is built without occlusion culling and
	# prints a warning for every occluder, which the web smoke treats as an error.
	if OS.has_feature("web") or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return
	_occlude_walk(root, root)


static func _occlude_walk(node: Node, root: Node3D) -> void:
	if node is StaticBody3D:
		var body := node as StaticBody3D
		if body.get_node_or_null("Occluder") == null:
			var size := _body_size(body)
			if size.x >= 2.0 and size.y >= 1.6 and size.z >= 1.2:
				var occluder := OccluderInstance3D.new()
				occluder.name = "Occluder"
				var box := BoxOccluder3D.new()
				box.size = size
				occluder.occluder = box
				body.add_child(occluder)
	for child in node.get_children():
		_occlude_walk(child, root)


static func _body_size(body: StaticBody3D) -> Vector3:
	for child in body.get_children():
		if child is CollisionShape3D:
			var shape := (child as CollisionShape3D).shape
			if shape is BoxShape3D:
				return (shape as BoxShape3D).size
	return Vector3.ZERO


static func _apply_lod(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		mesh_instance.lod_bias = 1.0
	for child in node.get_children():
		_apply_lod(child)
