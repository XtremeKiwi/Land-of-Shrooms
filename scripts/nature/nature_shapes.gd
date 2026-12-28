class_name NatureShapes
extends RefCounted
## The meshes for everything that grows or lies in the forest and in the caves, made of primitive shapes.
## Every kind has a few variants. Each one is built once and then shared by all rooms.
## To add a new kind: add it to the end of the enum, write a function for it, and call that in _build().
## What belongs in a cave is built by CaveShapes.

enum Kind {
	# Trees. Leaves are separate, because they move in the wind.
	OAK, OAK_LEAVES, PINE, PINE_LEAVES, BIRCH, BIRCH_LEAVES, DEAD_TREE, WILLOW, WILLOW_LEAVES,
	# Obstacles. These have a radius and height of 1 and are stretched to fit.
	ROCK, STUMP, LOG, TOADSTOOL,
	# Small plants and stones on the ground.
	GRASS, FERN, FLOWER, SMALL_MUSHROOM, PEBBLES, BUSH, CLOVER, REEDS, GLOW_MUSHROOM, IVY,
	# Caves: tall things, with what grows on them separate.
	STALAGMITE, ROCK_PILLAR, PILLAR_MOSS, CRYSTAL_ROCK, CRYSTAL_SPIRES, TIERED_MUSHROOM, ROOT_TANGLE, ROOT_MOSS,
	# Caves: obstacles.
	BOULDER, SLAB, GEODE, SHELF_MUSHROOM, STONE_LOG,
	# Caves: small things on the ground.
	MOSS_TUFT, LICHEN, CAVE_BELL, PUFFBALL, CAVE_FERN, RUBBLE, SPORE_STALKS, CRYSTAL_SHARDS, MOSS_CUSHION, FOSSIL, LANTERN_MUSHROOM,
	# Caves: walls and ceiling. The last three hang down from where they are.
	CLIFF, HANGING_MOSS, STALACTITE, HANGING_ROOTS, GLOW_WORMS,
}

const VARIANTS := 4
const GROUND_PLANT := preload("res://resources/materials/ground_plant.gdshader")
const FOLIAGE := preload("res://resources/materials/foliage.gdshader")
const CAVE := preload("res://resources/materials/cave.gdshader")

const BARK := Color(0.36, 0.26, 0.18)
const PALE_WOOD := Color(0.78, 0.62, 0.42)
const MOSS := Color(0.36, 0.5, 0.2)
const LEAVES: Array[Color] = [Color(0.25, 0.45, 0.2), Color(0.32, 0.5, 0.18), Color(0.2, 0.4, 0.24), Color(0.42, 0.5, 0.18)]
const STONES: Array[Color] = [Color(0.42, 0.43, 0.42), Color(0.36, 0.37, 0.4), Color(0.46, 0.42, 0.37), Color(0.4, 0.43, 0.38)]
const CAPS: Array[Color] = [Color(0.78, 0.2, 0.14), Color(0.85, 0.55, 0.22), Color(0.55, 0.32, 0.62), Color(0.68, 0.45, 0.3)]
const PETALS: Array[Color] = [Color(0.95, 0.92, 0.98), Color(1.0, 0.8, 0.25), Color(0.7, 0.5, 0.95), Color(1.0, 0.5, 0.6)]
const GLOWS: Array[Color] = [Color(0.3, 0.95, 0.85), Color(0.5, 1.0, 0.45), Color(1.0, 0.65, 0.3), Color(0.75, 0.55, 1.0)]

static var _meshes: Dictionary[Vector2i, ArrayMesh] = {}
static var _foliage_material: ShaderMaterial = null
## By how much things made of it sway.
static var _cave_materials: Dictionary[float, ShaderMaterial] = {}
## Everything else in a cave stands still.
const CAVE_SWAY := {
	Kind.PILLAR_MOSS: 0.004, Kind.ROOT_MOSS: 0.004, Kind.HANGING_MOSS: 0.012, Kind.HANGING_ROOTS: 0.01, Kind.GLOW_WORMS: 0.02,
}
## Plants that give way when someone walks through them: how each kind moves.
## Everything that is not in the list moves like grass.
const GROUND_KINDS := {
	Kind.GRASS: "soft", Kind.REEDS: "soft", Kind.FERN: "soft", Kind.FLOWER: "soft", Kind.CLOVER: "soft",
	Kind.SMALL_MUSHROOM: "mushroom", Kind.GLOW_MUSHROOM: "glowing",
	Kind.CAVE_FERN: "soft", Kind.PUFFBALL: "mushroom", Kind.SPORE_STALKS: "shining", Kind.CAVE_BELL: "shining", Kind.LANTERN_MUSHROOM: "lantern",
}
const GROUND_LOOKS := {
	"soft": { "sway": 0.06, "bend": 1.0, "wobble_speed": 12.0 },
	"mushroom": { "sway": 0.012, "bend": 0.8, "wobble_speed": 15.0, "sway_speed": 1.0 },
	"glowing": { "sway": 0.012, "bend": 0.55, "wobble_speed": 10.0, "sway_speed": 0.8, "glow": 1.0 },
	"shining": { "sway": 0.03, "bend": 0.9, "wobble_speed": 11.0, "sway_speed": 0.9, "shine": 1.6 },
	"lantern": { "sway": 0.012, "bend": 0.6, "wobble_speed": 10.0, "sway_speed": 0.8, "shine": 1.8 },
}
static var _ground_materials: Dictionary[String, ShaderMaterial] = {}
static var _trunk_material: StandardMaterial3D = null


static func get_mesh(kind: Kind, variant: int) -> ArrayMesh:
	var key := Vector2i(kind, posmod(variant, VARIANTS))
	if not _meshes.has(key):
		_meshes[key] = _build(kind, key.y)
	return _meshes[key]


## The points of a mesh, stretched, for a collision shape that fits exactly.
static func get_collision_shape(kind: Kind, variant: int, stretch: Vector3) -> ConvexPolygonShape3D:
	var points: PackedVector3Array = get_mesh(kind, variant).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var unique: Dictionary[Vector3, bool] = {}
	for point in points:
		unique[(point * stretch).snapped(Vector3.ONE * 0.01)] = true
	var shape := ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array(unique.keys())
	return shape


static func _build(kind: Kind, variant: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = kind * 100 + variant + 1
	var shape := ShapeBuilder.new()
	shape.faceted = true
	if CaveShapes.add_to(shape, kind, variant, rng):
		return shape.build(0.0, _get_ground_material(GROUND_KINDS[kind]) if GROUND_KINDS.has(kind) else get_cave_material(CAVE_SWAY.get(kind, 0.0)))
	match kind:
		Kind.OAK: _oak(shape, rng)
		Kind.OAK_LEAVES: _round_leaves(shape, rng, LEAVES[variant], 7, 1.5)
		Kind.PINE: _trunk(shape, rng, BARK.darkened(0.15), 0.34, 0.12, 8.5)
		Kind.PINE_LEAVES: _pine_leaves(shape, rng, Color(0.13, 0.32, 0.22).lerp(LEAVES[variant], 0.2))
		Kind.BIRCH: _birch(shape, rng)
		Kind.BIRCH_LEAVES: _round_leaves(shape, rng, Color(0.62, 0.66, 0.24).lerp(LEAVES[variant], 0.3), 8, 1.0)
		Kind.DEAD_TREE: _dead_tree(shape, rng)
		Kind.WILLOW: _oak(shape, rng)
		Kind.WILLOW_LEAVES: _willow_leaves(shape, rng, Color(0.4, 0.55, 0.25).lerp(LEAVES[variant], 0.35))
		Kind.ROCK: _rock(shape, rng, STONES[variant])
		Kind.STUMP: _stump(shape, rng)
		Kind.LOG: _log(shape)
		Kind.TOADSTOOL: _toadstool(shape, rng, CAPS[variant])
		Kind.GRASS: _grass(shape, rng, 7, 0.34)
		Kind.REEDS: _grass(shape, rng, 9, 0.95)
		Kind.FERN: _fern(shape)
		Kind.FLOWER: _flower(shape, rng, PETALS[variant])
		Kind.SMALL_MUSHROOM: _small_mushrooms(shape, rng, CAPS[variant], 3)
		Kind.PEBBLES: _pebbles(shape, rng, STONES[variant])
		Kind.BUSH: _bush(shape, rng, LEAVES[variant].darkened(0.1))
		Kind.CLOVER: _clover(shape, rng)
		Kind.IVY: _ivy(shape, rng, LEAVES[variant].darkened(0.25))
		Kind.GLOW_MUSHROOM: _glow_mushrooms(shape, rng, GLOWS[variant])
	if GROUND_KINDS.has(kind):
		return shape.build(0.0, _get_ground_material(GROUND_KINDS[kind]))
	if kind in [Kind.OAK, Kind.PINE, Kind.BIRCH, Kind.WILLOW, Kind.DEAD_TREE]:
		return shape.build(0.0, _get_trunk_material())
	return shape.build(0.0, _get_foliage_material() if _is_foliage(kind) else null)


static func _is_foliage(kind: Kind) -> bool:
	return kind in [Kind.OAK_LEAVES, Kind.PINE_LEAVES, Kind.BIRCH_LEAVES, Kind.WILLOW_LEAVES, Kind.BUSH, Kind.IVY]


## All materials that PlantSway has to keep up to date.
static func get_ground_materials() -> Array[ShaderMaterial]:
	return _ground_materials.values()


static func _get_ground_material(look: String) -> ShaderMaterial:
	if not _ground_materials.has(look):
		var material := ShaderMaterial.new()
		material.shader = GROUND_PLANT
		for parameter: String in GROUND_LOOKS[look]:
			material.set_shader_parameter(parameter, GROUND_LOOKS[look][parameter])
		_ground_materials[look] = material
	return _ground_materials[look]


## For anything made of rock. Give it the amount it sways if it hangs loose.
static func get_cave_material(sway := 0.0) -> ShaderMaterial:
	if not _cave_materials.has(sway):
		var material := ShaderMaterial.new()
		material.shader = CAVE
		material.set_shader_parameter("sway", sway)
		_cave_materials[sway] = material
	return _cave_materials[sway]


static func _get_foliage_material() -> ShaderMaterial:
	if _foliage_material == null:
		_foliage_material = ShaderMaterial.new()
		_foliage_material.shader = FOLIAGE
	return _foliage_material


## Trunks dissolve right in front of the camera, for example when it backs into the trees at a wall.
static func _get_trunk_material() -> StandardMaterial3D:
	if _trunk_material == null:
		_trunk_material = Materials.vertex_colored(0.9)
		_trunk_material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		_trunk_material.distance_fade_min_distance = 1.6
		_trunk_material.distance_fade_max_distance = 4.0
	return _trunk_material


# --- Trees. Their leaves start above the camera, so they never hide the fight. ---

static func _trunk(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color, bottom: float, top: float, height: float) -> void:
	shape.add(ShapeBuilder.cone(top, bottom, height + 0.6, 8, 5), ShapeBuilder.at(Vector3(0.0, height / 2.0 - 0.3, 0.0)), color, 0.1)
	for i in 5:
		var angle := TAU * i / 5.0 + rng.randf()
		var out := Vector3(sin(angle), 0.0, cos(angle))
		shape.add_stick(out * bottom * 0.4 + Vector3.UP * 0.55, out * bottom * 2.3 + Vector3.DOWN * 0.25, bottom * 0.4, 0.05, color)


static func _oak(shape: ShapeBuilder, rng: RandomNumberGenerator) -> void:
	_trunk(shape, rng, BARK, 0.44, 0.26, 6.2)
	for i in 4:
		var angle := TAU * i / 4.0 + rng.randf()
		var out := Vector3(sin(angle), 0.0, cos(angle))
		shape.add_stick(Vector3.UP * rng.randf_range(4.6, 5.6), out * 1.5 + Vector3.UP * rng.randf_range(6.3, 7.0), 0.15, 0.06, BARK)
	shape.top_color = MOSS
	shape.add(ShapeBuilder.ball(7, 4), ShapeBuilder.at(Vector3(0.1, 0.4, 0.28), Vector3(0.36, 0.22, 0.3)), MOSS, 0.2)


static func _round_leaves(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color, count: int, size: float) -> void:
	shape.top_color = color.lightened(0.16)
	shape.add(ShapeBuilder.ball(9, 6), ShapeBuilder.at(Vector3(0.0, 7.4, 0.0), Vector3.ONE * size * 1.15), color, 0.25)
	for i in count:
		var angle := TAU * i / count + rng.randf() * 0.5
		var ball := size * rng.randf_range(0.65, 1.0)
		var out := size * rng.randf_range(0.7, 1.15)
		var spot := Vector3(sin(angle) * out, rng.randf_range(6.5, 8.3), cos(angle) * out)
		shape.add(ShapeBuilder.ball(8, 5), ShapeBuilder.at(spot, Vector3(ball, ball * 0.8, ball)), color.darkened(rng.randf() * 0.15), 0.25)


static func _pine_leaves(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	for i in 5:
		var share := i / 4.0
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		shape.add(ShapeBuilder.cone(0.12, lerpf(1.95, 0.8, share), 2.1, 9, 1), Transform3D(turn, Vector3(0.0, 4.9 + i * 1.15, 0.0)),
			color.lightened(share * 0.14), 0.16)


static func _birch(shape: ShapeBuilder, rng: RandomNumberGenerator) -> void:
	var bark := Color(0.86, 0.85, 0.8)
	_trunk(shape, rng, bark, 0.25, 0.13, 7.0)
	for i in 11:
		var height := rng.randf_range(0.5, 6.4)
		var angle := rng.randf() * TAU
		var width := lerpf(0.25, 0.13, height / 7.0)
		var mark := BoxMesh.new()
		mark.size = Vector3(rng.randf_range(0.12, 0.26), 0.055, 0.03)
		var turn := Basis(Vector3.UP, angle)
		shape.add(mark, Transform3D(turn, turn * Vector3(0.0, height, width * 0.98)), Color(0.15, 0.14, 0.14))


static func _dead_tree(shape: ShapeBuilder, rng: RandomNumberGenerator) -> void:
	var color := Color(0.42, 0.38, 0.36)
	_trunk(shape, rng, color, 0.4, 0.1, 6.6)
	for i in 7:
		var angle := i * 2.4 + rng.randf()
		var start := Vector3.UP * rng.randf_range(2.9, 6.0)
		var elbow := start + Vector3(sin(angle), 0.7, cos(angle)) * rng.randf_range(0.7, 1.2)
		shape.add_stick(start, elbow, 0.12, 0.07, color)
		shape.add_stick(elbow, elbow + Vector3(sin(angle + 0.7), 1.2, cos(angle + 0.7)) * rng.randf_range(0.5, 0.9), 0.07, 0.02, color)
	# Shelves of fungus climb up the trunk.
	for i in 6:
		var angle := 0.6 + i * 0.75
		var out := Vector3(sin(angle), 0.0, cos(angle)) * 0.34
		shape.add(ShapeBuilder.ball(8, 4), ShapeBuilder.at(out + Vector3.UP * (0.7 + i * 0.42), Vector3(0.3, 0.07, 0.3)), Color(0.9, 0.6, 0.28), 0.1)


static func _willow_leaves(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	_round_leaves(shape, rng, color, 6, 1.35)
	for i in 22:
		var angle := TAU * i / 22.0
		var out := Vector3(sin(angle), 0.0, cos(angle)) * rng.randf_range(1.5, 2.2)
		var top := out + Vector3.UP * rng.randf_range(6.4, 7.2)
		shape.add_stick(top, top + out * 0.12 + Vector3.DOWN * rng.randf_range(1.6, 2.9), 0.13, 0.03, color.lightened(rng.randf() * 0.15))


# --- Obstacles, with their top at height 1 and their foot below the ground at -1. ---

## A block with rounded, uneven sides and a flat top to stand on.
static func _rock(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	var ball := ShapeBuilder.ball(11, 8)
	var arrays := ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var shift := Vector3(rng.randf(), rng.randf(), rng.randf()) * 10.0
	for i in points.size():
		var p := points[i]
		# Pushing a ball outwards makes it more like a cube.
		var boxy := p / maxf(maxf(absf(p.x), absf(p.y)), absf(p.z))
		p = p.lerp(boxy, 0.55)
		var q := p.snapped(Vector3.ONE * 0.001) * 3.0 + shift
		p.x += sin(q.y * 1.7 + q.z) * 0.09
		p.z += sin(q.x * 1.3 + q.y * 1.1) * 0.09
		p = p.clamp(-Vector3.ONE, Vector3.ONE)
		# Everything near the top is level, so it is easy to walk on.
		p.y = 1.0 if p.y > 0.72 else p.y
		points[i] = p
	shape.top_color = MOSS.lerp(color, 0.15)
	shape.add_triangles(points, arrays[Mesh.ARRAY_NORMAL], arrays[Mesh.ARRAY_INDEX], Transform3D.IDENTITY, color)


static func _stump(shape: ShapeBuilder, rng: RandomNumberGenerator) -> void:
	shape.add(ShapeBuilder.cone(0.86, 0.94, 2.0, 14, 3), Transform3D.IDENTITY, BARK, 0.05)
	# The cut: light wood with rings.
	shape.faceted = false
	for i in 5:
		var size := 0.84 - i * 0.17
		shape.add(ShapeBuilder.cone(size, size, 0.02, 20, 0), ShapeBuilder.at(Vector3(0.0, 0.985 + i * 0.002, 0.0)), PALE_WOOD.darkened(0.16 if i % 2 else 0.0))
	shape.faceted = true
	for i in 6:
		var angle := TAU * i / 6.0 + rng.randf() * 0.4
		var out := Vector3(sin(angle), 0.0, cos(angle))
		shape.add_stick(out * 0.75 + Vector3.UP * 0.35, out * 0.97 + Vector3.DOWN * 0.6, 0.2, 0.12, BARK.darkened(0.08))


## Lies along the z axis.
static func _log(shape: ShapeBuilder) -> void:
	shape.faceted = true
	shape.top_color = MOSS
	var lying := Basis(Vector3.RIGHT, PI / 2.0)
	shape.add(ShapeBuilder.cone(0.96, 1.0, 1.96, 12, 5), Transform3D(lying, Vector3.ZERO), BARK, 0.04)
	shape.top_color = Color.TRANSPARENT
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var size := 0.86 - i * 0.26
			shape.add(ShapeBuilder.cone(size, size, 0.02, 16, 0), Transform3D(lying, Vector3(0.0, 0.0, side * (0.985 + i * 0.004))), PALE_WOOD.darkened(0.16 if i % 2 else 0.0))


## A fat mushroom with a cap that is flat enough to stand on.
static func _toadstool(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	var stem := Color(0.9, 0.85, 0.72)
	shape.add(ShapeBuilder.cone(0.58, 0.72, 1.9, 12, 3), ShapeBuilder.at(Vector3(0.0, -0.1, 0.0)), stem, 0.04)
	shape.faceted = false
	shape.add(ShapeBuilder.cone(0.96, 0.58, 0.16, 24, 0), ShapeBuilder.at(Vector3(0.0, 0.6, 0.0)), stem.darkened(0.12))
	shape.add(ShapeBuilder.cone(0.86, 1.0, 0.24, 24, 1), ShapeBuilder.at(Vector3(0.0, 0.8, 0.0)), color.darkened(0.08))
	shape.add(ShapeBuilder.cone(0.6, 0.86, 0.08, 24, 0), ShapeBuilder.at(Vector3(0.0, 0.96, 0.0)), color)
	for i in 9:
		var angle := i * 2.4
		var out := 0.2 + 0.6 * sqrt(i / 9.0)
		var size := rng.randf_range(0.07, 0.13)
		var height := 0.995 if out < 0.58 else lerpf(0.995, 0.93, (out - 0.58) / 0.26)
		shape.add(ShapeBuilder.ball(9, 4), ShapeBuilder.at(Vector3(sin(angle) * out, height, cos(angle) * out), Vector3(size, 0.012, size)), Color(0.97, 0.94, 0.86))


# --- Small things ---

static func _grass(shape: ShapeBuilder, rng: RandomNumberGenerator, blades: int, height: float) -> void:
	for i in blades:
		var angle := TAU * i / blades + rng.randf() * 0.7
		var out := Vector3(sin(angle), 0.0, cos(angle))
		var foot := out * rng.randf_range(0.02, 0.12)
		var tall := height * rng.randf_range(0.6, 1.1)
		var color := Color(0.27, 0.43, 0.16).lerp(Color(0.46, 0.58, 0.22), rng.randf())
		shape.add_stick(foot, foot + out * tall * 0.4 + Vector3.UP * tall, 0.022 + height * 0.012, 0.0, color, 3)


static func _fern(shape: ShapeBuilder) -> void:
	for i in 7:
		var turn := Basis(Vector3.UP, TAU * i / 7.0)
		for part in 5:
			var share := part / 4.0
			var spot := Vector3(0.0, 0.12 + sin(share * 2.4) * 0.34, 0.1 + share * 0.58)
			shape.add(ShapeBuilder.ball(4, 2), Transform3D(turn, turn * spot) * Transform3D(Basis(Vector3.RIGHT, share * 1.1 - 0.7)
				* Basis.from_scale(Vector3(0.13 * (1.15 - share), 0.012, 0.11)), Vector3.ZERO), Color(0.24, 0.46, 0.2).lightened(share * 0.12))


static func _flower(shape: ShapeBuilder, rng: RandomNumberGenerator, petal: Color) -> void:
	for flower in 3:
		var angle := TAU * flower / 3.0 + rng.randf()
		var foot := Vector3(sin(angle), 0.0, cos(angle)) * 0.14
		var top := foot * 1.5 + Vector3.UP * rng.randf_range(0.24, 0.42)
		shape.add_stick(foot, top, 0.014, 0.01, Color(0.3, 0.5, 0.2), 4)
		shape.add(ShapeBuilder.ball(6, 3), ShapeBuilder.at(foot * 1.3 + Vector3.UP * 0.09, Vector3(0.07, 0.012, 0.035)), Color(0.32, 0.54, 0.22))
		for i in 5:
			var around := TAU * i / 5.0
			var out := Vector3(sin(around), 0.12, cos(around)) * 0.062
			shape.add(ShapeBuilder.ball(6, 3), Transform3D(Basis(Vector3.UP, around) * Basis.from_scale(Vector3(0.04, 0.014, 0.056)), top + out), petal)
		shape.add(ShapeBuilder.ball(6, 4), ShapeBuilder.at(top + Vector3.UP * 0.014, Vector3.ONE * 0.034), Color(1.0, 0.76, 0.2) if petal.b > 0.5 else Color(0.55, 0.3, 0.1))


static func _small_mushrooms(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color, count: int, stem := Color(0.93, 0.88, 0.76)) -> void:
	shape.faceted = false
	for i in count:
		var angle := TAU * i / count + rng.randf()
		var foot := Vector3(sin(angle), 0.0, cos(angle)) * (0.13 if count > 1 else 0.0)
		var height := rng.randf_range(0.14, 0.34)
		var size := height * rng.randf_range(0.45, 0.62)
		shape.add_stick(foot, foot * 1.15 + Vector3.UP * height, size * 0.3, size * 0.22, stem, 7)
		var dome := ShapeBuilder.ball(12, 5)
		dome.is_hemisphere = true
		dome.height = 1.0
		shape.add(dome, ShapeBuilder.at(foot * 1.15 + Vector3.UP * height * 0.94, Vector3(size, size * 0.8, size)), color)
		shape.add(ShapeBuilder.cone(size, size * 0.3, 0.02, 12, 0), ShapeBuilder.at(foot * 1.15 + Vector3.UP * height * 0.92), stem.darkened(0.15))
		for spot in 4:
			var around := spot * 2.2
			shape.add(ShapeBuilder.ball(6, 3), ShapeBuilder.at(foot * 1.15 + Vector3.UP * (height * 0.94 + size * 0.62)
				+ Vector3(sin(around), 0.0, cos(around)) * size * 0.52, Vector3.ONE * size * 0.13), color.lerp(Color.WHITE, 0.8))


static func _glow_mushrooms(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	_small_mushrooms(shape, rng, color, 5, color.darkened(0.25).lerp(Color.WHITE, 0.25))


static func _pebbles(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	shape.top_color = MOSS.lerp(color, 0.4)
	for i in 4:
		var angle := TAU * i / 4.0 + rng.randf()
		var size := rng.randf_range(0.08, 0.24)
		shape.add(ShapeBuilder.ball(6, 4), ShapeBuilder.at(Vector3(sin(angle) * 0.28, size * 0.3, cos(angle) * 0.28), Vector3(size, size * 0.7, size * 1.2)), color, 0.25)


static func _bush(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	shape.top_color = color.lightened(0.14)
	for i in 6:
		var angle := TAU * i / 6.0 + rng.randf() * 0.5
		var size := rng.randf_range(0.42, 0.68)
		shape.add(ShapeBuilder.ball(8, 5), ShapeBuilder.at(Vector3(sin(angle) * 0.55, size * 0.75, cos(angle) * 0.55), Vector3.ONE * size), color.darkened(rng.randf() * 0.12), 0.25)
	for i in 8:
		var angle := i * 2.4
		shape.add(ShapeBuilder.ball(5, 3), ShapeBuilder.at(Vector3(sin(angle) * 0.85, rng.randf_range(0.45, 1.0), cos(angle) * 0.85), Vector3.ONE * 0.06), Color(0.85, 0.2, 0.25))


static func _clover(shape: ShapeBuilder, rng: RandomNumberGenerator) -> void:
	for plant in 8:
		var angle := plant * 2.4
		var spot := Vector3(sin(angle), 0.0, cos(angle)) * 0.13 * sqrt(plant) + Vector3.UP * rng.randf_range(0.05, 0.11)
		for i in 3:
			var around := TAU * i / 3.0 + rng.randf()
			shape.add(ShapeBuilder.ball(4, 2), ShapeBuilder.at(spot + Vector3(sin(around), 0.0, cos(around)) * 0.04, Vector3(0.042, 0.008, 0.042)), Color(0.3, 0.55, 0.24))


## Hangs down a wall. The wall is behind it, towards -z.
static func _ivy(shape: ShapeBuilder, rng: RandomNumberGenerator, color: Color) -> void:
	for vine in 6:
		var x := (vine - 2.5) * 0.5 + rng.randf_range(-0.15, 0.15)
		var length := rng.randf_range(2.5, 6.0)
		var leaves := int(length / 0.34)
		for i in leaves:
			var spot := Vector3(x + sin(i * 0.9 + vine) * 0.14 + rng.randf_range(-0.16, 0.16), -i * 0.34, 0.05)
			shape.add(ShapeBuilder.ball(4, 2), Transform3D(Basis(Vector3.BACK, rng.randf() * TAU) * Basis.from_scale(Vector3(0.27, 0.2, 0.05) * rng.randf_range(0.8, 1.3)), spot), color.lightened(rng.randf() * 0.14))
