class_name PricklePig
extends AggressiveMob
## A hedgehog that bites, and now and then curls up and shoots its spines in all directions.
## They fly low, so jump over them or stand between two.

const WARNING_COLOR := Color(1.0, 0.1, 0.1, 0.9)

@export var spine_count := 14
@export var pause := Vector2(2.6, 4.2)
@export var curl_time := 0.75
## It only does this when its target is within reach of the spines.
@export var burst_distance := 13.0

var _time_left := randf_range(1.5, 3.0)
var _is_curled := false

@onready var spines: ProjectileAttackComponent = $SpineAttackComponent
@onready var _coat: Node3D = $Model/Rig/Body/Coat


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	if _is_curled:
		movement.move(Vector3.ZERO, false, delta)
		if _time_left <= 0.0:
			_burst()
	elif _time_left <= 0.0 and is_on_floor() and chasing.distance_to(target) < burst_distance:
		_curl_up()
	else:
		super(target, delta)


func _wants_to_leap(target: Node3D) -> bool:
	return not _is_curled and super(target)


func _curl_up() -> void:
	_is_curled = true
	_time_left = curl_time
	Shockwave.spawn(self, 2.2, WARNING_COLOR, 0.12, curl_time, false)
	_scale_coat(Vector3(1.35, 1.35, 1.35), curl_time)


func _burst() -> void:
	_is_curled = false
	_time_left = randf_range(pause.x, pause.y)
	spines.fire_ring(self, spine_count, 0.0)
	Shockwave.spawn(self, 1.6, Color(1.0, 0.85, 0.5))
	_scale_coat(Vector3.ONE, 0.25)


func _scale_coat(size: Vector3, time: float) -> void:
	create_tween().tween_property(_coat, "scale", size, time).set_trans(Tween.TRANS_BACK)
