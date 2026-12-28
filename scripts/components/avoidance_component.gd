class_name AvoidanceComponent
extends Component
## Steers a CharacterBody3D around ledges, damage zones and other bodies.

## How far ahead to look.
@export var look_ahead := 1.0
## Room to keep around the body.
@export var clearance := 0.5
## The deepest drop that still counts as ground.
@export var max_drop := 0.5

## Turns to try, in degrees, from the smallest detour to the largest.
const TURNS: Array[float] = [30.0, 60.0, 90.0, 120.0, 150.0]
## Uneven ground is in this group, so slopes do not count as obstacles.
const TERRAIN_GROUP := &"terrain"
## The steepest terrain to expect: this many meters up per meter forward.
const MAX_SLOPE := 0.8
## After this many physics frames without an obstacle, a detour is over.
const DETOUR_MEMORY := 30

## The side chosen for the current detour: 1 or -1, or 0 when the way is clear.
var _detour_side := 0.0
var _last_blocked_frame := 0

@onready var body: CharacterBody3D = get_parent()


## Returns the safe direction closest to the wanted one, or Vector3.ZERO if boxed in.
## An ignored body is not treated as an obstacle, e.g. the target of a chase.
func get_safe_direction(wanted: Vector3, ignored: Node3D = null) -> Vector3:
	if wanted.is_zero_approx():
		return Vector3.ZERO
	var frame := Engine.get_physics_frames()
	if is_safe(wanted, ignored):
		if frame - _last_blocked_frame > DETOUR_MEMORY:
			_detour_side = 0.0
		return wanted
	_last_blocked_frame = frame

	# Keep to one side during a detour. Switching sides would get it stuck behind wide obstacles.
	if _detour_side:
		var direction := _find_turn(wanted, [_detour_side], ignored)
		if direction:
			return direction
	return _find_turn(wanted, [1.0, -1.0], ignored)


## Returns the smallest turn to one of the given sides that is safe, or Vector3.ZERO.
func _find_turn(wanted: Vector3, sides: Array[float], ignored: Node3D) -> Vector3:
	for turn in TURNS:
		for side in sides:
			var direction := wanted.rotated(Vector3.UP, deg_to_rad(turn * side))
			if is_safe(direction, ignored):
				_detour_side = side
				return direction
	return -wanted if is_safe(-wanted, ignored) else Vector3.ZERO


func is_safe(direction: Vector3, ignored: Node3D = null) -> bool:
	var forward := direction.normalized()
	var point := body.global_position + forward * look_ahead
	var side := forward.cross(Vector3.UP) * clearance
	# Check both sides too, so the body does not walk right along a ledge.
	if _find_ground(point + side).is_empty() or _find_ground(point - side).is_empty():
		return false
	var ground := _find_ground(point)
	return not ground.is_empty() and not _is_blocked(ground.position, ground.collider, ignored)


## Looks for ground that can be walked to, up or down a slope. Empty if there is none.
func _find_ground(point: Vector3) -> Dictionary:
	var climb := look_ahead * MAX_SLOPE + 0.3
	var query := PhysicsRayQueryParameters3D.create(
		point + Vector3.UP * climb, point + Vector3.DOWN * maxf(max_drop, climb), body.collision_mask, [body.get_rid()])
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return hit
	# Terrain may slope. Anything else that is higher or lower is a step or an edge.
	var is_terrain: bool = hit.collider.is_in_group(TERRAIN_GROUP)
	if not is_terrain and absf(hit.position.y - point.y) > max_drop:
		return {}
	return hit


func _is_blocked(ground_point: Vector3, ground: Object, ignored: Node3D) -> bool:
	var sphere := SphereShape3D.new()
	sphere.radius = clearance
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	# Lifted slightly, so the ground itself does not count as an obstacle.
	query.transform.origin = ground_point + Vector3.UP * (clearance + 0.1)
	query.collide_with_areas = true
	query.exclude = [body.get_rid()]
	for hit in body.get_world_3d().direct_space_state.intersect_shape(query):
		if hit.collider == ignored or hit.collider == ground or hit.collider.is_in_group(TERRAIN_GROUP):
			continue
		if hit.collider is PhysicsBody3D or hit.collider is DamageZone or hit.collider is BearTrap:
			return true
	return false
