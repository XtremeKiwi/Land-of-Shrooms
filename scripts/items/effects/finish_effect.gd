class_name FinishEffect
extends AttackEffect
## Defeats whoever has only a little health left. Does not work on bosses.

@export_range(0.0, 1.0) var threshold := 0.2
@export var color := Color(1.0, 0.95, 0.7)


func _happen(user: Node3D, target: Node3D, _spot: Vector3) -> void:
	if target == null or target is Boss:
		return
	var health: HealthComponent = Component.find(target, HealthComponent)
	if health.is_dead() or health.health > health.max_health * threshold:
		return
	Shockwave.spawn(target, 1.4, color, 0.6)
	# As a hit, so that everything that waits for a defeat hears about it.
	AttackComponent.hurt(user, target, health.max_health * 5, 0.0, user.global_position)


func describe() -> String:
	return "Defeats enemies below %d %% health" % roundi(threshold * 100.0)
