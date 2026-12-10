
extends CharacterBody3D

const SnowballScript = preload("res://scripts/snowball.gd")

const SPEED := 6.0
const JUMP_VELOCITY := 5.2
const THROW_COOLDOWN := 0.65

# Настройки движения
const ACCELERATION := 22.0
const DECELERATION := 28.0

# Настройки камеры
const MOUSE_SENSITIVITY := 0.005
const TOUCH_SENSITIVITY := 0.005
const CAMERA_SMOOTHING := 10.0
const CAMERA_MIN_PITCH := -0.65
const CAMERA_MAX_PITCH := 0.35

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var camera_pivot: Node3D
var camera: Camera3D

var throw_timer := 0.0
var snowballs := 8

# Целевые углы камеры
var target_camera_yaw := 0.0
var target_camera_pitch := 0.0


func _ready() -> void:
	_build_character()
	add_to_group("player")

	target_camera_yaw = global_rotation.y
	camera_pivot.global_rotation = Vector3.ZERO
	camera_pivot.global_rotation.y = target_camera_yaw


func _build_character() -> void:
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.42
	capsule.height = 1.65

	var visual := MeshInstance3D.new()
	visual.mesh = capsule

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.48, 0.9)
	mat.roughness = 0.8
	visual.material_override = mat
	visual.position.y = 0.85
	add_child(visual)

	var shape := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.42
	capsule_shape.height = 1.65
	shape.shape = capsule_shape
	shape.position.y = 0.85
	add_child(shape)

	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0, 1.45, 0)
	add_child(camera_pivot)

	var spring := SpringArm3D.new()
	spring.spring_length = 5.0
	spring.margin = 0.2
	camera_pivot.add_child(spring)

	camera = Camera3D.new()
	camera.position = Vector3.ZERO
	camera.current = true
	spring.add_child(camera)


func _process(delta: float) -> void:
	# Плавный поворот камеры независимо от поворота персонажа
	var weight := 1.0 - exp(-CAMERA_SMOOTHING * delta)

	var current_rotation := camera_pivot.global_rotation
	current_rotation.y = lerp_angle(
		current_rotation.y,
		target_camera_yaw,
		weight
	)
	current_rotation.x = lerp_angle(
		current_rotation.x,
		target_camera_pitch,
		weight
	)

	camera_pivot.global_rotation = current_rotation


func _physics_process(delta: float) -> void:
	throw_timer = maxf(0.0, throw_timer - delta)

	# Прыжок и гравитация
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		jump()

	# Получение направления движения
	var input_dir := Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_back"
	)

	var hud = get_tree().get_first_node_in_group("hud")

	if hud and hud.move_vector.length() > 0.12:
		input_dir = hud.move_vector

	# Горизонтальные направления камеры
	var forward := -camera_pivot.global_basis.z
	var right := camera_pivot.global_basis.x

	forward.y = 0.0
	right.y = 0.0

	forward = forward.normalized()
	right = right.normalized()

	var direction := right * input_dir.x + forward * -input_dir.y

	# Нормализация устраняет преимущество диагонального движения
	if direction.length() > 1.0:
		direction = direction.normalized()

	# Плавное ускорение и торможение
	if direction.length() > 0.05:
		velocity.x = move_toward(
			velocity.x,
			direction.x * SPEED,
			ACCELERATION * delta
		)
		velocity.z = move_toward(
			velocity.z,
			direction.z * SPEED,
			ACCELERATION * delta
		)

		# Поворот персонажа в сторону движения
		var look_target := global_position + direction
		look_at(
			Vector3(look_target.x, global_position.y, look_target.z),
			Vector3.UP
		)
	else:
		velocity.x = move_toward(
			velocity.x,
			0.0,
			DECELERATION * delta
		)
		velocity.z = move_toward(
			velocity.z,
			0.0,
			DECELERATION * delta
		)

	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	# Управление камерой мышью
	if event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			target_camera_yaw -= event.relative.x * MOUSE_SENSITIVITY
			target_camera_pitch -= event.relative.y * MOUSE_SENSITIVITY

			target_camera_pitch = clampf(
				target_camera_pitch,
				CAMERA_MIN_PITCH,
				CAMERA_MAX_PITCH
			)

	# Управление камерой сенсорным экраном
	elif event is InputEventScreenDrag:
		if event.position.x > get_viewport().get_visible_rect().size.x * 0.35:
			target_camera_yaw -= event.relative.x * TOUCH_SENSITIVITY
			target_camera_pitch -= event.relative.y * TOUCH_SENSITIVITY

			target_camera_pitch = clampf(
				target_camera_pitch,
				CAMERA_MIN_PITCH,
				CAMERA_MAX_PITCH
			)

	elif event.is_action_pressed("throw_snowball"):
		throw_snowball()


func jump() -> void:
	if is_on_floor():
		velocity.y = JUMP_VELOCITY


func throw_snowball() -> void:
	if throw_timer > 0.0 or snowballs <= 0:
		return

	throw_timer = THROW_COOLDOWN
	snowballs -= 1

	var ball = SnowballScript.new()
	get_tree().current_scene.add_child(ball)

	var direction := -camera.global_basis.z
	ball.global_position = camera.global_position + direction * 1.0
	ball.velocity = direction * 17.0 + Vector3.UP * 2.2
	ball.owner_player = self

	var hud = get_tree().get_first_node_in_group("hud")
	if hud:
		hud.set_ammo(snowballs)

	await get_tree().create_timer(1.4).timeout

	if is_instance_valid(self):
		snowballs = mini(snowballs + 1, 8)

		if is_instance_valid(hud):
			hud.set_ammo(snowballs)
