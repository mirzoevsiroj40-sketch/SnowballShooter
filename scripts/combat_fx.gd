extends RefCounted

const SNOW_COLOR := Color(0.97, 0.99, 1.0, 0.95)


static func spawn_hit_burst(host: Node, world_position: Vector3) -> void:
	_spawn_burst(host, world_position, 36, 0.7, 3.8, 7.0, 1.15)


static func spawn_impact_puff(host: Node, world_position: Vector3) -> void:
	_spawn_burst(host, world_position, 12, 0.28, 1.4, 2.8, 0.38)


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
	var mesh := SphereMesh.new()
	mesh.radius = 0.07
	mesh.height = 0.14
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = SNOW_COLOR
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	particles.mesh = mesh
	host.add_child(particles)
	particles.global_position = world_position
	particles.emitting = true
	var tree := host.get_tree()
	if tree == null:
		return
	tree.create_timer(lifetime + 0.2).timeout.connect(particles.queue_free)
