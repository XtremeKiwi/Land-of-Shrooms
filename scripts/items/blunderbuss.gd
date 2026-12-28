class_name Blunderbuss
extends RangedWeapon
## Fires a cloud of pellets. Special: a blast at the ground that throws the user into the air.

## Upward speed. 17.5 reaches about 7 m, enough for every platform.
@export var launch_speed := 17.5


func _animate_special(_wielder: Node3D) -> void:
	var tween := _new_tween()
	tween.tween_property(visual, "rotation:x", -1.4, special_attack.windup)
	tween.tween_interval(0.15)
	tween.tween_property(visual, "transform", Transform3D.IDENTITY, 0.25)


func _on_special_landed(wielder: Node3D) -> void:
	Shockwave.spawn(wielder, special_attack.attack_range, Color(1.0, 0.7, 0.3))
	var movement: MovementComponent = Component.find(wielder, MovementComponent)
	if movement:
		movement.push(Vector3.UP * launch_speed)
