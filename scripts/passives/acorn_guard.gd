class_name AcornGuard
extends PassiveItem
## Blocks one hit completely, and then needs some time to grow back.

var _time_left := 0.0
var _tween: Tween = null


func get_recharge_time() -> float:
	return maxf(16.0 - 2.0 * level, 5.0)


func get_stat_line() -> String:
	var state := "ready" if _time_left <= 0.0 else "%d s" % ceili(_time_left)
	return "Blocks one hit every %d s (%s)" % [roundi(get_recharge_time()), state]


func _on_equipped() -> void:
	get_user_health().add_blocker(_block)


func _physics_process(delta: float) -> void:
	if _time_left <= 0.0:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		looks.show()
		_grow()


## Returns whether the hit was stopped.
func _block() -> bool:
	if _time_left > 0.0:
		return false
	_time_left = get_recharge_time()
	Shockwave.spawn(user, 1.6, color, 0.8)
	# The acorn is used up until it has grown back.
	looks.hide()
	return true


func _grow() -> void:
	var full := looks.scale
	if _tween:
		_tween.kill()
	looks.scale = full * 0.05
	_tween = create_tween()
	_tween.tween_property(looks, "scale", full, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
