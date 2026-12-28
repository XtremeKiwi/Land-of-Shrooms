class_name EchoDew
extends PassiveItem
## Now and then an attack happens a second time, for free.

@export var delay := 0.22

var _count := 0


func get_attacks_needed() -> int:
	return maxi(6 - level, 2)


func get_stat_line() -> String:
	return "Every %d. attack happens twice" % get_attacks_needed()


func _on_equipped() -> void:
	(Component.find(user, ItemHolderComponent) as ItemHolderComponent).attacked.connect(_on_attacked)


func _on_attacked(attack: AttackComponent) -> void:
	_count += 1
	if _count < get_attacks_needed():
		return
	_count = 0
	# A tween of the weapon, so nothing happens if it is gone by then.
	var tween := attack.create_tween()
	tween.tween_interval(attack.windup + delay)
	tween.tween_callback(func() -> void:
		if is_active():
			Shockwave.spawn(user, 0.9, color, 0.9)
			attack.land_again())
