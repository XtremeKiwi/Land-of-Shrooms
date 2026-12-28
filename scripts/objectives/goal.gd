class_name Goal
extends Area3D
## A finish area. Tells the level when the player steps into it.

signal reached


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		reached.emit()
