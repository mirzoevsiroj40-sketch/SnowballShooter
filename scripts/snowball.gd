extends Area3D

var velocity := Vector3.ZERO
var owner_player: Node
var life := 3.0

func _ready() -> void:
    var mesh_instance := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = 0.22
    mesh.height = 0.44
    mesh_instance.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.98, 0.99, 1.0)
    mat.roughness = 0.7
    mesh_instance.material_override = mat
    add_child(mesh_instance)

    var collision := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 0.22
    collision.shape = sphere
    add_child(collision)
    body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
    life -= delta
    velocity.y -= 9.8 * delta
    global_position += velocity * delta
    if life <= 0.0:
        queue_free()

func _on_body_entered(body: Node3D) -> void:
    if body == owner_player:
        return
    if body.has_method("take_hit"):
        body.take_hit()
    queue_free()
