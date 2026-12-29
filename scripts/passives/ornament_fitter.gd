class_name OrnamentFitter
## Moves something that is worn outwards until it sits on the surface of the body,
## so it is visible on every character, whatever the shape of their body or cap.
## It only looks at the shapes when something is put on, so it costs nothing afterwards.

## Closer to the middle than this, it sits on top instead of on the side.
const TOP_RADIUS := 0.06
## How much of it sinks into the surface. 0.5 is half of it.
const SINK := 0.3
## The same for something on top. The tip of a cap is narrow, so less is enough.
const TOP_SINK := 0.1
## How far away the search starts.
const REACH := 3.0


## start is the place it would like to have, in the space of its parent.
static func fit(ornament: Node3D, start: Vector3) -> void:
	ornament.position = start
	var joint: Node3D = ornament.get_parent()
	var box := _get_box(ornament)
	var center := box.get_center()
	var side := Vector3(center.x, 0.0, center.z)
	if side.length() < TOP_RADIUS:
		var top := _find_surface(joint, center + Vector3.UP * REACH, center + Vector3.DOWN * REACH)
		if top != Vector3.INF:
			ornament.position.y += top.y - (box.position.y + box.size.y * TOP_SINK)
		return
	var outwards := side.normalized()
	var spot := _find_surface(joint, center + outwards * REACH, center)
	if spot != Vector3.INF:
		var half := absf(outwards.x) * box.size.x * 0.5 + absf(outwards.z) * box.size.z * 0.5
		ornament.position += spot - center + outwards * half * (1.0 - 2.0 * SINK)


## The first point of the body on the way between two places,
## or Vector3.INF if there is nothing in between.
static func _find_surface(joint: Node3D, from: Vector3, to: Vector3) -> Vector3:
	var nearest := _find_surface_of_joint(joint, from, to)
	# The cap hangs over the body, and would hide what is below it.
	var cap := joint.get_node_or_null("CapJoint") as Node3D
	if cap:
		var to_cap := cap.transform.affine_inverse()
		var point := _find_surface_of_joint(cap, to_cap * from, to_cap * to)
		if point != Vector3.INF:
			point = cap.transform * point
			if nearest == Vector3.INF or from.distance_squared_to(point) < from.distance_squared_to(nearest):
				nearest = point
	return nearest


static func _find_surface_of_joint(joint: Node3D, from: Vector3, to: Vector3) -> Vector3:
	var nearest := Vector3.INF
	for child in joint.get_children():
		# Only the shape of the joint itself. Other ornaments are not part of the body.
		var part := child as MeshInstance3D
		if part == null or part.mesh == null:
			continue
		var to_part := part.transform.affine_inverse()
		var hit := part.mesh.generate_triangle_mesh().intersect_segment(to_part * from, to_part * to)
		if hit.is_empty():
			continue
		var point: Vector3 = part.transform * (hit["position"] as Vector3)
		if nearest == Vector3.INF or from.distance_squared_to(point) < from.distance_squared_to(nearest):
			nearest = point
	return nearest


## How much room it takes, in the space of its parent.
static func _get_box(ornament: Node3D) -> AABB:
	var box := AABB(ornament.position, Vector3.ZERO)
	var is_first := true
	for child in ornament.get_children():
		var part := child as MeshInstance3D
		if part and part.mesh:
			var part_box := ornament.transform * part.transform * part.mesh.get_aabb()
			box = part_box if is_first else box.merge(part_box)
			is_first = false
	return box
