class_name FallMotion
extends ProjectileMotion
## Is thrown up and falls down in an arc. It can bounce on the ground a few times,
## and explode after a certain time.

@export var gravity := 22.0
## Extra speed upwards at the start.
@export var lift := 6.0
@export var bounces := 0
## Speed that is left after a bounce.
@export_range(0.0, 1.0) var bounciness := 0.7
## Seconds until it ends by itself. 0 means never.
@export var fuse := 0.0

var _velocity := Vector3.ZERO


func steer(delta: float) -> void:
	if _velocity == Vector3.ZERO:
		_velocity = projectile.get_direction() * projectile.speed + Vector3.UP * lift
	_velocity.y -= gravity * delta
	_apply()
	if fuse > 0.0:
		fuse -= delta
		if fuse <= 0.0:
			projectile.finish()


func touch_solid() -> Answer:
	var normal := WorldQuery.find_normal(projectile, projectile.global_position, projectile.radius * 1.2)
	if normal == Vector3.ZERO:
		normal = Vector3.UP
	if normal.dot(_velocity) >= 0.0:
		return Answer.PASS
	bounces -= 1
	if bounces < 0 and fuse <= 0.0:
		return Answer.NOTHING
	_velocity = _velocity.bounce(normal) * (bounciness if bounces >= 0 else 0.25)
	_apply()
	projectile.forget_hits()
	return Answer.STAY


func _apply() -> void:
	projectile.speed = _velocity.length()
	projectile.turn_to(_velocity.normalized())
