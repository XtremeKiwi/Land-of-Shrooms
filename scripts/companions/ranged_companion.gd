class_name RangedCompanion
extends Companion
## A companion that keeps its distance and shoots.

@onready var shooting: RangedCombatComponent = $RangedCombatComponent


func _fight(target: Node3D, delta: float) -> void:
	shooting.fight(target, delta)


func _wants_to_leap(target: Node3D) -> bool:
	return super(target) and not shooting.has_clear_shot(target)
