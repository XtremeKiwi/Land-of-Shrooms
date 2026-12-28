class_name BeamAction
extends PassiveAction
## Rays of light at the nearest enemies.

@export var count := 1
@export var count_per_level := 0.5
@export var length := 18.0
@export var width := 0.16


func get_count(item: PassiveItem) -> int:
	return count + floori(count_per_level * (item.level - 1))


func act(item: PassiveItem, _target: Node3D, spot: Vector3) -> void:
	var from := get_spot(item, spot) + Vector3.UP * 1.3
	for enemy in find_nearest(item, from, length, get_count(item)):
		var way := enemy.global_position + Vector3.UP * 0.6 - from
		Beam.fire(item.user, from, way.normalized(), length, width, get_damage(item), color, AggressiveMob.GROUP)


func describe(item: PassiveItem) -> String:
	return "%d ray%s of light, %d damage" % [get_count(item), "" if get_count(item) == 1 else "s", get_damage(item)]
