class_name GraveBell
extends AggressiveMob
## A heavy bell on a crooked stem. When it tolls, three rings run over the ground, one after
## the other. Jump in the same rhythm.

const SOUND := Color(0.75, 0.55, 1.0)

@export var pause := Vector2(2.4, 3.4)
@export var warn_time := 0.6
@export var tolls := 3
@export var toll_time := 0.62
@export var reach := 15.0
@export var ring_speed := 10.0

var _time_left := randf_range(1.0, 2.2)
var _tolls_left := 0

@onready var _bell: Node3D = $Model/Rig/Body/CapJoint


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	if _tolls_left > 0:
		movement.move(Vector3.ZERO, false, delta)
		if _time_left <= 0.0:
			_toll()
		return
	if _time_left <= 0.0 and is_on_floor() and chasing.distance_to(target) < reach * 0.85:
		_tolls_left = tolls
		_time_left = warn_time
		Shockwave.announce(self, 2.2, warn_time)
		return
	follow(chasing.get_direction() if chasing.distance_to(target) > 4.0 else Vector3.ZERO, delta)


func _toll() -> void:
	_tolls_left -= 1
	_time_left = toll_time if _tolls_left > 0 else randf_range(pause.x, pause.y)
	RingWave.send(self, global_position, reach, ring_speed, attack.damage, SOUND, attack.target_group)
	Sounds.play_at(Sounds.DOOR, self, 0.55, 2.0)
	var tween := create_tween()
	var side := 0.5 if _tolls_left % 2 else -0.5
	tween.tween_property(_bell, "rotation:z", side, 0.12)
	tween.tween_property(_bell, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
