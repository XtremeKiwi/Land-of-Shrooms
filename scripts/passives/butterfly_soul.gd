class_name ButterflySoul
extends PassiveItem
## Saves the user from a deadly hit, and then needs a long time to come back.

var _time_left := 0.0


func get_recharge_time() -> float:
	return maxf(140.0 - 20.0 * level, 40.0)


func get_share() -> float:
	return minf(0.2 + 0.1 * level, 0.8)


func get_stat_line() -> String:
	var state := "ready" if _time_left <= 0.0 else "%d s" % ceili(_time_left)
	return "Survive a deadly hit with %d %% health, every %d s (%s)" % [roundi(get_share() * 100.0), roundi(get_recharge_time()), state]


func _on_equipped() -> void:
	get_user_health().add_rescuer(_rescue)


func _physics_process(delta: float) -> void:
	if _time_left > 0.0:
		_time_left -= delta
		looks.visible = _time_left <= 0.0


## Returns the health to go on with, or 0 if it cannot help.
func _rescue() -> int:
	if _time_left > 0.0:
		return 0
	_time_left = get_recharge_time()
	Shockwave.spawn(user, 5.0, color)
	_push_away.call_deferred()
	return maxi(roundi(get_user_health().max_health * get_share()), 1)


func _push_away() -> void:
	AttackComponent.hurt_area(user, user, user.global_position + Vector3.UP * 0.5, 5.0, scale_damage(20.0), 16.0, AggressiveMob.GROUP)
