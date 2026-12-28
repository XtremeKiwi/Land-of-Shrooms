class_name Dispenser
extends Node3D
## A spot where something lies that comes back a while after it is taken.

## Nothing comes back while the player is this close, so nobody takes ten by standing there.
const PLAYER_DISTANCE := 2.6

@export var delay := 1.5

## Returns a new object to put here.
var _make: Callable
var _thing: Node3D = null
var _time_left := 0.0


func dispense(make: Callable) -> void:
	_make = make
	refill()


func refill() -> void:
	if _is_there():
		_thing.queue_free()
	_thing = _make.call()
	add_child(_thing)


func _process(delta: float) -> void:
	if not _make or _is_there():
		_time_left = delay
		return
	var player: Node3D = get_tree().get_first_node_in_group(&"player")
	if player and player.global_position.distance_to(global_position) < PLAYER_DISTANCE:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		if is_instance_valid(_thing) and _thing is LootChest:
			_thing.queue_free()
		refill()


## Items move to the hand of whoever takes them, pickups disappear, and chests stay but are open.
func _is_there() -> bool:
	if not is_instance_valid(_thing) or _thing.is_queued_for_deletion() or _thing.get_parent() != self:
		return false
	return not (_thing is LootChest and _thing.is_open)
