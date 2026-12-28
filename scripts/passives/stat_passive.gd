class_name StatPassive
extends PassiveItem
## A passive item that makes the user stronger, always or only under some condition.

enum Condition {
	ALWAYS,
	LOW_HEALTH, ## Below 35 %.
	FULL_HEALTH, ## Above 90 %.
	STANDING,
	AIR,
	ALONE, ## Exactly one enemy is near.
	CROWD, ## For every enemy that is near, up to 5.
	GOLD, ## For every 50 gold, up to 5 times.
	COMPANIONS, ## For every companion.
	PASSIVES, ## For every kind of passive item.
}

@export var condition := Condition.ALWAYS
## At level 1, and for every level after that.
@export var stats: Dictionary[StatsComponent.Stat, float] = {}
@export var stats_per_level: Dictionary[StatsComponent.Stat, float] = {}

const TEXTS: Dictionary[Condition, String] = {
	Condition.ALWAYS: "", Condition.LOW_HEALTH: "Below 35 % health: ", Condition.FULL_HEALTH: "Above 90 % health: ",
	Condition.STANDING: "Standing still: ", Condition.AIR: "In the air: ", Condition.ALONE: "Against a single enemy: ",
	Condition.CROWD: "For every enemy near you: ", Condition.GOLD: "For every 50 gold: ",
	Condition.COMPANIONS: "For every companion: ", Condition.PASSIVES: "For every passive item: ",
}
const NEAR := 9.0
const MOST := 5
const CHECK_TIME := 0.2

## What was given, so that exactly this can be taken away again.
var _given: Dictionary[StatsComponent.Stat, float] = {}
var _check_left := 0.0

@onready var _stats: StatsComponent = null


func get_stat_line() -> String:
	var parts := PackedStringArray()
	for stat in stats:
		parts.append(StatsComponent.describe(stat, _get_amount(stat)))
	return TEXTS[condition] + ", ".join(parts)


func _get_amount(stat: StatsComponent.Stat) -> float:
	return stats[stat] + stats_per_level.get(stat, 0.0) * maxi(level - 1, 0)


func _on_equipped() -> void:
	_stats = Component.find(user, StatsComponent)


func _on_level_changed() -> void:
	_update()


func _physics_process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0 and is_active() and condition != Condition.ALWAYS:
		_check_left = CHECK_TIME
		_update()


func _update() -> void:
	var times := _count_times()
	for stat in stats:
		var wanted: float = _get_amount(stat) * times
		var change: float = wanted - _given.get(stat, 0.0)
		if absf(change) > 0.0001:
			_given[stat] = wanted
			_stats.add(stat, change)


func _count_times() -> int:
	match condition:
		Condition.LOW_HEALTH:
			return int(get_user_health().health < get_user_health().max_health * 0.35)
		Condition.FULL_HEALTH:
			return int(get_user_health().health > get_user_health().max_health * 0.9)
		Condition.STANDING:
			return int(Vector2(user.velocity.x, user.velocity.z).length() < 0.3)
		Condition.AIR:
			return int(not user.is_on_floor())
		Condition.ALONE:
			return int(_count_near() == 1)
		Condition.CROWD:
			return mini(_count_near(), MOST)
		Condition.GOLD:
			return mini((Component.find(user, WalletComponent) as WalletComponent).gold / 50, MOST)
		Condition.COMPANIONS:
			return (Component.find(user, CompanionHolderComponent) as CompanionHolderComponent).get_all().size()
		Condition.PASSIVES:
			return (Component.find(user, PassiveHolderComponent) as PassiveHolderComponent).get_all().size()
	return 1


func _count_near() -> int:
	var count := 0
	for enemy: Node3D in get_tree().get_nodes_in_group(AggressiveMob.GROUP):
		count += int(enemy.global_position.distance_to(user.global_position) < NEAR)
	return count
