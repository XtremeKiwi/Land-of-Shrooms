class_name CaveBuilder
extends NatureBuilder
## The same for caves: dripstone, pillars, crystals and tall mushrooms take the place of trees,
## and boulders, slabs and geodes that of rocks and stumps.

## The main part, what grows on it (-1 for nothing), its radius, how common it is, and
## whether it reaches up to the ceiling. Those that do were made for a ceiling at 12 m.
const TALL: Array[Dictionary] = [
	{ "main": Kind.STALAGMITE, "extra": -1, "radius": 0.62, "weight": 3.0, "is_pillar": false },
	{ "main": Kind.ROCK_PILLAR, "extra": Kind.PILLAR_MOSS, "radius": 0.8, "weight": 2.0, "is_pillar": true },
	{ "main": Kind.CRYSTAL_ROCK, "extra": Kind.CRYSTAL_SPIRES, "radius": 0.75, "weight": 1.6, "is_pillar": false },
	{ "main": Kind.TIERED_MUSHROOM, "extra": -1, "radius": 0.4, "weight": 2.6, "is_pillar": false },
	{ "main": Kind.ROOT_TANGLE, "extra": Kind.ROOT_MOSS, "radius": 0.6, "weight": 1.3, "is_pillar": true },
]
const PILLAR_HEIGHT := 12.0

var _ceiling := PILLAR_HEIGHT


func _init(room: Node3D, rng: RandomNumberGenerator, layers: int, ceiling: float) -> void:
	super(room, rng, layers)
	_ceiling = ceiling


## Everything that can stand in place of a tree.
func _get_tall() -> Array[Dictionary]:
	return TALL


func build_tree(ground: Vector3, tilt: Basis) -> void:
	if _rng.randf() < GIANT_MUSHROOM_CHANCE:
		build_giant_mushroom(ground, tilt)
		return
	_build_tall(RandomTools.pick_weighted(_rng, _get_tall()), ground, tilt)


func _build_tall(tall: Dictionary, ground: Vector3, tilt: Basis) -> void:
	var size := _rng.randf_range(0.9, 1.12)
	var stretch := Vector3.ONE * size
	# Pillars stand straight, or they would miss the ceiling.
	var turn := Basis(Vector3.UP, _rng.randf() * TAU)
	if tall.is_pillar:
		stretch.y = (_ceiling + 0.5 - ground.y) / PILLAR_HEIGHT
	else:
		turn = tilt * turn
	var body := _add_body(Transform3D(turn, ground))
	var variant := _rng.randi()
	_add_mesh(body, tall.main, variant, stretch)
	if tall.extra >= 0:
		_add_mesh(body, tall.extra, variant / 7, stretch)
	_add_cylinder(body, tall.radius * size, _ceiling if tall.is_pillar else 4.5)


func pick_solid() -> Kind:
	return [Kind.BOULDER, Kind.SLAB, Kind.GEODE, Kind.SHELF_MUSHROOM, Kind.TOADSTOOL][_rng.randi_range(0, 4)]


func _pick_long_solid() -> Kind:
	return [Kind.BOULDER, Kind.SLAB, Kind.GEODE][_rng.randi_range(0, 2)]


func _get_log() -> Kind:
	return Kind.STONE_LOG
