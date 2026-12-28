class_name ForestDecorator
extends RoomDecorator
## Grass, flowers and small mushrooms on the ground, and a dark edge of trees along the walls.

const PLANTS: Array[Dictionary] = [
	{ "kind": Kind.GRASS, "density": 0.75, "min": 0.8, "max": 1.7, "is_steady": true },
	{ "kind": Kind.CLOVER, "density": 0.09, "min": 0.9, "max": 1.6, "in_groups": true },
	{ "kind": Kind.FLOWER, "density": 0.07, "min": 0.8, "max": 1.4, "in_groups": true },
	{ "kind": Kind.SMALL_MUSHROOM, "density": 0.045, "min": 0.7, "max": 1.7, "in_groups": true },
	{ "kind": Kind.FERN, "density": 0.035, "min": 0.8, "max": 1.6 },
	{ "kind": Kind.PEBBLES, "density": 0.03, "min": 0.7, "max": 1.6 },
	{ "kind": Kind.REEDS, "density": 0.02, "min": 0.7, "max": 1.2 },
]


func _get_plants() -> Array[Dictionary]:
	return PLANTS


## One tree in front of a wall, sometimes with a bush or some ivy next to it.
func _plant_edge(places: Dictionary[Vector2i, Array], on_wall: Vector2, along: Vector2, out: Vector3) -> void:
	var spot := Vector3(on_wall.x, 0.0, on_wall.y)
	var turn := Basis(Vector3.UP, _rng.randf() * TAU)
	var size := _rng.randf_range(0.95, 1.35)
	var tree := NatureBuilder.TREES[_rng.randi_range(0, 3)]
	var variant := _rng.randi_range(0, NatureShapes.VARIANTS - 1)
	var place := Transform3D(turn.scaled(Vector3.ONE * size), _to_ground.call(spot - out * 0.15))
	_append(places, tree.trunk, variant, place)
	_append(places, tree.leaves, variant, place)
	var near := on_wall + along * _rng.randf_range(0.8, 1.6)
	if _rng.randf() < 0.6 and not _is_near_door(near, 0.0):
		var bush := Vector3(near.x, 0.0, near.y) - out * 0.45
		_append(places, Kind.BUSH, variant, Transform3D(turn.scaled(Vector3.ONE * size * 0.85), _to_ground.call(bush)))
	if _rng.randf() < 0.35:
		var facing := Basis(Vector3.UP, atan2(-out.x, -out.z))
		_append(places, Kind.IVY, variant, Transform3D(facing, spot + Vector3.UP * _rng.randf_range(6.5, 8.8)))
