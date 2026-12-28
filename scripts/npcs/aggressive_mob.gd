class_name AggressiveMob
extends Fighter
## Base class for hostile creatures. Hunts the player and drops gold.

## Asks for others who join the fight. Whoever put this one in the world has to add them there.
signal reinforcements_wanted(scene: PackedScene, count: int, spot: Vector3)

## Companions look for their targets in this group.
const GROUP := &"enemies"

## Gold it drops when it dies.
@export var gold := 3


## Returns the nearest enemy that can be hit, or null. Skips the ones in the list.
static func find_nearest_to(source: Node3D, spot: Vector3, distance: float, skipped: Array[Node3D] = []) -> Node3D:
	var nearest: Node3D = null
	var best := distance
	for enemy: Node3D in source.get_tree().get_nodes_in_group(GROUP):
		if enemy in skipped or enemy is not CollisionObject3D or enemy.collision_layer == 0 or enemy.is_queued_for_deletion():
			continue
		if enemy.get_world_3d() == source.get_world_3d() and enemy.global_position.distance_to(spot) < best:
			best = enemy.global_position.distance_to(spot)
			nearest = enemy
	return nearest


## Where one of several others starts, in a ring around a point.
static func get_ring_spot(center: Vector3, index: int, count: int) -> Vector3:
	return center + Vector3(0.7, 0.15, 0.0).rotated(Vector3.UP, TAU * index / count)


func _ready() -> void:
	super()
	add_to_group(GROUP)
