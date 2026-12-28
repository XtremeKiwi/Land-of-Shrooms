class_name PullAction
extends PassiveAction
## Pulls all enemies closer, or pushes them away if the strength is negative.

@export var radius := 9.0
@export var strength := 12.0
@export var strength_per_level := 1.5


func act(item: PassiveItem, _target: Node3D, spot: Vector3) -> void:
	var center := get_spot(item, spot)
	Shockwave.spawn_at(item.user, center, radius, color, 0.3)
	var power := strength + signf(strength) * strength_per_level * (item.level - 1)
	for enemy in find_nearest(item, center, radius, 20):
		var way := center - enemy.global_position
		way.y = 0.0
		var movement: MovementComponent = Component.find(enemy, MovementComponent)
		if movement:
			movement.push(way.normalized() * power)


func describe(_item: PassiveItem) -> String:
	return "%s all enemies within %d m" % ["pulls in" if strength > 0.0 else "pushes away", roundi(radius)]
