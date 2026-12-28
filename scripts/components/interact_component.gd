class_name InteractComponent
extends ProximityComponent
## Lets a creature use the nearest interactable object, such as a chest.
## An interactable is in the group below and has interact_text and interact(user).

const GROUP := &"interactables"

@export var interact_range := 2.4


func _init() -> void:
	target_group = GROUP


## The object that interact() would use, or null if none is within reach.
func get_in_reach() -> Node3D:
	var nearest := find_nearest()
	return nearest if nearest and distance_to(nearest) <= interact_range else null


## Returns false if there was nothing to use.
func interact() -> bool:
	var target := get_in_reach()
	if target == null:
		return false
	target.interact(body)
	return true
