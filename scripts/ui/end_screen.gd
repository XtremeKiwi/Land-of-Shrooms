class_name EndScreen
extends CanvasLayer
## Popup for a lost run, with a message and the ways to go on. Hidden until show_message() is called.

signal button_pressed

@onready var label: Label = %EndLabel
@onready var button: Button = %RestartButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	# It has to work whatever happens around it.
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	button.pressed.connect(button_pressed.emit)


func show_message(message: String, button_text: String) -> void:
	label.text = message
	button.text = button_text
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
