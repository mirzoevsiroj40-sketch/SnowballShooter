extends Node3D

# Shared, lightweight winter character assembled from primitive meshes.
# CharacterBody3D and collision remain owned by player.gd / bot.gd.

const WALK_SWING := 0.62
const THROW_ANGLE := 1.05
const RUN_BOB_HEIGHT := 0.045

var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var jacket_material: StandardMaterial3D
var jacket_base_color := Color.WHITE
var gait_time := 0.0
var is_airborne := false
var throw_tween: Tween
var locomotion_amount := 0.0


func configure(jacket_color: Color, pants_color: Color, character_role: String = "standard") -> void:
	jacket_base_color = jacket_color
	jacket_material = _make_material(jacket_color)
	var pants_material := _make_material(pants_color)
	var glove_material := _make_material(Color(0.075, 0.09, 0.12))
	var boot_material := _make_material(Color(0.045, 0.055, 0.07))
	var skin_material := _make_material(Color(0.78, 0.58, 0.43))
	var scarf_color := Color(0.92, 0.69, 0.24)
	var body_width := 1.0
	var head_scale := Vector3.ONE

	match character_role:
		"tank":
			body_width = 1.16
			scarf_color = Color(0.95, 0.78, 0.28)
		"runner":
			body_width = 0.92
			scarf_color = Color(0.98, 0.48, 0.2)
		"sniper":
			body_width = 0.98
			head_scale = Vector3(0.94, 1.04, 1.0)
			scarf_color = Color(0.55, 0.76, 0.62)
		_:
			scarf_color = Color(0.95, 0.66, 0.24)

	var scarf_material := _make_material(scarf_color)
	var dark_material := _make_material(Color(0.055, 0.075, 0.095))
	var goggle_material := _make_material(Color(0.025, 0.045, 0.065), 0.15)
	var lens_material := _make_material(Color(0.23, 0.67, 0.82), 0.25)
	var zipper_material := _make_material(Color(0.76, 0.81, 0.82), 0.35)
	var hood_material := _make_material(jacket_color.darkened(0.18))

	# Legs and boots.
	_add_box(self, "HipSection", Vector3(0.0, 0.69, 0.0), Vector3(0.53 * body_width, 0.28, 0.34), pants_material)
	left_leg = _make_leg("LeftLeg", -0.17 * body_width, pants_material, boot_material)
	right_leg = _make_leg("RightLeg", 0.17 * body_width, pants_material, boot_material)

	# Winter jacket and shoulders.
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.34 * body_width
	torso_mesh.height = 0.92
	_add_mesh(self, "WinterJacket", torso_mesh, jacket_material, Vector3(0.0, 1.15, 0.0))
	_add_sphere(self, "LeftShoulder", Vector3(-0.34 * body_width, 1.39, 0.0), 0.17, jacket_material)
	_add_sphere(self, "RightShoulder", Vector3(0.34 * body_width, 1.39, 0.0), 0.17, jacket_material)

	# Neck, scarf and head.
	var neck_mesh := CylinderMesh.new()
	neck_mesh.top_radius = 0.11
	neck_mesh.bottom_radius = 0.12
	neck_mesh.height = 0.18
	_add_mesh(self, "Neck", neck_mesh, skin_material, Vector3(0.0, 1.57, 0.0))

	var scarf_mesh := CylinderMesh.new()
	scarf_mesh.top_radius = 0.22
	scarf_mesh.bottom_radius = 0.21
	scarf_mesh.height = 0.15
	_add_mesh(self, "WinterScarf", scarf_mesh, scarf_material, Vector3(0.0, 1.53, 0.0))

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.225
	head_mesh.height = 0.45
	var head := _add_mesh(self, "Head", head_mesh, skin_material, Vector3(0.0, 1.81, 0.0))
	head.scale = head_scale

	# Knit cap and protective goggles, facing local -Z.
	var hat_mesh := CylinderMesh.new()
	hat_mesh.top_radius = 0.18
	hat_mesh.bottom_radius = 0.235
	hat_mesh.height = 0.19
	_add_mesh(self, "WinterHat", hat_mesh, jacket_material, Vector3(0.0, 1.99, 0.0))
	if character_role == "runner" or character_role == "sniper" or character_role == "player":
		var hood := _add_sphere(self, "WinterHood", Vector3(0.0, 1.84, 0.075), 0.29, hood_material)
		hood.scale = Vector3(1.0, 1.12, 0.92)
		_add_box(self, "HoodRim", Vector3(0.0, 1.82, -0.205), Vector3(0.48, 0.09, 0.08), zipper_material)
	if character_role == "tank":
		_add_box(self, "BeanieBand", Vector3(0.0, 1.96, 0.0), Vector3(0.43, 0.07, 0.43), scarf_material)
	_add_box(self, "GoggleFrame", Vector3(0.0, 1.84, -0.205), Vector3(0.39, 0.105, 0.055), goggle_material)
	_add_box(self, "LeftGoggleLens", Vector3(-0.095, 1.84, -0.238), Vector3(0.12, 0.065, 0.018), lens_material)
	_add_box(self, "RightGoggleLens", Vector3(0.095, 1.84, -0.238), Vector3(0.12, 0.065, 0.018), lens_material)

	# Jacket details and backpack.
	_add_box(self, "JacketZipper", Vector3(0.0, 1.16, -0.337 * body_width), Vector3(0.025, 0.56, 0.018), zipper_material)
	_add_box(self, "LeftPocket", Vector3(-0.19 * body_width, 0.99, -0.315 * body_width), Vector3(0.16, 0.17, 0.035), dark_material)
	_add_box(self, "RightPocket", Vector3(0.19 * body_width, 0.99, -0.315 * body_width), Vector3(0.16, 0.17, 0.035), dark_material)
	_add_box(self, "BackPack", Vector3(0.0, 1.13, 0.29), Vector3(0.38, 0.48, 0.18), dark_material)
	_add_box(self, "ChestPatch", Vector3(0.22 * body_width, 1.33, -0.32 * body_width), Vector3(0.09, 0.11, 0.025), scarf_material)

	# Pivoted sleeves and insulated gloves.
	left_arm = _make_arm("LeftArm", -0.39 * body_width, jacket_material, glove_material)
	right_arm = _make_arm("RightArm", 0.39 * body_width, jacket_material, glove_material)
	_add_box(self, "LeftCollar", Vector3(-0.13, 1.49, -0.18), Vector3(0.13, 0.16, 0.08), jacket_material)
	_add_box(self, "RightCollar", Vector3(0.13, 1.49, -0.18), Vector3(0.13, 0.16, 0.08), jacket_material)


func set_locomotion(speed_ratio: float, delta: float) -> void:
	locomotion_amount = move_toward(locomotion_amount, clampf(speed_ratio, 0.0, 1.0), delta * 5.5)
	var amount := locomotion_amount
	if is_airborne:
		position.y = lerpf(position.y, 0.0, 1.0 - exp(-8.0 * delta))
		return

	gait_time += delta * (5.0 + amount * 7.0)
	var phase := gait_time
	var stride := sin(phase) * WALK_SWING * amount
	var arm_swing := -stride * 0.78
	var secondary_arm := stride * 0.78
	var bob := absf(cos(phase)) * RUN_BOB_HEIGHT * amount
	var lateral_lean := -sin(phase) * 0.035 * amount

	position.y = lerpf(position.y, bob, 1.0 - exp(-14.0 * delta))
	rotation.z = lerpf(rotation.z, lateral_lean, 1.0 - exp(-10.0 * delta))
	if is_instance_valid(left_leg):
		left_leg.rotation.x = lerpf(left_leg.rotation.x, stride, 1.0 - exp(-16.0 * delta))
	if is_instance_valid(right_leg):
		right_leg.rotation.x = lerpf(right_leg.rotation.x, -stride, 1.0 - exp(-16.0 * delta))
	if is_instance_valid(left_arm):
		left_arm.rotation.x = lerpf(left_arm.rotation.x, arm_swing, 1.0 - exp(-13.0 * delta))
	if is_instance_valid(right_arm) and (throw_tween == null or not throw_tween.is_running()):
		right_arm.rotation.x = lerpf(right_arm.rotation.x, secondary_arm, 1.0 - exp(-13.0 * delta))


func set_airborne(value: bool) -> void:
	if value == is_airborne:
		return
	is_airborne = value
	if is_airborne:
		position.y = 0.0
		rotation.z = 0.0
		left_arm.rotation.x = -0.48
		right_arm.rotation.x = 0.48
		left_leg.rotation.x = -0.32
		right_leg.rotation.x = -0.18
	else:
		left_arm.rotation.x = 0.0
		right_arm.rotation.x = 0.0
		left_leg.rotation.x = 0.0
		right_leg.rotation.x = 0.0


func play_throw() -> void:
	if not is_instance_valid(right_arm):
		return
	if throw_tween != null and throw_tween.is_running():
		throw_tween.kill()
	throw_tween = create_tween()
	throw_tween.tween_property(right_arm, "rotation:x", THROW_ANGLE, 0.11)
	throw_tween.tween_property(right_arm, "rotation:x", 0.0, 0.2)


func set_jacket_tint(tint: Color) -> void:
	if is_instance_valid(jacket_material):
		jacket_material.albedo_color = jacket_base_color.lerp(tint, 0.42)


func _make_leg(part_name: String, x_position: float, pants_material: StandardMaterial3D, boot_material: StandardMaterial3D) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = part_name
	pivot.position = Vector3(x_position, 0.66, 0.0)
	add_child(pivot)

	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.125
	leg_mesh.height = 0.68
	_add_mesh(pivot, "TrouserLeg", leg_mesh, pants_material, Vector3(0.0, -0.29, 0.0))
	_add_box(pivot, "Boot", Vector3(0.0, -0.62, -0.055), Vector3(0.27, 0.17, 0.37), boot_material)
	return pivot


func _make_arm(part_name: String, x_position: float, jacket_mat: StandardMaterial3D, glove_mat: StandardMaterial3D) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = part_name
	pivot.position = Vector3(x_position, 1.38, 0.0)
	add_child(pivot)

	var arm_mesh := CapsuleMesh.new()
	arm_mesh.radius = 0.125
	arm_mesh.height = 0.62
	_add_mesh(pivot, "Sleeve", arm_mesh, jacket_mat, Vector3(0.0, -0.27, 0.0))

	var cuff_mesh := CylinderMesh.new()
	cuff_mesh.top_radius = 0.125
	cuff_mesh.bottom_radius = 0.125
	cuff_mesh.height = 0.12
	_add_mesh(pivot, "Cuff", cuff_mesh, glove_mat, Vector3(0.0, -0.53, 0.0))
	_add_sphere(pivot, "Glove", Vector3(0.0, -0.64, -0.015), 0.13, glove_mat)
	return pivot


func _make_material(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	material.metallic = metallic
	return material


func _add_mesh(parent: Node3D, part_name: String, mesh: Mesh, material: Material, local_position: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.material_override = material
	instance.position = local_position
	parent.add_child(instance)
	return instance


func _add_box(parent: Node3D, part_name: String, local_position: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add_mesh(parent, part_name, mesh, material, local_position)


func _add_sphere(parent: Node3D, part_name: String, local_position: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return _add_mesh(parent, part_name, mesh, material, local_position)
