class_name LavaBridge
extends StaticBody3D
## A low arch of black stone over a river of lava. It goes along the x axis.

const HEIGHT := 0.62
const WIDTH := 3.8
const DEPTH := 0.5
const PARTS := 9
const STONE := Color(0.4, 0.37, 0.42)


## Half the length, from the middle to one end.
@export var half_length := 3.85
## Every number gives slightly different stones.
@export var number := 1


func _ready() -> void:
	collision_layer = RoomBuilder.SCENERY_LAYERS
	add_to_group(AvoidanceComponent.TERRAIN_GROUP)
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	var corners := PackedVector3Array()
	var shape := ShapeBuilder.new()
	shape.faceted = true
	shape.top_color = STONE.lightened(0.08)
	for i in PARTS + 1:
		var share := i / float(PARTS) * 2.0 - 1.0
		var top := _get_height(share)
		for side: float in [-0.5, 0.5]:
			corners.append(Vector3(share * half_length, top, side * WIDTH))
			corners.append(Vector3(share * half_length, -DEPTH, side * WIDTH))
	for i in PARTS:
		# One long slab for each part, none of them quite in line with the others.
		var from := i / float(PARTS) * 2.0 - 1.0
		var to := (i + 1) / float(PARTS) * 2.0 - 1.0
		var start := Vector3(from * half_length, _get_height(from), 0.0)
		var end := Vector3(to * half_length, _get_height(to), 0.0)
		var slab := BoxMesh.new()
		slab.size = Vector3(start.distance_to(end) * 0.97, 0.34, WIDTH + rng.randf_range(-0.35, 0.25))
		var turn := Basis(Vector3.BACK, atan2(end.y - start.y, end.x - start.x)) * Basis(Vector3.UP, rng.randf_range(-0.03, 0.03))
		shape.add(slab, Transform3D(turn, (start + end) / 2.0 - turn.y * 0.17 + Vector3.BACK * rng.randf_range(-0.12,
				0.12)), STONE.darkened(rng.randf() * 0.2))
	# Rocks along both sides show from afar where to cross.
	for i in 6:
		var share := (i / 2) * 0.7 - 0.7
		var size := rng.randf_range(0.2, 0.34)
		var spot := Vector3(share * half_length, _get_height(share) + size * 0.2, (i % 2 * 2 - 1) * WIDTH * 0.49)
		shape.add(ShapeBuilder.ball(6, 4), ShapeBuilder.at(spot, Vector3(size, size * 1.2, size)), STONE.darkened(0.15), 0.25)
	var collision := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	hull.points = corners
	collision.shape = hull
	add_child(collision)
	var visual := MeshInstance3D.new()
	visual.mesh = shape.build(0.0, NatureShapes.get_cave_material())
	add_child(visual)


func _get_height(share: float) -> float:
	return HEIGHT * (1.0 - share * share) - 0.02
