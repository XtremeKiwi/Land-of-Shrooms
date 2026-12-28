class_name EchoBat
extends Flyer
## Flaps around its target and shrieks: rings of sound fly out in three quick waves.
## The waves turn a little each time, so stay in the gap and move along with it.

const WAVE_COLOR := Color(0.75, 0.6, 1.0)

@export var circle_radius := 7.5
@export var circle_height := 1.6
@export var pause := Vector2(2.0, 3.4)
@export var waves := 3
@export var wave_time := 0.3
## How far every wave is turned from the one before, in degrees.
@export var wave_turn := 9.0

var _time_left := randf_range(1.0, 2.5)
var _angle := randf() * TAU
var _side := 1.0 if randf() < 0.5 else -1.0
var _waves_left := 0


func _fly(target: Node3D, delta: float) -> void:
	_time_left -= delta
	movement.turn_towards(chasing.direction_to(target), delta)
	if _waves_left > 0:
		flight.fly_to(global_position, 1.0, delta)
		if _time_left <= 0.0:
			_shriek(target)
		return
	_angle += _side * delta * movement.sprint_speed / circle_radius
	var spot := target.global_position + Vector3(sin(_angle) * circle_radius, circle_height, cos(_angle) * circle_radius)
	flight.fly_to(spot, movement.sprint_speed, delta)
	if _time_left <= 0.0 and chasing.distance_to(target) < circle_radius * 1.8:
		_waves_left = waves
		_time_left = 0.45
		Shockwave.spawn(self, 1.6, WAVE_COLOR, 0.5, 0.45, false)


func _shriek(target: Node3D) -> void:
	_waves_left -= 1
	var turn := deg_to_rad(wave_turn) * (waves / 2.0 - _waves_left - 0.5) * _side
	attack.attack(self, (target.global_position - global_position).rotated(Vector3.UP, turn))
	_time_left = wave_time
	if _waves_left == 0:
		_time_left = randf_range(pause.x, pause.y)
		_side = -_side
