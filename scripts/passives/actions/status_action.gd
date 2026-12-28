class_name StatusAction
extends PassiveAction
## Gives a status to the target, to everyone around, or to the user.

@export var status: Status
@export var on_user := false
## 0 is only the target.
@export var radius := 0.0
@export var duration_per_level := 0.4

var _own_status: Status = null


func prepare(item: PassiveItem) -> void:
	update(item)


## A copy, because the level changes how long it lasts.
func update(item: PassiveItem) -> void:
	_own_status = status.duplicate()
	_own_status.duration = status.duration + duration_per_level * maxi(item.level - 1, 0)


func act(item: PassiveItem, target: Node3D, spot: Vector3) -> void:
	if on_user:
		StatusComponent.give(item.user, _own_status, item.user, 0)
		Shockwave.spawn(item.user, 1.3, status.color)
	elif radius > 0.0:
		var center := get_spot(item, spot)
		Shockwave.spawn_at(item.user, center, radius, status.color)
		for enemy in find_nearest(item, center, radius, 12):
			StatusComponent.give(enemy, _own_status, item.user, get_damage(item))
	elif target:
		StatusComponent.give(target, _own_status, item.user, get_damage(item))


func describe(item: PassiveItem) -> String:
	var time := status.duration + duration_per_level * maxi(item.level - 1, 0)
	var text := "%s for %.1f s" % [status.title.to_lower(), time]
	return "you get %s" % text if on_user else "%s%s" % [text, " (%.1f m)" % radius if radius > 0.0 else ""]
