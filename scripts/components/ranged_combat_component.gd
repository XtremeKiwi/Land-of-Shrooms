class_name RangedCombatComponent
extends Component
## Fights from a distance: shoots when there is a clear shot, comes closer when there is none,
## and otherwise keeps moving. Works for any Fighter whose attack fires projectiles.

## Still shoots when the target is this much further away than it wants to be.
const EXTRA_RANGE := 3.0

@onready var fighter: Fighter = get_parent()
@onready var distance_keeping: KeepDistanceComponent = Component.find(fighter, KeepDistanceComponent)


## Call this every physics frame while there is a target. Moves the fighter.
func fight(target: Node3D, delta: float) -> void:
	var gun: ProjectileAttackComponent = fighter.attack
	var to_target := fighter.chasing.direction_to(target)
	var distance := fighter.chasing.distance_to(target)
	var can_shoot := gun.has_clear_shot(fighter, target)
	var is_walking := distance_keeping.is_too_far(distance) or not can_shoot
	# On the way it looks ahead, and otherwise at its target.
	fighter.movement.turn_towards(fighter.chasing.get_direction() if is_walking and not distance_keeping.is_too_close(distance) else to_target, delta)
	var in_range := distance < distance_keeping.maximum_distance + EXTRA_RANGE
	if can_shoot and in_range and gun.attack(fighter, target.global_position - fighter.global_position):
		return
	if is_walking:
		fighter.follow(fighter.chasing.get_direction(), delta)
	else:
		fighter.move_safely(distance_keeping.get_direction(to_target, distance, delta),
			distance_keeping.is_too_close(distance), delta, target)


func has_clear_shot(target: Node3D) -> bool:
	return (fighter.attack as ProjectileAttackComponent).has_clear_shot(fighter, target)
