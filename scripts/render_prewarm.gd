extends Node3D

const CharacterVisualScript = preload("res://scripts/character_visual.gd")
const CombatFx = preload("res://scripts/combat_fx.gd")
const SnowballScript = preload("res://scripts/snowball.gd")
const RIM_SHADER := preload("res://assets/ui/character_rim.gdshader")


func start(host: Node3D, hud: CanvasLayer) -> void:
	name = "RenderPrewarm"
	host.add_child(self)
	global_position = Vector3(0.0, 0.2, 2.4)
	_spawn_character(0, Vector3(-0.7, 0.0, 0.0))
	_spawn_character(1, Vector3(0.7, 0.0, 0.0))
	_spawn_rim_probe()
	CombatFx.spawn_hit_burst(self, global_position + Vector3(0.0, 1.1, 0.0))
	CombatFx.spawn_impact_puff(self, global_position + Vector3(0.35, 0.8, 0.0))
	var ball := SnowballScript.new()
	ball.name = "PrewarmSnowball"
	add_child(ball)
	ball.position = Vector3(0.0, 1.0, 0.2)
	if hud != null and hud.has_method("prewarm_hit_shader"):
		hud.call("prewarm_hit_shader")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	queue_free()


func _spawn_character(team_id: int, offset: Vector3) -> void:
	var visual := CharacterVisualScript.new()
	visual.name = "PrewarmVisual%d" % team_id
	visual.configure(Color(0.16, 0.42, 0.86), Color(0.12, 0.16, 0.24))
	add_child(visual)
	visual.position = offset
	visual.scale = Vector3.ONE * 0.35
	visual.apply_team_look(team_id)


func _spawn_rim_probe() -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.18
	mesh.height = 0.36
	mesh_instance.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = RIM_SHADER
	mesh_instance.material_override = material
	mesh_instance.position = Vector3(0.0, 1.35, 0.0)
	add_child(mesh_instance)
