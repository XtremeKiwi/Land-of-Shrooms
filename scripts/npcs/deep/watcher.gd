class_name Watcher
extends AggressiveMob
## A huge eye on a stalk. When it opens wide, a ray of light sweeps over the ground around it.
## Jump over the ray. Between two of them it blinks and looks for a better place.

enum State { WALKING, STARING }

const RAY := Color(1.0, 0.35, 0.3)

@export var pause := Vector2(1.8, 2.8)
@export var ray_length := 17.0
@export var ray_time := 2.4
## Radians per second.
@export var ray_speed := 1.9
@export var warn_time := 0.7

var _state := State.WALKING
var _time_left := randf_range(1.0, 2.4)
var _stare_direction := Vector3.FORWARD
var _way := 1.0

@onready var keeping_distance: KeepDistanceComponent = $KeepDistanceComponent


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	var to_target := chasing.direction_to(target)
	var distance := chasing.distance_to(target)
	if _state == State.STARING:
		movement.move(Vector3.ZERO, false, delta)
		if _time_left < ray_time:
			_stare_direction = _stare_direction.rotated(Vector3.UP, ray_speed * _way * delta)
		movement.face(_stare_direction)
		if _time_left <= 0.0:
			_state = State.WALKING
			_time_left = randf_range(pause.x, pause.y)
		return
	if _time_left <= 0.0 and is_on_floor() and distance < ray_length * 0.85:
		_stare(to_target)
		return
	movement.turn_towards(to_target, delta)
	keep_distance(keeping_distance, target, delta, false)


## Starts next to its target, and goes past it to the other side.
func _stare(to_target: Vector3) -> void:
	_state = State.STARING
	_time_left = ray_time + warn_time
	_way = 1.0 if randf() < 0.5 else -1.0
	_stare_direction = to_target.rotated(Vector3.UP, -_way * 0.9)
	Sounds.play_at(Sounds.SPARKLE, self, 0.6)
	Beam.start_sweep(self, atan2(-_stare_direction.x, -_stare_direction.z), ray_speed * _way, ray_time, ray_length,
			attack.damage, RAY, attack.target_group, warn_time)


func _wants_to_leap(_target: Node3D) -> bool:
	return false
