extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const BotScript = preload("res://scripts/bot.gd")
const HudScript = preload("res://scripts/hud.gd")

var player: CharacterBody3D
var score := 0
var score_label: Label

const BOT_COLORS := [
	Color(0.78, 0.12, 0.16), # red hooded runner
	Color(0.08, 0.34, 0.19), # forest green tank
	Color(0.05, 0.38, 0.82)  # alpine blue sniper
]
const BOT_TYPES := ["runner", "tank", "sniper"]
const BOT_SPAWN_POSITIONS := [
	Vector3(-5, 1.0, -8),
	Vector3(0, 1.0, -8),
	Vector3(5, 1.0, -8)
]
const WAVE_BREAK := 2.5
const HIT_SCORE := 10
const KILL_SCORE := 100

var current_wave := 1
var bots_remaining := 0
var wave_transitioning := false

func _ready() -> void:
	_create_environment()
	_create_arena()
	_bake_navigation()
	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)
	player.position = Vector3(0, 1.2, 7)
	var hud = HudScript.new()
	hud.name = "HUD"
	add_child(hud)
	hud.throw_requested.connect(player.throw_snowball)
	hud.jump_started.connect(Callable(player, "begin_jump_input"))
	hud.jump_released.connect(Callable(player, "end_jump_input"))
	hud.quick_run_toggled.connect(Callable(player, "set_quick_run_enabled"))
	hud.crouch_toggled.connect(Callable(player, "set_crouch_enabled"))
	hud.slide_requested.connect(Callable(player, "request_slide"))
	hud.climb_requested.connect(Callable(player, "try_climb"))
	_start_wave()
	hud.set_wave(current_wave)
	hud.set_status("Волна 1: уничтожь всех ботов")

func _create_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.82, 0.95)
	env.ambient_light_energy = 0.8
	world.environment = env
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 48.0
	sun.shadow_blur = 0.8
	add_child(sun)

func _create_arena() -> void:
	_add_box(Vector3(0, -0.5, 0), Vector3(32, 1, 32), Color(0.88, 0.95, 1.0), true)
	# Boundary walls
	_add_box(Vector3(0, 1.0, -16), Vector3(32, 2, 0.5), Color(0.78, 0.9, 0.98), true)
	_add_box(Vector3(0, 1.0, 16), Vector3(32, 2, 0.5), Color(0.78, 0.9, 0.98), true)
	_add_box(Vector3(-16, 1.0, 0), Vector3(0.5, 2, 32), Color(0.78, 0.9, 0.98), true)
	_add_box(Vector3(16, 1.0, 0), Vector3(0.5, 2, 32), Color(0.78, 0.9, 0.98), true)

	# Simple cover blocks
	for p in [Vector3(-5, 0.65, 1), Vector3(5, 0.65, -2), Vector3(0, 0.65, -6), Vector3(-8, 0.65, -7), Vector3(8, 0.65, 7)]:
		_add_box(p, Vector3(2.4, 1.3, 1.5), Color(0.65, 0.84, 0.96), true)

	# Stylized pine trees
	for p in [Vector3(-11, 0, -10), Vector3(11, 0, -10), Vector3(-12, 0, 10), Vector3(12, 0, 10)]:
		_create_tree(p)

func _bake_navigation() -> void:
	var region := NavigationRegion3D.new()
	region.name = "ArenaNavigation"
	var navmesh := NavigationMesh.new()
	navmesh.agent_radius = 0.5
	navmesh.agent_height = 2.0
	navmesh.agent_max_climb = 0.3
	navmesh.cell_size = 0.25
	navmesh.cell_height = 0.25
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_collision_mask = 1
	region.navigation_mesh = navmesh
	add_child(region)
	region.bake_navigation_mesh(false)

func _add_box(pos: Vector3, size: Vector3, color: Color, solid: bool) -> void:
	var body := StaticBody3D.new() if solid else Node3D.new()
	body.position = pos
	add_child(body)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	mesh_instance.material_override = mat
	body.add_child(mesh_instance)
	if solid:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)

func _create_tree(pos: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.18
	cylinder.bottom_radius = 0.28
	cylinder.height = 1.6
	trunk.mesh = cylinder
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.38, 0.24, 0.13)
	trunk.material_override = trunk_mat
	trunk.position = pos + Vector3(0, 0.8, 0)
	add_child(trunk)

	for i in range(3):
		var cone_node := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 1.35 - i * 0.22
		cone.height = 1.8
		cone_node.mesh = cone
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.18, 0.55 + i * 0.04, 0.38)
		mat.roughness = 1.0
		cone_node.material_override = mat
		cone_node.position = pos + Vector3(0, 1.8 + i * 0.8, 0)
		add_child(cone_node)

func _start_wave() -> void:
	bots_remaining = BOT_SPAWN_POSITIONS.size()
	wave_transitioning = false
	get_tree().call_group("hud", "set_wave", current_wave)
	get_tree().call_group("hud", "set_status", "Волна %d: уничтожь всех ботов" % current_wave)

	for i in range(BOT_SPAWN_POSITIONS.size()):
		_spawn_bot(i)


func _spawn_bot(slot_index: int) -> void:
	var bot = BotScript.new()
	bot.name = "Bot_%d_Wave_%d" % [slot_index, current_wave]
	bot.bot_color = BOT_COLORS[slot_index % BOT_COLORS.size()]
	bot.bot_type = BOT_TYPES[slot_index % BOT_TYPES.size()]
	bot.max_health = mini(3 + int((current_wave - 1) / 3), 6)
	bot.move_speed = minf(2.5 + (current_wave - 1) * 0.12, 3.7)
	bot.throw_interval = maxf(1.8 - (current_wave - 1) * 0.07, 1.1)
	add_child(bot)
	bot.global_position = BOT_SPAWN_POSITIONS[slot_index]
	bot.target = player
	bot.defeated.connect(_on_bot_defeated)
	bot.hit_landed.connect(_on_bot_hit)

func _on_bot_hit() -> void:
	score += HIT_SCORE
	get_tree().call_group("hud", "set_score", score)

func _on_bot_defeated() -> void:
	score += KILL_SCORE
	bots_remaining -= 1
	get_tree().call_group("hud", "set_score", score)
	if bots_remaining <= 0 and not wave_transitioning:
		_advance_wave()


func _advance_wave() -> void:
	wave_transitioning = true
	get_tree().call_group("hud", "set_status", "Волна пройдена! Следующая через 3...")
	await get_tree().create_timer(WAVE_BREAK).timeout
	if not is_inside_tree() or not is_instance_valid(player):
		return
	current_wave += 1
	_start_wave()
