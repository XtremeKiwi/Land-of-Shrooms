class_name WingFlap
extends Node3D
## A wing that beats by itself. The node is the joint at the body.

@export var speed := 30.0
## How far it goes up and down, in degrees.
@export var angle := 45.0
@export var rest_angle := 10.0
## For the wing on the other side.
@export var is_mirrored := false

var _time := 0.0


func _process(delta: float) -> void:
	_time += speed * delta
	var turn := deg_to_rad(rest_angle + sin(_time) * angle)
	rotation.z = -turn if is_mirrored else turn
