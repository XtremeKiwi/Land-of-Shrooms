class_name DuskMoth
extends Flyer
## Flutters in circles above its target, then stops for a moment and dives right through it.

enum State { CIRCLING, AIMING, DIVING }

@export var circle_radius := 5.5
@export var circle_height := 2.3
@export var circle_time := Vector2(1.6, 3.0)
@export var aim_time := 0.42
@export var dive_speed := 17.0
@export var dive_time := 0.62

var _state := State.CIRCLING
var _time_left := randf_range(1.0, 2.5)
var _angle := randf() * TAU
var _side := 1.0 if randf() < 0.5 else -1.0
var _dive_direction := Vector3.FORWARD


func _fly(target: Node3D, delta: float) -> void:
	_time_left -= delta
	match _state:
		State.CIRCLING:
			_angle += _side * delta * movement.sprint_speed / circle_radius
			var spot := target.global_position + Vector3(sin(_angle) * circle_radius, circle_height, cos(_angle) * circle_radius)
			flight.fly_to(spot, movement.sprint_speed, delta)
			movement.turn_towards(chasing.direction_to(target), delta)
			if _time_left <= 0.0 and chasing.distance_to(target) < circle_radius * 2.0:
				_go(State.AIMING, aim_time)
		State.AIMING:
			flight.fly_to(global_position + Vector3.UP * 0.5, 2.0, delta)
			movement.turn_towards(chasing.direction_to(target), delta * 2.0)
			if _time_left <= 0.0:
				_dive_direction = (target.global_position + Vector3.UP * 0.2 - global_position).normalized()
				(attack as TouchAttackComponent).touch(self, _dive_direction, dive_time)
				_go(State.DIVING, dive_time)
		State.DIVING:
			# Pulls up again halfway.
			var up := 0.0 if _time_left > dive_time * 0.45 else 0.7
			flight.fly_along((_dive_direction + Vector3.UP * up).normalized(), dive_speed, delta)
			if _time_left <= 0.0:
				_angle = atan2(global_position.x - target.global_position.x, global_position.z - target.global_position.z)
				_go(State.CIRCLING, randf_range(circle_time.x, circle_time.y))


func _go(state: State, time: float) -> void:
	_state = state
	_time_left = time
