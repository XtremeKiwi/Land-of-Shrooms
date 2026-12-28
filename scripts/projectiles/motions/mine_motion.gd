class_name MineMotion
extends ProjectileMotion
## Lies where it lands, and goes off when an enemy comes close.

@export var trigger_distance := 1.6
@export var patience := 20.0
## Seconds before it is dangerous.
@export var arming_time := 0.4

var _is_lying := false


func steer(delta: float) -> void:
	if not _is_lying:
		return
	projectile.speed = 0.0
	arming_time -= delta
	patience -= delta
	if patience <= 0.0 or (arming_time <= 0.0 and find_enemy(trigger_distance)):
		projectile.finish()


func touch_solid() -> Answer:
	_is_lying = true
	projectile.keep_only(self)
	return Answer.STAY
