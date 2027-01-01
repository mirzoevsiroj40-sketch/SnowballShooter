extends Node3D

const PlayerScript = preload("res://scripts/player.gd")
const BotScript = preload("res://scripts/bot.gd")
const HudScript = preload("res://scripts/hud.gd")
const MatchRules = preload("res://scripts/match_rules.gd")
const CombatFx = preload("res://scripts/combat_fx.gd")
const ArenaBuilder = preload("res://scripts/arena_builder.gd")
const GameAudioScript = preload("res://scripts/game_audio.gd")
const RenderPrewarmScript = preload("res://scripts/render_prewarm.gd")
const MatchStateScript = preload("res://scripts/match_state.gd")
const GameSettingsScript = preload("res://scripts/game_settings.gd")
const BotDifficulty = preload("res://scripts/bot_difficulty.gd")
const MapCatalog = preload("res://scripts/map_catalog.gd")
const Phase3Rules = preload("res://scripts/phase3_rules.gd")
const Phase3Balance = preload("res://scripts/phase3_balance.gd")
const SnowballScript = preload("res://scripts/snowball.gd")
const CharacterScene = preload("res://assets/characters/mixamo_character_work.glb")
const BreathingIdleScene = preload("res://assets/characters/animations/Breathing Idle.fbx")

var player: CharacterBody3D
var hud: CanvasLayer
var score := 0
var score_label: Label

const BOT_COLORS := [
	Color(0.78, 0.12, 0.16),
	Color(0.08, 0.34, 0.19),
	Color(0.05, 0.38, 0.82)
]
const BOT_TYPES := ["runner", "tank", "sniper"]
const BOT_SPAWN_POSITIONS := [
	Vector3(-5, 1.0, -8),
	Vector3(0, 1.0, -8),
	Vector3(5, 1.0, -8)
]
const BLUE_SPAWNS := [
	Vector3(0, 1.2, 8.0),
	Vector3(-3.2, 1.0, 6.2),
	Vector3(3.2, 1.0, 6.2),
	Vector3(-1.6, 1.0, 4.6),
	Vector3(1.6, 1.0, 4.6)
]
const RED_SPAWNS := [
	Vector3(-4.5, 1.0, -10),
	Vector3(-1.5, 1.0, -11),
	Vector3(1.5, 1.0, -11),
	Vector3(4.5, 1.0, -10),
	Vector3(0.0, 1.0, -9.0)
]
const WAVE_BREAK := 2.5
const KILL_SCORE := 100
const SKY_COLOR := Color(0.55, 0.78, 0.95)

var current_wave := 1
var bots_remaining := 0
var wave_transitioning := false
var mode_name := "menu"
var match_over := false
var blue_score := 0
var red_score := 0
var player_kills := 0
var tdm_time_left := MatchRules.TDM_DURATION
var kill_streak := 0
var last_kill_time := -10.0
var sky_dome: MeshInstance3D
var snowfall: CPUParticles3D
var menu_camera: Camera3D
var camera_follow_snow := true
var menu_orbit_angle := 0.55
var game_audio: Node
var match_state: Node
var game_settings: RefCounted
var sun_light: DirectionalLight3D
var current_map_id := "yard"
var arena_root: Node3D


func _ready() -> void:
	_create_environment()
	_create_arena()
	_bake_navigation()
	game_settings = GameSettingsScript.new()
	match_state = MatchStateScript.new()
	match_state.name = "MatchState"
	add_child(match_state)
	game_audio = GameAudioScript.new()
	game_audio.name = "GameAudio"
	add_child(game_audio)
	apply_runtime_settings()
	hud = HudScript.new()
	hud.name = "HUD"
	add_child(hud)
	hud.mode_selected.connect(_on_mode_selected)
	hud.restart_requested.connect(_on_restart_requested)
	hud.menu_requested.connect(return_to_menu)
	_apply_god_query()
	await _prewarm_runtime()
	_apply_shot_director()


func _prewarm_runtime() -> void:
	# Draw match materials once during the menu so the first seconds do not compile them.
	if CharacterScene == null or BreathingIdleScene == null or SnowballScript == null:
		push_warning("Runtime preload missed a match scene.")
	var prewarm := RenderPrewarmScript.new()
	await prewarm.start(self, hud)


func _process(delta: float) -> void:
	_follow_atmosphere()
	_orbit_menu_camera(delta)
	if online_active:
		_drive_online_match()
		return
	if mode_name == "rounds":
		_tick_rounds(delta)
		return
	if mode_name != "tdm" or match_over:
		return
	tdm_time_left = maxf(0.0, tdm_time_left - delta)
	_refresh_tdm_hud()
	var limit := MatchRules.TDM_KILL_LIMIT
	if match_state != null:
		limit = int(match_state.kill_limit)
		match_state.time_left = tdm_time_left
		match_state.blue_score = blue_score
		match_state.red_score = red_score
	var result := MatchRules.tdm_result(blue_score, red_score, tdm_time_left, limit)
	if not result.is_empty():
		_finish_tdm(result)


func _create_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = SKY_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.80, 0.92)
	env.ambient_light_energy = 0.70
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.24
	env.adjustment_contrast = 1.12
	env.adjustment_brightness = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.90, 0.84, 0.74)
	env.fog_depth_begin = 16.0
	env.fog_depth_end = 52.0
	env.fog_depth_curve = 1.05
	env.fog_sky_affect = 0.28
	env.ssao_enabled = DisplayServer.get_name() != "headless"
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.4
	env.ssao_power = 1.6
	world.environment = env
	world.name = "WorldEnvironment"
	add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -42, 0)
	sun.light_energy = 1.28
	sun.light_color = Color(1.0, 0.88, 0.70)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 36.0
	sun.shadow_blur = 2.4
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 0.8
	add_child(sun)
	sun_light = sun

	_create_sky_dome()
	_create_snowfall()
	_create_snow_sparkle()
	_create_menu_camera()


func _create_sky_dome() -> void:
	sky_dome = MeshInstance3D.new()
	sky_dome.name = "SkyDome"
	var sphere := SphereMesh.new()
	sphere.radius = 80.0
	sphere.height = 160.0
	sphere.radial_segments = 24
	sphere.rings = 12
	sky_dome.mesh = sphere
	var shader := load("res://assets/ui/sky_gradient.gdshader") as Shader
	var material := ShaderMaterial.new()
	material.shader = shader
	sky_dome.material_override = material
	sky_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky_dome)


func _create_snowfall() -> void:
	snowfall = CPUParticles3D.new()
	snowfall.name = "Snowfall"
	snowfall.amount = 72 if OS.has_feature("web") else 180
	snowfall.lifetime = 3.6
	snowfall.preprocess = 2.4
	snowfall.local_coords = false
	snowfall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snowfall.emission_box_extents = Vector3(7.0, 2.2, 7.0)
	snowfall.direction = Vector3(0.1, -1.0, 0.0)
	snowfall.spread = 18.0
	snowfall.initial_velocity_min = 0.8
	snowfall.initial_velocity_max = 1.6
	snowfall.gravity = Vector3(0.0, -0.55, 0.0)
	snowfall.scale_amount_min = 0.35
	snowfall.scale_amount_max = 0.55
	var mesh := SphereMesh.new()
	mesh.radius = 0.035
	mesh.height = 0.07
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	mesh.material = material
	snowfall.mesh = mesh
	add_child(snowfall)
	snowfall.emitting = not OS.has_feature("web")
	snowfall.visible = not OS.has_feature("web")
	if OS.has_feature("web"):
		_create_web_snow()


func _create_snow_sparkle() -> void:
	var sparkle := CPUParticles3D.new()
	sparkle.name = "SnowSparkle"
	sparkle.amount = 28 if OS.has_feature("web") else 48
	sparkle.lifetime = 1.6
	sparkle.preprocess = 0.8
	sparkle.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparkle.emission_box_extents = Vector3(8.0, 0.4, 8.0)
	sparkle.direction = Vector3(0.0, 1.0, 0.0)
	sparkle.spread = 40.0
	sparkle.initial_velocity_min = 0.05
	sparkle.initial_velocity_max = 0.2
	sparkle.gravity = Vector3.ZERO
	sparkle.scale_amount_min = 0.2
	sparkle.scale_amount_max = 0.45
	var mesh := SphereMesh.new()
	mesh.radius = 0.02
	mesh.height = 0.04
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material = material
	sparkle.mesh = mesh
	sparkle.position = Vector3(0.0, 0.2, 0.0)
	add_child(sparkle)
	sparkle.emitting = not OS.has_feature("web")
	sparkle.visible = not OS.has_feature("web")


func _create_web_snow() -> void:
	var layer := CanvasLayer.new()
	layer.name = "WebSnow"
	layer.layer = 1
	add_child(layer)
	var flakes := CPUParticles2D.new()
	flakes.name = "WebSnowFlakes"
	flakes.amount = 36
	flakes.lifetime = 4.0
	flakes.preprocess = 2.0
	flakes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flakes.emission_rect_extents = Vector2(460, 8)
	flakes.position = Vector2(422, -8)
	flakes.direction = Vector2(0.15, 1.0)
	flakes.spread = 12.0
	flakes.initial_velocity_min = 18.0
	flakes.initial_velocity_max = 36.0
	flakes.gravity = Vector2(0, 8)
	flakes.scale_amount_min = 1.4
	flakes.scale_amount_max = 2.6
	flakes.color = Color(1, 1, 1, 0.85)
	layer.add_child(flakes)
	flakes.emitting = true


func _create_menu_camera() -> void:
	menu_camera = Camera3D.new()
	menu_camera.name = "MenuCamera"
	menu_camera.fov = 62.0
	menu_camera.position = Vector3(0.0, 5.2, 13.5)
	add_child(menu_camera)
	menu_camera.current = true
	_orbit_menu_camera(0.0)


func _orbit_menu_camera(delta: float) -> void:
	if menu_camera == null or mode_name != "menu":
		return
	menu_orbit_angle += delta * 0.12
	var radius := 11.5
	menu_camera.global_position = Vector3(sin(menu_orbit_angle) * radius, 8.6, cos(menu_orbit_angle) * radius)
	menu_camera.look_at(Vector3(0.0, 0.6, 0.0), Vector3.UP)


func _follow_atmosphere() -> void:
	var follow := Vector3(0.0, 8.0, 0.0)
	if is_instance_valid(player) and player.get("camera") != null:
		var camera: Camera3D = player.get("camera") as Camera3D
		if camera != null:
			follow = camera.global_position
	elif menu_camera != null:
		follow = menu_camera.global_position
	if sky_dome != null:
		sky_dome.global_position = follow
	if snowfall != null:
		var ahead := Vector3(0.0, 1.6, -4.5)
		if is_instance_valid(player) and player.get("camera") != null:
			var camera: Camera3D = player.get("camera") as Camera3D
			if camera != null:
				ahead = -camera.global_basis.z * 5.0 + Vector3.UP * 1.8
		snowfall.global_position = follow + ahead + Vector3(0.0, 1.4, 0.0)


func _create_arena() -> void:
	load_map("yard")


func load_map(map_id: String) -> void:
	var next_id := MapCatalog.sanitize(map_id)
	if arena_root != null and current_map_id == next_id and arena_root.get_child_count() > 0:
		return
	current_map_id = next_id
	if arena_root != null:
		arena_root.free()
	arena_root = Node3D.new()
	arena_root.name = "ArenaRoot"
	add_child(arena_root)
	ArenaBuilder.build(arena_root, current_map_id)
	_apply_map_grade(current_map_id)
	_bake_navigation()
	if match_state != null:
		match_state.map_id = current_map_id


func _apply_map_grade(map_id: String) -> void:
	var world := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world == null or world.environment == null:
		return
	var env := world.environment
	match map_id:
		"village":
			env.fog_light_color = Color(0.78, 0.84, 0.90)
			env.ambient_light_color = Color(0.82, 0.86, 0.92)
			env.adjustment_saturation = 1.16
		"port":
			env.fog_light_color = Color(0.62, 0.74, 0.82)
			env.ambient_light_color = Color(0.70, 0.80, 0.88)
			env.adjustment_saturation = 1.12
		"park":
			env.fog_light_color = Color(0.74, 0.88, 0.96)
			env.ambient_light_color = Color(0.80, 0.90, 0.98)
			env.adjustment_saturation = 1.24
		"base":
			env.fog_light_color = Color(0.70, 0.76, 0.72)
			env.ambient_light_color = Color(0.74, 0.80, 0.76)
			env.adjustment_saturation = 1.10
		_:
			env.fog_light_color = Color(0.70, 0.84, 0.95)
			env.ambient_light_color = Color(0.78, 0.88, 0.98)
			env.adjustment_saturation = 1.22


func _stage_end_lineup() -> void:
	var blue_i := 0
	var red_i := 0
	for node in get_tree().get_nodes_in_group("combatant"):
		if not (node is Node3D) or not node.has_method("get_team_id"):
			continue
		var body := node as Node3D
		if int(node.call("get_team_id")) == MatchRules.TEAM_BLUE:
			body.global_position = Vector3(-2.2 + float(blue_i) * 1.1, 1.0, 2.4)
			body.rotation.y = PI
			blue_i += 1
		else:
			body.global_position = Vector3(-2.2 + float(red_i) * 1.1, 1.0, 0.2)
			body.rotation.y = 0.0
			red_i += 1
	if is_instance_valid(player) and player.get("camera") != null:
		var play_camera: Camera3D = player.get("camera") as Camera3D
		if play_camera != null:
			play_camera.current = false
	var lineup := Camera3D.new()
	lineup.name = "EndLineupCamera"
	lineup.fov = 46.0
	add_child(lineup)
	lineup.fov = 52.0
	lineup.global_position = Vector3(0.0, 2.6, -11.5)
	lineup.look_at(Vector3(0.0, 1.2, 1.4), Vector3.UP)
	lineup.current = true
	var fill := OmniLight3D.new()
	fill.light_energy = 4.2
	fill.light_color = Color(1.0, 0.92, 0.78)
	fill.omni_range = 12.0
	add_child(fill)
	fill.global_position = Vector3(0.0, 3.2, 3.4)
	if hud != null and hud.get("phase3_ui") != null:
		var end_ui: Node = hud.get("phase3_ui")
		var dim := end_ui.get_node_or_null("Dim") as CanvasItem
		if dim != null:
			dim.visible = false


func _play_end_poses(blue_won: bool) -> void:
	for node in get_tree().get_nodes_in_group("combatant"):
		if not (node is Node):
			continue
		var visual := (node as Node).get_node_or_null("CharacterVisual")
		if visual == null:
			continue
		var team := int(node.call("get_team_id")) if node.has_method("get_team_id") else 0
		var won := (team == MatchRules.TEAM_BLUE and blue_won) or (team == MatchRules.TEAM_RED and not blue_won)
		if won and visual.has_method("play_victory"):
			visual.call("play_victory")
		elif visual.has_method("play_defeat"):
			visual.call("play_defeat")


func _bake_navigation() -> void:
	var existing := get_node_or_null("ArenaNavigation")
	if existing != null:
		existing.free()
	var region := NavigationRegion3D.new()
	region.name = "ArenaNavigation"
	var navmesh := NavigationMesh.new()
	navmesh.agent_radius = 0.5
	navmesh.agent_height = 2.0
	navmesh.agent_max_climb = 0.55
	navmesh.cell_size = 0.25
	navmesh.cell_height = 0.25
	navmesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navmesh.geometry_collision_mask = 1
	region.navigation_mesh = navmesh
	add_child(region)
	region.bake_navigation_mesh(false)


func map_spawn(team: int, index: int) -> Vector3:
	return MapCatalog.spawn_at(current_map_id, team, index)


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


func _on_mode_selected(selected: String) -> void:
	if selected == "tdm":
		start_tdm()
	else:
		start_waves()


func _on_restart_requested() -> void:
	if mode_name == "tdm":
		start_tdm()
	else:
		start_waves()


func return_to_menu() -> void:
	online_active = false
	_clear_online_remotes()
	_clear_match()
	mode_name = "menu"
	match_over = false
	if hud:
		hud.visible = true
		hud.show_menu()
	if menu_camera != null:
		menu_camera.current = true


func apply_runtime_settings() -> void:
	if game_settings == null:
		return
	Engine.max_fps = int(game_settings.fps_limit)
	if sun_light != null:
		var quality := String(game_settings.quality)
		sun_light.shadow_enabled = bool(game_settings.shadows) and quality != "low"
		var world := get_node_or_null("WorldEnvironment") as WorldEnvironment
		if world != null and world.environment != null:
			world.environment.ssao_enabled = quality != "low" and DisplayServer.get_name() != "headless"
		if quality == "high":
			sun_light.directional_shadow_max_distance = 28.0
		elif quality == "medium":
			sun_light.directional_shadow_max_distance = 20.0
		else:
			sun_light.directional_shadow_max_distance = 12.0
	if game_audio != null and game_audio.has_method("apply_volumes"):
		game_audio.call(
			"apply_volumes",
			float(game_settings.master_volume),
			float(game_settings.sfx_volume),
			float(game_settings.music_volume)
		)


func start_configured_match(config: Dictionary) -> void:
	if match_state == null:
		return
	match_state.mode_name = String(config.get("mode", "tdm"))
	match_state.map_id = MapCatalog.sanitize(String(config.get("map", "yard")))
	load_map(match_state.map_id)
	match_state.team_size = clampi(int(config.get("team_size", 4)), 1, 5)
	match_state.difficulty = BotDifficulty.normalize(String(config.get("difficulty", BotDifficulty.NORMAL)))
	match_state.kill_limit = clampi(int(config.get("kill_limit", MatchRules.TDM_KILL_LIMIT)), 5, 50)
	match_state.duration = clampf(float(config.get("duration", MatchRules.TDM_DURATION)), 60.0, 600.0)
	match_state.wave_goal = int(config.get("wave_goal", 0))
	if match_state.mode_name == "waves":
		start_waves()
	elif match_state.mode_name == "rounds":
		start_rounds()
	else:
		start_tdm()


var online_remotes: Dictionary = {}
var online_balls: Dictionary = {}
var online_active := false


func start_online_match() -> void:
	online_active = true
	_clear_match()
	mode_name = "tdm"
	var session: Node = hud.call("active_net_session") if hud != null and hud.has_method("active_net_session") else null
	if session != null and String(session.lobby.get("mode", "tdm")) == "rounds":
		mode_name = "rounds"
	var online_map := "yard"
	if session != null:
		online_map = MapCatalog.sanitize(String(session.lobby.get("map", "yard")))
	load_map(online_map)
	match_over = false
	blue_score = 0
	red_score = 0
	player_kills = 0
	tdm_time_left = 300.0
	_spawn_player(map_spawn(MatchRules.TEAM_BLUE, 0), MatchRules.TEAM_BLUE)
	if is_instance_valid(player):
		player.set("online_visual_throw", true)
	hud.visible = true
	hud.hide_menu()
	hud.set_mode("tdm")
	hud.set_player_kills(0)
	_refresh_tdm_hud()
	if hud != null and hud.has_method("set_god_mode"):
		hud.call("set_god_mode", false, false)


func apply_online_snapshot(snapshot: Dictionary) -> void:
	if not online_active:
		return
	var snap_map := MapCatalog.sanitize(String(snapshot.get("map", current_map_id)))
	if snap_map != current_map_id:
		load_map(snap_map)
	blue_score = int(snapshot.get("b", blue_score))
	red_score = int(snapshot.get("r", red_score))
	tdm_time_left = float(snapshot.get("tm", tdm_time_left))
	if String(snapshot.get("mode", "")) != "rounds":
		_refresh_tdm_hud()
	_sync_online_fighters()
	_sync_online_balls(snapshot.get("s", []))
	_note_online_kills(snapshot.get("ev", []))
	if hud != null and hud.phase3_ui != null and String(snapshot.get("mode", "")) == "rounds":
		hud.phase3_ui.show_match(true)
	if bool(snapshot.get("over", false)):
		match_over = true
	if match_state != null:
		match_state.blue_score = blue_score
		match_state.red_score = red_score


func _drive_online_match() -> void:
	if hud == null or not hud.has_method("active_net_session"):
		return
	var session: Node = hud.call("active_net_session")
	if session == null or not is_instance_valid(player):
		return
	var command = player.call("read_local_command")
	var move := Vector2.ZERO
	var running := false
	if command != null:
		move = command.move
		running = bool(command.run)
	var throw_pressed := bool(player.get("pending_online_throw"))
	if throw_pressed:
		player.set("pending_online_throw", false)
	var aim := player.global_position + Vector3(0, 1.2, -8)
	if player.get("camera") != null:
		var camera: Camera3D = player.get("camera") as Camera3D
		if camera != null:
			aim = camera.global_position + (-camera.global_transform.basis.z) * 12.0
	var yaw := player.rotation.y
	session.call("send_input", move, running, yaw, throw_pressed, aim)
	session.predicted = Vector3(player.global_position.x, 0.0, player.global_position.z)
	_sync_online_fighters()


func _sync_online_fighters() -> void:
	if hud == null or not hud.has_method("active_net_session"):
		return
	var session: Node = hud.call("active_net_session")
	if session == null:
		return
	var local_id := int(session.peer_id)
	var seen: Dictionary = {}
	var rows: Array = session.call("interpolated_fighters")
	for fighter in rows:
		var fighter_id := int(fighter.id)
		seen[fighter_id] = true
		if fighter_id == local_id:
			if is_instance_valid(player):
				var predicted: Vector3 = session.predicted
				var server_pos := Vector3(float(fighter.x), player.global_position.y, float(fighter.z))
				if player.global_position.distance_to(server_pos) > 0.45:
					player.global_position = Vector3(predicted.x, player.global_position.y, predicted.z)
			continue
		_ensure_remote(fighter)
	for fighter_id in online_remotes.keys():
		if not seen.has(fighter_id):
			var stale: Node = online_remotes[fighter_id]
			if is_instance_valid(stale):
				stale.queue_free()
			online_remotes.erase(fighter_id)
	_separate_nameplates()


func _sync_online_balls(rows: Array) -> void:
	var keep: Dictionary = {}
	for row in rows:
		if not (row is Array) or row.size() < 4:
			continue
		var ball_id := int(row[0])
		keep[ball_id] = true
		var ball: MeshInstance3D = online_balls.get(ball_id)
		if ball == null or not is_instance_valid(ball):
			ball = MeshInstance3D.new()
			var mesh := SphereMesh.new()
			mesh.radius = 0.16
			mesh.height = 0.32
			ball.mesh = mesh
			add_child(ball)
			online_balls[ball_id] = ball
		ball.global_position = Vector3(float(row[1]) / 100.0, float(row[2]) / 100.0, float(row[3]) / 100.0)
	for ball_id in online_balls.keys():
		if not keep.has(ball_id):
			var stale: Node = online_balls[ball_id]
			if is_instance_valid(stale):
				stale.queue_free()
			online_balls.erase(ball_id)


func _ensure_remote(fighter: Dictionary) -> void:
	var fighter_id := int(fighter.id)
	var remote: Node3D = online_remotes.get(fighter_id)
	if remote == null or not is_instance_valid(remote):
		remote = Node3D.new()
		remote.name = "Remote_%d" % fighter_id
		add_child(remote)
		var visual_script := load("res://scripts/character_visual.gd") as Script
		var visual: Node = visual_script.new()
		var blue := int(fighter.team) == MatchRules.TEAM_BLUE
		visual.call("configure", Color(0.06, 0.34, 0.78) if blue else Color(0.78, 0.12, 0.16), Color(0.055, 0.09, 0.17), "bot")
		visual.name = "Visual"
		remote.add_child(visual)
		online_remotes[fighter_id] = remote
	var next_pos := Vector3(float(fighter.x), 0.0, float(fighter.z))
	var previous_pos: Vector3 = remote.get_meta("prev_pos", next_pos)
	var remote_speed := previous_pos.distance_to(next_pos) / 0.05
	remote.set_meta("prev_pos", next_pos)
	remote.global_position = next_pos
	remote.rotation.y = lerp_angle(remote.rotation.y, float(fighter.yaw), 0.45)
	remote.set_meta("remote_speed", remote_speed)
	_update_nameplate(remote, fighter)
	var remote_visual := remote.get_node_or_null("Visual")
	if remote_visual == null:
		remote_visual = remote.get_child(0)
	if remote_visual != null and remote_visual.has_method("apply_team_look"):
		remote_visual.call("apply_team_look", int(fighter.get("team", MatchRules.TEAM_BLUE)))
	var anim := int(fighter.anim)
	if remote_visual != null and remote_visual.has_method("set_player_locomotion"):
		var measured_speed := float(remote.get_meta("remote_speed", 0.0))
		var clip := "Idle"
		if measured_speed > 4.6 or anim == 1:
			clip = "Run"
		elif measured_speed > 0.2:
			clip = "Walking"
		remote_visual.call("set_player_locomotion", clip, clampf(measured_speed / 8.0, 0.0, 1.0), 0.05, measured_speed)
	var previous_anim := int(remote.get_meta("anim", -1))
	remote.set_meta("anim", anim)
	if anim == 2 and previous_anim != 2 and remote_visual != null and remote_visual.has_method("play_throw"):
		remote_visual.call("play_throw")
	elif (anim == 3 or anim == 4 or not bool(fighter.alive)) and previous_anim != anim and remote_visual != null and remote_visual.has_method("play_ko"):
		remote_visual.call("play_ko")


func _update_nameplate(remote: Node3D, fighter: Dictionary) -> void:
	for child in remote.get_children():
		if child is Label3D and child.name != "Nick":
			child.queue_free()
	var tag: Label3D = remote.get_node_or_null("Nick")
	if tag == null:
		tag = Label3D.new()
		tag.name = "Nick"
		tag.top_level = true
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.double_sided = false
		tag.font_size = 42
		tag.outline_size = 12
		tag.outline_modulate = Color(0.04, 0.07, 0.12, 0.96)
		tag.no_depth_test = true
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var face := load("res://assets/fonts/Nunito-ExtraBold.ttf") as Font
		if face != null:
			tag.font = face
		remote.add_child(tag)
	tag.text = String(fighter.get("nick", ""))
	var blue := int(fighter.get("team", MatchRules.TEAM_BLUE)) == MatchRules.TEAM_BLUE
	tag.modulate = Color(0.62, 0.86, 1.0) if blue else Color(1.0, 0.62, 0.56)
	var camera := get_viewport().get_camera_3d()
	var anchor := remote.global_position + Vector3(0.0, 3.05, 0.0)
	tag.global_position = anchor
	if camera == null:
		tag.visible = true
		return
	var dist := camera.global_position.distance_to(anchor)
	var view_for_size := get_viewport().get_visible_rect().size
	var target_px := clampf(28.0 - dist * 0.28, 18.0, 26.0)
	var half_fov := tan(deg_to_rad(camera.fov) * 0.5)
	tag.pixel_size = target_px * dist * half_fov / (float(tag.font_size) * maxf(view_for_size.y, 1.0) * 0.5)
	var hidden := dist > 26.0 or not bool(fighter.get("alive", true)) or camera.is_position_behind(anchor)
	var view := get_viewport().get_visible_rect().size
	var screen := camera.unproject_position(anchor)
	if screen.x < -24.0 or screen.x > view.x + 24.0 or screen.y < -12.0 or screen.y > view.y + 12.0:
		hidden = true
	if not hidden:
		var space := get_world_3d().direct_space_state
		var chest := remote.global_position + Vector3(0.0, 1.45, 0.0)
		var query := PhysicsRayQueryParameters3D.create(camera.global_position, chest)
		if is_instance_valid(player):
			query.exclude = [player.get_rid()]
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			var hit_dist := camera.global_position.distance_to(hit.position)
			var chest_dist := camera.global_position.distance_to(chest)
			hidden = hit_dist + 0.35 < chest_dist
	if not hidden:
		_keep_nameplate_on_screen(tag, camera, screen, view, dist)
	tag.visible = not hidden


func _keep_nameplate_on_screen(tag: Label3D, camera: Camera3D, screen: Vector2, view: Vector2, dist: float) -> void:
	var margin_x := 150.0
	var margin_top := 118.0
	var clamped := Vector2(
		clampf(screen.x, margin_x, view.x - margin_x),
		clampf(screen.y, margin_top, view.y - 36.0)
	)
	var delta := clamped - screen
	if delta.length() < 0.5:
		return
	var world_per_px := (2.0 * dist * tan(deg_to_rad(camera.fov) * 0.5)) / maxf(view.y, 1.0)
	tag.global_position += camera.global_transform.basis.x * delta.x * world_per_px
	tag.global_position -= camera.global_transform.basis.y * delta.y * world_per_px


func _separate_nameplates() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var tags: Array[Label3D] = []
	for fighter_id in online_remotes.keys():
		var remote: Node = online_remotes[fighter_id]
		if not is_instance_valid(remote):
			continue
		var tag := remote.get_node_or_null("Nick") as Label3D
		if tag != null and tag.visible:
			tags.append(tag)
	tags.sort_custom(func(a: Label3D, b: Label3D) -> bool:
		return camera.global_position.distance_to(a.global_position) < camera.global_position.distance_to(b.global_position)
	)
	var view := get_viewport().get_visible_rect().size
	for _pass in 3:
		for i in tags.size():
			var nearer := camera.unproject_position(tags[i].global_position)
			for j in range(i + 1, tags.size()):
				var farther := camera.unproject_position(tags[j].global_position)
				if absf(nearer.x - farther.x) < 150.0 and absf(nearer.y - farther.y) < 40.0:
					var dist := camera.global_position.distance_to(tags[j].global_position)
					var world_per_px := (2.0 * dist * tan(deg_to_rad(camera.fov) * 0.5)) / maxf(view.y, 1.0)
					tags[j].global_position += camera.global_transform.basis.y * (42.0 * world_per_px)
					var placed := camera.unproject_position(tags[j].global_position)
					if placed.y > view.y - 48.0:
						tags[j].global_position -= camera.global_transform.basis.y * (42.0 * world_per_px)
						tags[i].global_position -= camera.global_transform.basis.y * (42.0 * world_per_px)


func _note_online_kills(events: Array) -> void:
	if hud == null or not hud.has_method("show_kill_feed"):
		return
	var session: Node = hud.call("active_net_session") if hud.has_method("active_net_session") else null
	for event in events:
		if String(event.get("e", "")) != "hit":
			continue
		var killer := _online_nick(session, int(event.get("killer", 0)))
		var victim := _online_nick(session, int(event.get("victim", 0)))
		hud.call("show_kill_feed", "%s > %s" % [killer, victim])


func _online_nick(session: Node, fighter_id: int) -> String:
	if session != null and session.fighters.has(fighter_id):
		return String(session.fighters[fighter_id].get("nick", "Боец"))
	return "Боец"


func _clear_online_remotes() -> void:
	for fighter_id in online_remotes.keys():
		var remote: Node = online_remotes[fighter_id]
		if is_instance_valid(remote):
			remote.queue_free()
	online_remotes.clear()
	for ball_id in online_balls.keys():
		var ball: Node = online_balls[ball_id]
		if is_instance_valid(ball):
			ball.queue_free()
	online_balls.clear()


func start_waves() -> void:
	_clear_match()
	mode_name = "waves"
	if match_state != null:
		match_state.reset_for("waves")
	match_over = false
	score = 0
	current_wave = 1
	if match_state != null:
		load_map(String(match_state.map_id))
	_spawn_player(MapCatalog.wave_player(current_map_id), MatchRules.TEAM_BLUE)
	hud.visible = true
	hud.hide_menu()
	hud.set_mode("waves")
	hud.set_score(score)
	_start_wave()


var round_phase := "buy"
var round_time := 10.0
var blue_rounds := 0
var red_rounds := 0
var wins_needed := 7
var offline_money := 800
var offline_owned := {}
var spectate_index := 0
var loss_blue := 0
var loss_red := 0
var shot_lock := false
var last_round_banner := ""


func start_rounds() -> void:
	_clear_match()
	mode_name = "rounds"
	match_over = false
	blue_score = 0
	red_score = 0
	blue_rounds = 0
	red_rounds = 0
	wins_needed = 7
	if match_state != null:
		wins_needed = int(match_state.get("wins_needed")) if match_state.get("wins_needed") != null else 7
	offline_money = 800
	offline_owned = {}
	loss_blue = 0
	loss_red = 0
	if match_state != null:
		load_map(String(match_state.map_id))
	_spawn_player(map_spawn(MatchRules.TEAM_BLUE, 0), MatchRules.TEAM_BLUE)
	var allies := 1
	var enemies := 2
	if match_state != null:
		allies = maxi(0, int(match_state.team_size) - 1)
		enemies = int(match_state.team_size)
	for i in range(allies):
		_spawn_tdm_bot(MatchRules.TEAM_BLUE, i, map_spawn(MatchRules.TEAM_BLUE, i + 1), BOT_TYPES[i % BOT_TYPES.size()])
	for i in range(enemies):
		_spawn_tdm_bot(MatchRules.TEAM_RED, i, map_spawn(MatchRules.TEAM_RED, i), BOT_TYPES[i % BOT_TYPES.size()])
	hud.visible = true
	hud.hide_menu()
	hud.set_mode("rounds")
	_begin_offline_round()
	if hud.phase3_ui != null:
		hud.phase3_ui.show_match(true)
		hud.phase3_ui.open_buy()


func _begin_offline_round() -> void:
	round_phase = "buy"
	round_time = 10.0
	offline_owned = {}
	_set_round_freeze(true)
	_revive_round_fighters()
	_bot_buys()
	_refresh_round_hud("")


func _tick_rounds(delta: float) -> void:
	if match_over:
		return
	round_time = maxf(0.0, round_time - delta)
	if round_phase == "buy" and round_time <= 0.0:
		round_phase = "live"
		round_time = 105.0
		_set_round_freeze(false)
		if hud.phase3_ui != null:
			hud.phase3_ui.buy_panel.visible = false
	elif round_phase == "live":
		var result := _offline_round_result()
		if not result.is_empty():
			_finish_offline_round(result)
	elif round_phase == "end" and round_time <= 0.0:
		if blue_rounds >= wins_needed or red_rounds >= wins_needed:
			_finish_rounds_match()
		else:
			_begin_offline_round()
	if not shot_lock:
		_refresh_round_hud(_round_banner_text())
		_update_spectate()


func _offline_round_result() -> String:
	var blue_alive := _alive_team(MatchRules.TEAM_BLUE)
	var red_alive := _alive_team(MatchRules.TEAM_RED)
	if blue_alive <= 0 and red_alive <= 0:
		return "draw"
	if blue_alive <= 0:
		return "red"
	if red_alive <= 0:
		return "blue"
	if round_time > 0.0:
		return ""
	if blue_alive > red_alive:
		return "blue"
	if red_alive > blue_alive:
		return "red"
	return "draw"


func _alive_team(team: int) -> int:
	var count := 0
	if is_instance_valid(player) and int(player.team_id) == team and not player.knocked_out:
		count += 1
	for node in get_tree().get_nodes_in_group("tdm_bots"):
		if int(node.team_id) == team and not bool(node.knocked_out):
			count += 1
	return count


func _finish_offline_round(result: String) -> void:
	var timed_out := round_time <= 0.0
	round_phase = "end"
	round_time = 5.0
	_set_round_freeze(true)
	if result == "blue":
		blue_rounds += 1
		loss_blue = 0
		loss_red += 1
		offline_money = mini(16000, offline_money + 3250)
	elif result == "red":
		red_rounds += 1
		loss_red = 0
		loss_blue += 1
		offline_money = mini(16000, offline_money + 1400 + mini(loss_blue - 1, 4) * 500)
	else:
		offline_money = mini(16000, offline_money + 1400)
	blue_score = blue_rounds
	red_score = red_rounds
	var reason := "время вышло" if timed_out else "все противники выбиты"
	var earned := 3250
	var banner := "Ничья"
	if result == "blue":
		banner = "Синие выиграли раунд: %s. +%d" % [reason, earned]
	elif result == "red":
		earned = 1400 + mini(maxi(loss_blue - 1, 0), 4) * 500
		banner = "Красные выиграли раунд: %s. +%d" % [reason, earned]
	last_round_banner = banner
	_refresh_round_hud(banner)


func _finish_rounds_match() -> void:
	match_over = true
	var title := "НИЧЬЯ"
	if blue_rounds > red_rounds:
		title = "ПОБЕДА СИНИХ"
	elif red_rounds > blue_rounds:
		title = "ПОБЕДА КРАСНЫХ"
	if hud.phase3_ui != null:
		hud.phase3_ui.show_end(title, "Счёт %d:%d\nMVP: %s" % [blue_rounds, red_rounds, _offline_mvp_nick()])
		hud.phase3_ui.score_panel.visible = true
		hud.phase3_ui.score_panel.position = Vector2(16, 84)
		hud.phase3_ui.score_panel.size = Vector2(812, 246)
		hud.phase3_ui.refresh_score(_offline_score_rows(), 1, 0, false)
		hud.phase3_ui.move_child(hud.phase3_ui.score_panel, -1)
		if hud.has_method("set_match_hud_visible"):
			hud.set_match_hud_visible(false)
	_play_end_poses(blue_rounds >= red_rounds)


func _update_spectate() -> void:
	if hud == null or hud.phase3_ui == null or not is_instance_valid(player):
		return
	if not player.knocked_out:
		hud.phase3_ui.show_spectate(false, "")
		return
	var mates: Array = []
	for node in get_tree().get_nodes_in_group("tdm_bots"):
		if int(node.team_id) == int(player.team_id) and not bool(node.knocked_out):
			mates.append(node)
	if mates.is_empty():
		hud.phase3_ui.show_spectate(true, "нет живых")
		return
	spectate_index = posmod(spectate_index, mates.size())
	var mate: Node3D = mates[spectate_index]
	hud.phase3_ui.show_spectate(true, String(mate.name))
	var camera: Camera3D = player.get("camera") as Camera3D
	if camera != null:
		camera.global_position = mate.global_position + Vector3(0.9, 1.6, 2.4)
		camera.look_at(mate.global_position + Vector3(0, 1.2, 0))


func _round_banner_text() -> String:
	if round_phase == "end":
		return last_round_banner
	return ""


func _offline_mvp_nick() -> String:
	var best_nick := "Вы"
	var best_kills := player_kills
	for node in get_tree().get_nodes_in_group("tdm_bots"):
		var kills := int(node.get("kills")) if node.get("kills") != null else 0
		if kills > best_kills:
			best_kills = kills
			best_nick = String(node.name)
	return best_nick


func _offline_score_rows() -> Array:
	var rows: Array = [{
		"id": 1, "team": int(player.team_id) if is_instance_valid(player) else 0, "nick": "Вы",
		"kills": player_kills, "deaths": 0, "assists": 0, "money": offline_money, "ping": 0,
		"mvp": 0, "alive": is_instance_valid(player) and not player.knocked_out, "round_wins": blue_rounds,
	}]
	var next_id := 2
	for node in get_tree().get_nodes_in_group("tdm_bots"):
		var team := int(node.team_id)
		rows.append({
			"id": next_id, "team": team, "nick": String(node.name),
			"kills": int(node.get("kills")) if node.get("kills") != null else 0,
			"deaths": 0, "assists": 0, "money": 0, "ping": 0, "mvp": 0,
			"alive": not bool(node.knocked_out), "bot": true,
			"round_wins": blue_rounds if team == 0 else red_rounds,
		})
		next_id += 1
	return rows


func _refresh_round_hud(banner: String) -> void:
	if hud == null:
		return
	var phase_text := "ЗАКУПКА"
	if round_phase == "live":
		phase_text = "РАУНД %d" % (blue_rounds + red_rounds + 1)
	elif round_phase == "end":
		phase_text = "КОНЕЦ РАУНДА"
	if hud.has_method("set_round_hud"):
		hud.set_round_hud(blue_rounds, red_rounds, MatchRules.format_timer(round_time), phase_text, _alive_team(MatchRules.TEAM_BLUE), _alive_team(MatchRules.TEAM_RED), round_phase == "buy")
	if hud.phase3_ui != null:
		hud.phase3_ui.set_phase("", offline_money, banner)
		hud.phase3_ui.refresh_buy(offline_money, round_phase, offline_owned, round_time)


func _set_round_freeze(frozen: bool) -> void:
	if is_instance_valid(player):
		player.rounds_mode = true
		player.buy_frozen = frozen
	for node in get_tree().get_nodes_in_group("tdm_bots"):
		node.rounds_mode = true
		node.buy_frozen = frozen
		node.respawns = false


func _revive_round_fighters() -> void:
	if is_instance_valid(player) and player.has_method("_respawn"):
		player.knocked_out = false
		player.call("_respawn")
		player.rounds_mode = true
		player.armor_hits = 0
		player.gear_speed = 1.0
		player.gear_cooldown = 1.0
		player.invulnerable = false
		player.invuln_timer = 0.0
		if player.visual != null and player.visual.has_method("set_invulnerable_blink"):
			player.visual.call("set_invulnerable_blink", false)
	for node in get_tree().get_nodes_in_group("tdm_bots"):
		if node.has_method("_respawn"):
			node.knocked_out = false
			node.call("_respawn")
		node.rounds_mode = true
		node.armor_hits = 0
		node.invulnerable = false
		node.invuln_timer = 0.0
		var bot_visual = node.get("visual")
		if bot_visual != null and bot_visual.has_method("set_invulnerable_blink"):
			bot_visual.call("set_invulnerable_blink", false)


func _bot_buys() -> void:
	var difficulty := BotDifficulty.NORMAL
	if match_state != null:
		difficulty = BotDifficulty.normalize(String(match_state.difficulty))
	for node in get_tree().get_nodes_in_group("combatant"):
		if node == player or not (node is Node):
			continue
		if not node.has_method("get_team_id"):
			continue
		var money := 800
		if node.get("bot_money") != null:
			money = int(node.get("bot_money"))
		var owned := {}
		var plan := Phase3Rules.bot_buy_plan(money, difficulty, owned)
		for item_id in plan:
			var spec := Phase3Balance.item(String(item_id))
			if spec.is_empty() or money < int(spec.price):
				continue
			money -= int(spec.price)
			if String(item_id) == "vest":
				node.set("armor_hits", 1)
			elif String(item_id) == "boots":
				node.set("gear_speed", 1.1)
		node.set("bot_money", money)


func buy_offline(item_id: String) -> void:
	var spec := {"vest": 650, "quick": 1000, "ice": 400, "big": 800, "wall": 500, "boots": 700}
	if round_phase != "buy" or not spec.has(item_id) or int(offline_owned.get(item_id, 0)) > 0:
		return
	if offline_money < int(spec[item_id]):
		return
	offline_money -= int(spec[item_id])
	offline_owned[item_id] = 1
	if not is_instance_valid(player):
		return
	if item_id == "vest":
		player.armor_hits = 1
	elif item_id == "boots":
		player.gear_speed = 1.1
	elif item_id == "quick":
		player.gear_cooldown = 0.7


func _demo_score_rows() -> Array:
	return [
		{"id": 1, "team": 0, "nick": "Вы", "kills": 8, "deaths": 3, "assists": 2, "money": 4200, "ping": 40, "mvp": 2, "alive": true, "round_wins": 4},
		{"id": 3, "team": 0, "nick": "Маша", "kills": 6, "deaths": 4, "assists": 3, "money": 3100, "ping": 48, "mvp": 1, "alive": true, "round_wins": 4},
		{"id": 4, "team": 0, "nick": "Олег", "kills": 4, "deaths": 5, "assists": 1, "money": 1800, "ping": 62, "mvp": 0, "alive": false, "round_wins": 4},
		{"id": 5, "team": 0, "nick": "Бот 5", "kills": 3, "deaths": 4, "assists": 0, "money": 1500, "ping": 0, "mvp": 0, "alive": true, "bot": true, "round_wins": 4},
		{"id": 6, "team": 0, "nick": "Бот 6", "kills": 2, "deaths": 6, "assists": 1, "money": 900, "ping": 0, "mvp": 0, "alive": false, "bot": true, "round_wins": 4},
		{"id": 2, "team": 1, "nick": "Ира", "kills": 7, "deaths": 4, "assists": 2, "money": 2800, "ping": 55, "mvp": 1, "alive": true, "round_wins": 3},
		{"id": 7, "team": 1, "nick": "Кира", "kills": 5, "deaths": 5, "assists": 1, "money": 2100, "ping": 70, "mvp": 0, "alive": false, "round_wins": 3},
		{"id": 8, "team": 1, "nick": "Бот 8", "kills": 4, "deaths": 4, "assists": 0, "money": 1600, "ping": 0, "mvp": 0, "alive": true, "bot": true, "round_wins": 3},
		{"id": 9, "team": 1, "nick": "Бот 9", "kills": 2, "deaths": 5, "assists": 1, "money": 1100, "ping": 0, "mvp": 0, "alive": true, "bot": true, "round_wins": 3},
		{"id": 10, "team": 1, "nick": "Бот 10", "kills": 1, "deaths": 6, "assists": 0, "money": 800, "ping": 0, "mvp": 0, "alive": false, "bot": true, "round_wins": 3},
	]


func _stage_phase3_shot(shot: String) -> void:
	if hud == null or hud.phase3_ui == null:
		return
	var ui: Control = hud.phase3_ui
	shot_lock = true
	ui.show_match(true)
	ui.hide_overlays()
	ui.chat_log.visible = true
	match shot:
		"buy_menu", "round_start":
			round_phase = "buy"
			blue_rounds = 4
			red_rounds = 3
			round_time = 8.0
			offline_money = 900
			offline_owned = {"vest": 1, "ice": 3}
			if shot == "buy_menu":
				ui.open_buy()
			ui.set_phase("", offline_money, "")
			_refresh_round_hud("")
			ui.refresh_buy(offline_money, "buy", offline_owned, round_time)
		"round_end":
			round_phase = "end"
			blue_rounds = 4
			red_rounds = 3
			round_time = 5.0
			last_round_banner = "Синие выиграли раунд: все противники выбиты. +3250"
			_refresh_round_hud(last_round_banner)
		"scoreboard":
			ui.score_panel.visible = true
			ui.chat_log.visible = false
			blue_rounds = 4
			red_rounds = 3
			round_phase = "live"
			round_time = 72.0
			_refresh_round_hud("")
			ui.refresh_score(_demo_score_rows(), 1, 0, true)
		"chat":
			ui.chat_panel.visible = true
			ui.chat_log.visible = false
			blue_rounds = 4
			red_rounds = 3
			round_phase = "live"
			round_time = 72.0
			_refresh_round_hud("")
			ui.push_chat("Маша", "Привет!", "all")
			ui.push_chat("Вы", "Вперёд!", "team")
		"spectate":
			if is_instance_valid(player):
				player.knocked_out = true
			blue_rounds = 4
			red_rounds = 3
			round_phase = "live"
			round_time = 72.0
			_refresh_round_hud("")
			ui.show_spectate(true, "Маша")
		"map_vote":
			blue_rounds = 4
			red_rounds = 3
			round_phase = "live"
			round_time = 72.0
			_refresh_round_hud("")
			ui.vote_counts = {"yard": 2, "village": 1, "port": 1, "park": 0, "base": 1}
			ui.own_vote = "yard"
			ui.show_vote(MapCatalog.vote_cards("yard"), 11)
			if hud.has_method("set_match_hud_visible"):
				hud.set_match_hud_visible(false)
		"match_end":
			blue_rounds = 7
			red_rounds = 4
			ui.show_end("ПОБЕДА СИНИХ", "Счёт 7:4    MVP: Маша")
			ui.score_panel.visible = true
			var end_rows := _demo_score_rows()
			for row in end_rows:
				row.round_wins = 7 if int(row.team) == 0 else 4
			ui.refresh_score(end_rows, 1, 0, false)
			ui.move_child(ui.score_panel, -1)
			ui.score_panel.z_index = 4
			ui.score_panel.visible = false
			if hud.has_method("set_match_hud_visible"):
				hud.set_match_hud_visible(false)
			_play_end_poses(true)
			_stage_end_lineup()
		"kick_confirm":
			ui.score_panel.visible = true
			ui.chat_log.visible = false
			blue_rounds = 4
			red_rounds = 3
			round_phase = "live"
			round_time = 72.0
			_refresh_round_hud("")
			ui.refresh_score(_demo_score_rows(), 1, 0, true)
			ui.ask_kick(2, "Ира")


func start_tdm() -> void:
	_clear_match()
	mode_name = "tdm"
	match_over = false
	blue_score = 0
	red_score = 0
	player_kills = 0
	if match_state != null:
		if match_state.mode_name != "tdm":
			match_state.team_size = 4
			match_state.difficulty = BotDifficulty.NORMAL
			match_state.kill_limit = MatchRules.TDM_KILL_LIMIT
			match_state.duration = MatchRules.TDM_DURATION
		match_state.reset_for("tdm")
		tdm_time_left = float(match_state.duration)
	else:
		tdm_time_left = MatchRules.TDM_DURATION
	kill_streak = 0
	if match_state != null:
		load_map(String(match_state.map_id))
	_spawn_player(map_spawn(MatchRules.TEAM_BLUE, 0), MatchRules.TEAM_BLUE)
	var allies := 3
	var enemies := 4
	if match_state != null and match_state.mode_name == "tdm" and int(match_state.team_size) != 4:
		allies = maxi(0, int(match_state.team_size) - 1)
		enemies = int(match_state.team_size)
	for i in range(allies):
		_spawn_tdm_bot(MatchRules.TEAM_BLUE, i, map_spawn(MatchRules.TEAM_BLUE, i + 1), BOT_TYPES[i % BOT_TYPES.size()])
	for i in range(enemies):
		_spawn_tdm_bot(MatchRules.TEAM_RED, i, map_spawn(MatchRules.TEAM_RED, i), BOT_TYPES[i % BOT_TYPES.size()])
	hud.visible = true
	hud.hide_menu()
	hud.set_mode("tdm")
	hud.set_player_kills(0)
	_refresh_tdm_hud()


func _spawn_player(spawn_at: Vector3, team: int) -> void:
	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)
	player.position = spawn_at
	player.set("team_id", team)
	if player.has_method("set_spawn_position"):
		player.call("set_spawn_position", spawn_at)
	var visual = player.get("visual")
	if visual != null and visual.has_method("apply_team_look"):
		visual.call("apply_team_look", team)
	if menu_camera != null:
		menu_camera.current = false
	var player_camera: Camera3D = player.get("camera") as Camera3D
	if player_camera != null:
		player_camera.current = true
	hud.throw_requested.connect(player.throw_snowball)
	hud.quick_run_toggled.connect(Callable(player, "set_quick_run_enabled"))


func _clear_match() -> void:
	for node in get_tree().get_nodes_in_group("combatant"):
		if is_instance_valid(node):
			node.free()
	player = null
	for child in get_children():
		if child.get_script() == SnowballScript:
			child.queue_free()
	if hud:
		if hud.throw_requested.get_connections().size() > 0:
			for connection in hud.throw_requested.get_connections():
				hud.throw_requested.disconnect(connection.callable)
		if hud.quick_run_toggled.get_connections().size() > 0:
			for connection in hud.quick_run_toggled.get_connections():
				hud.quick_run_toggled.disconnect(connection.callable)


func _start_wave() -> void:
	var wave_count := BOT_SPAWN_POSITIONS.size()
	if match_state != null and match_state.mode_name == "waves" and int(match_state.team_size) != 4:
		wave_count = clampi(int(match_state.team_size), 1, 5)
	bots_remaining = wave_count
	wave_transitioning = false
	get_tree().call_group("hud", "set_wave", current_wave)
	get_tree().call_group("hud", "set_status", "Волна %d: уничтожь всех ботов" % current_wave)
	for i in range(wave_count):
		_spawn_wave_bot(i)


func _spawn_wave_bot(slot_index: int) -> void:
	var bot = BotScript.new()
	bot.name = "Bot_%d_Wave_%d" % [slot_index, current_wave]
	bot.bot_color = BOT_COLORS[slot_index % BOT_COLORS.size()]
	bot.bot_type = BOT_TYPES[slot_index % BOT_TYPES.size()]
	bot.team_id = MatchRules.TEAM_RED
	bot.respawns = false
	bot.move_speed = minf(3.4 + (current_wave - 1) * 0.08, 4.4)
	bot.throw_interval = maxf(1.05 - (current_wave - 1) * 0.04, 0.7)
	add_child(bot)
	var wave_spawns: Array = MapCatalog.wave_bots(current_map_id)
	var spawn_at: Vector3 = wave_spawns[slot_index % wave_spawns.size()]
	if slot_index >= wave_spawns.size():
		spawn_at += Vector3(float(slot_index - 2) * 1.6, 0.0, -1.4)
	bot.global_position = spawn_at
	bot.set_spawn_position(spawn_at)
	bot.target = player
	bot.defeated.connect(_on_bot_defeated)


func _spawn_tdm_bot(team: int, slot_index: int, spawn_at: Vector3, archetype: String) -> void:
	var bot = BotScript.new()
	bot.name = "TdmBot_%d_%d" % [team, slot_index]
	bot.team_id = team
	bot.respawns = true
	bot.bot_type = archetype
	bot.bot_color = Color(0.12, 0.38, 0.86) if team == MatchRules.TEAM_BLUE else Color(0.82, 0.16, 0.18)
	bot.move_speed = 3.8
	bot.throw_interval = 0.8
	add_child(bot)
	bot.global_position = spawn_at
	bot.set_spawn_position(spawn_at)
	bot.target = player
	bot.add_to_group("tdm_bots")
	if mode_name == "rounds":
		bot.rounds_mode = true
		bot.respawns = false


func _on_bot_defeated() -> void:
	if mode_name != "waves":
		return
	score += KILL_SCORE
	bots_remaining -= 1
	get_tree().call_group("hud", "set_score", score)
	if bots_remaining <= 0 and not wave_transitioning:
		_advance_wave()


func register_knockout(victim: Node, killer: Node) -> void:
	if match_over or victim == null:
		return
	var killer_team := -1
	if killer != null and killer.has_method("get_team_id"):
		killer_team = int(killer.call("get_team_id"))
	var victim_team := int(victim.call("get_team_id")) if victim.has_method("get_team_id") else -1
	CombatFx.spawn_ko_label(self, (victim as Node3D).global_position if victim is Node3D else Vector3.ZERO)
	var victim_visual := victim.get_node_or_null("CharacterVisual") if victim is Node else null
	if victim_visual != null and victim_visual.has_method("flash_hit"):
		victim_visual.call("flash_hit")
	if match_state != null:
		match_state.record_knockout(killer_team, victim_team, killer == player)
		blue_score = int(match_state.blue_score)
		red_score = int(match_state.red_score)
		player_kills = int(match_state.player_kills)
	if mode_name == "rounds":
		if killer == player:
			offline_money = mini(16000, offline_money + 300)
			player_kills += 1
		if victim == player and hud != null and hud.phase3_ui != null:
			hud.phase3_ui.show_spectate(true, "союзник")
		var round_result := _offline_round_result()
		if round_phase == "live" and not round_result.is_empty():
			_finish_offline_round(round_result)
		return
	if mode_name == "tdm":
		if killer == player and victim_team == MatchRules.TEAM_RED:
			_note_player_kill()
		_refresh_tdm_hud()
		var limit := MatchRules.TDM_KILL_LIMIT
		if match_state != null:
			limit = int(match_state.kill_limit)
		var result := MatchRules.tdm_result(blue_score, red_score, tdm_time_left, limit)
		if not result.is_empty():
			_finish_tdm(result)
	elif mode_name == "waves" and killer == player and victim != player:
		_note_player_kill()


func _note_player_kill() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	kill_streak = MatchRules.next_streak(kill_streak, now - last_kill_time)
	last_kill_time = now
	if hud:
		hud.show_hit_banner(MatchRules.kill_banner(kill_streak))
		if kill_streak >= 2 and game_audio != null and game_audio.has_method("play_stinger"):
			game_audio.call("play_stinger")
		if mode_name == "tdm":
			hud.set_player_kills(player_kills)


func _refresh_tdm_hud() -> void:
	if hud:
		hud.set_tdm_scoreboard(MatchRules.tdm_scoreboard(blue_score, red_score, tdm_time_left))
		hud.set_player_kills(player_kills)


func _finish_tdm(result: String) -> void:
	if match_over:
		return
	match_over = true
	var title := "НИЧЬЯ"
	if result == "blue":
		title = "ПОБЕДА СИНИХ"
	elif result == "red":
		title = "ПОБЕДА КРАСНЫХ"
	if hud:
		hud.show_end_screen(title, "Ваши нокауты: %d" % player_kills)
	_play_end_poses(result != "red")


func debug_end_timer() -> void:
	tdm_time_left = 0.0


func _advance_wave() -> void:
	wave_transitioning = true
	get_tree().call_group("hud", "set_status", "Волна пройдена! Следующая через 3...")
	await get_tree().create_timer(WAVE_BREAK).timeout
	if not is_inside_tree() or mode_name != "waves" or not is_instance_valid(player):
		return
	current_wave += 1
	_start_wave()


func _apply_shot_director() -> void:
	var shot := _read_shot_param()
	if shot.is_empty():
		return
	call_deferred("_run_shot", shot)


func _apply_god_query() -> void:
	if hud == null or not hud.has_method("set_god_mode"):
		return
	var god_value := ""
	if OS.has_feature("web"):
		god_value = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('god')", true))
	else:
		for arg in OS.get_cmdline_user_args():
			if String(arg).begins_with("god="):
				god_value = String(arg).substr(4)
	if god_value == "1":
		hud.call("set_god_mode", true, false)


func _read_shot_param() -> String:
	if OS.has_feature("web"):
		var search := str(JavaScriptBridge.eval("window.location.search", true))
		var marker := "shot="
		var index := search.find(marker)
		if index >= 0:
			return search.substr(index + marker.length()).split("&")[0]
	for arg in OS.get_cmdline_user_args():
		if String(arg).begins_with("shot="):
			return String(arg).substr(5)
	return ""


func _run_shot(shot: String) -> void:
	match shot:
		"menu":
			return_to_menu()
		"settings":
			return_to_menu()
			if hud != null and hud.has_method("show_settings_screen"):
				hud.call("show_settings_screen")
		"hud_editor":
			return_to_menu()
			if hud != null and hud.has_method("show_hud_editor"):
				hud.call("show_hud_editor")
		"online_menu", "room_list", "lobby", "join_code", "match_online", "create_room":
			return_to_menu()
			if hud != null and hud.has_method("show_online_screen"):
				hud.call("show_online_screen")
			await get_tree().create_timer(1.0).timeout
			var session: Node = hud.get("net_session") if hud != null else null
			if session == null:
				return
			if shot == "room_list":
				session.send({"t": "list"})
			elif shot == "join_code":
				if hud.has_method("show_code_panel"):
					hud.call("show_code_panel")
			elif shot == "create_room":
				if hud.has_method("show_create_room"):
					hud.call("show_create_room")
			elif shot == "lobby":
				session.send({"t": "create", "name": "Двор", "nick": "Хост", "team_size": 5, "bots": true})
			elif shot == "match_online":
				session.send({"t": "create", "name": "Матч", "nick": "Хост", "team_size": 2})
				await get_tree().create_timer(2.5).timeout
				session.send({"t": "start"})
		"match_setup":
			return_to_menu()
			if hud != null and hud.has_method("show_match_setup"):
				hud.call("show_match_setup")
		"yard_spawn", "village_spawn", "port_spawn", "park_spawn", "base_spawn", "yard_match", "village_match", "port_match", "park_match", "base_match", "yard_angle", "village_angle", "port_angle", "park_angle", "base_angle":
			var map_id := shot.get_slice("_", 0)
			if match_state != null:
				match_state.map_id = map_id
				match_state.team_size = 4
			start_tdm()
			shot_lock = true
			if shot.ends_with("_match"):
				await get_tree().create_timer(4.0).timeout
			elif shot.ends_with("_angle"):
				if hud != null:
					hud.visible = false
				var beauty := Camera3D.new()
				beauty.fov = 48.0
				add_child(beauty)
				if map_id == "port":
					beauty.global_position = Vector3(0.5, 11.0, 15.4)
					beauty.look_at(Vector3(-0.5, 1.0, -2.0), Vector3.UP)
				elif map_id == "base":
					beauty.global_position = Vector3(-8.0, 8.5, 14.5)
					beauty.look_at(Vector3(2.0, 1.0, -1.0), Vector3.UP)
				elif map_id == "park":
					beauty.global_position = Vector3(12.0, 8.0, 13.0)
					beauty.look_at(Vector3(0.0, 0.6, 0.0), Vector3.UP)
				elif map_id == "village":
					beauty.global_position = Vector3(12.5, 8.2, 13.5)
					beauty.look_at(Vector3(-0.5, 1.0, 0.0), Vector3.UP)
				else:
					beauty.global_position = Vector3(11.5, 7.4, 12.5)
					beauty.look_at(Vector3(0.0, 1.1, 0.0), Vector3.UP)
				beauty.current = true
		"game", "waves":
			start_waves()
		"map", "overview":
			start_tdm()
			if menu_camera != null:
				menu_camera.current = false
			if is_instance_valid(player) and player.get("camera") != null:
				var play_camera: Camera3D = player.get("camera") as Camera3D
				if play_camera != null:
					play_camera.current = false
			var overview := Camera3D.new()
			overview.name = "OverviewCamera"
			overview.fov = 58.0
			add_child(overview)
			overview.global_position = Vector3(14.5, 16.5, 16.5)
			overview.look_at(Vector3(0.0, 0.4, 0.0), Vector3.UP)
			overview.current = true
			if hud != null:
				hud.visible = false
		"end":
			start_tdm()
			await get_tree().create_timer(0.25).timeout
			blue_score = 12
			red_score = 9
			player_kills = 7
			_finish_tdm("blue")
		"hitmarker":
			start_tdm()
			await get_tree().create_timer(0.3).timeout
			if hud != null and hud.has_method("show_hit_marker"):
				hud.call("show_hit_marker")
				hud.set("hit_marker_timer", 4.0)
		"buy_menu", "round_start", "round_end", "scoreboard", "chat", "spectate", "map_vote", "match_end", "kick_confirm":
			if match_state != null:
				match_state.team_size = 5
			start_rounds()
			await get_tree().process_frame
			_stage_phase3_shot(shot)
		"tdm", "sky", "snow":
			start_tdm()
		"tdmscore":
			start_tdm()
			await get_tree().create_timer(0.35).timeout
			_stage_red_score()
		"close", "far":
			start_tdm()
			await get_tree().create_timer(0.35).timeout
			_stage_team_read(shot == "close")
		"reticle":
			start_tdm()
			await get_tree().create_timer(0.4).timeout
			_stage_reticle()
		"phase5_throw":
			start_tdm()
			shot_lock = true
			await get_tree().create_timer(5.15).timeout
			if is_instance_valid(player):
				player.set("throw_timer", 0.0)
				if player.has_method("throw_snowball"):
					player.call("throw_snowball")
		"phase5_ko":
			start_tdm()
			await get_tree().create_timer(0.25).timeout
			for node in get_tree().get_nodes_in_group("combatant"):
				if node != player and node is Node3D and node.has_method("take_hit"):
					(node as Node3D).global_position = player.global_position + Vector3(1.3, 0.0, -2.4)
					node.set("throw_timer", 99.0)
					node.call("take_hit", player.global_position, player)
					break
			await get_tree().create_timer(0.55).timeout
		"phase5_cover":
			if match_state != null:
				match_state.map_id = "yard"
				match_state.team_size = 3
			start_tdm()
			if match_state != null:
				match_state.difficulty = "expert"
			var cover_bot: Node3D = null
			for node in get_tree().get_nodes_in_group("combatant"):
				if node.has_method("_apply_difficulty"):
					node.call("_apply_difficulty")
				if node != player:
					node.set("throw_timer", 99.0)
					node.set("move_speed", 0.0)
				if cover_bot == null and node != player and node is Node3D and node.has_method("get_team_id") and int(node.call("get_team_id")) == MatchRules.TEAM_RED:
					cover_bot = node as Node3D
			for _hold in 16:
				if cover_bot != null:
					cover_bot.global_position = Vector3(6.15, 1.0, 0.15)
					cover_bot.rotation.y = PI
					cover_bot.set("velocity", Vector3.ZERO)
				await get_tree().create_timer(0.25).timeout
		"hit":
			start_tdm()
			await get_tree().create_timer(0.3).timeout
			for node in get_tree().get_nodes_in_group("combatant"):
				if node != player and node is Node3D and node.has_method("take_hit"):
					(node as Node3D).global_position = player.global_position + Vector3(0.15, 0.0, -2.2)
					node.set("throw_timer", 99.0)
					var visual := (node as Node).get_node_or_null("CharacterVisual")
					if visual != null and visual.has_method("flash_hit"):
						visual.call("flash_hit")
					CombatFx.spawn_hit_burst(self, (node as Node3D).global_position + Vector3(0.0, 1.25, 0.0))
					CombatFx.spawn_hit_label(self, (node as Node3D).global_position)
					if hud != null and hud.has_method("show_hit_marker"):
						hud.call("show_hit_marker")
					if player.has_method("_punch_camera_shake"):
						player.call("_punch_camera_shake", 0.45)
					break
		"oneshot":
			start_waves()
			await get_tree().create_timer(0.3).timeout
			_note_player_kill()
		"ko":
			start_waves()
			await get_tree().process_frame
			var bots := get_tree().get_nodes_in_group("damageable")
			if not bots.is_empty() and is_instance_valid(player):
				for bot in bots:
					bot.set("throw_timer", 99.0)
					bot.set("move_speed", 0.0)
				bots[0].global_position = player.global_position + Vector3(0.15, 0.0, -2.6)
				bots[0].call("take_hit", player.global_position, player)
		"offscreen":
			start_tdm()
			await get_tree().create_timer(0.4).timeout
			_stage_offscreen()
		_:
			pass


func _stage_red_score() -> void:
	if not is_instance_valid(player):
		return
	var blue_victim: Node = null
	var red_killer: Node = null
	for node in get_tree().get_nodes_in_group("damageable"):
		if node == player:
			continue
		if node.has_method("get_team_id") and int(node.call("get_team_id")) == MatchRules.TEAM_BLUE and blue_victim == null:
			blue_victim = node
		elif node.has_method("get_team_id") and int(node.call("get_team_id")) == MatchRules.TEAM_RED and red_killer == null:
			red_killer = node
	if blue_victim != null and red_killer != null and blue_victim.has_method("take_hit"):
		blue_victim.call("take_hit", red_killer.global_position, red_killer)


func _stage_team_read(close_view: bool) -> void:
	if not is_instance_valid(player):
		return
	player.set("target_camera_yaw", 0.0)
	player.set("target_camera_pitch", -0.08)
	var distance := 3.2 if close_view else 11.0
	for node in get_tree().get_nodes_in_group("combatant"):
		if node == player:
			continue
		if node.has_method("get_team_id") and int(node.call("get_team_id")) == MatchRules.TEAM_RED:
			node.global_position = player.global_position + Vector3(0.0, 0.0, -distance)
			node.set("move_speed", 0.0)
			break


func _stage_reticle() -> void:
	if not is_instance_valid(player):
		return
	for node in get_tree().get_nodes_in_group("combatant"):
		if node == player:
			continue
		if node.has_method("get_team_id") and int(node.call("get_team_id")) == MatchRules.TEAM_RED:
			node.global_position = player.global_position + Vector3(0.0, 0.0, -4.0)
			break
	player.set("target_camera_yaw", 0.0)
	player.set("target_camera_pitch", 0.0)


func _stage_offscreen() -> void:
	if not is_instance_valid(player):
		return
	for node in get_tree().get_nodes_in_group("combatant"):
		if node.has_method("get_team_id") and int(node.call("get_team_id")) == MatchRules.TEAM_RED:
			node.global_position = player.global_position + Vector3(8.0, 0.0, 6.0)
			break
	player.set("target_camera_yaw", 0.0)
