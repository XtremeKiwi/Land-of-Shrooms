class_name ChestGallery
extends Node3D
## One of every chest, which closes again after it was opened.

@export var chests: Array[PackedScene] = []
@export var spacing := 3.5


func _ready() -> void:
	for i in chests.size():
		var dispenser := Dispenser.new()
		add_child(dispenser)
		dispenser.position.x = (i - (chests.size() - 1) / 2.0) * spacing
		dispenser.dispense(chests[i].instantiate)
