class_name TrafficCar
extends VehicleBody3D

var route_axis := Vector3(1, 0, 0)
var start_pos := Vector3.ZERO
var travel_sign := 1.0
@export var cruise_power := 620.0
@export var steering_strength := 0.34

func _ready() -> void:
    start_pos = global_position
    if route_axis.length() < 0.1: route_axis = Vector3(1, 0, 0)
    route_axis = route_axis.normalized()

func _physics_process(delta: float) -> void:
    var desired_dir := route_axis * travel_sign
    var local_dir := global_transform.basis.inverse() * desired_dir
    var steer_target := clampf(-local_dir.x * 1.8, -1.0, 1.0)
    steering = move_toward(steering, steer_target * steering_strength, delta * 1.1)
    engine_force = cruise_power
    brake = 0.0
    var distance_on_axis := (global_position - start_pos).dot(route_axis)
    if absf(distance_on_axis) > 105.0:
        travel_sign *= -1.0
        start_pos = global_position
