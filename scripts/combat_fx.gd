extends RefCounted

const SNOW_COLOR := Color(0.97, 0.99, 1.0, 0.95)

static var _burst_mesh: SphereMesh
static var _burst_material: StandardMaterial3D


static func _density() -> float:
	var profile := load("res://scripts/graphics_profile.gd")
	if profile == null:
		return 1.0
	return float(profile.particle_density)


static func spawn_hit_burst(host: Node, world_position: Vector3) -> void:
	_spawn_burst(host, world_position, maxi(4, int(round(22.0 * _density()))), 0.9, 0.8, 1.8, 0.72)


static func spawn_snow_kick(host: Node, world_position: Vector3) -> void:
	_spawn_burst(host, world_position + Vector3(0.0, 0.08, 0.0), maxi(3, int(round(12.0 * _density()))), 0.55, 0.9, 1.8, 0.42)


static func spawn_hit_puff(host: Node, world_position: Vector3) -> void:
	if host == null or not host.is_inside_tree():
		return
	var puff_count := maxi(2, int(round(7.0 * _density())))
	for index in range(puff_count):
		var puff := MeshInstance3D.new()
		puff.name = "HitPuff"
		var mesh := SphereMesh.new()
		mesh.radius = 0.042 + float(index % 3) * 0.008
		mesh.height = mesh.radius * 2.0
		puff.mesh = mesh
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = Color(0.97, 0.99, 1.0, 0.94)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff.material_override = material
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(puff)
		var angle := float(index) * 0.9
		puff.global_position = world_position + Vector3(cos(angle) * 0.11, 0.03 * float(index % 3), sin(angle) * 0.11)
		var tween := puff.create_tween()
		tween.tween_property(puff, "scale", Vector3.ONE * 1.25, 0.12)
		tween.tween_property(material, "albedo_color:a", 0.0, 0.42)
		tween.tween_callback(puff.queue_free)


static func spawn_impact_puff(host: Node, world_position: Vector3) -> void:
	_spawn_burst(host, world_position, maxi(4, int(round(16.0 * _density()))), 0.34, 1.6, 3.2, 0.46)


static func spawn_wall_decal(host: Node, world_position: Vector3, normal: Vector3) -> void:
	if host == null or not host.is_inside_tree():
		return
	var existing := host.get_tree().get_nodes_in_group("snow_decal")
	if existing.size() >= 18:
		var oldest: Node = existing[0]
		if is_instance_valid(oldest):
			oldest.queue_free()
	var decal := MeshInstance3D.new()
	decal.name = "SnowDecal"
	decal.add_to_group("snow_decal")
	var mesh := SphereMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.06
	decal.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.95, 0.98, 1.0, 0.82)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	decal.material_override = material
	decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(decal)
	var facing := normal.normalized() if normal.length() > 0.05 else Vector3.UP
	decal.global_position = world_position + facing * 0.03
	if absf(facing.dot(Vector3.UP)) < 0.92:
		decal.look_at(decal.global_position + facing, Vector3.UP)
	var tween := decal.create_tween()
	tween.tween_interval(1.1)
	tween.tween_property(material, "albedo_color:a", 0.0, 1.3)
	tween.tween_callback(decal.queue_free)


static func spawn_footprint(host: Node, world_position: Vector3) -> void:
	if host == null or not host.is_inside_tree():
		return
	var prints := host.get_tree().get_nodes_in_group("snow_print")
	if prints.size() >= 24:
		var oldest: Node = prints[0]
		if is_instance_valid(oldest):
			oldest.queue_free()
	var mark := MeshInstance3D.new()
	mark.add_to_group("snow_print")
	var mesh := SphereMesh.new()
	mesh.radius = 0.11
	mesh.height = 0.03
	mark.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.78, 0.86, 0.92, 0.55)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mark.material_override = material
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mark)
	mark.global_position = Vector3(world_position.x, 0.03, world_position.z)
	var tween := mark.create_tween()
	tween.tween_interval(0.7)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.8)
	tween.tween_callback(mark.queue_free)


static func spawn_hit_label(host: Node, world_position: Vector3, hold: bool = false) -> void:
	if host == null or not host.is_inside_tree():
		return
	var label := Label3D.new()
	label.name = "HitLabel"
	label.text = "HIT"
	label.font_size = 28
	label.pixel_size = 0.008
	label.modulate = Color(1.0, 0.38, 0.24)
	label.outline_size = 6
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	host.add_child(label)
	label.global_position = world_position + Vector3(0.95, 1.48, 0.0)
	if hold:
		return
	var tween := label.create_tween()
	tween.tween_property(label, "global_position", label.global_position + Vector3.UP * 0.28, 0.45)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.45)
	tween.tween_callback(label.queue_free)


static func spawn_ko_label(host: Node, world_position: Vector3) -> void:
	if host == null or not host.is_inside_tree():
		return
	var label := Label3D.new()
	label.text = "KO"
	label.font_size = 64
	label.modulate = Color(1.0, 0.92, 0.35)
	label.outline_size = 10
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	host.add_child(label)
	label.global_position = world_position + Vector3(0.0, 1.7, 0.0)
	var tween := label.create_tween()
	tween.tween_property(label, "global_position", label.global_position + Vector3.UP * 0.45, 0.7)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.7)
	tween.tween_callback(label.queue_free)


static func shared_burst_mesh() -> SphereMesh:
	if _burst_material == null:
		_burst_material = StandardMaterial3D.new()
		_burst_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_burst_material.albedo_color = SNOW_COLOR
		_burst_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if _burst_mesh == null:
		_burst_mesh = SphereMesh.new()
		_burst_mesh.radius = 0.07
		_burst_mesh.height = 0.14
		_burst_mesh.material = _burst_material
	return _burst_mesh


static func _spawn_burst(
	host: Node,
	world_position: Vector3,
	amount: int,
	lifetime: float,
	speed_min: float,
	speed_max: float,
	scale_max: float
) -> void:
	if host == null or not host.is_inside_tree():
		return
	var particles := CPUParticles3D.new()
	particles.name = "SnowBurst"
	particles.emitting = false
	particles.one_shot = true
	particles.explosiveness = 0.92
	particles.amount = amount
	particles.lifetime = lifetime
	particles.local_coords = false
	particles.direction = Vector3.UP
	particles.spread = 78.0
	particles.initial_velocity_min = speed_min
	particles.initial_velocity_max = speed_max
	particles.gravity = Vector3(0.0, -7.5, 0.0)
	particles.scale_amount_min = scale_max * 0.45
	particles.scale_amount_max = scale_max
	particles.color = SNOW_COLOR
	particles.mesh = shared_burst_mesh()
	host.add_child(particles)
	particles.global_position = world_position
	particles.emitting = true
	var tree := host.get_tree()
	if tree == null:
		return
	tree.create_timer(lifetime + 0.2).timeout.connect(particles.queue_free)
