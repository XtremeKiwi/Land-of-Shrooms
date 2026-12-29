class_name WorldQuery
extends RefCounted
## Questions about what is where in the physics world. The source is any node in that world.


## Returns all solid objects within a radius.
static func find_bodies(source: Node3D, center: Vector3, radius: float) -> Array[Node3D]:
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform.origin = center
	var bodies: Array[Node3D] = []
	for hit in source.get_world_3d().direct_space_state.intersect_shape(query, 128):
		bodies.append(hit.collider)
	return bodies


## Returns the ground position below a point, or null. Creatures and pots do not count as ground.
static func find_ground(source: Node3D, point: Vector3, depth := 50.0) -> Variant:
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP, point + Vector3.DOWN * depth)
	query.collision_mask &= ~Pot.LAYER
	var ignored: Array[RID] = []
	while true:
		query.exclude = ignored
		var hit := source.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return null
		if hit.collider is not CharacterBody3D:
			return hit.position
		ignored.append(hit.rid)
	return null


## The ground at a spot. The search starts this much above it. Without any ground it is the spot itself.
static func to_ground(source: Node3D, spot: Vector3, above := 3.0) -> Vector3:
	var ground: Variant = find_ground(source, spot + Vector3.UP * above)
	return ground if ground != null else spot


## Where someone will be soon if they keep walking like now.
static func predict_spot(target: Node3D, seconds: float) -> Vector3:
	var body := target as CharacterBody3D
	if body == null:
		return target.global_position
	return target.global_position + Vector3(body.velocity.x, 0.0, body.velocity.z) * seconds


## Returns the direction away from the surface that a ball touches, or Vector3.ZERO.
## Creatures do not count.
static func find_normal(source: Node3D, center: Vector3, radius: float) -> Vector3:
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform.origin = center
	for attempt in 6:
		var touch := source.get_world_3d().direct_space_state.get_rest_info(query)
		if touch.is_empty():
			return Vector3.ZERO
		var body := instance_from_id(touch.collider_id) as Node
		if body == null or Component.find(body, HealthComponent) == null:
			return touch.normal
		query.exclude = query.exclude + [touch.rid]
	return Vector3.ZERO
