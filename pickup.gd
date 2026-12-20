class_name Pickup
extends Area3D

signal collected(kind: String, amount: int)

@export_enum("credits", "nitro") var kind := "credits"
@export var amount := 250
@export var spin_speed := 1.8
var bob_phase := 0.0
var base_y := 1.15

func _ready() -> void:
    monitoring = true
    monitorable = true
    collision_layer = 0
    collision_mask = 1

    var visual := MeshInstance3D.new()
    if kind == "credits":
        var mesh := CylinderMesh.new()
        mesh.top_radius = 0.48
        mesh.bottom_radius = 0.48
        mesh.height = 0.12
        visual.mesh = mesh
    else:
        var mesh := SphereMesh.new()
        mesh.radius = 0.48
        mesh.height = 0.96
        visual.mesh = mesh

    var material := StandardMaterial3D.new()
    material.albedo_color = Color(1.0, 0.72, 0.08) if kind == "credits" else Color(0.0, 0.88, 1.0)
    material.emission_enabled = true
    material.emission = material.albedo_color
    material.emission_energy_multiplier = 2.2
    visual.material_override = material
    add_child(visual)

    var collision := CollisionShape3D.new()
    var shape := SphereShape3D.new()
    shape.radius = 1.35
    collision.shape = shape
    add_child(collision)

    base_y = position.y
    body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
    rotate_y(spin_speed * delta)
    bob_phase += delta * 2.4
    position.y = base_y + sin(bob_phase) * 0.18

func _on_body_entered(body: Node3D) -> void:
    if body.is_in_group("player"):
        collected.emit(kind, amount)
        queue_free()
