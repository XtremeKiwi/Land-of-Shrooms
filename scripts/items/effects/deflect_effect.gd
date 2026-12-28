class_name DeflectEffect
extends AttackEffect
## Bats enemy projectiles back to where they came from.

@export var radius := 3.2


func _happen(user: Node3D, _target: Node3D, spot: Vector3) -> void:
	for projectile: Projectile in user.get_tree().get_nodes_in_group(Projectile.GROUP):
		if projectile.global_position.distance_to(spot + Vector3.UP) <= radius:
			projectile.send_back(user, attack.get_aim())


func describe() -> String:
	return "Sends enemy shots back (%.1f m)" % radius
