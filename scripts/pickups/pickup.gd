@tool
class_name Pickup
extends Area3D
## Base class for everything you take by touching it: health, powerups, companions and passive items.
## Extend it and override _collect(). The scene can have a Label3D, and something that spins.

## How far someone has to step away before taking back what they dropped.
const STEP_AWAY_DISTANCE := 1.9

@export var spin_speed := 1.5

var item_name := ""
var color := Color.WHITE
## What a shop asks for it.
var price := 0

## Whoever dropped it, until they step away.
var _dropped_by: Node3D = null


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_get_spinner().rotate_y(spin_speed * delta)
	if _dropped_by and (not is_instance_valid(_dropped_by) or global_position.distance_to(_dropped_by.global_position) > STEP_AWAY_DISTANCE):
		_dropped_by = null
	for body in get_overlapping_bodies():
		if body != _dropped_by and _collect(body):
			queue_free()
			return


## Call this for something that was just dropped, so it is not taken again at once.
func leave_to(dropper: Node3D) -> void:
	_dropped_by = dropper


## Override this. Gives the content to the body. Returns false if the body cannot use it.
func _collect(_body: Node3D) -> bool:
	return false


## Override this if something else than Display should spin.
func _get_spinner() -> Node3D:
	return $Display


func _show_label(text: String) -> void:
	$Label3D.text = text
	$Label3D.modulate = color
