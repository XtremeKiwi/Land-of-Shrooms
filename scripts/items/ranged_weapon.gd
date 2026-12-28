class_name RangedWeapon
extends Weapon
## A weapon that fires forward. What it fires is set on its attack components.

## How far the weapon kicks back, in meters.
@export var recoil := 0.2


func _init() -> void:
	slot = Slot.RANGED


func _animate_attack(_wielder: Node3D) -> void:
	_kick(attack.windup, recoil)


func _animate_special(_wielder: Node3D) -> void:
	_kick(special_attack.windup, recoil * 1.8)


func _kick(windup: float, distance: float) -> void:
	var tween := _new_tween()
	tween.tween_interval(windup)
	tween.tween_property(visual, "position:z", distance, 0.04)
	tween.parallel().tween_property(visual, "rotation:x", distance * 1.2, 0.04)
	tween.tween_property(visual, "transform", Transform3D.IDENTITY, 0.18)
