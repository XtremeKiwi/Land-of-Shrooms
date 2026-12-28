class_name ProximityComponent
extends Component
## Base for components that react to the nearest object in a group.

## The group to look for.
@export var target_group := &"player"

@onready var body: Node3D = get_parent()


## Pictures in menus and on the screen are in a world of their own, and do not count.
func find_nearest() -> Node3D:
	var nearest: Node3D = null
	var world := body.get_world_3d()
	for candidate: Node3D in get_tree().get_nodes_in_group(target_group):
		if candidate == body or candidate.get_world_3d() != world:
			continue
		if nearest == null or _rate(candidate) < _rate(nearest):
			nearest = candidate
	return nearest


## Override this if something else than the distance matters too. Lower is better.
func _rate(candidate: Node3D) -> float:
	return distance_to(candidate)


func distance_to(object: Node3D) -> float:
	return body.global_position.distance_to(object.global_position)


## The horizontal direction towards an object, or Vector3.ZERO if it is straight above or below.
func direction_to(object: Node3D) -> Vector3:
	var offset := object.global_position - body.global_position
	offset.y = 0.0
	return offset.normalized() if offset.length() > 0.01 else Vector3.ZERO


## Returns the way to an object, around obstacles if the room knows them.
func get_way_to(object: Node3D) -> Vector3:
	var paths := _get_paths()
	return paths.find_direction(body.global_position, object.global_position) if paths else direction_to(object)


## Whether get_way_to() already leads around obstacles.
func knows_the_way() -> bool:
	return _get_paths() != null


func _get_paths() -> RoomPaths:
	return get_tree().get_first_node_in_group(RoomPaths.GROUP)
