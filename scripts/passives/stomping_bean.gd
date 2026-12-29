class_name StompingBean
extends PassiveItem
## Landing after a jump shakes the ground. The deeper the fall, the harder.

const MINIMUM_FALL := 1.2

var _peak := 0.0
var _was_in_air := false


func get_damage(fall := 2.0) -> int:
	return scale_damage((10.0 + 8.0 * level) * minf(0.5 + fall * 0.25, 3.0))


func get_radius() -> float:
	return 2.2 + 0.3 * level


func get_stat_line() -> String:
	return "Landing from a jump does %d damage (%.1f m)" % [get_damage(), get_radius()]


func _physics_process(_delta: float) -> void:
	if not is_active():
		return
	var height := user.global_position.y
	if not user.is_on_floor():
		_peak = maxf(_peak, height) if _was_in_air else height
		_was_in_air = true
	elif _was_in_air:
		_was_in_air = false
		if _peak - height >= MINIMUM_FALL:
			Shockwave.spawn(user, get_radius(), color)
			AttackComponent.hurt_area(user, user, user.global_position + Vector3.UP * 0.4, get_radius(),
					get_damage(_peak - height), 9.0, AggressiveMob.GROUP)
