class_name WaitMotion
extends ProjectileMotion
## Hangs in the air for a moment. Then it shoots off to where its owner is aiming by then.

@export var delay := 1.0
@export var drift := 1.5

var _speed := 0.0


func steer(delta: float) -> void:
	if delay <= 0.0:
		return
	if _speed == 0.0:
		_speed = projectile.speed
		projectile.speed = drift
	delay -= delta
	if delay > 0.0:
		return
	projectile.speed = _speed
	var player := projectile.get_thrower() as Player
	if player:
		var goal: Vector3 = player.camera.find_aim().point
		projectile.turn_to((goal - projectile.global_position).normalized())


func touch_solid() -> Answer:
	return Answer.STAY if delay > 0.0 else Answer.NOTHING
