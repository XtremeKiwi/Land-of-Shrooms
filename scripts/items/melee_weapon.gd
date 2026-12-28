class_name MeleeWeapon
extends Weapon
## A melee weapon whose moves are chosen in the Inspector. What it does is up to its attack
## components and the AttackEffects inside them.

enum Move { SWING, STAB, SPIN, RAISE }

@export var attack_move := Move.SWING
@export var special_move := Move.SPIN


func _animate_attack(wielder: Node3D) -> void:
	_play_move(attack_move, attack.windup, wielder)


func _animate_special(wielder: Node3D) -> void:
	_play_move(special_move, special_attack.windup, wielder)


func _play_move(move: Move, windup: float, wielder: Node3D) -> void:
	match move:
		Move.SWING:
			_swing(windup)
		Move.STAB:
			_stab(windup, 0.08, 0.9)
		Move.SPIN:
			_spin(wielder, 1, windup + 0.2)
		Move.RAISE:
			_swing(windup, 0.0, 0.4)
