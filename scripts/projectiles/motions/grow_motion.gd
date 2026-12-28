class_name GrowMotion
extends ProjectileMotion
## Gets bigger and stronger while it flies.

@export var growth_per_second := 1.6
@export var maximum := 3.5

var _size := 1.0
var _start_damage := 0
var _start_radius := 0.0


func steer(delta: float) -> void:
	if _start_damage == 0:
		_start_damage = projectile.damage
		_start_radius = projectile.radius
	_size = minf(_size + growth_per_second * delta, maximum)
	projectile.damage = roundi(_start_damage * _size)
	projectile.radius = _start_radius * _size
	projectile.visual.scale = Vector3.ONE * _size


## Only its middle can be stopped, or it would get stuck on the ground when it is big.
func touch_solid() -> Answer:
	if WorldQuery.find_normal(projectile, projectile.global_position, _start_radius * 0.8) == Vector3.ZERO:
		return Answer.PASS
	return Answer.NOTHING
