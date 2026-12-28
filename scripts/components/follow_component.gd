class_name FollowComponent
extends ProximityComponent
## Stays near a leader. Only decides where to go; pass the result to a MovementComponent.

## Starts walking when the leader is further away than this, and stops at half of it.
@export var follow_distance := 4.0
## Further away than this counts as lost.
@export var lost_distance := 32.0

var leader: Node3D = null

var _is_walking := false


## Returns Vector3.ZERO when close enough.
func get_direction() -> Vector3:
	if leader == null:
		return Vector3.ZERO
	var distance := distance_to(leader)
	_is_walking = distance > (follow_distance / 2.0 if _is_walking else follow_distance)
	return get_way_to(leader) if _is_walking else Vector3.ZERO


func is_lost() -> bool:
	return leader != null and distance_to(leader) > lost_distance
