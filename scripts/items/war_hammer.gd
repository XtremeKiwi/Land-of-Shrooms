class_name WarHammer
extends Weapon
## Slow, heavy weapon. Special: a ground slam that throws back everything nearby.


func _animate_attack(_wielder: Node3D) -> void:
	_swing(attack.windup, 0.9)


func _animate_special(_wielder: Node3D) -> void:
	_swing(special_attack.windup, 1.2, -2.0)


func _on_special_landed(wielder: Node3D) -> void:
	Shockwave.spawn(wielder, special_attack.attack_range, Color(1.0, 0.6, 0.2))
