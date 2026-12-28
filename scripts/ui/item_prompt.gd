class_name ItemPrompt
extends PanelContainer
## Tells the player what they can open, buy, talk to or pick up. Hidden when there is nothing.

var _items: ItemHolderComponent = null
var _interacting: InteractComponent = null

@onready var key_label: Label = %KeyLabel
@onready var label: Label = %Label


func _ready() -> void:
	modulate.a = 0.0


func track(player: Player) -> void:
	_items = player.items
	_interacting = player.interacting
	key_label.text = KeyNames.of_action(&"interact")


## What it says now, or nothing.
func get_text() -> String:
	return label.text if modulate.a > 0.0 else ""


func _process(_delta: float) -> void:
	if _items == null:
		return
	var words := _describe()
	modulate.a = 1.0 if words else 0.0
	if words and words != label.text:
		label.text = words
		# Smaller again after a long text.
		reset_size()


func _describe() -> String:
	var interactable := _interacting.get_in_reach()
	if interactable:
		return interactable.interact_text
	var item := _items.get_item_in_reach()
	if item == null:
		return ""
	var replaced := _items.get_item_in_slot(item.slot)
	return "Pick up %s%s" % [item.item_name, "  (drops %s)" % replaced.item_name if replaced else ""]
