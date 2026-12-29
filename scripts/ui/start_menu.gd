class_name StartMenu
extends Control
## The first screen of the game. Shows the project's name as the title.

## The scene that starts after choosing a character with Play Game. While this is empty, the button is disabled.
@export_file("*.tscn") var game_scene := ""
## The scene that Dev Map opens.
@export_file("*.tscn") var dev_map_scene := ""

## The last word of the name is the biggest.
@onready var title_start: Label = %TitleStart
@onready var title: Label = %Title
@onready var play_button: Button = %PlayButton
@onready var dev_map_button: Button = %DevMapButton
@onready var options_button: Button = %OptionsButton
@onready var options_menu: OptionsMenu = %OptionsMenu
@onready var character_select: CharacterSelect = %CharacterSelect
@onready var how_to_play_button: Button = %HowToPlayButton
@onready var how_to_play: SubMenu = %HowToPlay
@onready var wiki_button: Button = %WikiButton
@onready var wiki: SubMenu = %Wiki
@onready var credits_button: Button = %CreditsButton
@onready var credits: Credits = %Credits
@onready var buttons: Control = %Buttons
@onready var quit_button: Button = %QuitButton


func _ready() -> void:
	GameSettings.apply_display()
	Sounds.prepare()
	Music.play(Music.MENU)
	Journal.note("Main menu")
	# The player hides the mouse, so bring it back when returning from a level.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var words: PackedStringArray = (ProjectSettings.get_setting("application/config/name") as String).split(" ")
	title.text = words[-1]
	title_start.text = " ".join(words.slice(0, -1))

	play_button.disabled = game_scene.is_empty()
	_connect_level(dev_map_button, dev_map_scene)
	if play_button.disabled:
		play_button.text += " (coming soon)"
	character_select.open_from(play_button, buttons)
	character_select.game_scene = game_scene
	how_to_play.open_from(how_to_play_button, buttons)
	wiki.open_from(wiki_button, buttons)
	options_menu.open_from(options_button, buttons)
	credits.open_from(credits_button, buttons)
	# It is in a corner of its own, but comes and goes with the others.
	buttons.visibility_changed.connect(func() -> void: credits_button.visible = buttons.visible)
	quit_button.pressed.connect(get_tree().quit)


## Makes a button open a scene, or disables it if there is no scene yet.
func _connect_level(button: Button, scene: String) -> void:
	button.disabled = scene.is_empty()
	button.pressed.connect(get_tree().change_scene_to_file.bind(scene))
