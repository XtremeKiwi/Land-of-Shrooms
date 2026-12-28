class_name Pebblin
extends AggressiveMob
## A small stone that runs with its friends. When it is close it tucks in its head and
## throws its whole body at its target.

@export var tackle_distance := 4.0
@export var rest_time := 0.5

var _rest_left := 0.0


func _fight(target: Node3D, delta: float) -> void:
	_rest_left -= delta
	if _rest_left > 0.0:
		movement.move(Vector3.ZERO, false, delta)
		return
	if chasing.distance_to(target) < tackle_distance and is_on_floor() and attack.attack(self, chasing.direction_to(target)):
		movement.face(chasing.direction_to(target))
		_rest_left = attack.windup + rest_time
		return
	follow(chasing.get_direction(), delta)


## Turns once around itself on the way.
func _play_attack() -> void:
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(model, "rotation:x", -TAU, attack.windup + 0.1)
	tween.tween_property(model, "rotation:x", 0.0, 0.0)
