class_name PauseMenu
extends CanvasLayer
## Pauses the game with Esc. Add it to any level to make that level pausable.

## The level decides what a restart is.
signal restart_requested

## The scene that Main Menu opens.
@export_file("*.tscn") var main_menu_scene := ""

## While true the game cannot be paused, because another menu is open.
var is_locked := false

var _mouse_mode_before := Input.MOUSE_MODE_VISIBLE

@onready var resume_button: Button = %ResumeButton
@onready var options_button: Button = %OptionsButton
@onready var options_menu: OptionsMenu = %OptionsMenu
@onready var how_to_play_button: Button = %HowToPlayButton
@onready var how_to_play: SubMenu = %HowToPlay
@onready var buttons: Control = %Buttons
@onready var restart_button: Button = %RestartButton
@onready var seed_label: Label = %SeedLabel
@onready var main_menu_button: Button = %MainMenuButton
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	# Keep running while the rest of the game is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	resume_button.pressed.connect(resume)
	options_menu.open_from(options_button, buttons)
	how_to_play.open_from(how_to_play_button, buttons)
	restart_button.pressed.connect(func() -> void:
		resume()
		restart_requested.emit())
	main_menu_button.pressed.connect(go_to_main_menu)
	quit_button.pressed.connect(quit)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not is_locked:
		get_viewport().set_input_as_handled()
		if visible:
			resume()
		else:
			pause()


func pause() -> void:
	_mouse_mode_before = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	Journal.note("Paused")
	show()


## Shows which number made this level. The same number always makes the same one.
func show_seed(number: int) -> void:
	seed_label.text = "Seed %d" % number
	seed_label.show()


func resume() -> void:
	Journal.note("Resumed")
	hide()
	get_tree().paused = false
	Input.mouse_mode = _mouse_mode_before


func go_to_main_menu() -> void:
	Journal.note("To the main menu")
	# The pause belongs to the whole game, so end it before leaving the level.
	get_tree().paused = false
	get_tree().change_scene_to_file(main_menu_scene)


func quit() -> void:
	Journal.note("Quit")
	get_tree().quit()
