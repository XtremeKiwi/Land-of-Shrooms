class_name DeepDecorator
extends CaveDecorator
## Ash, bones and strange small fungi on the ground, walls of black columns, and above it all
## a ceiling full of roots, white threads and mushrooms that grow upside down.

const EMBERS := preload("res://scenes/nature/embers.tscn")
const SMOKE := preload("res://scenes/nature/smoke.tscn")

## The ceiling has one of these colors, with fungus in some places.
const ROCKS: Array[Color] = [Color(0.36, 0.34, 0.38), Color(0.32, 0.32, 0.37), Color(0.4, 0.34, 0.35), Color(0.34, 0.35, 0.36)]
const FUNGUS := Color(0.46, 0.32, 0.6)
## What shines here, in the order of the variants.
const GILLS: Array[Color] = [Color(1.0, 0.45, 0.28), Color(0.8, 0.5, 1.0), Color(0.35, 0.95, 0.9), Color(1.0, 0.72, 0.3)]

const SMALL: Array[Dictionary] = [
	{ "kind": Kind.ASH_TUFT, "density": 0.2, "min": 0.8, "max": 1.7, "is_steady": true },
	{ "kind": Kind.EMBER_MOSS, "density": 0.05, "min": 0.8, "max": 1.7, "is_steady": true },
	{ "kind": Kind.CINDERS, "density": 0.07, "min": 0.8, "max": 2.0, "is_steady": true },
	{ "kind": Kind.BASALT, "density": 0.012, "min": 0.2, "max": 0.45, "is_steady": true },
	{ "kind": Kind.CUP_FUNGUS, "density": 0.028, "min": 0.8, "max": 1.6, "in_groups": true },
	{ "kind": Kind.DEAD_FINGERS, "density": 0.024, "min": 0.8, "max": 1.6, "in_groups": true },
	{ "kind": Kind.GHOST_PIPES, "density": 0.02, "min": 0.8, "max": 1.5, "in_groups": true },
	{ "kind": Kind.LAVA_LILY, "density": 0.012, "min": 0.9, "max": 1.7, "in_groups": true },
	{ "kind": Kind.EYE_FUNGUS, "density": 0.011, "min": 0.8, "max": 1.6 },
	{ "kind": Kind.BLEEDING_TOOTH, "density": 0.009, "min": 0.8, "max": 1.6 },
	{ "kind": Kind.SPORE_PODS, "density": 0.011, "min": 0.8, "max": 1.6 },
	{ "kind": Kind.BONES, "density": 0.009, "min": 0.9, "max": 1.7 },
]
const ABOVE: Array[Dictionary] = [
	{ "kind": Kind.BLACK_SPIKES, "density": 0.03, "min": 0.8, "max": 1.5 },
	{ "kind": Kind.BLACK_ROOTS, "density": 0.02, "min": 1.0, "max": 1.9 },
	{ "kind": Kind.MYCELIUM, "density": 0.03, "min": 0.9, "max": 1.9 },
	{ "kind": Kind.HANGING_CAPS, "density": 0.02, "min": 0.8, "max": 1.5 },
	{ "kind": Kind.SPORE_STRINGS, "density": 0.016, "min": 0.9, "max": 1.8 },
]


func _get_plants() -> Array[Dictionary]:
	return SMALL


func _get_hanging() -> Array[Dictionary]:
	return ABOVE


func _get_cliff() -> Kind:
	return Kind.DEEP_CLIFF


func _get_wall_plant() -> Kind:
	return Kind.WEB_VEIL


func _get_ceiling_colors() -> Array[Color]:
	return [ROCKS[_rng.randi_range(0, 3)].darkened(0.25), FUNGUS.darkened(0.45)]


func _get_light_kind() -> Kind:
	return Kind.EMBER_LANTERN


func _get_light_colors() -> Array[Color]:
	return GILLS


func _get_firefly_color() -> Color:
	return Color(1.1, 0.75, 1.3)


func _get_mist() -> PackedScene:
	return SMOKE


func _plant_foot(places: Dictionary[Vector2i, Array], near: Vector2, variant: int, out: Vector3) -> void:
	var turn := Basis(Vector3.UP, _rng.randf() * TAU)
	var foot: Vector3 = _to_ground.call(Vector3(near.x, 0.0, near.y) - out * 0.75)
	if not _is_free.call(foot):
		return
	var roll := _rng.randf()
	if roll < 0.3:
		_append(places, Kind.GLOOM_TREE, variant, Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.3, 0.6)), foot))
	elif roll < 0.5:
		_append(places, Kind.INKCAP_TREE, variant, Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.3, 0.55)), foot))
	elif roll < 0.65:
		_append(places, Kind.CORAL_TREE, variant, Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.2, 0.4)), foot))
	elif roll < 0.85:
		_append(places, Kind.MOREL_TREE, variant, Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.2, 0.4)), foot))


## No daylight ever gets here.
func _add_light_shaft() -> void:
	pass


## Embers rain slowly instead of water.
func _add_drips() -> void:
	var embers: CPUParticles3D = EMBERS.instantiate()
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(_half.x - 1.0, 2.0, _half.y - 1.0)
	embers.position.y = 5.0
	embers.amount = roundi(_half.x * _half.y * 0.045)
	_room.add_child(embers)
