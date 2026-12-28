class_name DevPost
extends StaticBody3D
## A post with a sign. Using it emits a signal, so anything can be connected to it.

signal pressed(user: Node3D)

## What the sign and the hint on the screen say.
@export var interact_text := "Press":
	set(value):
		interact_text = value
		if is_node_ready():
			label.text = value

@onready var label: Label3D = $Label3D
@onready var button: Node3D = $Button


func _ready() -> void:
	label.text = interact_text
	add_to_group(InteractComponent.GROUP)


func interact(user: Node3D) -> void:
	var tween := create_tween()
	tween.tween_property(button, "scale:y", 0.4, 0.06)
	tween.tween_property(button, "scale:y", 1.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pressed.emit(user)
