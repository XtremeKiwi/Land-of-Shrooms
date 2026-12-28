class_name Spear
extends Weapon
## Long, narrow reach. Special: throws the spear through everything in its way.

## How long the hand stays empty after a throw.
const RETURN_TIME := 0.7


func _animate_attack(_wielder: Node3D) -> void:
	_stab(attack.windup, 0.08, 1.1)


func _animate_special(_wielder: Node3D) -> void:
	var tween := _new_tween()
	visual.rotation.x = -PI / 2.0
	tween.tween_property(visual, "position:z", 0.5, special_attack.windup)
	tween.tween_callback(visual.hide)
	tween.tween_interval(RETURN_TIME)
	tween.tween_callback(_reset_visual)
