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
	var side := _at(c, r + 1)
	return corner + (side - corner) * fz + (opposite - side) * fx


## Creates the ground as a solid object.
func create_body(material: Material) -> StaticBody3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Flat shading shows the slopes better.
	surface.set_smooth_group(-1)
	for r in _rows - 1:
		for c in _columns - 1:
			for corner: Vector2i in [
					Vector2i(c, r), Vector2i(c + 1, r), Vector2i(c + 1, r + 1),
					Vector2i(c, r), Vector2i(c + 1, r + 1), Vector2i(c, r + 1)]:
				surface.add_vertex(Vector3(
					corner.x * STEP - _half.x, _at(corner.x, corner.y), corner.y * STEP - _half.y))
	surface.generate_normals()
	var mesh := surface.commit()
	mesh.surface_set_material(0, material)

	var body := StaticBody3D.new()
	body.add_to_group(AvoidanceComponent.TERRAIN_GROUP)
	var collision := CollisionShape3D.new()
	collision.shape = mesh.create_trimesh_shape()
	body.add_child(collision)
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	body.add_child(mesh_instance)
	return body


func _create_voronoi(max_height: float, rng: RandomNumberGenerator) -> void:
	var points: Array[Vector3] = []
	for i in maxi(roundi(_half.x * _half.y * 4.0 / AREA_PER_POINT), 4):
		points.append(Vector3(
			rng.randf_range(-_half.x, _half.x), rng.randf() * max_height, rng.randf_range(-_half.y, _half.y)))

	for r in _rows:
		for c in _columns:
			var spot := Vector2(c * STEP - _half.x, r * STEP - _half.y)
			var distances := PackedFloat32Array()
			var nearest := INF
			for point in points:
				var distance := spot.distance_to(Vector2(point.x, point.z))
				distances.append(distance)
				nearest = minf(nearest, distance)
			var total := 0.0
			var height := 0.0
			for i in points.size():
				var weight := exp((nearest - distances[i]) * SHARPNESS)
				total += weight
				height += points[i].y * weight
			_heights[r * _columns + c] = height / total


## Lowers everything that is too steep next to a lower neighbor. Two sweeps reach every spot.
func _limit_slopes() -> void:
	var limit := MAX_SLOPE * STEP
	for r in _rows:
		for c in _columns:
			if c > 0:
				_lower(c, r, _at(c - 1, r) + limit)
			if r > 0:
				_lower(c, r, _at(c, r - 1) + limit)
	for r in range(_rows - 1, -1, -1):
		for c in range(_columns - 1, -1, -1):
			if c < _columns - 1:
				_lower(c, r, _at(c + 1, r) + limit)
			if r < _rows - 1:
				_lower(c, r, _at(c, r + 1) + limit)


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


func _lower(column: int, row: int, height: float) -> void:
	var index := row * _columns + column
	_heights[index] = minf(_heights[index], height)
