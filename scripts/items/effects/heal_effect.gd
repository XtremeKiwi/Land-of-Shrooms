class_name HealEffect
extends AttackEffect
## Heals the user, or costs them health if the amount is negative.

@export var amount := 2


func _happen(user: Node3D, _target: Node3D, _spot: Vector3) -> void:
	var health: HealthComponent = Component.find(user, HealthComponent)
	if amount >= 0:
		health.heal(amount)
	elif health.health > -amount:
		# It never kills, and nothing can block it.
		health.lose(-amount)


func describe() -> String:
	return "Heals you %d" % amount if amount >= 0 else "Costs you %d health" % -amount
