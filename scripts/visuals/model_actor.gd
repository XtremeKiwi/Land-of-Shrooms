class_name ModelActor
extends Node3D
## Only the looks of a creature: it breathes and can dance, but it never walks, fights
## or listens to the keyboard. For menus and pictures.

## Null if it cannot dance.
var dance: DanceComponent = null


## Takes the model out of the creature. The rest of the creature is removed.
static func create(creature: Node3D) -> ModelActor:
	var actor := ModelActor.new()
	var model: Node3D = creature.get_node("Model")
	creature.remove_child(model)
	creature.free()
	model.owner = null
	model.position = Vector3.ZERO
	actor.add_child(model)
	if model.has_node("Rig/Body"):
		var animation := BodyAnimationComponent.new()
		animation.model = model
		actor.add_child(animation)
		actor.dance = DanceComponent.new()
		actor.dance.rig = model.get_node("Rig")
		actor.add_child(actor.dance)
	return actor
