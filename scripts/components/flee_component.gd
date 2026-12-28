class_name FleeComponent
extends ProximityComponent
## Backs away from anything in the target group that comes too close.
## Only decides where to go; pass the result to a MovementComponent.

## Starts fleeing when a threat is closer than this.
@export var alert_distance := 3.5
## Stops fleeing when the threat is farther away than this.
@export var safe_distance := 6.0

var is_fleeing := false


## Returns the direction away from the nearest threat, or Vector3.ZERO if there is no need to flee.
func get_direction() -> Vector3:
	var threat := find_nearest()
	is_fleeing = threat != null and distance_to(threat) < (safe_distance if is_fleeing else alert_distance)
	if not is_fleeing:
		return Vector3.ZERO
	var away := -direction_to(threat)
	# Directly above or below each other: any direction will do.
	return away if away else Vector3.FORWARD
