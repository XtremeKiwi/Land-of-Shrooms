class_name ProximityComponent
extends Component
## Base for components that react to the nearest object in a group.

## The group to look for.
@export var target_group := &"player"

## The way around obstacles is only looked up again after this many physics frames, a tenth
## of a second. Nobody can see the difference, and it is most of the work of a creature.
const FRAMES_PER_WAY := 6

var _waypoint := Vector3.ZERO
var _is_way_straight := true
var _way_target: Node3D = null
var _next_way_frame := 0

@onready var body: Node3D = get_parent()


## Pictures in menus and on the screen are in a world of their own, and do not count.
func find_nearest() -> Node3D:
	var nearest: Node3D = null
	var best := INF
	var world := body.get_world_3d()
	for candidate: Node3D in get_tree().get_nodes_in_group(target_group):
		if candidate == body or candidate.get_world_3d() != world:
			continue
		var rating := _rate(candidate)
		if rating < best:
			best = rating
			nearest = candidate
	return nearest


## Override this if something else than the distance matters too. Lower is better.
func _rate(candidate: Node3D) -> float:
	return distance_to(candidate)


func distance_to(object: Node3D) -> float:
	return body.global_position.distance_to(object.global_position)


## The horizontal direction towards an object, or Vector3.ZERO if it is straight above or below.
func direction_to(object: Node3D) -> Vector3:
	return _direction_to_spot(object.global_position)


func _direction_to_spot(spot: Vector3) -> Vector3:
	var offset := spot - body.global_position
	offset.y = 0.0
	return offset.normalized() if offset.length() > 0.01 else Vector3.ZERO


## Returns the way to an object, around obstacles if the room knows them.
func get_way_to(object: Node3D) -> Vector3:
	var paths := _get_paths()
	if paths == null:
		return direction_to(object)
	var frame := Engine.get_physics_frames()
	if frame >= _next_way_frame or object != _way_target or _has_reached_waypoint():
		_next_way_frame = frame + FRAMES_PER_WAY
		_way_target = object
		_waypoint = paths.find_waypoint(body.global_position, object.global_position)
		_is_way_straight = _waypoint == object.global_position
	return direction_to(object) if _is_way_straight else _direction_to_spot(_waypoint)


func _has_reached_waypoint() -> bool:
	return not _is_way_straight and Vector2(_waypoint.x - body.global_position.x, _waypoint.z - body.global_position.z).length() < 0.4


## Whether get_way_to() already leads around obstacles.
func knows_the_way() -> bool:
	return _get_paths() != null


func _get_paths() -> RoomPaths:
	return get_tree().get_first_node_in_group(RoomPaths.GROUP)
