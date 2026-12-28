class_name WaveAction
extends PassiveAction
## A ring of shaking earth runs outwards.

@export var radius := 7.0
@export var radius_per_level := 0.8
@export var speed := 11.0


func act(item: PassiveItem, _target: Node3D, spot: Vector3) -> void:
	RingWave.send(item.user, get_spot(item, spot), _get_radius(item), speed, get_damage(item), color, AggressiveMob.GROUP)


func _get_radius(item: PassiveItem) -> float:
	return radius + radius_per_level * (item.level - 1)


func describe(item: PassiveItem) -> String:
	return "a wave through the ground, %d damage (%d m)" % [get_damage(item), roundi(_get_radius(item))]
