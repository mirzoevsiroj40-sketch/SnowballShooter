extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const BotScript = preload("res://scripts/bot.gd")
const HudScript = preload("res://scripts/hud.gd")

var player: CharacterBody3D
var score := 0
var score_label: Label

const BOT_COLORS := [
	Color(0.92, 0.28, 0.24), # red
	Color(0.20, 0.55, 0.95), # blue
	Color(0.25, 0.78, 0.42)  # green
]
const BOT_SPAWN_POSITIONS := [
	Vector3(-5, 1.0, -8),
	Vector3(0, 1.0, -8),
	Vector3(5, 1.0, -8)
]
const BOT_RESPAWN_DELAY := 2.5

func _ready() -> void:
	_create_environment()
	_create_arena()
	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)
	player.position = Vector3(0, 1.2, 7)
	var hud = HudScript.new()
	hud.name = "HUD"
	add_child(hud)
	hud.throw_requested.connect(player.throw_snowball)
	hud.jump_requested.connect(player.jump)
	_create_bots()
	hud.set_status("Цель: попади по ботам снежками")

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

func _create_bots() -> void:
	for i in range(BOT_SPAWN_POSITIONS.size()):
		_spawn_bot(i)


func _spawn_bot(slot_index: int) -> void:
	var bot = BotScript.new()
	bot.name = "Bot_%d" % slot_index
	bot.bot_color = BOT_COLORS[slot_index % BOT_COLORS.size()]
	add_child(bot)
	bot.global_position = BOT_SPAWN_POSITIONS[slot_index]
	bot.target = player
	bot.defeated.connect(_on_bot_defeated.bind(slot_index))


func _on_bot_defeated(slot_index: int) -> void:
	score += 1
	get_tree().call_group("hud", "set_score", score)
	_respawn_bot(slot_index)


func _respawn_bot(slot_index: int) -> void:
	await get_tree().create_timer(BOT_RESPAWN_DELAY).timeout
	if is_inside_tree() and is_instance_valid(player):
		_spawn_bot(slot_index)
