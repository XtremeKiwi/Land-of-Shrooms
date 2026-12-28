class_name StaticMoss
extends PassiveItem
## Charges up with every hit. Then lightning jumps from enemy to enemy.

@export var hits_needed := 6

var _hits := 0
## Its own lightning does not charge it.
var _is_striking := false


func get_damage() -> int:
	return scale_damage(12.0 + 9.0 * level)


func get_jumps() -> int:
	return 2 + level


func get_stat_line() -> String:
	return "Every %d hits: lightning for %d damage, up to %d enemies" % [hits_needed, get_damage(), get_jumps()]


func _on_equipped() -> void:
	events.dealt_damage.connect(_on_dealt_damage)


func _on_dealt_damage(target: Node3D, _amount: int) -> void:
	if _is_striking:
		return
	_hits += 1
	if _hits >= hits_needed:
		_hits = 0
		_strike.call_deferred(target.global_position)


func _strike(spot: Vector3) -> void:
	_is_striking = true
	ChainEffect.chain(user, null, spot, get_jumps(), 7.0, get_damage(), color)
	_is_striking = false
