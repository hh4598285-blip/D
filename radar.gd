class_name RadarHud
extends Control

var player: Node3D
var police: Node3D
var rivals: Array[Node3D] = []
@export var world_scale := 0.42

func _ready() -> void:
    custom_minimum_size = Vector2(180, 180)
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_delta: float) -> void:
    queue_redraw()

func _draw() -> void:
    var center := size * 0.5
    var radius := minf(size.x, size.y) * 0.46
    draw_circle(center, radius, Color(0.015, 0.035, 0.075, 0.9))
    draw_arc(center, radius, 0.0, TAU, 64, Color(0.0, 0.82, 1.0, 0.85), 2.0)
    draw_arc(center, radius * 0.66, 0.0, TAU, 48, Color(0.0, 0.45, 0.7, 0.35), 1.0)
    if not is_instance_valid(player): return
    _dot(center, radius, player.global_position, Color(0.1, 1.0, 0.75), 5.0)
    if is_instance_valid(police): _dot(center, radius, police.global_position, Color(1.0, 0.15, 0.2), 4.5)
    for rival in rivals:
        if is_instance_valid(rival): _dot(center, radius, rival.global_position, Color(1.0, 0.7, 0.1), 3.5)

func _dot(center: Vector2, radius: float, world_pos: Vector3, color: Color, dot_radius: float) -> void:
    var delta := Vector2(world_pos.x - player.global_position.x, world_pos.z - player.global_position.z)
    var offset := delta * world_scale
    if offset.length() > radius - 7.0: offset = offset.normalized() * (radius - 7.0)
    draw_circle(center + offset, dot_radius, color)
