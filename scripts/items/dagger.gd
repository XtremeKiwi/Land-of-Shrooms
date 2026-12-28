class_name Dagger
extends Weapon
## Fast, light weapon. Special: a dash that cuts through everything in its path.


func _animate_attack(_wielder: Node3D) -> void:
	_stab(attack.windup, 0.1)


func _animate_special(_wielder: Node3D) -> void:
	_stab(0.04, special_attack.windup)
