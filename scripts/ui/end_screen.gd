class_name EndScreen
extends CanvasLayer
## Popup with a message and the ways to go on. Hidden until show_message() is called.

signal button_pressed

@export var win_picture: Texture2D
@export var lose_picture: Texture2D

@onready var label: Label = %EndLabel
@onready var picture: TextureRect = %Picture
@onready var button: Button = %RestartButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	# It has to work whatever happens around it.
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	button.pressed.connect(button_pressed.emit)


func show_message(message: String, button_text: String, is_won := false) -> void:
	picture.texture = win_picture if is_won else lose_picture
	label.text = message
	button.text = button_text
	show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
