class_name BuddingCap
extends AggressiveMob
## A mushroom that is not finished when it is defeated: the little ones on its cap jump off and go on.

const POP_COLOR := Color(1.0, 0.62, 0.8)

@export var bud: PackedScene
@export var bud_count := 3


## Before it is gone, so that a room knows that the fight is not over.
func _die() -> void:
	reinforcements_wanted.emit(bud, bud_count, global_position)
	Shockwave.spawn(self, 2.0, POP_COLOR)
	super()

