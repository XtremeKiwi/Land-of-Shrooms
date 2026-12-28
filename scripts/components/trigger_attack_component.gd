class_name TriggerAttackComponent
extends AttackComponent
## Has the damage, wind-up and cooldown of an attack, but leaves it to the weapon what happens when it lands.


func _get_default_sound() -> SoundEffect:
	return Sounds.SPARKLE


func _hit_targets() -> void:
	pass


func describe(attacker: Node3D) -> String:
	return "%d damage, every %.1f s" % [get_damage_of(attacker), get_cooldown_of(attacker)]
