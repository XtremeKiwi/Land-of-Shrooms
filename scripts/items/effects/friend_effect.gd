class_name FriendEffect
extends AttackEffect
## Heals everyone on the side of the attacker who is near, and gives them a status.

@export var status: Status
@export var heal_share := 0.0
@export var radius := 12.0


func _happen(user: Node3D, _target: Node3D, _spot: Vector3) -> void:
	for friend: Node3D in user.get_tree().get_nodes_in_group(AttackComponent.ALLIES):
		if friend.global_position.distance_to(user.global_position) > radius:
			continue
		StatusComponent.give(friend, status, user, 0)
		if heal_share > 0.0:
			(Component.find(friend, HealthComponent) as HealthComponent).heal(_share(heal_share))
		Shockwave.spawn(friend, 1.2, status.color if status else Color(0.5, 1.0, 0.6))


func describe() -> String:
	return "Helps all friends within %d m" % roundi(radius)
