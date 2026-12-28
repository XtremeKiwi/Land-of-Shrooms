class_name RoomPaths
extends Node
## Knows which tiles of a room are blocked, and finds the way around them.
## Creatures look this up by group, so they also work in places without it.

const GROUP := &"room_paths"
## How closely a straight line is checked for obstacles, in tiles.
const LINE_STEP := 0.25

var _grid := AStarGrid2D.new()
var _tile_size := 2.0


func _init(size: Vector2i, tile_size: float, blocked: Array[Vector2i]) -> void:
	_tile_size = tile_size
	_grid.region = Rect2i(-(size - Vector2i.ONE) / 2, size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for tile in blocked:
		if _grid.is_in_boundsv(tile):
			_grid.set_point_solid(tile)
	add_to_group(GROUP)


## The horizontal direction to walk now to get from one place to another.
## Returns Vector3.ZERO if there is no way.
func find_direction(from: Vector3, to: Vector3) -> Vector3:
	var start := _to_tile(from)
	var goal := _to_tile(to)
	if _is_line_clear(start, goal):
		return _flatten(to - from)
	# Standing on the edge of an obstacle: get off it first.
	if _grid.is_point_solid(_clamp(start)):
		var free := _find_free_tile(start, goal)
		return _flatten(Vector3(free.x, 0.0, free.y) * _tile_size - from)
	# If the goal is on top of something, this leads to the closest reachable tile.
	var path := _grid.get_id_path(_clamp(start), _clamp(goal), true)
	# Skip ahead to the furthest point that can be reached in a straight line.
	for i in range(path.size() - 1, 0, -1):
		if i == 1 or _is_line_clear(start, Vector2(path[i])):
			return _flatten(Vector3(path[i].x, 0.0, path[i].y) * _tile_size - from)
	return Vector3.ZERO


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


func _is_line_clear(from: Vector2, to: Vector2) -> bool:
	var steps := maxi(ceili(from.distance_to(to) / LINE_STEP), 1)
	# Check a little to both sides as well, because creatures are not points.
	var side := (to - from).normalized().orthogonal() * 0.35
	for i in range(1, steps + 1):
		var spot := from.lerp(to, float(i) / steps)
		for offset: Vector2 in [side, -side]:
			var tile := Vector2i((spot + offset).round())
			if _grid.is_in_boundsv(tile) and _grid.is_point_solid(tile):
				return false
	return true


func _to_tile(spot: Vector3) -> Vector2:
	return Vector2(spot.x, spot.z) / _tile_size


func _clamp(tile: Vector2) -> Vector2i:
	return Vector2i(tile.round()).clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)


func _flatten(offset: Vector3) -> Vector3:
	return Vector3(offset.x, 0.0, offset.z).normalized()
