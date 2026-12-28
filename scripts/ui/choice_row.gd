@tool
class_name ChoiceRow
extends SettingRow
## A setting with a list to choose from.

signal changed(value: Variant)

@onready var list: OptionButton = $List


func _ready() -> void:
	super()
	list.item_selected.connect(func(index: int) -> void: changed.emit(list.get_item_metadata(index)))


## Fills the list. The choices are values with their texts.
func show_choices(choices: Dictionary, current: Variant) -> void:
	list.clear()
	for value: Variant in choices:
		list.add_item(choices[value])
		list.set_item_metadata(list.item_count - 1, value)
		if value == current:
			list.select(list.item_count - 1)
