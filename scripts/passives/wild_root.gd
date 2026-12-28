class_name WildRoot
extends PassiveItem
## Defeating someone makes the user faster for a while.

@export var status: Status

var _own_status: Status = null


func get_duration() -> float:
	return 2.5 + 1.0 * level


func get_stat_line() -> String:
	return "Defeating someone: %.1f s of +%d %% speed and attack speed" % [get_duration(), roundi((0.2 + 0.08 * level) * 100.0)]


func _on_equipped() -> void:
	# A copy, because the level changes it.
	_own_status = status.duplicate()
	events.killed.connect(func(_target: Node3D) -> void: StatusComponent.give(user, _own_status, user))


func _on_level_changed() -> void:
	if _own_status == null:
		return
	# Never in the middle of it, or it would take away something else than it gave.
	_own_status = status.duplicate()
	_own_status.duration = get_duration()
	_own_status.stats = { StatsComponent.Stat.MOVE_SPEED: 0.2 + 0.08 * level, StatsComponent.Stat.ATTACK_SPEED: 0.2 + 0.08 * level }
