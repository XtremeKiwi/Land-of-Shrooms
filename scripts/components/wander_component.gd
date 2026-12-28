class_name WanderComponent
extends Component
## Roams like a grazing animal: walks a little in a random direction, rests, repeats.
## Only decides where to go; pass the result to a MovementComponent.

@export var min_walk_time := 1.0
@export var max_walk_time := 3.5
@export var min_rest_time := 0.8
@export var max_rest_time := 3.5
## How sharply the animal can change direction between walks, in degrees.
@export_range(0.0, 180.0) var max_turn := 110.0

## The current walking direction. Change it to steer, e.g. around an obstacle.
var heading := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)

var _walking := false
# A random first rest keeps a group from moving in sync.
var _time_left := randf_range(0.0, 2.0)


## Returns the direction to walk this frame, or Vector3.ZERO while resting.
func get_direction(delta: float) -> Vector3:
	_time_left -= delta
	if _time_left <= 0.0:
		if _walking:
			rest()
		else:
			_start_walking()
	return heading if _walking else Vector3.ZERO


## Stops and rests for a random time.
func rest() -> void:
	_walking = false
	_time_left = randf_range(min_rest_time, max_rest_time)


func _start_walking() -> void:
	_walking = true
	_time_left = randf_range(min_walk_time, max_walk_time)
	heading = heading.rotated(Vector3.UP, deg_to_rad(randf_range(-max_turn, max_turn)))
