class_name CharacterRoster
extends RefCounted
## All characters that can be played. To add one, make a scene that inherits player_base.tscn,
## give it a look, stats and an ability, and add it here.

const SCENES: Array[String] = [
	"res://scenes/player/player.tscn",
	"res://scenes/player/characters/pom.tscn",
	"res://scenes/player/characters/luma.tscn",
	"res://scenes/player/characters/morris.tscn",
	"res://scenes/player/characters/chantal.tscn",
]


static func get_scene(index: int) -> PackedScene:
	return load(SCENES[clampi(index, 0, SCENES.size() - 1)])


static func get_chosen() -> PackedScene:
	return get_scene(GameSettings.character)
