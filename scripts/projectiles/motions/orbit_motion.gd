class_name OrbitMotion
extends ProjectileMotion
## Circles around whoever fired it, and hits the same enemy again every now and then.

@export var distance := 2.4
## Radians per second.
@export var turn_speed := 5.0
@export var duration := 5.0
@export var hit_interval := 0.5

var _angle := 0.0
var _time_to_forget := 0.0
var _has_started := false


func steer(delta: float) -> void:
	var center := projectile.get_thrower()
	duration -= delta
	if center == null or duration <= 0.0 or center.get_parent() != projectile.get_parent():
		projectile.finish()
		return
	if not _has_started:
		_has_started = true
		_angle = randf() * TAU
		projectile.speed = 0.0
		projectile.pierce = 9999
	_angle += turn_speed * delta
	_time_to_forget -= delta
	if _time_to_forget <= 0.0:
		_time_to_forget = hit_interval
		projectile.forget_hits()
	projectile.global_position = center.global_position + Vector3(sin(_angle) * distance, 0.75, cos(_angle) * distance)
	projectile.turn_to(Vector3(cos(_angle), 0.0, -sin(_angle)))


func touch_solid() -> Answer:
	return Answer.PASS
