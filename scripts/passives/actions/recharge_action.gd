class_name RechargeAction
extends PassiveAction
## Makes special attacks, or the ability of the character, ready sooner.

@export var seconds := 0.6
@export var seconds_per_level := 0.2
@export var for_ability := false


func act(item: PassiveItem, _target: Node3D, _spot: Vector3) -> void:
	var time := seconds + seconds_per_level * (item.level - 1)
	if for_ability:
		(Component.find(item.user, CharacterAbility) as CharacterAbility).recharge(time)
		return
	for weapon in (Component.find(item.user, ItemHolderComponent) as ItemHolderComponent).get_all():
		if weapon is Weapon:
			weapon.special_attack.recharge(time)


func describe(item: PassiveItem) -> String:
	return "your %s is ready %.1f s sooner" % ["ability" if for_ability else "special attack", seconds + seconds_per_level * (item.level - 1)]
