class_name Magpie
extends FlyingCompanion
## A bird that dives at enemies, and brings back all the gold that lies around.

@export var fetch_distance := 30.0


func _run_errand(delta: float) -> bool:
	var coin := _find_gold()
	if coin == null:
		return false
	_go_to(coin.global_position + Vector3.UP * 0.3, movement.sprint_speed, delta)
	if global_position.distance_to(coin.global_position) < 1.2:
		(Component.find(following.leader, WalletComponent) as WalletComponent).add(coin.value)
		coin.queue_free()
	return true


func _find_gold() -> GoldPickup:
	for child in get_parent().get_children():
		if child is GoldPickup and child.delay <= 0.0 and not child.is_queued_for_deletion() and global_position.distance_to(child.global_position) < fetch_distance:
			return child
	return null
