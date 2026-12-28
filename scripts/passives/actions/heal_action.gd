class_name HealAction
extends PassiveAction
## Heals the user.

@export var amount := 2
@export var amount_per_level := 1.0


func get_amount(item: PassiveItem) -> int:
	return amount + floori(amount_per_level * (item.level - 1))


func act(item: PassiveItem, _target: Node3D, _spot: Vector3) -> void:
	if item.get_user_health().heal(get_amount(item)):
		Shockwave.spawn(item.user, 1.1, color)


func describe(item: PassiveItem) -> String:
	return "heals %d" % get_amount(item)
