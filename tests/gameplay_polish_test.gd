extends SceneTree

const SnowballScript = preload("res://scripts/snowball.gd")

func _initialize() -> void:
	_run_test.call_deferred()

func _run_test() -> void:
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

	var player := scene.get_node_or_null("Player") as CharacterBody3D
	var hud := scene.get_node_or_null("HUD") as CanvasLayer
	if player == null or hud == null:
		_fail("Player or HUD is missing.")
		return
	for _frame in range(90):
		await physics_frame
		if player.is_on_floor():
			break

	if not await _test_throw_release(scene, player):
		return
	if not await _test_projectile_gravity(scene, player):
		return
	if not await _test_standing_hit(scene, player):
		return
	if not await _test_bot_kill(scene, player):
		return
	if not await _test_bot_separation(scene):
		return
	if not _test_hud_and_score(scene, hud):
		return
	if not await _test_throw_aim_behind(scene, player):
		return

	print("THROW_HAND_RELEASE_OK")
	print("PROJECTILE_GRAVITY_OK")
	print("STANDING_HIT_OK")
	print("BOT_KILL_OK")
	print("BOT_SEPARATION_OK")
	print("HUD_SCORE_OK")
	print("THROW_AIM_BEHIND_OK")
	print("GAMEPLAY_POLISH_OK")
	quit(0)

func _test_throw_release(scene: Node, player: CharacterBody3D) -> bool:
	for enemy in get_nodes_in_group("damageable"):
		enemy.set("throw_timer", 99.0)
	for _frame in range(80):
		await physics_frame
	var visual = player.get_node("CharacterVisual")
	visual.call("cancel_animation_action")
	player.call("throw_snowball")
	await physics_frame
	for child in scene.get_children():
		if child.get_script() == SnowballScript:
			_fail("Player snowball spawned on the first physics frame of the throw.")
			return false
	var ball: Node3D = null
	for _frame in range(50):
		await physics_frame
		for child in scene.get_children():
			if child.get_script() == SnowballScript and child.get("owner_player") == player:
				ball = child as Node3D
				break
		if ball != null:
			break
	if ball == null:
		_fail("Player throw did not spawn a snowball at the release frame.")
		return false
	var spawn_point: Vector3 = ball.get("start_position")
	var hand: Vector3 = ball.get("release_hand_position")
	if spawn_point.distance_to(hand) > 0.15:
		_fail("Released snowball was not within 0.15 m of the right hand.")
		return false
	if spawn_point.y < player.global_position.y + 1.25:
		_fail("Released snowball was still at hip/torso height.")
		return false
	if ball.get("velocity").y <= 0.15:
		_fail("Player throw did not apply upward ballistic aim compensation.")
		return false
	if spawn_point.y > player.global_position.y + 2.05:
		_fail("Player snowball spawned above the head.")
		return false
	ball.queue_free()
	return true

func _test_projectile_gravity(scene: Node, player: CharacterBody3D) -> bool:
	var ball = SnowballScript.new()
	scene.add_child(ball)
	ball.global_position = player.global_position + Vector3(4.0, 2.4, 0.0)
	ball.previous_position = ball.global_position
	ball.velocity = Vector3(8.0, 0.0, 0.0)
	ball.owner_player = player
	var start_y: float = ball.global_position.y
	var start_vy: float = ball.velocity.y
	for _frame in range(12):
		await physics_frame
		if not is_instance_valid(ball):
			_fail("Gravity test snowball disappeared too early.")
			return false
	if ball.velocity.y >= start_vy - 1.0:
		_fail("Snowball vertical velocity did not decrease under gravity.")
		return false
	if ball.global_position.y >= start_y - 0.05:
		_fail("Snowball did not fall along a ballistic arc.")
		return false
	ball.queue_free()
	return true

func _test_standing_hit(scene: Node, player: CharacterBody3D) -> bool:
	player.set("health", 5)
	player.set("damage_cooldown", 0.0)
	var bots := get_nodes_in_group("damageable")
	if bots.is_empty():
		_fail("No bot available for the standing hit test.")
		return false
	var chest := player.global_position + Vector3(0.0, 1.15, 0.0)
	var ball = SnowballScript.new()
	scene.add_child(ball)
	ball.global_position = chest + Vector3(0.0, 0.0, 2.2)
	ball.previous_position = ball.global_position
	ball.velocity = (chest - ball.global_position).normalized() * 14.0
	ball.owner_player = bots[0]
	var hit := false
	for _frame in range(40):
		await physics_frame
		if int(player.get("health")) < 5:
			hit = true
			break
	if not hit:
		_fail("A snowball through the standing player's chest did not register a hit.")
		return false
	return true

func _test_bot_kill(scene: Node, player: CharacterBody3D) -> bool:
	var bots := get_nodes_in_group("damageable")
	if bots.is_empty():
		_fail("No bot available for the kill test.")
		return false
	var bot: Node = bots[0]
	var before := int(scene.get("score"))
	var health := int(bot.get("health"))
	for _hit in range(health):
		if not is_instance_valid(bot):
			break
		bot.call("take_hit", player.global_position)
	await physics_frame
	await physics_frame
	if is_instance_valid(bot) and int(bot.get("health")) > 0:
		_fail("A bot survived after its health reached zero.")
		return false
	var after := int(scene.get("score"))
	if after < before + 10 * health + 100:
		_fail("Killing a bot did not award hit score plus 100: before %d after %d" % [before, after])
		return false
	return true

func _test_bot_separation(scene: Node) -> bool:
	var bots := get_nodes_in_group("damageable")
	if bots.size() < 2:
		_fail("Need two bots for the separation test.")
		return false
	var a: CharacterBody3D = bots[0]
	var b: CharacterBody3D = bots[1]
	a.global_position = Vector3(-0.2, 0.05, 0.0)
	b.global_position = Vector3(0.2, 0.05, 0.0)
	a.set("velocity", Vector3.ZERO)
	b.set("velocity", Vector3.ZERO)
	var start := a.global_position.distance_to(b.global_position)
	for _frame in range(45):
		await physics_frame
	var finish := a.global_position.distance_to(b.global_position)
	if finish < start + 0.12:
		_fail("Overlapping bots did not separate: start %.3f finish %.3f" % [start, finish])
		return false
	return true

func _test_hud_and_score(scene: Node, hud: CanvasLayer) -> bool:
	var labels: Array[String] = []
	_collect_label_text(hud, labels)
	var wave_mentions := 0
	for text in labels:
		if text.begins_with("Волна"):
			wave_mentions += 1
	if wave_mentions != 1:
		_fail("HUD should show the wave once, found %d labels: %s" % [wave_mentions, str(labels)])
		return false
	var bots := get_nodes_in_group("damageable")
	if bots.is_empty():
		_fail("No bot available for the score test.")
		return false
	var before := int(scene.get("score"))
	bots[0].call("take_hit", Vector3.ZERO)
	var after_hit := int(scene.get("score"))
	if after_hit < before + 10:
		_fail("Hitting a bot did not add hit score.")
		return false
	if String(hud.get("score_label").text).find(str(after_hit)) < 0:
		_fail("HUD score did not update after a hit.")
		return false
	return true

func _test_throw_aim_behind(scene: Node, player: CharacterBody3D) -> bool:
	for enemy in get_nodes_in_group("damageable"):
		enemy.set("throw_timer", 99.0)
	for child in scene.get_children():
		if child.get_script() == SnowballScript:
			child.queue_free()
	player.set("throw_timer", 0.0)
	player.set("snowballs", 8)
	player.velocity = Vector3.ZERO
	var visual = player.get_node("CharacterVisual")
	visual.call("cancel_animation_action")
	visual.rotation.y = 0.0
	player.set("target_camera_yaw", PI)
	for _frame in range(20):
		await physics_frame
	var facing: Vector3 = -visual.global_basis.z
	facing.y = 0.0
	facing = facing.normalized()
	player.call("throw_snowball")
	var ball: Node3D = null
	for _frame in range(50):
		await physics_frame
		for child in scene.get_children():
			if child.get_script() == SnowballScript and child.get("owner_player") == player:
				ball = child as Node3D
				break
		if ball != null:
			break
	if ball == null:
		_fail("Behind-aim throw did not spawn a snowball.")
		return false
	var spine_yaw := float(visual.call("get_spine_aim_yaw"))
	if absf(spine_yaw) < 0.6:
		_fail("Upper-body aim did not twist the spine toward a behind-facing throw: yaw %.3f" % spine_yaw)
		return false
	var spawn_point: Vector3 = ball.get("start_position")
	var release_hand: Vector3 = ball.get("release_hand_position")
	if release_hand == Vector3.ZERO or spawn_point.distance_to(release_hand) > 0.15:
		_fail("Behind-aim snowball did not spawn from the twisted right hand.")
		return false
	var aim_dir := -facing
	var velocity: Vector3 = ball.get("velocity")
	var planar_vel := Vector3(velocity.x, 0.0, velocity.z)
	if planar_vel.length() < 0.1 or planar_vel.normalized().dot(aim_dir) < 0.75:
		_fail("Behind-aim snowball velocity did not point toward the aim direction.")
		return false
	return true

func _collect_label_text(node: Node, labels: Array[String]) -> void:
	if node is Label:
		labels.append(String((node as Label).text))
	for child in node.get_children():
		_collect_label_text(child, labels)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
