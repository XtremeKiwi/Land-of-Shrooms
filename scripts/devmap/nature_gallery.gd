class_name NatureGallery
extends Node3D
## Shows every tree, plant and stone of one level with its name.

enum Home { FOREST, CAVES, LAVA_FOREST }

## The first kind of each level in the list of kinds. The others follow it.
const FIRST: Array[NatureShapes.Kind] = [NatureShapes.Kind.OAK, NatureShapes.Kind.STALAGMITE, NatureShapes.Kind.GLOOM_TREE]

@export var home := Home.FOREST
@export var spacing := 4.2
@export var row_distance := 5.0
@export var per_row := 10

## Leaves belong to the trunk in front of them.
const LEAVES: Array[NatureShapes.Kind] = [
	NatureShapes.Kind.OAK_LEAVES, NatureShapes.Kind.PINE_LEAVES, NatureShapes.Kind.BIRCH_LEAVES, NatureShapes.Kind.WILLOW_LEAVES,
	NatureShapes.Kind.PILLAR_MOSS, NatureShapes.Kind.CRYSTAL_SPIRES, NatureShapes.Kind.ROOT_MOSS,
	NatureShapes.Kind.VEIL, NatureShapes.Kind.COLUMN_FUNGUS,
]
## These hang down, so they are shown higher up.
const HANGING: Array[NatureShapes.Kind] = [
	NatureShapes.Kind.HANGING_MOSS, NatureShapes.Kind.STALACTITE, NatureShapes.Kind.HANGING_ROOTS, NatureShapes.Kind.GLOW_WORMS,
	NatureShapes.Kind.MYCELIUM, NatureShapes.Kind.HANGING_CAPS, NatureShapes.Kind.WEB_VEIL, NatureShapes.Kind.SPORE_STRINGS,
	NatureShapes.Kind.BLACK_ROOTS, NatureShapes.Kind.BLACK_SPIKES,
]
const HANGING_HEIGHT := 4.4
## As high as a ceiling, so they are shown smaller.
const TALL: Array[NatureShapes.Kind] = [
	NatureShapes.Kind.ROCK_PILLAR, NatureShapes.Kind.PILLAR_MOSS, NatureShapes.Kind.ROOT_TANGLE, NatureShapes.Kind.ROOT_MOSS, NatureShapes.Kind.CLIFF,
	NatureShapes.Kind.BASALT_COLUMNS, NatureShapes.Kind.COLUMN_FUNGUS, NatureShapes.Kind.DEEP_CLIFF,
]
const TALL_SCALE := 0.5


func _ready() -> void:
	var place := 0
	for kind_name: String in NatureShapes.Kind:
		var kind: NatureShapes.Kind = NatureShapes.Kind[kind_name]
		if kind in LEAVES or not _belongs_here(kind):
			continue
		var spot := Vector3((place % per_row - (per_row - 1) / 2.0) * spacing, 0.0, -(place / per_row) * row_distance)
		_show(kind, spot)
		if kind + 1 in LEAVES:
			_show(kind + 1, spot)
		_add_label(kind_name.capitalize(), spot)
		place += 1


func _belongs_here(kind: NatureShapes.Kind) -> bool:
	return kind >= FIRST[home] and (home + 1 == FIRST.size() or kind < FIRST[home + 1])


func _show(kind: NatureShapes.Kind, spot: Vector3) -> void:
	var shown := MeshInstance3D.new()
	shown.mesh = NatureShapes.get_mesh(kind, 0)
	shown.position = spot + Vector3.UP * (HANGING_HEIGHT if kind in HANGING else 0.0)
	if kind in TALL:
		shown.scale = Vector3.ONE * TALL_SCALE
	add_child(shown)


func _add_label(text: String, spot: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 48
	label.outline_size = 14
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = spot + Vector3(0.0, 0.5, 1.5)
	add_child(label)
