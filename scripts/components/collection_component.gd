class_name CollectionComponent
extends Component
## Base class for having one of each kind of something with levels. Getting a kind that is already
## there upgrades that one instead. Used for companions and for passive items.
## What it holds needs: kind, level, gain_levels(count) and get_upgrade_text().

## Emitted for something new and for upgrades, with texts to show.
signal gained(title: String, description: String)

## By the name of their kind, in the order they were found.
var _owned: Dictionary[String, Node3D] = {}

@onready var body: Node3D = get_parent()


func has_kind(kind: String) -> bool:
	return _owned.has(kind)


func get_all() -> Array[Node3D]:
	return _owned.values()


## Takes something out without removing it from the game. Returns null if it is not there.
func remove(kind: String) -> Node3D:
	var thing: Node3D = _owned.get(kind)
	_owned.erase(kind)
	return thing


func add(scene: PackedScene, levels: int) -> void:
	var thing: Node3D = scene.instantiate()
	var kind: String = thing.kind
	if has_kind(kind):
		thing.free()
		thing = _owned[kind]
		thing.gain_levels(levels)
		gained.emit("%s is now level %d" % [kind, thing.level], thing.get_upgrade_text())
		return
	_owned[kind] = thing
	_welcome(thing, levels)
	gained.emit(_get_welcome_title(kind), thing.get_upgrade_text())


## Override this. Adds something new to the game.
func _welcome(_thing: Node3D, _levels: int) -> void:
	pass


func _get_welcome_title(kind: String) -> String:
	return kind
