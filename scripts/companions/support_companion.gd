class_name SupportCompanion
extends RangedCompanion
## A companion that heals its friends during a fight, and shoots a little. Heals more every level.

@onready var healing: HealAuraComponent = $HealAuraComponent
@onready var _base_heal := healing.heal_amount


func gain_levels(count: int) -> void:
	super(count)
	healing.heal_amount = roundi(_base_heal * (1.0 + POWER_PER_LEVEL * (level - 1)))


func get_stat_lines() -> PackedStringArray:
	var lines := super()
	lines.append(healing.describe())
	return lines


func _die() -> void:
	super()
	healing.active = false


func _get_up() -> void:
	super()
	healing.active = true
