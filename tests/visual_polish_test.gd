extends SceneTree

func _initialize() -> void:
	_run_test.call_deferred()

func _run_test() -> void:
	var viewport_width := int(ProjectSettings.get_setting("display/window/size/viewport_width"))
	var viewport_height := int(ProjectSettings.get_setting("display/window/size/viewport_height"))
	if viewport_width < 800 or viewport_height < 360 or viewport_height > 430:
		_fail("Viewport is not sized for a landscape phone: %dx%d" % [viewport_width, viewport_height])
		return

	if change_scene_to_file("res://scenes/main.tscn") != OK:
		_fail("Could not open the main scene.")
		return
	var scene: Node = null
	for _frame in range(60):
		await process_frame
		if current_scene != null:
			scene = current_scene
			break
	if scene == null:
		_fail("Main scene did not become current.")
		return

	var hud := scene.get_node_or_null("HUD") as CanvasLayer
	if hud == null:
		_fail("HUD is missing.")
		return

	var min_text := 18
	var status := hud.get("status_label") as Label
	if status == null or status.get_theme_font_size("font_size") < min_text:
		_fail("HUD status text is smaller than 18 px.")
		return
	var menu_buttons: Array[Button] = []
	_collect_buttons(hud, menu_buttons)
	var found_waves := false
	var found_tdm := false
	for button in menu_buttons:
		if button.text != "Волны" and button.text != "Команда на команду":
			continue
		# The create-room dialog reuses the mode name on a compact choice button.
		if button.size.y < 64.0 and button.custom_minimum_size.y < 64.0:
			continue
		if button.size.y < 64.0 or button.custom_minimum_size.y < 64.0:
			_fail("Mode button is shorter than 64 px: " + button.text)
			return
		if button.text == "Волны":
			found_waves = true
		else:
			found_tdm = true
	if not found_waves or not found_tdm:
		_fail("Menu mode buttons are missing.")
		return

	scene.call("start_tdm")
	var player: CharacterBody3D = null
	for _frame in range(60):
		await process_frame
		player = scene.get_node_or_null("Player") as CharacterBody3D
		if player != null:
			break
	if player == null:
		_fail("TDM did not spawn the player.")
		return
	for _frame in range(40):
		await physics_frame

	var throw_button := hud.get("throw_button") as Button
	if throw_button == null or throw_button.size.x < 88.0 or throw_button.size.y < 88.0:
		_fail("Throw button is smaller than 88 px.")
		return
	var run_button := hud.get("quick_run_button") as Button
	if run_button == null or run_button.size.y < 64.0:
		_fail("Run button is shorter than 64 px.")
		return

	var visual := player.get_node_or_null("CharacterVisual")
	if visual == null:
		_fail("Player visual is missing.")
		return
	var ball := visual.get_node_or_null("HeldSnowball") as MeshInstance3D
	if ball == null or ball.mesh == null:
		_fail("Held snowball mesh is missing.")
		return
	var sphere := ball.mesh as SphereMesh
	if sphere == null or sphere.radius < 0.07 or sphere.radius > 0.12:
		_fail("Held snowball radius is not a small handheld ball.")
		return
	var hand: Vector3 = visual.call("get_right_hand_global_position")
	if hand == Vector3.INF or ball.global_position.distance_to(hand) > 0.16:
		_fail("Held snowball is not attached to the right hand.")
		return
	if ball.global_position.distance_to(player.global_position) > 1.35:
		_fail("Held snowball drifted away from the player.")
		return

	var jacket_mesh := visual.find_child("Jacket", true, false) as MeshInstance3D
	if jacket_mesh == null:
		_fail("Jacket mesh was not found.")
		return
	var blue_color: Color = visual.call("get_team_look_color")
	if blue_color.b <= blue_color.r:
		_fail("Blue team jacket tint is not blue.")
		return

	var red_bot: Node = null
	for node in get_nodes_in_group("damageable"):
		if int(node.get("team_id")) == 1:
			red_bot = node
			break
	if red_bot == null:
		_fail("No red bot spawned.")
		return
	var red_visual := red_bot.get_node_or_null("CharacterVisual")
	var red_color: Color = red_visual.call("get_team_look_color")
	if red_color.r <= red_color.b:
		_fail("Red team jacket tint is not red.")
		return
	var red_jacket := red_visual.find_child("Jacket", true, false) as MeshInstance3D
	var red_surface := red_jacket.get_active_material(0) as StandardMaterial3D if red_jacket != null else null
	if red_surface == null or red_surface.albedo_color.r <= red_surface.albedo_color.b:
		_fail("Red team jacket material is not red.")
		return

	if scene.find_child("SnowGround", true, false) == null:
		_fail("Snow ground is missing from the arena.")
		return
	if scene.get_node_or_null("ArenaNavigation") == null:
		_fail("Arena navigation region is missing.")
		return
	if scene.find_child("ShippingContainer", true, false) == null:
		_fail("Shipping container cover is missing from the yard.")
		return
	var player_marker := player.get_node_or_null("CharacterVisual/TeamMarker") as MeshInstance3D
	if player_marker != null and player_marker.visible:
		_fail("Team marker disc is still visible on the player.")
		return

	print("UI_SCALE_OK")
	print("UI_MIN_SIZE_OK")
	print("HELD_BALL_OK")
	print("TEAM_TINT_OK")
	print("ARENA_MAP_OK")
	print("VISUAL_POLISH_OK")
	if current_scene != null:
		current_scene.free()
	await create_timer(0.35).timeout
	quit(0)

func _collect_buttons(node: Node, buttons: Array[Button]) -> void:
	if node is Button:
		buttons.append(node as Button)
	for child in node.get_children():
		_collect_buttons(child, buttons)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
