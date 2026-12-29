class_name ThornVine
extends PassiveItem
## Whoever hurts the user gets hurt too, and so does every enemy right next to the user.

@export var burst_radius := 3.0


func get_damage() -> int:
	return scale_damage(12.0 + 10.0 * level)


func get_stat_line() -> String:
	return "Hits attackers and close enemies for %d damage" % get_damage()


func _on_equipped() -> void:
	events.was_hurt.connect(_on_was_hurt)


func _on_was_hurt(attacker: Node3D, _amount: int) -> void:
	# After this step, because the enemy is still in the middle of its attack.
	_strike_back.call_deferred(attacker)


func _strike_back(attacker: Node3D) -> void:
	Shockwave.spawn(user, burst_radius, color)
	var reached := AttackComponent.hurt_area(user, user, user.global_position + Vector3.UP * 0.5, burst_radius,
			get_damage(), 5.0, AggressiveMob.GROUP)
	# Someone further away, who shot from a distance, gets it too.
	if is_instance_valid(attacker) and attacker not in reached:
		AttackComponent.hurt(user, attacker, get_damage(), 5.0, user.global_position)
