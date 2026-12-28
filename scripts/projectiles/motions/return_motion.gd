class_name ReturnMotion
extends ProjectileMotion
## Comes back to whoever threw it, and hits everything a second time.

## Seconds until it turns around.
@export var turn_time := 0.5
@export var return_speed := 26.0

var _is_returning := false


func steer(delta: float) -> void:
	turn_time -= delta
	if turn_time <= 0.0 and not _is_returning:
		_turn_around()
	if not _is_returning:
		return
	var thrower := projectile.get_thrower()
	if thrower == null or thrower.get_parent() != projectile.get_parent():
		projectile.finish()
		return
	var way := thrower.global_position + Vector3.UP * 0.8 - projectile.global_position
	if way.length() < 0.9:
		projectile.finish()
		return
	projectile.turn_to(way.normalized())
	projectile.distance_left = 99.0


func touch_solid() -> Answer:
	if not _is_returning:
		_turn_around()
	return Answer.PASS


func _turn_around() -> void:
	_is_returning = true
	projectile.speed = return_speed
	projectile.forget_hits()
