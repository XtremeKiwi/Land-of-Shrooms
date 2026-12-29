@tool
class_name Pickup
extends Area3D
## Base class for everything you take by touching it: health, powerups, companions and passive items.
## Extend it and override _collect(). The scene can have a Label3D, and something that spins.

@export var spin_speed := 1.5

var item_name := ""
var color := Color.WHITE
## What a shop asks for it.
var price := 0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_get_spinner().rotate_y(spin_speed * delta)
	for body in get_overlapping_bodies():
		if _collect(body):
			queue_free()
			return


## Override this. Gives the content to the body. Returns false if the body cannot use it.
func _collect(_body: Node3D) -> bool:
	return false


## Override this if something else than Display should spin.
func _get_spinner() -> Node3D:
	return $Display


func _show_label(text: String) -> void:
	$Label3D.text = text
	$Label3D.modulate = color
