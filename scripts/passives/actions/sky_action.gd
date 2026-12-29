class_name SkyAction
extends PassiveAction
## Lets spikes of stone fall from above on the nearest enemies.

@export var count := 1
@export var count_per_level := 0.5
@export var radius := 1.8
@export var delay := 0.55
@export var distance := 14.0


func get_count(item: PassiveItem) -> int:
	return count + floori(count_per_level * (item.level - 1))


func act(item: PassiveItem, _target: Node3D, spot: Vector3) -> void:
	var enemies := find_nearest(item, get_spot(item, spot), distance, get_count(item))
	for i in get_count(item):
		if enemies.is_empty():
			return
		var offset := Vector3.ZERO if i < enemies.size() else Vector3(randf_range(-2.0, 2.0), 0.0, randf_range(-2.0, 2.0))
		FallingBlob.drop(item.user, enemies[i % enemies.size()].global_position + offset, radius, get_damage(item),
				delay + 0.09 * i, color, AggressiveMob.GROUP, true)


func describe(item: PassiveItem) -> String:
	return "%d spike%s from the ceiling, %d damage" % [get_count(item), "" if get_count(item) == 1 else "s", get_damage(item)]
