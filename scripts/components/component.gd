class_name Component
extends Node
## Base class for reusable abilities. Add a component as a direct child of any
## object (player, NPC, crate...) to give that object the ability.


## Returns the object's component of the given type, or null if it has none.
## Example: Component.find(body, HealthComponent)
static func find(object: Node, type: Script) -> Component:
	for child in object.get_children():
		if is_instance_of(child, type):
			return child
	return null
