class_name Sword
extends Weapon
## Balanced weapon. Special: a spin that hits everything around the user.


func _animate_special(user: Node3D) -> void:
	Shockwave.spawn(user, special_attack.attack_range, Color(0.8, 0.9, 1.0), 0.9)
	_spin(user, 1, 0.35)
