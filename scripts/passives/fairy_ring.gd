class_name FairyRing
extends PassiveItem
## During fights a ring of mushrooms grows around the user every now and then.
## It heals friends and hurts enemies.

@export var interval := 9.0
@export var duration := 4.5

var _time_left := 3.0


func get_damage() -> int:
	return scale_damage(4.0 + 3.0 * level)


func get_heal() -> int:
	return level


func get_radius() -> float:
	return 2.4 + 0.3 * level


func get_stat_line() -> String:
	return "Every %d s: a ring that heals %d and does %d damage per second" % [roundi(interval),
		roundi(get_heal() / GroundZone.TICK), roundi(get_damage() / GroundZone.TICK)]


func _physics_process(delta: float) -> void:
	if not is_active() or get_tree().get_first_node_in_group(AggressiveMob.GROUP) == null:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_time_left = interval
		GroundZone.spawn(user, user.global_position, get_radius(), duration, color, get_damage(), null, get_heal())
