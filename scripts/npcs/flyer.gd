class_name Flyer
extends AggressiveMob
## Base class for enemies that fly. Extend it and override _fly().

@onready var flight: FlightComponent = $FlightComponent


func _behave(delta: float) -> void:
	chasing.get_direction()
	if movement.is_dashing():
		# Somebody is dragging it.
		movement.move(Vector3.ZERO, false, delta)
	elif chasing.target:
		_fly(chasing.target, delta)
	else:
		flight.fly_to(global_position + wandering.get_direction(delta) + Vector3.UP * 0.1, movement.walk_speed, delta)


## Override this. Called every physics frame while there is a target.
func _fly(_target: Node3D, _delta: float) -> void:
	pass
