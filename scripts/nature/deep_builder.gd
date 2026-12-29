class_name DeepBuilder
extends CaveBuilder
## The same for the forest below the caves: mushrooms as big as trees, columns of basalt,
## and obstacles of black rock and old wood.

const GIANTS: Array[Dictionary] = [
	{ "main": Kind.GLOOM_TREE, "extra": -1, "radius": 0.5, "weight": 3.2, "is_pillar": false },
	{ "main": Kind.INKCAP_TREE, "extra": -1, "radius": 0.42, "weight": 2.2, "is_pillar": false },
	{ "main": Kind.CORAL_TREE, "extra": -1, "radius": 0.62, "weight": 1.6, "is_pillar": false },
	{ "main": Kind.MOREL_TREE, "extra": -1, "radius": 0.58, "weight": 2.0, "is_pillar": false },
	{ "main": Kind.VEILED_TREE, "extra": Kind.VEIL, "radius": 0.52, "weight": 1.8, "is_pillar": false },
	{ "main": Kind.BASALT_COLUMNS, "extra": Kind.COLUMN_FUNGUS, "radius": 1.0, "weight": 1.6, "is_pillar": true },
]


func _get_tall() -> Array[Dictionary]:
	return GIANTS


## The colorful ones from above do not grow this deep.
func build_giant_mushroom(ground: Vector3, tilt: Basis) -> void:
	_build_tall(GIANTS[0], ground, tilt)


func pick_solid() -> Kind:
	return [Kind.BASALT, Kind.OBSIDIAN, Kind.EMBER_ROCK, Kind.FUNGUS_STUMP][_rng.randi_range(0, 3)]


func _pick_long_solid() -> Kind:
	return [Kind.BASALT, Kind.OBSIDIAN, Kind.EMBER_ROCK][_rng.randi_range(0, 2)]


func _get_log() -> Kind:
	return Kind.FUNGUS_LOG
