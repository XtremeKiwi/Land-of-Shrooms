class_name RoomDecorator
extends RefCounted
## Base for everything that makes a finished room feel alive: plants on the ground, something
## along the walls, shining mushrooms that light it up, small lights in the air, and mist.
## None of it is solid, so it never gets in the way. ForestDecorator and CaveDecorator say what grows where.

const Kind := NatureShapes.Kind
const FIREFLIES := preload("res://scenes/nature/fireflies.tscn")
const MIST := preload("res://scenes/nature/mist.tscn")
const HALO := preload("res://scenes/nature/halo.tscn")

## Some plants grow in groups instead of evenly.
const GROUP_SIZE := 5
const DOOR_CLEARANCE := 3.7
const MIN_LIGHTS := 5
const MAX_LIGHTS := 8

var _room: Node3D
var _rng := RandomNumberGenerator.new()
var _shape: RoomShape
var _half := Vector2.ZERO
var _doors: Array[Vector2i] = []
## Returns the ground position at a spot.
var _to_ground: Callable
## Returns whether something can stand at a spot.
var _is_free: Callable


## It has its own random numbers, so changing the decoration never changes the room itself.
func _init(room: Node3D, shape: RoomShape, doors: Array[Vector2i], to_ground: Callable, is_free: Callable, rng_seed: int) -> void:
	_room = room
	_shape = shape
	_half = shape.half
	_doors = doors
	_to_ground = to_ground
	_is_free = is_free
	_rng.seed = rng_seed


## What grows on the ground: how many per square meter, the smallest and biggest size,
## whether it grows in groups, and whether there is always the same amount of it.
func _get_plants() -> Array[Dictionary]:
	return []


## Meters between two things along the walls.
func _get_edge_step() -> float:
	return 2.5


## Puts something at a spot on a wall. Out is the direction away from the room.
func _plant_edge(_places: Dictionary[Vector2i, Array], _on_wall: Vector2, _along: Vector2, _out: Vector3) -> void:
	pass


## The kind of the shining mushrooms, and the colors of its variants.
func _get_light_kind() -> Kind:
	return Kind.GLOW_MUSHROOM


func _get_light_colors() -> Array[Color]:
	return NatureShapes.GLOWS


func _get_firefly_color() -> Color:
	return Color.WHITE


## Lush is 1 for a normal room. More means more flowers and mushrooms.
func decorate(lush: float, glow_color: Color) -> void:
	for plant in _get_plants():
		_grow(plant, lush)
	_build_edge()
	_add_lights(glow_color)
	_add_fireflies(lush)
	_add_mist()


func _grow(plant: Dictionary, lush: float) -> void:
	var places: Array[Array] = [[], [], [], []]
	var amount := plant.density * _half.x * _half.y * 4.0 as float
	if not plant.get("is_steady", false):
		amount *= lush
	var in_groups: bool = plant.get("in_groups", false)
	var group_spot := Vector3.ZERO
	for i in roundi(amount):
		var spot := _get_random_spot(0.5)
		if in_groups:
			if i % GROUP_SIZE == 0:
				group_spot = spot
			spot = group_spot + Vector3(_rng.randf_range(-1.3, 1.3), 0.0, _rng.randf_range(-1.3, 1.3))
		if not _is_free.call(spot):
			continue
		var turn := Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(plant.min, plant.max))
		# A group has one color.
		var variant := (i / GROUP_SIZE if in_groups else i) % NatureShapes.VARIANTS
		places[variant].append(Transform3D(turn, _to_ground.call(spot)))
	for variant in places.size():
		_add_many(plant.kind, variant, places[variant], false)


## Whatever hides the walls.
func _build_edge() -> void:
	var places: Dictionary[Vector2i, Array] = {}
	for i in _shape.get_wall_count():
		var wall := _shape.get_wall(i)
		var outward := _shape.get_outward(i)
		var out := Vector3(outward.x, 0.0, outward.y)
		var along := (wall[1] - wall[0]).normalized()
		var length := wall[0].distance_to(wall[1])
		var steps := maxi(roundi(length / _get_edge_step()), 1)
		for step in steps:
			var on_wall := wall[0] + along * ((step + 0.5) * length / steps + _rng.randf_range(-0.5, 0.5))
			if _is_near_door(on_wall, 0.4):
				continue
			_plant_edge(places, on_wall, along, out)
	for key in places:
		_add_many(key.x, key.y, places[key], false)


func _is_near_door(spot: Vector2, extra: float) -> bool:
	return _doors.any(func(door: Vector2i) -> bool:
		return spot.distance_to(Vector2(door) * _half) < DOOR_CLEARANCE + extra)


## Groups of shining mushrooms. Their light has no shadows, which keeps it cheap.
func _add_lights(color: Color) -> void:
	var count := clampi(roundi(_half.x * _half.y / 55.0), MIN_LIGHTS, MAX_LIGHTS)
	var used: Array[Vector3] = []
	for i in count:
		var spot := _find_light_spot(used)
		if spot == Vector3.INF:
			return
		used.append(spot)
		var variant := i % NatureShapes.VARIANTS
		var ground: Vector3 = _to_ground.call(spot)
		var mushrooms := MeshInstance3D.new()
		mushrooms.mesh = NatureShapes.get_mesh(_get_light_kind(), variant)
		mushrooms.position = ground
		mushrooms.rotation.y = _rng.randf() * TAU
		mushrooms.scale = Vector3.ONE * _rng.randf_range(1.8, 3.0)
		mushrooms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_room.add_child(mushrooms)
		var light := OmniLight3D.new()
		light.position = ground + Vector3.UP * 1.5
		light.light_color = _get_light_colors()[variant].lerp(color, 0.35)
		light.light_energy = 2.6
		light.omni_range = 10.5
		light.omni_attenuation = 1.2
		_room.add_child(light)
		# A soft glow in the mist around it.
		var halo: MeshInstance3D = HALO.instantiate()
		halo.position = ground + Vector3.UP * 0.7
		halo.set_instance_shader_parameter(&"color", light.light_color)
		_room.add_child(halo)


## A free spot, away from the other lights.
func _find_light_spot(used: Array[Vector3]) -> Vector3:
	for attempt in 40:
		var spot := _get_random_spot(1.5)
		if _is_free.call(spot) and used.all(func(other: Vector3) -> bool: return other.distance_to(spot) > 9.0):
			return spot
	return Vector3.INF


func _add_fireflies(lush: float) -> void:
	var fireflies: CPUParticles3D = FIREFLIES.instantiate()
	fireflies.emission_box_extents = Vector3(_half.x - 1.0, 1.6, _half.y - 1.0)
	fireflies.amount = roundi(_half.x * _half.y * 0.1 * lush)
	fireflies.color = _get_firefly_color()
	_room.add_child(fireflies)


func _add_mist() -> void:
	var mist: CPUParticles3D = MIST.instantiate()
	mist.emission_box_extents = Vector3(_half.x * 0.85, 0.3, _half.y * 0.85)
	mist.amount = roundi(_half.x * _half.y * 0.07)
	_room.add_child(mist)


func _get_random_spot(margin: float) -> Vector3:
	return Vector3(_rng.randf_range(-_half.x + margin, _half.x - margin), 0.0, _rng.randf_range(-_half.y + margin, _half.y - margin))


func _append(places: Dictionary[Vector2i, Array], kind: Kind, variant: int, place: Transform3D) -> void:
	places.get_or_add(Vector2i(kind, variant), []).append(place)


## Draws many copies of one mesh at once, which is much faster than one node for each.
func _add_many(kind: Kind, variant: int, places: Array, casts_shadow: bool) -> void:
	if places.is_empty():
		return
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = NatureShapes.get_mesh(kind, variant)
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = many
	if not casts_shadow:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room.add_child(instance)
