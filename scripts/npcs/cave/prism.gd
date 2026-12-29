class_name Prism
extends Flyer
## A floating crystal with one eye. It looks at its target, a red line appears, and a moment
## later a ray of light burns along that line. It does not follow, so just leave the line.

enum State { DRIFTING, AIMING, RESTING }

const LIGHT := Color(0.55, 0.95, 1.0)
const EYE_HEIGHT := 0.55

@export var drift_height := 1.0
@export var pause := Vector2(1.8, 3.0)
@export var aim_time := 0.75
@export var ray_length := 26.0
@export var ray_width := 0.28
@export var rest_time := 0.7

var _state := State.DRIFTING
var _time_left := randf_range(1.0, 2.6)
var _direction := Vector3.FORWARD

@onready var keeping_distance: KeepDistanceComponent = $KeepDistanceComponent
@onready var _shards: Node3D = $Model/Rig/Body/Shards


func _fly(target: Node3D, delta: float) -> void:
	_time_left -= delta
	_shards.rotate_y(delta * (9.0 if _state == State.AIMING else 1.6))
	match _state:
		State.DRIFTING:
			_drift(target, delta)
			if _time_left <= 0.0 and not keeping_distance.is_too_far(chasing.distance_to(target)):
				_aim(target)
		State.AIMING:
			flight.fly_to(global_position, 0.5, delta)
			movement.face(_direction)
			if _time_left <= 0.0:
				Beam.fire(self, global_position + Vector3.UP * EYE_HEIGHT + _direction * 0.5, _direction, ray_length,
						ray_width, attack.damage, LIGHT, attack.target_group)
				_go(State.RESTING, rest_time)
		State.RESTING:
			flight.fly_to(global_position - _direction, 1.5, delta)
			if _time_left <= 0.0:
				_go(State.DRIFTING, randf_range(pause.x, pause.y))


func _drift(target: Node3D, delta: float) -> void:
	var to_target := chasing.direction_to(target)
	var distance := chasing.distance_to(target)
	var direction := to_target if keeping_distance.is_too_far(distance) else keeping_distance.get_direction(to_target, distance, delta)
	var spot := global_position + direction * 2.0
	spot.y = target.global_position.y + drift_height
	flight.fly_to(spot, movement.sprint_speed, delta)
	movement.turn_towards(to_target, delta)


func _aim(target: Node3D) -> void:
	var eye := global_position + Vector3.UP * EYE_HEIGHT
	_direction = (target.global_position + Vector3.UP * 0.6 - eye).normalized()
	Beam.warn(self, eye + _direction * 0.5, _direction, ray_length, aim_time)
	Sounds.play_at(Sounds.SPARKLE, self, 1.5)
	_go(State.AIMING, aim_time)


func _go(state: State, time: float) -> void:
	_state = state
	_time_left = time
