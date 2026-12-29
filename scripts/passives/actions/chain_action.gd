class_name ChainAction
extends PassiveAction
## Lightning that jumps from one enemy to the next.

@export var jumps := 3
@export var reach := 7.0
@export var status: Status


func act(item: PassiveItem, target: Node3D, spot: Vector3) -> void:
	ChainEffect.chain(item.user, target if at_target else null, get_spot(item, spot), jumps + item.level - 1, reach,
			get_damage(item), color, status)


func describe(item: PassiveItem) -> String:
	return "lightning for %d damage, up to %d enemies" % [get_damage(item), jumps + item.level - 1]
