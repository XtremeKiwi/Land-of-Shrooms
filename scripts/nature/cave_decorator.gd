class_name CaveDecorator
extends RoomDecorator
## Moss, lichen and mushrooms on the ground, cliffs along the walls, and above it all a ceiling
## of rough rock with spikes, roots and glowworms. Moonlight falls in through a hole.

const DRIPS := preload("res://scenes/nature/drips.tscn")
const LIGHT_SHAFT := preload("res://scenes/nature/light_shaft.tscn")

const PLANTS: Array[Dictionary] = [
	{ "kind": Kind.MOSS_TUFT, "density": 0.34, "min": 0.8, "max": 1.8, "is_steady": true },
	{ "kind": Kind.GRASS, "density": 0.13, "min": 0.6, "max": 1.2, "is_steady": true },
	{ "kind": Kind.LICHEN, "density": 0.07, "min": 0.8, "max": 1.8, "is_steady": true },
	{ "kind": Kind.RUBBLE, "density": 0.08, "min": 0.8, "max": 2.0, "is_steady": true },
	{ "kind": Kind.BOULDER, "density": 0.018, "min": 0.2, "max": 0.5, "is_steady": true },
	{ "kind": Kind.CAVE_FERN, "density": 0.05, "min": 0.7, "max": 1.4, "in_groups": true },
	{ "kind": Kind.PUFFBALL, "density": 0.018, "min": 0.8, "max": 1.6, "in_groups": true },
	{ "kind": Kind.SMALL_MUSHROOM, "density": 0.036, "min": 0.7, "max": 1.7, "in_groups": true },
	{ "kind": Kind.CAVE_BELL, "density": 0.022, "min": 0.8, "max": 1.4, "in_groups": true },
	{ "kind": Kind.SPORE_STALKS, "density": 0.015, "min": 0.7, "max": 1.2 },
	{ "kind": Kind.MOSS_CUSHION, "density": 0.028, "min": 0.6, "max": 1.3 },
	{ "kind": Kind.CRYSTAL_SHARDS, "density": 0.009, "min": 0.7, "max": 1.4 },
	{ "kind": Kind.FOSSIL, "density": 0.005, "min": 0.9, "max": 1.6 },
]
## What hangs from the ceiling: how many per square meter, and the smallest and biggest size.
const HANGING: Array[Dictionary] = [
	{ "kind": Kind.STALACTITE, "density": 0.075, "min": 0.7, "max": 1.5 },
	{ "kind": Kind.HANGING_ROOTS, "density": 0.014, "min": 0.8, "max": 1.5 },
	{ "kind": Kind.GLOW_WORMS, "density": 0.014, "min": 0.8, "max": 1.7 },
]
## The cliffs are this high in their mesh.
const CLIFF_HEIGHT := 12.0
## A point of the ceiling every few meters, each up to this much higher or lower.
const CEILING_STEP := 2.6
const CEILING_BUMPS := 0.9
## Above obstacles only short things hang, so nobody on top of one stands in the middle of a spike.
const SHORT := 0.55
## The ceiling has one of these colors, with moss in some places.
const STONES: Array[Color] = [Color(0.54, 0.55, 0.57), Color(0.49, 0.52, 0.55), Color(0.58, 0.54, 0.53), Color(0.49, 0.55, 0.53)]
const MOSS := Color(0.22, 0.5, 0.32)
## What shines here, in the order of the variants.
const GLOWS: Array[Color] = [Color(0.3, 0.92, 0.95), Color(0.7, 0.52, 1.0), Color(0.45, 1.0, 0.6), Color(1.0, 0.68, 0.36)]
const FIREFLY_COLOR := Color(0.55, 1.0, 1.1)

var _height := 0.0
var _ceiling_noise := FastNoiseLite.new()


func _init(room: Node3D, shape: RoomShape, doors: Array[Vector2i], to_ground: Callable, is_free: Callable, rng_seed: int, height: float) -> void:
	super(room, shape, doors, to_ground, is_free, rng_seed)
	_height = height
	_ceiling_noise.seed = rng_seed
	_ceiling_noise.frequency = 0.11


func decorate(lush: float, glow_color: Color) -> void:
	super(lush, glow_color)
	_build_ceiling()
	for thing in _get_hanging():
		_hang(thing)
	_add_light_shaft()
	_add_drips()


func _get_plants() -> Array[Dictionary]:
	return PLANTS


func _get_hanging() -> Array[Dictionary]:
	return HANGING


## What the walls are made of, and what hangs down from them.
func _get_cliff() -> Kind:
	return Kind.CLIFF


func _get_wall_plant() -> Kind:
	return Kind.HANGING_MOSS


## The color of the ceiling, and of what grows on it in patches.
func _get_ceiling_colors() -> Array[Color]:
	return [STONES[_rng.randi_range(0, 3)].darkened(0.12), MOSS.darkened(0.4)]


func _get_edge_step() -> float:
	return 3.1


func _get_light_kind() -> Kind:
	return Kind.LANTERN_MUSHROOM


func _get_light_colors() -> Array[Color]:
	return GLOWS


## A cliff from the floor to the ceiling, with something in front of it.
func _plant_edge(places: Dictionary[Vector2i, Array], on_wall: Vector2, along: Vector2, out: Vector3) -> void:
	var spot := Vector3(on_wall.x, 0.0, on_wall.y)
	var facing := Basis(Vector3.UP, atan2(-out.x, -out.z))
	var variant := _rng.randi_range(0, NatureShapes.VARIANTS - 1)
	var stretch := Vector3(_rng.randf_range(0.85, 1.0), (_height + 0.8) / CLIFF_HEIGHT, _rng.randf_range(0.7, 0.95))
	_append(places, _get_cliff(), variant, Transform3D(facing * Basis.from_scale(stretch), spot + out * 0.25))
	if _rng.randf() < 0.5:
		_append(places, _get_wall_plant(), variant, Transform3D(facing.scaled(Vector3.ONE * _rng.randf_range(0.8, 1.2)),
			spot - out * 0.55 + Vector3.UP * _rng.randf_range(4.5, 9.0)))
	var near := on_wall + along * _rng.randf_range(0.8, 1.9)
	if not _is_near_door(near, 0.3):
		_plant_foot(places, near, variant, out)


## Something at the foot of a cliff.
func _plant_foot(places: Dictionary[Vector2i, Array], near: Vector2, variant: int, out: Vector3) -> void:
	var turn := Basis(Vector3.UP, _rng.randf() * TAU)
	var foot: Vector3 = _to_ground.call(Vector3(near.x, 0.0, near.y) - out * 0.75)
	var roll := _rng.randf()
	if roll < 0.35:
		_append(places, Kind.STALAGMITE, variant, Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.35, 0.7)), foot))
	elif roll < 0.55:
		_append(places, Kind.TIERED_MUSHROOM, variant, Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.35, 0.65)), foot))
	elif roll < 0.68:
		_append(places, Kind.CRYSTAL_SPIRES, variant, Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.25, 0.42)), foot))
	elif roll < 0.9:
		_append(places, Kind.MOSS_CUSHION, variant, Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(1.0, 1.7)), foot))


## The doors have no cliffs next to them, so moss hangs down above them instead.
func _build_edge() -> void:
	super()
	for direction in _doors:
		var out := Vector3(direction.x, 0.0, direction.y)
		var on_wall := out * Vector3(_half.x, 0.0, _half.y)
		var facing := Basis(Vector3.UP, atan2(-out.x, -out.z))
		var places: Dictionary[Vector2i, Array] = {}
		for side: float in [-1.0, 1.0]:
			var spot := on_wall + facing.x * side * 1.9
			# The upper part of a cliff, standing on the rock around the door.
			var stretch := Vector3(1.0, (_height - 4.2) / CLIFF_HEIGHT, 0.85)
			_append(places, _get_cliff(), _rng.randi_range(0, 3),
					Transform3D(facing * Basis.from_scale(stretch), spot + out * 0.25 + Vector3.UP * 5.0))
			_append(places, _get_wall_plant(), _rng.randi_range(0, 3),
					Transform3D(facing.scaled(Vector3.ONE * 0.8),
					spot - out * 0.8 + Vector3.UP * _rng.randf_range(6.5, 7.5)))
		for key in places:
			_add_many(key.x, key.y, places[key])


func _get_ceiling_height(x: float, z: float) -> float:
	return _height + _ceiling_noise.get_noise_2d(x, z) * CEILING_BUMPS * 1.8


## One rough sheet of rock over the whole room, and an invisible lid that nobody gets through.
func _build_ceiling() -> void:
	var shape := ShapeBuilder.new()
	shape.faceted = true
	var colors := _get_ceiling_colors()
	var columns := ceili((_half.x + 2.0) * 2.0 / CEILING_STEP) + 1
	var rows := ceili((_half.y + 2.0) * 2.0 / CEILING_STEP) + 1
	var points := PackedVector3Array()
	for r in rows:
		for c in columns:
			var x := (c - (columns - 1) / 2.0) * CEILING_STEP + _rng.randf_range(-0.7, 0.7)
			var z := (r - (rows - 1) / 2.0) * CEILING_STEP + _rng.randf_range(-0.7, 0.7)
			points.append(Vector3(x, _get_ceiling_height(x, z) + _rng.randf_range(-0.35, 0.35), z))
	for r in rows - 1:
		for c in columns - 1:
			var i := r * columns + c
			var middle := points[i] + Vector3(CEILING_STEP, 0.0, CEILING_STEP) / 2.0
			# Patches of moss grow up here too.
			var is_green := _ceiling_noise.get_noise_2d(middle.x * 2.0 + 90.0, middle.z * 2.0) > 0.22
			var color := colors[1] if is_green else colors[0]
			shape.add_triangles(points, PackedVector3Array(),
					PackedInt32Array([i, i + columns, i + columns + 1, i, i + columns + 1, i + 1]),
					Transform3D.IDENTITY, color)
	var ceiling := MeshInstance3D.new()
	ceiling.mesh = shape.build(0.0, NatureShapes.get_cave_material())
	ceiling.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room.add_child(ceiling)

	var lid := StaticBody3D.new()
	lid.collision_layer = RoomBuilder.SCENERY_LAYERS
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(_half.x * 2.0 + 4.0, 2.0, _half.y * 2.0 + 4.0)
	collision.shape = box
	lid.add_child(collision)
	lid.position.y = _height + 1.0 - CEILING_BUMPS
	_room.add_child(lid)


func _hang(thing: Dictionary) -> void:
	var places: Array[Array] = [[], [], [], []]
	for i in roundi(thing.density * _half.x * _half.y * 4.0):
		var spot := _get_random_spot(0.0)
		if _shape.get_distance_to_wall(Vector2(spot.x, spot.z)) < 0.6 or Vector2(spot.x, spot.z).length() < 2.5:
			continue
		var size := _rng.randf_range(thing.min, thing.max)
		if not _is_free.call(spot):
			size = minf(size, SHORT)
		spot.y = _get_ceiling_height(spot.x, spot.z) + 0.15
		places[i % NatureShapes.VARIANTS].append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), spot))
	for variant in places.size():
		_add_many(thing.kind, variant, places[variant])


## Falls on the middle of the room, where rewards appear.
func _add_light_shaft() -> void:
	var shaft: Node3D = LIGHT_SHAFT.instantiate()
	shaft.position = Vector3(0.0, _height - 0.4, 0.0)
	_room.add_child(shaft)


## Drops of water that fall from the spikes.
func _add_drips() -> void:
	var drips: CPUParticles3D = DRIPS.instantiate()
	drips.position.y = _height - 2.0
	drips.emission_box_extents = Vector3(_half.x - 1.0, 0.5, _half.y - 1.0)
	drips.amount = roundi(_half.x * _half.y * 0.05)
	_room.add_child(drips)


func _get_firefly_color() -> Color:
	return FIREFLY_COLOR
