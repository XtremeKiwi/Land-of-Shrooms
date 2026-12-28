class_name PullEffect
extends AttackEffect
## Pulls everyone around towards the spot, or pushes them away if the strength is negative.

@export var radius := 6.0
@export var strength := 11.0
@export var lift := 0.0


func _happen(user: Node3D, _target: Node3D, spot: Vector3) -> void:
	for body in WorldQuery.find_bodies(user, spot + Vector3.UP * 0.5, radius):
		var movement: MovementComponent = Component.find(body, MovementComponent)
		if movement == null or not body.is_in_group(AggressiveMob.GROUP):
			continue
		var direction := spot - body.global_position
		direction.y = 0.0
		movement.push(direction.normalized() * strength + Vector3.UP * lift)


func describe() -> String:
	return "%s everyone within %.1f m" % ["Pulls" if strength > 0.0 else "Pushes", radius]
