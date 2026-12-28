class_name SeekMotion
extends ProjectileMotion
## Turns towards the nearest enemy.

## Radians per second.
@export var turn_speed := 5.0
@export var distance := 14.0
## Flies straight for this long first.
@export var delay := 0.1


func steer(delta: float) -> void:
	delay -= delta
	if delay > 0.0:
		return
	var enemy := find_enemy(distance)
	if enemy == null:
		return
	var direction := projectile.get_direction()
	var wanted := (enemy.global_position + Vector3.UP * 0.5 - projectile.global_position).normalized()
	var angle := direction.angle_to(wanted)
	if angle > 0.01 and angle < 3.1:
		projectile.turn_to(direction.slerp(wanted, minf(turn_speed * delta / angle, 1.0)).normalized())
