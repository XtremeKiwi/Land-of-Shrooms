class_name RangedMob
extends AggressiveMob
## An enemy that keeps its distance and shoots. Its AttackComponent fires projectiles.

@onready var shooting: RangedCombatComponent = $RangedCombatComponent


func _fight(target: Node3D, delta: float) -> void:
	shooting.fight(target, delta)


## It can shoot over a height difference, so it only leaps when something is in the way.
func _wants_to_leap(target: Node3D) -> bool:
	return super(target) and not shooting.has_clear_shot(target)
