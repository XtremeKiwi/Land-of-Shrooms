class_name SlimeTrail
extends PassiveItem
## The user leaves a trail of slime. Whoever walks through it gets slow and hurt.

@export var status: Status
@export var distance_between := 1.3

var _last_spot := Vector3.INF


func get_damage() -> int:
	return scale_damage(2.0 + 2.0 * level)


func get_duration() -> float:
	return 2.0 + 0.4 * level


func get_stat_line() -> String:
	return "%d damage per second, for %.1f s, and slow" % [roundi(get_damage() / GroundZone.TICK), get_duration()]


func _physics_process(_delta: float) -> void:
	if not is_active() or not user.is_on_floor() or user.global_position.distance_to(_last_spot) < distance_between:
		return
	_last_spot = user.global_position
	GroundZone.spawn(user, user.global_position, 0.95, get_duration(), color, get_damage(), status)
