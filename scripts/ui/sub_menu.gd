class_name SubMenu
extends Control
## Base class for a menu that opens on top of another one, such as the options.
## Add it to any menu and call open(). The menu gets the closed signal afterwards.
## The scene needs a Button with the unique name BackButton.

signal closed

@onready var back_button: Button = %BackButton


func _ready() -> void:
	hide()
	back_button.pressed.connect(close)


## Runs before the menu behind it, so Esc only closes this one.
func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## Makes a button open this menu in the place of the menu that the button is in.
func open_from(button: Button, other_menu: Control) -> void:
	button.pressed.connect(func() -> void:
		other_menu.hide()
		open())
	closed.connect(other_menu.show)


## Override this to fill in what is shown. Call super() last.
func open() -> void:
	show()


func close() -> void:
	hide()
	closed.emit()
