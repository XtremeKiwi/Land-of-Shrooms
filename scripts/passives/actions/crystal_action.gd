class_name CrystalAction
extends PassiveAction
## Crystals shoot up in a star around a spot.

@export var rows := 5
@export var length := 1
@export var step := 1.7
@export var radius := 1.1


func act(item: PassiveItem, _target: Node3D, spot: Vector3) -> void:
	var turn := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	CrystalEffect.raise(item.user, get_spot(item, spot), turn, rows + item.level - 1, 360.0, length, step, radius, get_damage(item), 0.25, 0.08)


func describe(item: PassiveItem) -> String:
	return "%d crystals shoot up, %d damage" % [(rows + item.level - 1) * length, get_damage(item)]
