class_name NatureShapes
extends RefCounted
## The models of everything that grows or lies in the forest, in the caves and in the lava forest.
## They were made in Blender: one picture for each level, and four variants of every kind.
## Each model is loaded once, the first time it is needed, and then shared by all rooms.
## To add a new kind: add it to the enum, and put its four models in the folder with the others.

enum Kind {
	# Trees. Leaves are separate, because they move in the wind.
	OAK, OAK_LEAVES, PINE, PINE_LEAVES, BIRCH, BIRCH_LEAVES, DEAD_TREE, WILLOW, WILLOW_LEAVES,
	# Obstacles. These have a radius and height of 1 and are stretched to fit.
	ROCK, STUMP, LOG, TOADSTOOL,
	# Small plants and stones on the ground.
	GRASS, FERN, FLOWER, SMALL_MUSHROOM, PEBBLES, BUSH, CLOVER, REEDS, GLOW_MUSHROOM, IVY,
	# A mushroom as big as a tree.
	GIANT_MUSHROOM,
	# The long lower part of a tall toadstool.
	TOADSTOOL_STEM,
	# Caves: tall things, with what grows on them separate.
	STALAGMITE, ROCK_PILLAR, PILLAR_MOSS, CRYSTAL_ROCK, CRYSTAL_SPIRES, TIERED_MUSHROOM, ROOT_TANGLE, ROOT_MOSS,
	# Caves: obstacles.
	BOULDER, SLAB, GEODE, SHELF_MUSHROOM, STONE_LOG,
	# Caves: small things on the ground.
	MOSS_TUFT, LICHEN, CAVE_BELL, PUFFBALL, CAVE_FERN, RUBBLE, SPORE_STALKS, CRYSTAL_SHARDS, MOSS_CUSHION, FOSSIL, LANTERN_MUSHROOM,
	# Caves: walls and ceiling. The last three hang down from where they are.
	CLIFF, HANGING_MOSS, STALACTITE, HANGING_ROOTS, GLOW_WORMS,
	# The lava forest: mushrooms as big as trees, and columns.
	GLOOM_TREE, INKCAP_TREE, CORAL_TREE, MOREL_TREE, VEILED_TREE, VEIL, BASALT_COLUMNS, COLUMN_FUNGUS,
	# The lava forest: obstacles.
	BASALT, OBSIDIAN, EMBER_ROCK, FUNGUS_STUMP, FUNGUS_LOG,
	# The lava forest: small things on the ground.
	DEAD_FINGERS, GHOST_PIPES, EYE_FUNGUS, EMBER_MOSS, ASH_TUFT, BLEEDING_TOOTH, BONES, CINDERS, LAVA_LILY, CUP_FUNGUS, SPORE_PODS, EMBER_LANTERN,
	# The lava forest: walls and ceiling. All but the first hang down from where they are.
	DEEP_CLIFF, MYCELIUM, HANGING_CAPS, WEB_VEIL, SPORE_STRINGS, BLACK_ROOTS, BLACK_SPIKES,
}

const VARIANTS := 4
const FOLDER := "res://resources/models/nature/"
const GROUND_PLANT := preload("res://resources/materials/ground_plant.gdshader")
const FOLIAGE := preload("res://resources/materials/foliage.gdshader")
const CAVE := preload("res://resources/materials/cave.gdshader")

const BARK := Color(0.36, 0.26, 0.18)
const GLOWS: Array[Color] = [Color(0.3, 0.95, 0.85), Color(0.5, 1.0, 0.45), Color(1.0, 0.65, 0.3), Color(0.75, 0.55, 1.0)]

## Stand still, but dissolve right in front of the camera, for example when it backs into the trees at a wall.
const TRUNKS: Array[Kind] = [Kind.OAK, Kind.PINE, Kind.BIRCH, Kind.WILLOW, Kind.DEAD_TREE, Kind.GIANT_MUSHROOM]
## Move in the wind, high up.
const LEAVES: Array[Kind] = [Kind.OAK_LEAVES, Kind.PINE_LEAVES, Kind.BIRCH_LEAVES, Kind.WILLOW_LEAVES, Kind.BUSH, Kind.IVY]
## How much the things in a cave sway. The others there stand still.
const CAVE_SWAY := {
	Kind.PILLAR_MOSS: 0.004, Kind.ROOT_MOSS: 0.004, Kind.HANGING_MOSS: 0.012, Kind.HANGING_ROOTS: 0.01, Kind.GLOW_WORMS: 0.02,
	Kind.VEIL: 0.014, Kind.MYCELIUM: 0.014, Kind.HANGING_CAPS: 0.006, Kind.WEB_VEIL: 0.012, Kind.SPORE_STRINGS: 0.016, Kind.BLACK_ROOTS: 0.01,
}
## Plants that give way when someone walks through them: how each kind moves.
## Everything that is not in the list moves like grass.
const GROUND_KINDS := {
	Kind.GRASS: "soft", Kind.REEDS: "soft", Kind.FERN: "soft", Kind.FLOWER: "soft", Kind.CLOVER: "soft",
	Kind.SMALL_MUSHROOM: "mushroom", Kind.GLOW_MUSHROOM: "glowing",
	Kind.CAVE_FERN: "soft", Kind.PUFFBALL: "mushroom", Kind.SPORE_STALKS: "shining", Kind.CAVE_BELL: "shining", Kind.LANTERN_MUSHROOM: "lantern",
	Kind.DEAD_FINGERS: "mushroom", Kind.GHOST_PIPES: "shining", Kind.EYE_FUNGUS: "shining", Kind.EMBER_MOSS: "shining", Kind.ASH_TUFT: "soft",
	Kind.LAVA_LILY: "shining", Kind.CUP_FUNGUS: "shining", Kind.SPORE_PODS: "shining", Kind.EMBER_LANTERN: "lantern",
}
const GROUND_LOOKS := {
	"soft": { "sway": 0.06, "bend": 1.0, "wobble_speed": 12.0 },
	"mushroom": { "sway": 0.012, "bend": 0.8, "wobble_speed": 15.0, "sway_speed": 1.0 },
	"glowing": { "sway": 0.012, "bend": 0.55, "wobble_speed": 10.0, "sway_speed": 0.8, "glow": 1.0 },
	"shining": { "sway": 0.03, "bend": 0.9, "wobble_speed": 11.0, "sway_speed": 0.9, "shine": 1.6 },
	"lantern": { "sway": 0.012, "bend": 0.6, "wobble_speed": 10.0, "sway_speed": 0.8, "shine": 1.8 },
}

static var _meshes: Dictionary[Vector2i, ArrayMesh] = {}
## By the name of the level and of the look.
static var _materials: Dictionary[String, Material] = {}
static var _ground_materials: Array[ShaderMaterial] = []


static func get_mesh(kind: Kind, variant: int) -> ArrayMesh:
	var key := Vector2i(kind, posmod(variant, VARIANTS))
	if not _meshes.has(key):
		var mesh: ArrayMesh = load(FOLDER + "meshes/nat_%s_%d.res" % [(Kind.find_key(kind) as String).to_lower(), key.y])
		mesh.surface_set_material(0, _get_material(kind))
		_meshes[key] = mesh
	return _meshes[key]


## Many copies of one mesh that are drawn at once, which is much faster than one node for each.
static func scatter(kind: Kind, variant: int, places: Array, casts_shadow := false) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = get_mesh(kind, variant)
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = many
	if not casts_shadow:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance


## The points of a mesh, stretched, for a collision shape that fits exactly.
static func get_collision_shape(kind: Kind, variant: int, stretch: Vector3) -> ConvexPolygonShape3D:
	var points: PackedVector3Array = get_mesh(kind, variant).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var unique: Dictionary[Vector3, bool] = {}
	for point in points:
		unique[(point * stretch).snapped(Vector3.ONE * 0.01)] = true
	var shape := ConvexPolygonShape3D.new()
	shape.points = PackedVector3Array(unique.keys())
	return shape


## All materials that PlantSway has to keep up to date.
static func get_ground_materials() -> Array[ShaderMaterial]:
	return _ground_materials


## For rock that is built by a script and carries its own colors, such as the ceiling of a cave.
static func get_cave_material() -> ShaderMaterial:
	if not _materials.has("rock"):
		var material := ShaderMaterial.new()
		material.shader = CAVE
		_materials["rock"] = material
	return _materials["rock"]


static func _get_level(kind: Kind) -> String:
	return "forest" if kind < Kind.STALAGMITE else "cave" if kind < Kind.GLOOM_TREE else "deep"


static func _get_material(kind: Kind) -> Material:
	var level := _get_level(kind)
	if GROUND_KINDS.has(kind):
		var look: String = GROUND_KINDS[kind]
		var is_new := not _materials.has(level + look)
		var material := _get_shader_material(level, look, GROUND_PLANT, GROUND_LOOKS[look])
		if is_new:
			_ground_materials.append(material)
		return material
	if kind in LEAVES:
		return _get_shader_material(level, "leaves", FOLIAGE)
	if level != "forest":
		var sway: float = CAVE_SWAY.get(kind, 0.0)
		return _get_shader_material(level, "rock%s" % sway, CAVE, { "sway": sway })
	return _get_trunk_material(level) if kind in TRUNKS else _get_plain_material(level)


static func _get_shader_material(level: String, look: String, shader: Shader, parameters := {}) -> ShaderMaterial:
	if not _materials.has(level + look):
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("picture", load(FOLDER + "nature_%s_painted.png" % level))
		material.set_shader_parameter("lights", load(FOLDER + "nature_%s_glow.png" % level))
		for parameter: String in parameters:
			material.set_shader_parameter(parameter, parameters[parameter])
		_materials[level + look] = material
	return _materials[level + look]


static func _get_plain_material(level: String) -> StandardMaterial3D:
	return load(FOLDER + "nature_%s_painted.tres" % level)


static func _get_trunk_material(level: String) -> StandardMaterial3D:
	if not _materials.has(level + "trunk"):
		var material: StandardMaterial3D = _get_plain_material(level).duplicate()
		material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		material.distance_fade_min_distance = 1.6
		material.distance_fade_max_distance = 4.0
		_materials[level + "trunk"] = material
	return _materials[level + "trunk"]
