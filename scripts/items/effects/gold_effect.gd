class_name GoldEffect
extends AttackEffect
## Gives gold.

@export var amount := 1


func _happen(user: Node3D, _target: Node3D, spot: Vector3) -> void:
	GoldPickup.scatter.call_deferred(user.get_parent(), spot, amount)


func describe() -> String:
	return "Drops %d gold (%d %%)" % [amount, roundi(chance * 100.0)]
