class_name RepeatAttackComponent
extends AttackComponent
## An attack that hits several times in a row.

@export var hits := 4
@export var interval := 0.25

var _hits_left := 0


func attack(attacker: Node3D, direction: Vector3) -> bool:
	if not super(attacker, direction):
		return false
	_hits_left = hits
	return true


func _describe_damage(attacker: Node3D) -> String:
	return "%d x %s" % [hits, super(attacker)]


func _hit_targets() -> void:
	super()
	_hits_left -= 1
	if _hits_left > 0:
		_already_hit.clear()
		_windup_left = interval
		is_winding_up = true
		_is_silent = false
