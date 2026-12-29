class_name PartyStage
extends Node3D
## A clearing in the forest for the party: grass, flowers, a ring of trees and big mushrooms,
## and in the back the crown of the king on a stump. Always the same, and all decoration.

const Kind := NatureShapes.Kind
const SIZE := 30.0
## The trees stand in this ring. In front of the camera there are none.
const RING := Vector2(12.5, 21.0)
const TREES := 34
## Kind, how many, smallest and biggest size, and how close to the middle.
const PLANTS: Array[Array] = [
	[Kind.GRASS, 700, 0.8, 1.7, 1.5], [Kind.CLOVER, 90, 0.9, 1.6, 1.5], [Kind.FLOWER, 150, 0.9, 1.6, 2.5],
	[Kind.SMALL_MUSHROOM, 60, 0.8, 2.0, 3.5], [Kind.GLOW_MUSHROOM, 26, 1.2, 2.4, 7.0], [Kind.FERN, 50, 0.9, 1.7, 7.0],
]

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 2412
	for i in TREES:
		_plant_tree(TAU * i / TREES)
	for plant in PLANTS:
		_grow(plant)


func _plant_tree(angle: float) -> void:
	var spot := Vector3(sin(angle), 0.0, cos(angle)) * _rng.randf_range(RING.x, RING.y)
	if spot.z > 4.0 and absf(spot.x) < 11.0:
		return
	var tree := NatureBuilder.TREES[_rng.randi_range(0, 3)]
	var place := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.9, 1.4)), spot)
	var variant := _rng.randi_range(0, NatureShapes.VARIANTS - 1)
	for kind: Kind in [tree.trunk, tree.leaves]:
		if kind >= 0:
			_add(kind, variant, [place])


func _grow(plant: Array) -> void:
	var places: Array[Array] = [[], [], [], []]
	for i: int in plant[1]:
		var distance := lerpf(plant[4], SIZE * 0.7, sqrt(_rng.randf()))
		var angle := _rng.randf() * TAU
		var turn := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(plant[2], plant[3]))
		places[i % 4].append(Transform3D(turn, Vector3(sin(angle), 0.0, cos(angle)) * distance))
	for variant in 4:
		_add(plant[0], variant, places[variant])


func _add(kind: Kind, variant: int, places: Array) -> void:
	add_child(NatureShapes.scatter(kind, variant, places, true))
