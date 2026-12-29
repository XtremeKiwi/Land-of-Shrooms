class_name NatureBuilder
extends RefCounted
## Builds the solid things in a room out of nature shapes: trees, rocks, stumps, logs and
## big mushrooms. What you see is also what you bump into.

const Kind := NatureShapes.Kind

## Trunk, leaves (-1 for none), trunk radius and how common it is.
const TREES: Array[Dictionary] = [
	{ "trunk": Kind.OAK, "leaves": Kind.OAK_LEAVES, "radius": 0.42, "weight": 3.0 },
	{ "trunk": Kind.PINE, "leaves": Kind.PINE_LEAVES, "radius": 0.34, "weight": 3.0 },
	{ "trunk": Kind.BIRCH, "leaves": Kind.BIRCH_LEAVES, "radius": 0.26, "weight": 2.0 },
	{ "trunk": Kind.WILLOW, "leaves": Kind.WILLOW_LEAVES, "radius": 0.42, "weight": 1.5 },
	{ "trunk": Kind.DEAD_TREE, "leaves": -1, "radius": 0.38, "weight": 1.5 },
]
const TRUNK_HEIGHT := 7.0
const GIANT_MUSHROOM_CHANCE := 0.18
const GIANT_MUSHROOM_HEIGHT := 5.0
## These can be turned any way, because they are round.
const ROUND_KINDS: Array[Kind] = [Kind.STUMP, Kind.TOADSTOOL, Kind.SHELF_MUSHROOM, Kind.FUNGUS_STUMP]
## Their cap keeps its thickness, however tall the mushroom is.
const CAPPED_KINDS: Array[Kind] = [Kind.TOADSTOOL, Kind.SHELF_MUSHROOM]
## How far obstacles reach into the ground, so no gap shows on slopes or when they lean.
const DEPTH := 1.6
## Obstacles fill nearly all of the area they were given. Too small a gap would trap things.
const FILL := 0.98

var _room: Node3D
var _rng: RandomNumberGenerator
var _layers := 1


func _init(room: Node3D, rng: RandomNumberGenerator, layers: int) -> void:
	_room = room
	_rng = rng
	_layers = layers


## A tree that stands on the given spot. Giant mushrooms count as trees too.
func build_tree(ground: Vector3, tilt: Basis) -> void:
	if _rng.randf() < GIANT_MUSHROOM_CHANCE:
		build_giant_mushroom(ground, tilt)
		return
	var size := _rng.randf_range(0.9, 1.15)
	var body := _add_body(Transform3D(tilt * Basis(Vector3.UP, _rng.randf() * TAU), ground))
	var tree: Dictionary = RandomTools.pick_weighted(_rng, TREES)
	var variant := _rng.randi()
	_add_mesh(body, tree.trunk, variant, Vector3.ONE * size)
	if tree.leaves >= 0:
		_add_mesh(body, tree.leaves, variant / 7, Vector3.ONE * size)
	_add_cylinder(body, tree.radius * size, TRUNK_HEIGHT)


## Something with a flat top at the given height, on an area of the given size in meters.
## Returns the middle of its top.
func build_block(ground: Vector3, area: Vector2, height: float, tilt: Basis) -> Vector3:
	var is_square := is_equal_approx(area.x, area.y)
	# A log can only be as high as it is thick, so it has to fit the height.
	var is_log := not is_square and height < 2.1 and minf(area.x, area.y) >= height
	if is_log and _rng.randf() < 0.65:
		return _build_log(ground, area, height, tilt)
	return build_solid(pick_solid() if is_square else _pick_long_solid(), ground, area, height, tilt)


## One of the obstacles, stretched to the given size.
func build_solid(kind: Kind, ground: Vector3, area: Vector2, height: float, tilt: Basis) -> Vector3:
	var half := Vector3(area.x / 2.0 * FILL, (height + DEPTH) / 2.0, area.y / 2.0 * FILL)
	var variant := _rng.randi()
	var body := _add_body(Transform3D(tilt, ground + tilt.y * (height - half.y)))
	if kind in CAPPED_KINDS:
		half.y = minf(half.y, half.x * 0.9)
		body.position = ground + tilt.y * (height - half.y)
		if height - half.y * 2.0 > -DEPTH:
			_add_stem(body, half, height)
	var mesh := _add_mesh(body, kind, variant, half)
	if kind in ROUND_KINDS:
		mesh.rotation.y = _rng.randf() * TAU
	var collision := CollisionShape3D.new()
	collision.shape = NatureShapes.get_collision_shape(kind, variant, half)
	collision.rotation.y = mesh.rotation.y
	body.add_child(collision)
	return ground + tilt.y * height


## Something for a square area. Override this and the two below for other obstacles.
func pick_solid() -> Kind:
	return [Kind.ROCK, Kind.STUMP, Kind.TOADSTOOL][_rng.randi_range(0, 2)]


## Something for an area that is longer than wide.
func _pick_long_solid() -> Kind:
	return Kind.ROCK


## Something long and round that lies along the z axis.
func _get_log() -> Kind:
	return Kind.LOG


func _build_log(ground: Vector3, area: Vector2, height: float, tilt: Basis) -> Vector3:
	var radius := height / 2.0
	var length := maxf(area.x, area.y) * FILL
	# The mesh lies along z.
	var turn := tilt * (Basis(Vector3.UP, PI / 2.0) if area.x > area.y else Basis.IDENTITY)
	var body := _add_body(Transform3D(turn, ground + tilt.y * radius))
	var variant := _rng.randi()
	var stretch := Vector3(radius, radius, length / 2.0)
	_add_mesh(body, _get_log(), variant, stretch)
	var collision := CollisionShape3D.new()
	collision.shape = NatureShapes.get_collision_shape(_get_log(), variant, stretch)
	body.add_child(collision)
	return ground + tilt.y * height


## Fills the space between a tall toadstool and the ground.
func _add_stem(body: StaticBody3D, half: Vector3, height: float) -> void:
	var size := height + DEPTH
	# The body is at the middle of the upper part.
	var top := half.y - 0.3
	_add_mesh(body, Kind.TOADSTOOL_STEM, _rng.randi(), Vector3(half.x, size, half.x)).position.y = top
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = half.x * 0.72
	shape.height = size
	collision.shape = shape
	collision.position.y = top - size / 2.0
	body.add_child(collision)


## Rocks along the edges of lava. They are low, so nobody has to walk around them.
## The function tells where a bridge is.
func build_banks(lava: Lava, is_on_bridge: Callable) -> void:
	var kinds: Array[Kind] = [Kind.EMBER_ROCK, Kind.BASALT, Kind.CINDERS]
	var places: Array[Array] = [[], [], []]
	for spot in lava.get_bank_spots():
		if is_on_bridge.call(spot):
			continue
		var i := [0, 0, 0, 1, 2][_rng.randi_range(0, 4)] as int
		var size := _rng.randf_range(0.26, 0.5) * (2.2 if i == 2 else 1.0)
		var turn := Basis.from_euler(Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf() * TAU, _rng.randf_range(-0.2, 0.2)))
		places[i].append(Transform3D(turn * Basis.from_scale(Vector3(size * 1.25, size * _rng.randf_range(0.5, 0.85),
				size)), Vector3(spot.x, 0.0, spot.y)))
	for i in kinds.size():
		_room.add_child(NatureShapes.scatter(kinds[i], _rng.randi(), places[i]))


func build_giant_mushroom(ground: Vector3, tilt: Basis) -> void:
	var size := _rng.randf_range(0.9, 1.15)
	var body := _add_body(Transform3D(tilt * Basis(Vector3.UP, _rng.randf() * TAU), ground))
	_add_mesh(body, Kind.GIANT_MUSHROOM, _rng.randi(), Vector3.ONE * size)
	_add_cylinder(body, 0.4 * size, GIANT_MUSHROOM_HEIGHT * size)


func _add_body(place: Transform3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.transform = place
	body.collision_layer = _layers
	_room.add_child(body)
	return body


func _add_mesh(body: Node3D, kind: Kind, variant: int, stretch: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = NatureShapes.get_mesh(kind, variant)
	instance.scale = stretch
	body.add_child(instance)
	return instance


func _add_cylinder(body: StaticBody3D, radius: float, height: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height + 1.0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = height / 2.0 - 0.5
	body.add_child(collision)
