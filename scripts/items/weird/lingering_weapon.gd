class_name LingeringWeapon
extends RangedWeapon
## Base class for weapons that leave things behind, and whose special attack does something with them.
## Call remember() for everything that is left behind, and override _trigger().

## The oldest one ends when there are more than this.
@export var maximum := 10

var _things: Array[Node3D] = []


func remember(thing: Node3D) -> void:
	_things = get_things()
	_things.append(thing)
	if _things.size() > maximum:
		_end(_things.pop_front())


## Everything that is still there, in the room where the weapon is.
func get_things() -> Array[Node3D]:
	var list: Array[Node3D] = []
	for thing: Variant in _things:
		if is_instance_valid(thing) and not thing.is_queued_for_deletion() and thing.is_inside_tree():
			list.append(thing)
	return list


## There has to be something to trigger, so it is never wasted.
func use_special(user: Node3D, direction: Vector3) -> bool:
	return not get_things().is_empty() and super(user, direction)


func _on_special_landed(wielder: Node3D) -> void:
	for thing in get_things():
		_trigger(thing, wielder)


## Override this. The special attack reaches one of the things.
func _trigger(_thing: Node3D, _wielder: Node3D) -> void:
	pass


## Override this if one that is too much should not just disappear.
func _end(thing: Node3D) -> void:
	thing.queue_free()
