class_name NeutralMob
extends Mob
## A small, harmless animal that backs away when the player gets too close.

@onready var fleeing: FleeComponent = $FleeComponent


func _behave(delta: float) -> void:
	var direction := fleeing.get_direction()
	if fleeing.is_fleeing:
		# Catch its breath once it is safe again.
		wandering.rest()
		move_safely(direction, true, delta)
	else:
		super(delta)
