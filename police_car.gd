class_name PoliceCar
extends VehicleBody3D

var target: Node3D
@export var chase_power := 1750.0
@export var steering_limit := 0.46
@export var brake_distance := 9.0

func _physics_process(delta: float) -> void:
    if not is_instance_valid(target):
        engine_force = 0.0
        brake = 20.0
        return
    var local_target := global_transform.affine_inverse() * target.global_position
    var steer_dir := clampf(-local_target.x / maxf(absf(local_target.z), 8.0), -1.0, 1.0)
    steering = move_toward(steering, steer_dir * steering_limit, delta * 1.8)
    var distance := global_position.distance_to(target.global_position)
    var speed_scale := 0.72 if absf(steer_dir) > 0.75 else 1.0
    engine_force = chase_power * speed_scale if distance > 7.0 else 0.0
    brake = 28.0 if distance < brake_distance else 0.0
