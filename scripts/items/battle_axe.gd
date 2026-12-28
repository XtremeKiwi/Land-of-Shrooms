class_name BattleAxe
extends Weapon
## Wide swings that hit several enemies. Special: a whirlwind that hits again and again.


func _animate_attack(_wielder: Node3D) -> void:
	_swing(attack.windup, 0.7, -1.7)


func _animate_special(user: Node3D) -> void:
	var whirlwind: RepeatAttackComponent = special_attack
	_spin(user, whirlwind.hits, whirlwind.windup + whirlwind.interval * (whirlwind.hits - 1) + 0.1)
	Shockwave.spawn(user, whirlwind.attack_range, Color(1.0, 0.85, 0.5), 0.9)
