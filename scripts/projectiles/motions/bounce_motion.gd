class_name BounceMotion
extends ProjectileMotion
## Bounces off walls and the ground, and gets a bit stronger every time.

@export var bounces := 4
## Every bounce multiplies the damage by this.
@export var growth := 1.2


func touch_solid() -> Answer:
	var normal := WorldQuery.find_normal(projectile, projectile.global_position, projectile.radius * 1.2)
	if normal == Vector3.ZERO or normal.dot(projectile.get_direction()) >= 0.0:
		return Answer.PASS
	bounces -= 1
	if bounces < 0:
		return Answer.NOTHING
	projectile.damage = roundi(projectile.damage * growth)
	projectile.turn_to(projectile.get_direction().bounce(normal))
	projectile.forget_hits()
	return Answer.STAY
