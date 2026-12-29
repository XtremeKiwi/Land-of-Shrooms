class_name Terrain
extends RefCounted
## Uneven ground for a room, made from a Voronoi map: random points each get a height,
## and every spot takes the height of the nearest point, blended softly with the next ones.
## Slopes are limited afterwards, so everything can walk everywhere.

## Distance between two measured spots, in meters.
const STEP := 1.0
## One Voronoi point for this many square meters.
const AREA_PER_POINT := 55.0
## How sharp the borders between two Voronoi areas are.
const SHARPNESS := 1.3
## The steepest slope: meters up per meter along the grid. Diagonally that is about 35 degrees.
const MAX_SLOPE := 0.5
const SMOOTHING_ROUNDS := 4

var _half := Vector2.ZERO
var _columns := 0
var _rows := 0
var _heights := PackedFloat32Array()


## Half is half the size of the ground. Flat areas become level, for example to build on;
## those in zero_areas end up at height 0, for example in front of doors.
func _init(half: Vector2, max_height: float, flat_areas: Array[Rect2], zero_areas: Array[Rect2],
		rng: RandomNumberGenerator) -> void:
	_half = half
	_columns = roundi(half.x * 2.0 / STEP) + 1
	_rows = roundi(half.y * 2.0 / STEP) + 1
	_heights.resize(_columns * _rows)
	_create_voronoi(max_height, rng)
	for i in SMOOTHING_ROUNDS:
		for area in flat_areas:
			_level(area, _find_lowest(area))
		for area in zero_areas:
			_level(area, 0.0)
		_limit_slopes()


## The height of the ground at a position.
func get_height(x: float, z: float) -> float:
	var column := clampf((x + _half.x) / STEP, 0.0, _columns - 1.001)
	var row := clampf((z + _half.y) / STEP, 0.0, _rows - 1.001)
	var c := int(column)
	var r := int(row)
	var fx := column - c
	var fz := row - r
	var corner := _at(c, r)
	var opposite := _at(c + 1, r + 1)
	# Each square is two triangles, the same two as in the mesh.
	if fx > fz:
		var side := _at(c + 1, r)
		return corner + (side - corner) * fx + (opposite - side) * fz
	var below := _at(c, r + 1)
	return corner + (below - corner) * fz + (opposite - below) * fx


## Creates the ground as a solid object.
func create_body(material: Material) -> StaticBody3D:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	points.resize((_rows - 1) * (_columns - 1) * 6)
	normals.resize(points.size())
	var i := 0
	for r in _rows - 1:
		for c in _columns - 1:
			var corner := _get_point(c, r)
			var next := _get_point(c + 1, r)
			var below := _get_point(c, r + 1)
			var opposite := _get_point(c + 1, r + 1)
			# Two triangles that share no points, because flat shading shows the slopes better.
			var normal := (opposite - corner).cross(next - corner).normalized()
			points[i] = corner
			points[i + 1] = next
			points[i + 2] = opposite
			normals[i] = normal
			normals[i + 1] = normal
			normals[i + 2] = normal
			normal = (below - corner).cross(opposite - corner).normalized()
			points[i + 3] = corner
			points[i + 4] = opposite
			points[i + 5] = below
			normals[i + 3] = normal
			normals[i + 4] = normal
			normals[i + 5] = normal
			i += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)

	var body := StaticBody3D.new()
	body.add_to_group(AvoidanceComponent.TERRAIN_GROUP)
	var collision := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(points)
	collision.shape = shape
	body.add_child(collision)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	body.add_child(mesh_instance)
	return body


func _create_voronoi(max_height: float, rng: RandomNumberGenerator) -> void:
	var points := PackedVector2Array()
	var heights := PackedFloat32Array()
	for i in maxi(roundi(_half.x * _half.y * 4.0 / AREA_PER_POINT), 4):
		var x := rng.randf_range(-_half.x, _half.x)
		heights.append(rng.randf() * max_height)
		points.append(Vector2(x, rng.randf_range(-_half.y, _half.y)))
	var count := points.size()

	for r in _rows:
		for c in _columns:
			var spot := Vector2(c * STEP - _half.x, r * STEP - _half.y)
			var total := 0.0
			var height := 0.0
			for i in count:
				var weight := exp(-spot.distance_to(points[i]) * SHARPNESS)
				total += weight
				height += heights[i] * weight
			_heights[r * _columns + c] = height / total


## Lowers everything that is too steep next to a lower neighbor. Two sweeps reach every spot.
func _limit_slopes() -> void:
	var limit := MAX_SLOPE * STEP
	var i := 0
	for r in _rows:
		for c in _columns:
			var height := _heights[i]
			if c > 0:
				height = minf(height, _heights[i - 1] + limit)
			if r > 0:
				height = minf(height, _heights[i - _columns] + limit)
			_heights[i] = height
			i += 1
	for r in range(_rows - 1, -1, -1):
		for c in range(_columns - 1, -1, -1):
			i -= 1
			var height := _heights[i]
			if c < _columns - 1:
				height = minf(height, _heights[i + 1] + limit)
			if r < _rows - 1:
				height = minf(height, _heights[i + _columns] + limit)
			_heights[i] = height


func _find_lowest(area: Rect2) -> float:
	var lowest := INF
	for spot in _get_spots(area):
		lowest = minf(lowest, _at(spot.x, spot.y))
	return lowest


func _level(area: Rect2, height: float) -> void:
	for spot in _get_spots(area):
		_heights[spot.y * _columns + spot.x] = height


func _get_spots(area: Rect2) -> Array[Vector2i]:
	var spots: Array[Vector2i] = []
	var first := ((area.position + _half) / STEP).floor()
	var last := ((area.end + _half) / STEP).ceil()
	for r in range(maxi(int(first.y), 0), mini(int(last.y), _rows - 1) + 1):
		for c in range(maxi(int(first.x), 0), mini(int(last.x), _columns - 1) + 1):
			spots.append(Vector2i(c, r))
	return spots


func _at(column: int, row: int) -> float:
	return _heights[row * _columns + column]


func _get_point(column: int, row: int) -> Vector3:
	return Vector3(column * STEP - _half.x, _heights[row * _columns + column], row * STEP - _half.y)
