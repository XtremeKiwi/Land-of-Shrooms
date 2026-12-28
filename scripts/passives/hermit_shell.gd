class_name HermitShell
extends PassiveItem
## Standing still makes the user hide in a shell: much more armor, and a little healing.

@export var time_needed := 0.7

var _time_still := 0.0
var _is_hiding := false
var _armor := 0.0
var _time_to_heal := 1.0

@onready var _stats: StatsComponent = null


func get_armor() -> float:
	return 0.5 + 0.25 * level


func get_stat_line() -> String:
	return "Standing still: +%d %% armor, heals %d per second in fights" % [roundi(get_armor() * 100.0), level]


func _on_equipped() -> void:
	_stats = Component.find(user, StatsComponent)


func _physics_process(delta: float) -> void:
	if not is_active():
		return
	var is_still := Vector2(user.velocity.x, user.velocity.z).length() < 0.3
	_time_still = _time_still + delta if is_still else 0.0
	if _time_still >= time_needed and not _is_hiding:
		_is_hiding = true
		_armor = get_armor()
		_stats.add(StatsComponent.Stat.ARMOR, _armor)
		Shockwave.spawn(user, 1.2, color)
	elif not is_still:
		_come_out()
	if _is_hiding and get_tree().get_first_node_in_group(AggressiveMob.GROUP):
		_time_to_heal -= delta
		if _time_to_heal <= 0.0:
			_time_to_heal = 1.0
			get_user_health().heal(level)


func _come_out() -> void:
	if _is_hiding:
		_is_hiding = false
		_stats.add(StatsComponent.Stat.ARMOR, -_armor)
