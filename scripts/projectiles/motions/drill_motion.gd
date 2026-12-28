class_name DrillMotion
extends ProjectileMotion
## Goes through everyone, slowly, and hits them again and again on the way.

@export var hit_interval := 0.16
## The speed while it is inside somebody, as a share.
@export_range(0.05, 1.0) var speed_inside := 0.25

var _speed := 0.0
var _time_to_forget := 0.0


func steer(delta: float) -> void:
	if _speed == 0.0:
		_speed = projectile.speed
		projectile.pierce = 9999
	var is_inside := find_enemy(projectile.radius + 0.9) != null
	projectile.speed = _speed * (speed_inside if is_inside else 1.0)
	_time_to_forget -= delta
	if _time_to_forget <= 0.0:
		_time_to_forget = hit_interval
		projectile.forget_hits()
