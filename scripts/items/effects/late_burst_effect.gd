class_name LateBurstEffect
extends AttackEffect
## Sticks to whoever was hit, and explodes a moment later.

@export var delay := 1.0
@export var radius := 2.6
@export var damage_share := 1.0
@export var knockback := 7.0
@export var color := Color(0.6, 0.95, 1.0)


func _happen(user: Node3D, target: Node3D, spot: Vector3) -> void:
	var charge := Node3D.new()
	user.get_parent().add_child(charge)
	charge.global_position = spot
	Shockwave.spawn(charge, 0.9, color, 0.7, delay, false)
	var damage := _share(damage_share)
	var tween := charge.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(delay)
	tween.tween_callback(func() -> void:
		if is_instance_valid(target) and target.is_inside_tree():
			charge.global_position = target.global_position
		if is_instance_valid(user) and user.is_inside_tree():
			Shockwave.spawn(charge, radius, color)
			Sounds.play_explosion(charge, radius)
			AttackComponent.hurt_area(user, charge, charge.global_position + Vector3.UP * 0.5, radius, damage, knockback, AggressiveMob.GROUP))
	tween.tween_interval(0.6)
	tween.tween_callback(charge.queue_free)


func describe() -> String:
	return "Explodes after %.1f s" % delay
