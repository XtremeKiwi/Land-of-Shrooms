class_name ChaseComponent
extends ProximityComponent
## Hunts the nearest object in the target group.
## Only decides where to go; pass the result to a MovementComponent.

## Whoever is in this group also counts for those who hunt the player: a taunting friend, or a decoy.
const DISTRACTIONS := &"distractions"

## Starts chasing when a target is closer than this.
@export var detect_distance := 8.0
## Gives up when the target is farther away than this.
@export var lose_distance := 13.0
## Stops moving this close to the target.
@export var stop_distance := 1.3

## What is being chased, or null.
var target: Node3D = null

## The answer of get_direction() for the current physics frame. Several parts of a creature ask for it.
var _direction := Vector3.ZERO
var _direction_frame := -1


## Notices the nearest target at once, even beyond detect_distance. Useful after being hit.
func alert() -> void:
	target = find_nearest()


func find_nearest() -> Node3D:
	var nearest := super()
	if target_group != &"player":
		return nearest
	var best := _rate(nearest) if nearest else INF
	for distraction: Node3D in get_tree().get_nodes_in_group(DISTRACTIONS):
		var rating := _rate(distraction)
		if rating < best:
			best = rating
			nearest = distraction
	return nearest


## Some draw more attention than others, and seem to be closer.
func _rate(candidate: Node3D) -> float:
	return distance_to(candidate) / (candidate.attention if "attention" in candidate else 1.0)


## Returns the way to the target, around obstacles if the room knows them.
## Returns Vector3.ZERO if there is no target or it is within reach.
func get_direction() -> Vector3:
	var frame := Engine.get_physics_frames()
	# The target can also disappear in the middle of a frame.
	if frame != _direction_frame or (target != null and not is_instance_valid(target)):
		_direction_frame = frame
		_direction = _find_direction()
	return _direction


func _find_direction() -> Vector3:
	var nearest := find_nearest()
	if nearest == null or distance_to(nearest) > (lose_distance if target else detect_distance):
		target = null
		return Vector3.ZERO
	target = nearest

	var offset := target.global_position - body.global_position
	if Vector2(offset.x, offset.z).length() < stop_distance:
		return Vector3.ZERO
	return get_way_to(target)
