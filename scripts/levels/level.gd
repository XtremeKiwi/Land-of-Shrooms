class_name Level
extends Node3D
## Base class for playable scenes. Connects the player to the HUD and ends the round.
## The scene needs these nodes: Player, HUD/HealthBar, HUD/ItemPrompt, HUD/WeaponPanel, HUD/AbilityPanel, HUD/Toast, HUD/StatsScreen EndScreen and PauseMenu.

## Time to see how someone dies, before the end screen covers it.
const DEATH_TIME := 1.5

## Shown when the player dies. Change it before that to give the reason.
var death_message := "You died"

var is_over := false

@onready var player: Player = $Player
@onready var health_bar: HealthBar = $HUD/HealthBar
@onready var item_prompt: ItemPrompt = $HUD/ItemPrompt
@onready var weapon_panel: WeaponPanel = $HUD/WeaponPanel
@onready var ability_panel: AbilityPanel = $HUD/AbilityPanel
@onready var stats_screen: StatsScreen = $HUD/StatsScreen
@onready var toast: Toast = $HUD/Toast
@onready var end_screen: EndScreen = $EndScreen
@onready var pause_menu: PauseMenu = $PauseMenu


## Puts the chosen character in the place of the one in the scene.
func _enter_tree() -> void:
	var placeholder: Node3D = get_node("Player")
	var chosen: Player = CharacterRoster.get_chosen().instantiate()
	chosen.transform = placeholder.transform
	remove_child(placeholder)
	placeholder.free()
	chosen.name = "Player"
	add_child(chosen)


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	add_child(PlantSway.new())
	GameSettings.apply_display()
	Sounds.prepare()
	Music.use_songs_of(LevelRoster.get_theme(GameSettings.level))
	Music.play_combat()
	health_bar.track(player.health)
	item_prompt.track(player)
	weapon_panel.track(player)
	ability_panel.track(player)
	stats_screen.track(player)
	stats_screen.toggled.connect(func(is_shown: bool) -> void:
		for part: Control in [item_prompt, weapon_panel, ability_panel, toast]:
			part.visible = not is_shown)
	for message: Signal in [player.stats.powerup_added, player.companions.gained, player.passives.gained]:
		message.connect(toast.show_message)
	player.health.died.connect(Music.hush.bind(DEATH_TIME + 2.0))
	player.health.died.connect(func() -> void: end_round(death_message, "Try again", DEATH_TIME))
	end_screen.button_pressed.connect(restart)
	end_screen.main_menu_button.pressed.connect(pause_menu.go_to_main_menu)
	end_screen.quit_button.pressed.connect(pause_menu.quit)
	pause_menu.restart_requested.connect(restart)


## Stops the player, and shows the end screen after a delay.
func end_round(message: String, button_text: String, delay := 0.0) -> void:
	if is_over:
		return
	is_over = true
	Journal.note("Round over: %s" % message)
	player.disable()
	for part: Control in [item_prompt, weapon_panel, ability_panel]:
		part.hide()
	stats_screen.hide()
	# A tween waits while the game is paused, and stops when the level is left.
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_callback(func() -> void:
		# It has all the buttons that are needed now.
		pause_menu.is_locked = true
		end_screen.show_message(message, button_text))


## The end of the whole game: everybody dances. The summary says how it went.
func celebrate_victory(summary: String, delay := 1.0) -> void:
	if is_over:
		return
	is_over = true
	Journal.note("The game is won")
	player.disable()
	stats_screen.hide()
	pause_menu.is_locked = true
	player.celebrate()
	create_tween().tween_callback(_start_party.bind(summary)).set_delay(delay)


## Override this to clean up before the party.
func _start_party(summary: String) -> void:
	($HUD as CanvasLayer).hide()
	($Sun as DirectionalLight3D).hide()
	var dancers := player.companions.get_all()
	dancers.append(player)
	for dancer in dancers:
		if dancer.get_parent() != self:
			dancer.reparent(self)
	var party := VictoryParty.start(self, player, summary)
	party.screen.new_run_pressed.connect(restart)
	party.screen.main_menu_pressed.connect(pause_menu.go_to_main_menu)


func restart() -> void:
	Journal.note("Restart")
	get_tree().reload_current_scene()
