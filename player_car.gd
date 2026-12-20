class_name PlayerCar
extends VehicleBody3D

@export var engine_power: float = 1900.0
@export var brake_power: float = 55.0
@export var steering_limit: float = 0.5
@export var nitro_capacity: float = 5.0
@export var nitro_boost: float = 1.85
@export var drift_grip: float = 1.8

var nitro_left: float = 5.0
var nitro_active := false
var touch := {
    "accelerate": false,
    "brake": false,
    "steer_left": false,
    "steer_right": false,
    "nitro": false,
    "handbrake": false
}

func activate_nitro() -> void:
    set_touch_control("nitro", true)

func set_touch_control(action: String, pressed: bool) -> void:
    if touch.has(action):
        touch[action] = pressed

func _physics_process(delta: float) -> void:
    var throttle := Input.get_action_strength("accelerate") - Input.get_action_strength("brake")
    if touch["accelerate"]:
        throttle = maxf(throttle, 1.0)
    if touch["brake"]:
        throttle = minf(throttle, -1.0)

    var steer := Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
    if touch["steer_left"]:
        steer = maxf(steer, 1.0)
    if touch["steer_right"]:
        steer = minf(steer, -1.0)

    var handbrake_pressed: bool = Input.is_action_pressed("handbrake") or bool(touch["handbrake"])
    var nitro_pressed: bool = Input.is_action_pressed("nitro") or bool(touch["nitro"])

    steering = move_toward(steering, steer * steering_limit, delta * 2.8)

    var speed_factor := clampf(linear_velocity.length() / 22.0, 0.25, 1.0)
    if handbrake_pressed:
        steering = move_toward(steering, steer * steering_limit * 1.35, delta * 4.0)
        brake = brake_power * 0.55
        for wheel in get_children():
            if wheel is VehicleWheel3D:
                (wheel as VehicleWheel3D).wheel_friction_slip = drift_grip
    else:
        brake = brake_power * 0.8 if throttle < -0.05 else 0.0
        for wheel in get_children():
            if wheel is VehicleWheel3D:
                (wheel as VehicleWheel3D).wheel_friction_slip = 3.7

    engine_force = throttle * engine_power

    if nitro_pressed and nitro_left > 0.0 and throttle > 0.0:
        engine_force *= nitro_boost
        nitro_left = maxf(0.0, nitro_left - delta * 0.7)
        nitro_active = true
    else:
        nitro_active = false
        nitro_left = minf(nitro_capacity, nitro_left + delta * 0.22)

func add_nitro(amount: float) -> void:
    nitro_left = minf(nitro_capacity, nitro_left + amount / 20.0)

func get_nitro_ratio() -> float:
    return clampf(nitro_left / maxf(nitro_capacity, 0.01), 0.0, 1.0)
