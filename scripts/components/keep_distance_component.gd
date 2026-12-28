class_name KeepDistanceComponent
extends Component
## Footwork for creatures that shoot: they walk sideways and back away when something comes close.
## Only decides where to go; pass the result to a MovementComponent.

## Backs away when the target is closer than this.
@export var minimum_distance := 6.0
## Too far away to fight when the target is further than this.
@export var maximum_distance := 13.0

var _side := 1.0
var _time_to_turn := 0.0


## Returns the direction to walk, for a target in the given direction and at the given distance.
func get_direction(to_target: Vector3, distance: float, delta: float) -> Vector3:
	_time_to_turn -= delta
	if _time_to_turn <= 0.0:
		_time_to_turn = randf_range(1.0, 2.5)
		_side = -_side
	var direction := to_target.cross(Vector3.UP) * _side
	if is_too_close(distance):
		direction -= to_target
	return direction.normalized()


func is_too_close(distance: float) -> bool:
	return distance < minimum_distance


func is_too_far(distance: float) -> bool:
	return distance > maximum_distance
