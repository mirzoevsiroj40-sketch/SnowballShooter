extends SceneTree

const FORBIDDEN := ["BOT BUY", "EXPERT COVER", "BEFORE (PLAIN)", "AFTER (GRADED)", "HIT FROM LEFT", "HIT FROM RIGHT"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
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
	var match_state = scene.get("match_state")
	if match_state != null:
		match_state.map_id = "yard"
		match_state.team_size = 3
		match_state.difficulty = "expert"
	scene.call("start_tdm")
	for _frame in range(24):
		await process_frame
	var found := _forbidden_labels(scene)
	if not found.is_empty():
		_fail("Normal match showed debug labels: %s" % ", ".join(found))
		return
	print("PHASE5_DEBUG_LABELS_OK")
	quit(0)


func _forbidden_labels(root: Node) -> PackedStringArray:
	var found := PackedStringArray()
	_collect(root, found)
	return found


func _collect(node: Node, found: PackedStringArray) -> void:
	var text := ""
	if node is Label3D:
		text = (node as Label3D).text
	elif node is Label:
		text = (node as Label).text
	if not text.is_empty() and _is_visible_label(node):
		for banned in FORBIDDEN:
			if text.contains(banned) and not found.has(text):
				found.append(text)
	for child in node.get_children():
		_collect(child, found)


func _is_visible_label(node: Node) -> bool:
	if node is CanvasItem:
		return (node as CanvasItem).is_visible_in_tree()
	if node is Node3D:
		return (node as Node3D).is_visible_in_tree()
	return true


func _fail(text: String) -> void:
	print("FAIL %s" % text)
	quit(1)
