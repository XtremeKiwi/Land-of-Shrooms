class_name AirHopper
extends PassiveItem
## The user can jump again in the air, and higher.

@export var jump_bonus := 0.05


func get_jumps() -> int:
	return 1 + level / 3


func get_stat_line() -> String:
	return "%d more jump%s in the air, and +%d %% jump power" % [get_jumps(), "" if get_jumps() == 1 else "s",
			roundi(jump_bonus * level * 100.0)]


func gain_levels(count: int) -> void:
	super(count)
	(Component.find(user, StatsComponent) as StatsComponent).add(StatsComponent.Stat.JUMP, jump_bonus * count)


func _on_level_changed() -> void:
	(Component.find(user, JumpComponent) as JumpComponent).extra_jumps = get_jumps()
