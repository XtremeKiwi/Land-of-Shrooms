class_name Puffballs
extends PassiveItem
## Enemies that the user defeats burst into a cloud of spores that hurts others around them.
## That can start a chain.

@export var delay := 0.18


func get_damage() -> int:
	return scale_damage(14.0 + 12.0 * level)


func get_radius() -> float:
	return 2.6 + 0.35 * level


func get_stat_line() -> String:
	return "Defeated enemies burst for %d damage (%.1f m)" % [get_damage(), get_radius()]


func _on_equipped() -> void:
	events.killed.connect(_on_killed)


func _on_killed(target: Node3D) -> void:
	# The enemy is gone by then, so remember where it was.
	var cloud := Node3D.new()
	user.get_parent().add_child(cloud)
	cloud.global_position = target.global_position
	var tween := cloud.create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(_burst.bind(cloud))
	tween.tween_interval(0.5)
	tween.tween_callback(cloud.queue_free)


func _burst(cloud: Node3D) -> void:
	Shockwave.spawn(cloud, get_radius(), color, 0.3)
	AttackComponent.hurt_area(user, cloud, cloud.global_position + Vector3.UP * 0.5, get_radius(), get_damage(), 4.0, AggressiveMob.GROUP)
