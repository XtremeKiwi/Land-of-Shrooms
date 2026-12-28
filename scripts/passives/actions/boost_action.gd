class_name BoostAction
extends PassiveAction
## Makes the user a little stronger every time, up to a limit.
## The bonus stays, or it is gone after a while without another one, or when the user is hurt.

@export var stats: Dictionary[StatsComponent.Stat, float] = {}
@export var maximum := 20
@export var maximum_per_level := 5
## Seconds. 0 means that it stays.
@export var duration := 0.0
@export var is_lost_when_hurt := false

var _count := 0
var _time_left := 0.0
var _item: PassiveItem = null
var _stats: StatsComponent = null


func prepare(item: PassiveItem) -> void:
	_item = item
	_stats = Component.find(item.user, StatsComponent)
	if is_lost_when_hurt:
		item.events.was_hurt.connect(func(_attacker: Node3D, _amount: int) -> void: _lose())


func act(item: PassiveItem, _target: Node3D, _spot: Vector3) -> void:
	_time_left = duration
	if _count >= _get_maximum(item):
		return
	_count += 1
	for stat in stats:
		_stats.add(stat, stats[stat])


func _physics_process(delta: float) -> void:
	if duration <= 0.0 or _count == 0:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_lose()


func _lose() -> void:
	for stat in stats:
		_stats.add(stat, -stats[stat] * _count)
	_count = 0


func _get_maximum(item: PassiveItem) -> int:
	return maximum + maximum_per_level * maxi(item.level - 1, 0)


func describe(item: PassiveItem) -> String:
	var parts := PackedStringArray()
	for stat in stats:
		parts.append(StatsComponent.describe(stat, stats[stat]))
	var end := " until you are hurt" if is_lost_when_hurt else " for %d s" % roundi(duration) if duration > 0.0 else ""
	return "%s%s (%d of %d)" % [", ".join(parts), end, _count, _get_maximum(item)]
