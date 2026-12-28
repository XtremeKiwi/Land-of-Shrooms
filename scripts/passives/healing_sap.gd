class_name HealingSap
extends PassiveItem
## Heals the user every time they have dealt a certain amount of damage.

@export var damage_needed := 150

var _collected := 0


func get_heal_amount() -> int:
	return 2 + 2 * level


func get_stat_line() -> String:
	return "Heals %d for every %d damage you deal" % [get_heal_amount(), damage_needed]


func _on_equipped() -> void:
	events.dealt_damage.connect(_on_dealt_damage)


func _on_dealt_damage(_target: Node3D, amount: int) -> void:
	_collected += amount
	while _collected >= damage_needed:
		_collected -= damage_needed
		if get_user_health().heal(get_heal_amount()):
			Shockwave.spawn(user, 1.1, color)
