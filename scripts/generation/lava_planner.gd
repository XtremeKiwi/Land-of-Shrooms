class_name LavaPlanner
extends RefCounted
## Decides where lava flows through a room, before anything else gets a place there.
## Every river goes from one wall to another, and always has at least one bridge.

## Half the width of a river.
const NARROW := 1.35
const WIDE := 1.95
const STEP := 1.0
## A bridge for every so many meters.
const BRIDGE_DISTANCE := 17.0
## How far bridges reach over both banks.
const BRIDGE_REACH := 1.9
## Free space between two rivers.
const RIVER_DISTANCE := 7.0
## Closer than this to a wall there is no space to walk around, so a river leaves it within so many steps.
const NEAR_WALL := 3.6
const MAX_NEAR_WALL := 9

var _shape: RoomShape
var _rng: RandomNumberGenerator
## Tells whether a spot has to stay free.
var _is_reserved: Callable


class River:
	var points := PackedVector2Array()
	var widths := PackedFloat32Array()
	## The middle of each bridge, and the direction across the river.
	var bridges: Array[Transform2D] = []


func _init(shape: RoomShape, rng: RandomNumberGenerator, is_reserved: Callable) -> void:
	_shape = shape
	_rng = rng
	_is_reserved = is_reserved


## A river that stays this far away from the middle of the room, or null if none fits.
func plan_river(center_distance: float, others: Array[River]) -> River:
	for attempt in 70:
		var points := _roll_line(center_distance)
		if _is_good(points, center_distance, others):
			return _finish(points)
	return null


## Straight past the middle at first, in a random direction, from one wall to the other. Then it is bent.
func _roll_line(center_distance: float) -> PackedVector2Array:
	var way := Vector2.from_angle(_rng.randf() * TAU)
	var out := way.orthogonal()
	var reach := _find_wall(Vector2.ZERO, out)
	var middle := out * _rng.randf_range(center_distance + WIDE, maxf(reach * 0.72, center_distance + WIDE + 1.0))
	if _shape.get_distance_to_wall(middle) < NEAR_WALL:
		return []
	var start := middle - way * (_find_wall(middle, -way) + 1.6)
	var end := middle + way * (_find_wall(middle, way) + 1.6)
	var curve := Curve2D.new()
	# Bent around the middle of the room, or away from it.
	var bend := out * _rng.randf_range(-0.22, 0.12) * start.distance_to(end)
	curve.add_point(start + bend * 0.6, Vector2.ZERO, way * 3.0)
	curve.add_point(middle, -way * middle.distance_to(start) * 0.4, way * middle.distance_to(end) * 0.4)
	curve.add_point(end + bend * _rng.randf_range(0.2, 0.9), -way * 3.0)
	var length := curve.get_baked_length()
	var points := PackedVector2Array()
	var wave := _rng.randf() * TAU
	for i in ceili(length / STEP) + 1:
		var spot := curve.sample_baked(minf(i * STEP, length))
		var next := curve.sample_baked(minf(i * STEP + 0.5, length)) - curve.sample_baked(maxf(i * STEP - 0.5, 0.0))
		points.append(spot + next.normalized().orthogonal() * sin(i * STEP * 0.42 + wave) * 0.6)
	return points


## How far it is from a spot to the outline of the room.
func _find_wall(spot: Vector2, way: Vector2) -> float:
	var distance := 0.0
	while distance < 80.0 and _shape.get_distance_to_wall(spot + way * distance) > 0.0:
		distance += 0.5
	return distance


func _is_good(points: PackedVector2Array, center_distance: float, others: Array[River]) -> bool:
	if points.size() < 14:
		return false
	# It must not run along a wall, or leave the room in the middle.
	var first := points.size()
	var last := 0
	for i in points.size():
		if _shape.get_distance_to_wall(points[i]) > NEAR_WALL:
			first = mini(first, i)
			last = i
	if first > MAX_NEAR_WALL or last < points.size() - MAX_NEAR_WALL:
		return false
	for i in points.size():
		var spot := points[i]
		if spot.length() < center_distance + WIDE or _is_reserved.call(spot):
			return false
		if i > first and i < last and _shape.get_distance_to_wall(spot) < NEAR_WALL:
			return false
		for river in others:
			for other in river.points:
				if spot.distance_to(other) < RIVER_DISTANCE:
					return false
	return true


func _finish(points: PackedVector2Array) -> River:
	var river := River.new()
	river.points = points
	var base := _rng.randf_range(NARROW, WIDE)
	var shift := _rng.randf() * TAU
	for i in points.size():
		river.widths.append(clampf(base + sin(i * 0.5 + shift) * 0.28, NARROW, WIDE))
	# Bridges are where the river is inside the room, spread out over its length.
	var inside: Array[int] = []
	for i in points.size():
		if _shape.get_distance_to_wall(points[i]) > 3.4:
			inside.append(i)
	var count := maxi(roundi(inside.size() * STEP / BRIDGE_DISTANCE), 1)
	for i in count:
		var share := (i + _rng.randf_range(0.3, 0.7)) / count
		var index := inside[clampi(int(share * inside.size()), 1, inside.size() - 2)]
		var way := (points[index + 1] - points[index - 1]).normalized()
		river.bridges.append(Transform2D(way.orthogonal().angle(), points[index]))
	return river
