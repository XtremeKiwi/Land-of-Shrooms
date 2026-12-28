class_name GoldNose
extends PassiveItem
## Gold comes flying from far away.

@export var reach_per_level := 5.0


func get_stat_line() -> String:
	return "Gold flies to you from %d m further away" % roundi(reach_per_level * level)


func _on_level_changed() -> void:
	(Component.find(user, WalletComponent) as WalletComponent).extra_reach = reach_per_level * level
