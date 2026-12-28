@tool
class_name SettingRow
extends HBoxContainer
## Base class for a line in the options menu: a name with something to change next to it.

@export var text := "Setting":
	set(value):
		text = value
		if is_node_ready():
			$Label.text = text


func _ready() -> void:
	$Label.text = text
