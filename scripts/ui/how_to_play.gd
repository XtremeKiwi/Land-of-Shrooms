class_name HowToPlay
extends SubMenu
## Shows what every key does. The keys come from the project's input map, so they are always right.

## What it does, and the input actions for it. Keys without an action are written out.
const CONTROLS: Array[Dictionary] = [
	{ "text": "Walk", "actions": ["move_forward", "move_left", "move_back", "move_right"] },
	{ "text": "Look around", "keys": "Mouse" },
	{ "text": "Jump", "actions": ["jump"] },
	{ "text": "Jump off a wall, rock or tree, in the air", "actions": ["jump"] },
	{ "text": "Dodge while walking, hold to sprint", "actions": ["sprint"] },
	{ "text": "Attack, hold to keep attacking", "actions": ["attack"] },
	{ "text": "Special attack", "actions": ["special_attack"] },
	{ "text": "Ability of your character", "actions": ["ability"] },
	{ "text": "Swap melee and ranged weapon", "actions": ["swap_weapon"] },
	{ "text": "Pick up, open, buy, talk", "actions": ["interact"] },
	{ "text": "Drop the weapon in your hand", "actions": ["drop_item"] },
	{ "text": "Stats, weapons and items", "actions": ["ui_focus_next"] },
	{ "text": "Big map", "actions": ["toggle_map"] },
	{ "text": "Hold to look at yourself from all sides", "actions": ["orbit_camera"] },
	{ "text": "Dance", "actions": ["dance"] },
	{ "text": "God mode: defeat the whole room", "actions": ["god_mode"] },
	{ "text": "Pause", "keys": "Escape" },
]

@onready var controls: GridContainer = %Controls


func open() -> void:
	if controls.get_child_count() == 0:
		for control in CONTROLS:
			_add_row(control)
	super()
	back_button.grab_focus()


func _add_row(control: Dictionary) -> void:
	var keys := HBoxContainer.new()
	keys.alignment = BoxContainer.ALIGNMENT_END
	keys.add_theme_constant_override(&"separation", 3)
	controls.add_child(keys)
	var names := PackedStringArray([control.keys]) if control.has("keys") else PackedStringArray()
	for action: String in control.get("actions", []):
		if KeyNames.of_action(action) not in names:
			names.append(KeyNames.of_action(action))
	for key_name in names:
		var key := Label.new()
		key.theme_type_variation = &"KeyLabel"
		key.text = key_name
		key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key.custom_minimum_size.x = 26.0
		key.add_theme_font_size_override(&"font_size", 12)
		keys.add_child(key)
	var text := Label.new()
	text.text = control.text
	text.add_theme_font_size_override(&"font_size", 15)
	controls.add_child(text)
