class_name HomesickSpore
extends Projectile
## Stays where it lands, also on a moving creature, until it is called back.

enum State { FLYING, WAITING, RETURNING }

@export var return_speed := 34.0
## Seconds until it gives up waiting.
@export var patience := 30.0

var _state := State.FLYING
## The creature it sits on, and where.
var _carrier: Node3D = null
var _offset := Vector3.ZERO


func come_home(return_damage: int) -> void:
	if _state == State.RETURNING:
		return
	_state = State.RETURNING
	damage = return_damage
	speed = return_speed
	_already_hit.clear()
	# It tears loose from whoever it sat on.
	if _has_carrier():
		_already_hit.append(_carrier)
		_hurt(_carrier)


func _physics_process(delta: float) -> void:
	match _state:
		State.FLYING:
			super(delta)
		State.WAITING:
			_wait(delta)
		State.RETURNING:
			if not is_instance_valid(_attacker) or _attacker.get_parent() != get_parent():
				queue_free()
				return
			var way := _attacker.global_position + Vector3.UP * 0.8 - global_position
			if way.length() < 0.8:
				queue_free()
				return
			_direction = way.normalized()
			_face_direction()
			distance_left = INF
			super(delta)


func _wait(delta: float) -> void:
	patience -= delta
	if patience <= 0.0:
		queue_free()
	elif _has_carrier():
		global_position = _carrier.global_position + _offset


func _has_carrier() -> bool:
	return is_instance_valid(_carrier) and not _carrier.is_queued_for_deletion()


func _hit_solid() -> bool:
	if _state == State.RETURNING:
		return false
	_finish()
	return true


func _hit_creature(target: Node3D) -> bool:
	_hurt(target)
	if _state == State.RETURNING:
		return false
	_carrier = target
	_offset = global_position - target.global_position
	_finish()
	return true


func _finish() -> void:
	_state = State.WAITING
	landed.emit(global_position, distance_left > 0.0)
