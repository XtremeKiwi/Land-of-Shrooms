class_name BouncingProjectile
extends Projectile
## Bounces off walls and the ground, stronger every time. After hitting a creature it can
## jump on to the next one.

const BOUNCE_COLOR := Color(1.0, 0.75, 0.4)

@export var bounces := 5
## Multiplies the damage with every wall. 1 means no change.
@export var growth := 1.35
## How far it looks for the next creature. 0 means it rolls right through instead.
@export var seek_distance := 9.0


func _hit_solid() -> bool:
	var normal := WorldQuery.find_normal(self, global_position, radius * 1.2)
	if normal == Vector3.ZERO:
		normal = -_direction
	# Already on its way out.
	if normal.dot(_direction) >= 0.0:
		return false
	if not _use_bounce():
		return true
	_go(_direction.bounce(normal))
	global_position += normal * radius * 0.5
	damage = roundi(damage * growth)
	_already_hit.clear()
	Shockwave.spawn(self, 0.6, BOUNCE_COLOR, 0.0, 0.2)
	return true


func _hit_creature(target: Node3D) -> bool:
	_hurt(target)
	if seek_distance <= 0.0:
		return false
	var next := _find_next(target)
	if next == null:
		_finish()
	elif _use_bounce():
		_already_hit.assign([target])
		_go((next.global_position + Vector3.UP * 0.45 - global_position).normalized())
	return true


func _go(direction: Vector3) -> void:
	_direction = direction.normalized()
	_face_direction()


## Ends the flight when there are none left.
func _use_bounce() -> bool:
	bounces -= 1
	if bounces < 0:
		_finish()
	return bounces >= 0


func _find_next(last: Node3D) -> Node3D:
	var nearest: Node3D = null
	for body in WorldQuery.find_bodies(self, global_position, seek_distance):
		if body == last or not body.is_in_group(AggressiveMob.GROUP):
			continue
		if nearest == null or body.global_position.distance_to(global_position) < nearest.global_position.distance_to(global_position):
			nearest = body
	return nearest
