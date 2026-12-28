class_name BubbleTrap
extends Node3D
## Holds a creature in the air for a while. It can do nothing in there.

const COLOR := Color(0.6, 0.9, 1.0)

@export var duration := 2.4
@export var lift := 2.3
@export var lift_speed := 3.0
## How far the fall is felt around it.
@export var splash_radius := 1.9

var target: Node3D = null

var _attacker: Node3D = null
var _damage := 0
var _top := 0.0


func catch(attacker: Node3D, caught: Node3D, damage: int) -> void:
	_attacker = attacker
	target = caught
	_damage = damage
	_top = target.global_position.y + lift
	global_position = target.global_position + Vector3.UP * 0.5
	(target as Mob).set_frozen(true)


## Lets the creature fall. The bang hurts it, and everyone close to it.
func pop(damage := _damage, radius := splash_radius) -> void:
	_release()
	Shockwave.spawn(self, radius, COLOR, 0.0)
	Sounds.play_at(Sounds.BUBBLE, self, 0.6, 5.0)
	if is_instance_valid(_attacker):
		AttackComponent.hurt_area(_attacker, self, global_position, radius, damage, 2.0)
	queue_free()


func _physics_process(delta: float) -> void:
	if not _has_target():
		queue_free()
		return
	target.global_position.y = move_toward(target.global_position.y, _top, lift_speed * delta)
	global_position = target.global_position + Vector3.UP * 0.5
	duration -= delta
	if duration <= 0.0:
		pop()


## Never leave a creature frozen, whatever ends the bubble.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_release()


func _release() -> void:
	if _has_target():
		(target as Mob).set_frozen(false)
	target = null


func _has_target() -> bool:
	return is_instance_valid(target) and not target.is_queued_for_deletion()
