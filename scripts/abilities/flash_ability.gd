class_name FlashAbility
extends CharacterAbility
## Luma is somewhere else in a flash. The light she leaves behind fools everyone, and then bursts.

@export var distance := 8.0
@export var damage := 55.0
@export var radius := 3.6
@export var decoy_time := 2.2
@export var status: Status


func _perform() -> void:
	var direction := player.get_move_direction()
	if direction == Vector3.ZERO:
		direction = player.get_look_direction()
	var decoy := LightDecoy.new()
	player.get_parent().add_child(decoy)
	decoy.shine(player, decoy_time, scale_damage(damage), radius, status)
	# Right through everyone.
	var enemies := get_tree().get_nodes_in_group(AggressiveMob.GROUP).filter(func(enemy: Node) -> bool: return enemy is PhysicsBody3D)
	for enemy: PhysicsBody3D in enemies:
		player.add_collision_exception_with(enemy)
	# As a real movement, so she cannot end up inside a wall.
	var start := player.global_position
	for step_height: float in [0.6, -0.6]:
		player.move_and_collide(Vector3.UP * step_height)
		if step_height > 0.0:
			player.move_and_collide(direction * distance)
	for enemy: PhysicsBody3D in enemies:
		player.remove_collision_exception_with(enemy)
	Rope.flash(player, start + Vector3.UP * 0.7, player.global_position + Vector3.UP * 0.7, LightDecoy.COLOR, 0.2)
	player.velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	Shockwave.spawn(player, 1.4, LightDecoy.COLOR, 0.7)
