class_name RoomPaths
extends Node
## Knows which tiles of a room are blocked, and finds the way around them.
## Creatures look this up by group, so they also work in places without it.

const GROUP := &"room_paths"
## How closely a straight line is checked for obstacles, in tiles.
const LINE_STEP := 0.25
## Creatures are not points: this much to both sides has to be free too, in tiles.
const HALF_WIDTH := 0.35

var _grid := AStarGrid2D.new()
var _tile_size := 2.0
var _first := Vector2i.ZERO
var _columns := 0
## 1 for every blocked tile, row by row. Much faster to read than the grid, and lines need it a lot.
var _solid := PackedByteArray()


func _init(size: Vector2i, tile_size: float, blocked: Array[Vector2i]) -> void:
	_tile_size = tile_size
	_first = -(size - Vector2i.ONE) / 2
	_columns = size.x
	_solid.resize(size.x * size.y)
	_grid.region = Rect2i(_first, size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for tile in blocked:
		if _grid.is_in_boundsv(tile):
			_grid.set_point_solid(tile)
			_solid[(tile.y - _first.y) * _columns + tile.x - _first.x] = 1
	add_to_group(GROUP)


## The spot to walk to in a straight line, to get from one place to another. If nothing is
## in the way, that is the goal itself. Returns where it started if there is no way.
func find_waypoint(from: Vector3, to: Vector3) -> Vector3:
	var start := _to_tile(from)
	var goal := _to_tile(to)
	if _is_line_clear(start, goal):
		return to
	# Standing on the edge of an obstacle: get off it first.
	if _grid.is_point_solid(_clamp(start)):
		return _to_spot(_find_free_tile(start, goal))
	# If the goal is on top of something, this leads to the closest reachable tile.
	var path := _grid.get_id_path(_clamp(start), _clamp(goal), true)
	# Skip ahead to the furthest point that can be reached in a straight line.
	for i in range(path.size() - 1, 0, -1):
		if i == 1 or _is_line_clear(start, Vector2(path[i])):
			return _to_spot(path[i])
	return from


## The closest tile without an obstacle. Of equally close ones, the one nearest to the goal.
func _find_free_tile(start: Vector2, goal: Vector2) -> Vector2:
	var best := start
	var best_distance := INF
	var center := _clamp(start)
	for x in range(-3, 4):
		for y in range(-3, 4):
			var tile := center + Vector2i(x, y)
			if not _grid.is_in_boundsv(tile) or _grid.is_point_solid(tile):
				continue
			var distance := start.distance_to(tile) + goal.distance_to(tile) * 0.05
			if distance < best_distance:
				best_distance = distance
				best = tile
	return best


## This runs more often than anything else in here, so it is written to be fast.
func _is_line_clear(from: Vector2, to: Vector2) -> bool:
	var way := to - from
	var steps := maxi(ceili(way.length() / LINE_STEP), 1)
	var step := way / steps
	var side := way.normalized().orthogonal() * HALF_WIDTH
	# From here on, tile (0, 0) is the first one, and rounding is adding a half and cutting it off.
	var spot := from - Vector2(_first) + Vector2(0.5, 0.5)
	var count := _solid.size()
	for i in steps:
		spot += step
		var index := int(spot.y + side.y) * _columns + int(spot.x + side.x)
		if index >= 0 and index < count and _solid[index]:
			return false
		index = int(spot.y - side.y) * _columns + int(spot.x - side.x)
		if index >= 0 and index < count and _solid[index]:
			return false
	return true


func _to_tile(spot: Vector3) -> Vector2:
	return Vector2(spot.x, spot.z) / _tile_size


func _to_spot(tile: Vector2) -> Vector3:
	return Vector3(tile.x, 0.0, tile.y) * _tile_size


func _clamp(tile: Vector2) -> Vector2i:
	return Vector2i(tile.round()).clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)
