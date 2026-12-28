class_name PassiveHolderComponent
extends CollectionComponent
## Lets a character have passive items. There is room for all of them, and they stay for the whole run.


func _welcome(item: Node3D, levels: int) -> void:
	add_child(item)
	item.equip(body)
	item.gain_levels(levels)
