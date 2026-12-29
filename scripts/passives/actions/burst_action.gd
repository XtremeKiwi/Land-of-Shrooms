class_name BurstAction
extends PassiveAction
## An explosion around the user or the target.

@export var radius := 3.0
@export var radius_per_level := 0.2
@export var knockback := 7.0
@export var status: Status


func get_radius(item: PassiveItem) -> float:
	return radius + radius_per_level * (item.level - 1)


func act(item: PassiveItem, _target: Node3D, spot: Vector3) -> void:
	var center := get_spot(item, spot)
	Shockwave.spawn_at(item.user, center, get_radius(item), color)
	for enemy in AttackComponent.hurt_area(item.user, item.user, center + Vector3.UP * 0.5, get_radius(item),
			get_damage(item), knockback, AggressiveMob.GROUP):
		StatusComponent.give(enemy, status, item.user, get_damage(item))


func describe(item: PassiveItem) -> String:
	return "a burst for %d damage (%.1f m)%s" % [get_damage(item), get_radius(item), ", " + status.title.to_lower() if status else ""]
