class_name CharacterSelect
extends SubMenu
## The menu before a run: everyone who can be played, with their stats, what they are good
## and bad at, and what they can do. Reads everything from the characters themselves.
## Also has a button for every level that the run can start in.

const CARD := preload("res://scenes/ui/character_card.tscn")
const GOOD_COLOR := "#a9d15c"
const BAD_COLOR := "#f08a70"

## The scene that starts.
var game_scene := ""

var _cards: Array[CharacterCard] = []
## Never enter the game. Only their settings are read.
var _samples: Array[Player] = []

@onready var title: Label = %Title
@onready var level_row: HBoxContainer = %Levels
@onready var card_row: HBoxContainer = %Cards
@onready var about: RichTextLabel = %About
@onready var bars: GridContainer = %Bars
@onready var pros: RichTextLabel = %Pros
@onready var start_button: Button = %StartButton


func _ready() -> void:
	super()
	start_button.pressed.connect(_start)
	_add_level_buttons()


func _exit_tree() -> void:
	for sample in _samples:
		sample.free()
	_samples.clear()


func open() -> void:
	if _cards.is_empty():
		for i in CharacterRoster.SCENES.size():
			_add_card(i)
	super()
	_choose(clampi(GameSettings.character, 0, _cards.size() - 1))
	start_button.grab_focus()


func _add_level_buttons() -> void:
	var group := ButtonGroup.new()
	for i in LevelRoster.THEMES.size():
		var button := Button.new()
		button.toggle_mode = true
		button.button_group = group
		button.text = LevelRoster.get_title(i)
		level_row.add_child(button)
		button.button_pressed = i == clampi(GameSettings.level, 0, LevelRoster.THEMES.size() - 1)
		button.pressed.connect(_choose_level.bind(i))
	title.text = LevelRoster.get_theme(GameSettings.level).question


func _choose_level(index: int) -> void:
	GameSettings.level = index
	title.text = LevelRoster.get_theme(index).question


func _add_card(index: int) -> void:
	var scene := CharacterRoster.get_scene(index)
	var sample: Player = scene.instantiate()
	_samples.append(sample)
	var card: CharacterCard = CARD.instantiate()
	card_row.add_child(card)
	card.show_character(scene, sample.kind)
	card.chosen.connect(_choose.bind(index))
	_cards.append(card)


func _choose(index: int) -> void:
	GameSettings.character = index
	for i in _cards.size():
		_cards[i].set_chosen(i == index)
	var character := _samples[index]
	var ability: CharacterAbility = Component.find(character, CharacterAbility)
	about.text = "[font=res://resources/ui/fonts/kavoon.ttf][font_size=26][color=#ffcf5a]%s[/color][/font_size][/font]\n%s\n\n[color=#ffcf5a]\\[V\\] %s[/color] [color=%s](every %d s)[/color]\n%s".replace("\\[", "[lb]").replace("\\]", "[rb]") % [
		character.kind, character.description, ability.title, Palette.hex(Palette.DIM), roundi(ability.cooldown), ability.description]
	var lines := PackedStringArray(["[color=%s]Advantages[/color]" % Palette.hex(Palette.DIM)])
	for advantage in character.advantages:
		lines.append("[color=%s]+  %s[/color]" % [GOOD_COLOR, advantage])
	lines.append("\n[color=%s]Weaknesses[/color]" % Palette.hex(Palette.DIM))
	for weakness in character.weaknesses:
		lines.append("[color=%s]-  %s[/color]" % [BAD_COLOR, weakness])
	pros.text = "\n".join(lines)
	_show_bars(character)


func _show_bars(character: Player) -> void:
	for child in bars.get_children():
		child.queue_free()
	var health: HealthComponent = Component.find(character, HealthComponent)
	var movement: MovementComponent = Component.find(character, MovementComponent)
	var jumping: JumpComponent = Component.find(character, JumpComponent)
	_add_bar("Health", health.max_health / 100.0, str(health.max_health))
	_add_bar("Speed", movement.sprint_speed / 11.0, "%.1f" % movement.sprint_speed)
	_add_bar("Damage", 1.0 + character.starting_stats.get(StatsComponent.Stat.DAMAGE, 0.0))
	_add_bar("Attack speed", 1.0 + character.starting_stats.get(StatsComponent.Stat.ATTACK_SPEED, 0.0))
	_add_bar("Special recharge", 1.0 + character.starting_stats.get(StatsComponent.Stat.SPECIAL_RECHARGE, 0.0))
	_add_bar("Jump", pow(jumping.jump_velocity / 9.7, 2.0))


## 1 is what is normal, and fills two thirds of the bar.
func _add_bar(stat_name: String, share: float, value := "") -> void:
	var label := Label.new()
	label.text = stat_name
	label.add_theme_font_size_override("font_size", 15)
	bars.add_child(label)
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(130.0, 16.0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.max_value = 1.5
	bar.step = 0.01
	bar.value = share
	bar.show_percentage = false
	bar.modulate = Color(0.5, 1.0, 0.55) if share > 1.03 else (Color(1.0, 0.6, 0.5) if share < 0.97 else Color.WHITE)
	bars.add_child(bar)
	var number := Label.new()
	number.text = value if value else "%d %%" % roundi(share * 100.0)
	number.add_theme_font_size_override("font_size", 15)
	bars.add_child(number)


func _start() -> void:
	GameSettings.save()
	get_tree().change_scene_to_file(game_scene)


func close() -> void:
	GameSettings.save()
	super()
