class_name DashAttackComponent
extends TouchAttackComponent
## An attack that rushes the attacker forward and hurts everything on the way.
## The wind-up is the length of the dash. The attacker needs a MovementComponent.

@export var dash_speed := 18.0


func attack(attacker: Node3D, direction: Vector3) -> bool:
	if not super(attacker, direction):
		return false
	var movement: MovementComponent = Component.find(attacker, MovementComponent)
	if movement:
		movement.dash(_direction, dash_speed, windup)
	return true
