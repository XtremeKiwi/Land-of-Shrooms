class_name GoldAction
extends PassiveAction
## Drops gold, or gives interest on what the user already has.

@export var amount := 3
@export var amount_per_level := 1
## A share of the gold that the user has, on top of the amount.
@export var interest := 0.0
@export var most_interest := 12


func act(item: PassiveItem, _target: Node3D, spot: Vector3) -> void:
	var total := amount + amount_per_level * (item.level - 1)
	if interest > 0.0:
		var wallet: WalletComponent = Component.find(item.user, WalletComponent)
		total += mini(roundi(wallet.gold * interest), most_interest * item.level)
	GoldPickup.scatter(item.user.get_parent(), get_spot(item, spot), total, 1.6)


func describe(item: PassiveItem) -> String:
	var text := "%d gold" % (amount + amount_per_level * (item.level - 1))
	return text + (", and %d %% of what you have (up to %d)" % [roundi(interest * 100.0), most_interest * item.level] if interest > 0.0 else "")
