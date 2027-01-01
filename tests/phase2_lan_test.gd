extends SceneTree

const LanDiscovery = preload("res://scripts/lan_discovery.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var discovery := LanDiscovery.new()
	root.add_child(discovery)
	discovery.start_host("Двор")
	var found := false
	for _i in 40:
		discovery._process(0.1)
		for game in discovery.games.values():
			if String(game.name) == "Двор":
				found = true
		if found:
			break
		await process_frame
	if not found:
		push_error("LAN discovery did not see the local host.")
		quit(1)
		return
	print("PHASE2_LAN_OK")
	quit(0)
