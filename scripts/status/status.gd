class_name Status
extends Resource
## Something that happens to a creature for a while, such as poison or sleep.
## Make a new one by creating a Status resource and filling in the Inspector.

@export var title := "Status"
@export var color := Color.WHITE
@export var duration := 3.0
## Damage every second, as a share of the hit that caused it.
@export var damage_share := 0.0
## How many times it can add up. Every new hit adds one.
@export var max_stacks := 1
## Changes to stats while it lasts. -0.5 on Move speed means half as fast.
@export var stats: Dictionary[StatsComponent.Stat, float] = {}
## It can do nothing at all. Big creatures shake this off quickly.
@export var stops := false
## Makes the creature bigger or smaller.
@export var size := 1.0


func describe() -> String:
	var parts := PackedStringArray()
	if damage_share > 0.0:
		parts.append("%d %% damage per second" % roundi(damage_share * 100.0))
	if stops:
		parts.append("cannot move")
	for stat in stats:
		parts.append("%+d %% %s" % [roundi(stats[stat] * 100.0), StatsComponent.STAT_NAMES[stat].to_lower()])
	return "%s for %.1f s (%s)" % [title, duration, ", ".join(parts)] if parts else "%s for %.1f s" % [title, duration]
