class_name PassiveAction
extends Node
## Base class for what a ReactivePassive does. Add one or more as its children.
## Extend it and override act() and describe().

@export var damage := 0.0
@export var damage_per_level := 0.0
## Where the target is instead of where the user is.
@export var at_target := false
@export var color := Color(0.6, 0.95, 1.0)


func get_damage(item: PassiveItem) -> int:
	return item.scale_damage(damage + damage_per_level * item.level)


func get_spot(item: PassiveItem, spot: Vector3) -> Vector3:
	return spot if at_target else item.user.global_position


## Override this. Called once when the item is equipped.
func prepare(_item: PassiveItem) -> void:
	pass


## Override this. Called whenever the level changes.
func update(_item: PassiveItem) -> void:
	pass


## Override this. The target is null if nobody in particular had to do with it.
## The spot is where the target is or was, or else where the user is.
func act(_item: PassiveItem, _target: Node3D, _spot: Vector3) -> void:
	pass


## Override this. A few words that go on after "Every 5 hits: ".
func describe(_item: PassiveItem) -> String:
	return ""


## The enemies that are closest to a spot, nearest first.
static func find_nearest(item: PassiveItem, spot: Vector3, distance: float, count: int) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for i in count:
		var next := AggressiveMob.find_nearest_to(item.user, spot, distance, found)
		if next == null:
			break
		found.append(next)
	return found
