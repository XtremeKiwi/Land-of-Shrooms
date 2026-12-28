class_name StatusEffect
extends AttackEffect
## Gives a status, such as poison. To everyone around if there is a radius.

@export var status: Status
## One of these at random, if there are any.
@export var random_statuses: Array[Status] = []
@export var radius := 0.0
## Give it to the user instead.
@export var on_user := false


func _happen(user: Node3D, target: Node3D, spot: Vector3) -> void:
	var chosen: Status = random_statuses.pick_random() if random_statuses else status
	if on_user:
		StatusComponent.give(user, chosen, user, attack.get_damage())
	elif radius > 0.0:
		Shockwave.spawn_at(user, spot, radius, chosen.color)
		for body in WorldQuery.find_bodies(user, spot + Vector3.UP * 0.5, radius):
			if body.is_in_group(AggressiveMob.GROUP):
				StatusComponent.give(body, chosen, user, attack.get_damage())
	elif target:
		StatusComponent.give(target, chosen, user, attack.get_damage())


func describe() -> String:
	if random_statuses:
		return "Gives a random status"
	return ("You are " if on_user else "") + status.describe()
