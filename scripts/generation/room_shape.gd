class_name RoomShape
extends RefCounted
## The outline of a room: 6 to 12 straight walls of different lengths around the middle.
## It has no dents, so everyone can always see and walk from one side to the other.
## Made together with the floor, so the map can show a room before it is built.

const TILE := 2.0
const MIN_WALLS := 6
const MAX_WALLS := 12
## Every door has at least this much straight wall to both sides, in meters.
const DOOR_SPACE := 4.6

## Size in tiles, always odd so that doors are centered.
var size := Vector2i(15, 15)
## Half the size in meters. Walls with a door are always this far from the middle.
var half := Vector2.ONE * 15.0
## The corners in meters, in order. Y in the plane is Z in the room.
var corners := PackedVector2Array()

## The direction away from the room for every wall, worked out once.
var _outwards := PackedVector2Array()


## Every room gets the extra tiles on top of its normal size.
static func create(type: RoomData.Type, doors: Array[Vector2i], rng: RandomNumberGenerator, extra_tiles := 0) -> RoomShape:
	var shape := RoomShape.new()
	match type:
		RoomData.Type.BOSS:
			shape.size = Vector2i(25, 25)
		RoomData.Type.COMBAT, RoomData.Type.ELITE:
			shape.size = Vector2i(rng.randi_range(10, 12), rng.randi_range(10, 12)) * 2 + Vector2i.ONE
		RoomData.Type.SECRET:
			shape.size = Vector2i(13, 13)
		_:
			shape.size = Vector2i(17, 17)
	shape.size += Vector2i.ONE * extra_tiles
	shape.half = Vector2(shape.size) * TILE / 2.0
	shape._create_corners(doors, rng)
	return shape


## Starts with four walls, and then cuts off corners with one or two more walls each.
func _create_corners(doors: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	# How far each of the four walls is from the middle: up, right, down, left.
	var distances: Array[float] = []
	for direction in RoomData.DIRECTIONS:
		var distance := half.x if direction.x else half.y
		distances.append(distance if direction in doors else distance * rng.randf_range(0.7, 1.0))
	var cuts := _spread_cuts(rng.randi_range(MIN_WALLS, MAX_WALLS) - 4, rng)

	for i in 4:
		# The corner between this wall and the next one, going clockwise.
		var here := Vector2(RoomData.DIRECTIONS[i])
		var next := Vector2(RoomData.DIRECTIONS[(i + 1) % 4])
		var corner := here * distances[i] + next * distances[(i + 1) % 4]
		if cuts[i] == 0:
			corners.append(corner)
			continue
		var start := corner - next * _roll_cut(distances[(i + 1) % 4], rng)
		var end := corner - here * _roll_cut(distances[i], rng)
		corners.append(start)
		if cuts[i] == 2:
			# Somewhere between the straight cut and the old corner.
			var middle := start.lerp(end, rng.randf_range(0.35, 0.65))
			corners.append(middle.lerp(corner, rng.randf_range(0.3, 0.55)))
		corners.append(end)


## Divides a number of extra walls over the four corners: first one each, then a second one.
func _spread_cuts(count: int, rng: RandomNumberGenerator) -> Array[int]:
	var cuts: Array[int] = [0, 0, 0, 0]
	while count > 0:
		var i := rng.randi_range(0, 3)
		if cuts[i] == cuts.min():
			cuts[i] += 1
			count -= 1
	return cuts


## How much of a wall is cut off, always leaving room for a door in the middle.
func _roll_cut(distance: float, rng: RandomNumberGenerator) -> float:
	return minf(distance * rng.randf_range(0.3, 0.82), distance - DOOR_SPACE)


func get_wall_count() -> int:
	return corners.size()


## Both ends of a wall.
func get_wall(index: int) -> PackedVector2Array:
	return [corners[index], corners[(index + 1) % corners.size()]]


## The direction from a wall away from the room.
func get_outward(index: int) -> Vector2:
	if _outwards.size() != corners.size():
		_outwards.clear()
		for i in corners.size():
			var along := (corners[(i + 1) % corners.size()] - corners[i]).normalized()
			_outwards.append(Vector2(along.y, -along.x))
	return _outwards[index]


## The side that has this wall if it is one of the four that can have a door, or (0, 0).
func get_side(index: int) -> Vector2i:
	var outward := get_outward(index)
	for direction in RoomData.DIRECTIONS:
		if outward.dot(Vector2(direction)) > 0.999:
			return direction
	return Vector2i.ZERO


## How far a spot is from the nearest wall. Below 0 means outside.
func get_distance_to_wall(spot: Vector2) -> float:
	var nearest := (corners[0] - spot).dot(get_outward(0))
	for i in range(1, corners.size()):
		nearest = minf(nearest, (corners[i] - spot).dot(_outwards[i]))
	return nearest
