class_name MenuButtons
extends VBoxContainer
## A column of menu buttons. Selects the first usable button whenever it appears,
## so any menu works with the arrow keys and Enter right away.


func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)
	_on_visibility_changed()


func _on_visibility_changed() -> void:
	# Deferred, so the menu can first decide which buttons are enabled.
	if is_visible_in_tree():
		focus_first_button.call_deferred()


func focus_first_button() -> void:
	for child in get_children():
		if child is Button and not child.disabled and child.is_visible_in_tree():
			child.grab_focus()
			return
