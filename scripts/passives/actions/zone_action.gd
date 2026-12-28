class_name ZoneAction
extends PassiveAction
## Leaves a patch on the ground that hurts enemies or heals friends.

@export var radius := 2.4
@export var duration := 3.0
@export var duration_per_level := 0.3
## Per second.
@export var heal := 0.0
@export var heal_per_level := 0.0
@export var status: Status


func act(item: PassiveItem, _target: Node3D, spot: Vector3) -> void:
	var hurts := damage > 0.0
	GroundZone.spawn(item.user, get_spot(item, spot), radius, _get_duration(item), color,
		maxi(roundi(get_damage(item) * GroundZone.TICK), 1) if hurts else 0, status, ceili(_get_heal(item) * GroundZone.TICK))


func _get_duration(item: PassiveItem) -> float:
	return duration + duration_per_level * (item.level - 1)


func _get_heal(item: PassiveItem) -> float:
	return heal + heal_per_level * (item.level - 1)


func describe(item: PassiveItem) -> String:
	var parts := PackedStringArray()
	if damage > 0.0:
		parts.append("%d damage per second" % get_damage(item))
	if heal > 0.0:
		parts.append("heals about %d per second" % roundi(_get_heal(item)))
	if status:
		parts.append(status.title.to_lower())
	return "a patch for %.1f s (%s)" % [_get_duration(item), ", ".join(parts)]
