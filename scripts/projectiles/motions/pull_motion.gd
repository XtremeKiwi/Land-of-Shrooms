class_name PullMotion
extends ProjectileMotion
## Sucks enemies towards itself.

@export var distance := 6.0
@export var strength := 60.0


func steer(delta: float) -> void:
	for body in WorldQuery.find_bodies(projectile, projectile.global_position, distance):
		var movement: MovementComponent = Component.find(body, MovementComponent)
		if movement and body.is_in_group(AggressiveMob.GROUP):
			var way := projectile.global_position - body.global_position
			movement.push(way.normalized() * strength * delta)
