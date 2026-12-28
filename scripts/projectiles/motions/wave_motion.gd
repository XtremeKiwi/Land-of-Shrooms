class_name WaveMotion
extends ProjectileMotion
## Swings from side to side, or flies in a spiral.

## How far it turns away from its course, in degrees.
@export var angle := 50.0
## Swings per second.
@export var frequency := 2.0
@export var is_spiral := false
## Two projectiles with a different start cross each other. 0.5 is the exact opposite.
@export_range(0.0, 1.0) var start := 0.0

## Every other projectile swings the other way, so two of them cross each other.
@export var alternates := false

static var _is_other := false

var _time := 0.0
var _course := Vector3.ZERO


func steer(delta: float) -> void:
	if _course == Vector3.ZERO:
		_course = projectile.get_direction()
		if alternates:
			_is_other = not _is_other
			start = 0.5 if _is_other else 0.0
	_time += delta
	var phase := (_time * frequency + start + 0.25) * TAU
	var side := _course.cross(Vector3.UP).normalized()
	var turn := side * sin(phase)
	if is_spiral:
		turn += side.cross(_course) * cos(phase)
	projectile.turn_to((_course + turn * tan(deg_to_rad(angle))).normalized())
