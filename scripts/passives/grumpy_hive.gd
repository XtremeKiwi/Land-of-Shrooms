class_name GrumpyHive
extends PassiveItem
## Bees fly out when the user is hurt, and sting whoever is close.

@export var projectile_scene: PackedScene


func get_damage() -> int:
	return scale_damage(7.0 + 4.0 * level)


func get_count() -> int:
	return 3 + 2 * level


func get_stat_line() -> String:
	return "Getting hurt lets %d bees go, %d damage each" % [get_count(), get_damage()]


func _on_equipped() -> void:
	events.was_hurt.connect(func(_attacker: Node3D, _amount: int) -> void: _swarm.call_deferred())


func _swarm() -> void:
	if not is_active():
		return
	for i in get_count():
		var direction := Vector3(0.0, 0.5, -1.0).rotated(Vector3.UP, TAU * i / get_count())
		Projectile.shoot(projectile_scene, user, user.global_position + Vector3.UP * 1.2, direction, get_damage(), 13.0, 30.0)
