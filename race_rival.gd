class_name RaceRival
extends VehicleBody3D

var route: Array[Vector3] = []
var checkpoint_index := 0
var finished := false
@export var engine_power := 1150.0
@export var steering_limit := 0.42
@export var checkpoint_radius := 11.0

func _physics_process(delta: float) -> void:
    if finished or route.is_empty():
        engine_force = 0.0
        brake = 12.0
        return
    var target := route[checkpoint_index]
    var local_target := global_transform.affine_inverse() * target
    var steer_dir := clampf(-local_target.x / maxf(absf(local_target.z), 8.0), -1.0, 1.0)
    steering = move_toward(steering, steer_dir * steering_limit, delta * 1.7)
    var corner_slowdown := 0.72 if absf(steer_dir) > 0.65 else 1.0
    engine_force = engine_power * corner_slowdown
    brake = 20.0 if absf(steer_dir) > 0.92 else 0.0
    if global_position.distance_to(target) < checkpoint_radius:
        checkpoint_index += 1
        if checkpoint_index >= route.size():
            finished = true
            engine_force = 0.0
            brake = 35.0

func get_progress() -> int:
    return checkpoint_index
