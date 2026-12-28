class_name LevelRoster
extends RefCounted
## All levels of a run in order. Beating the boss of one opens the way to the next.

const THEMES: Array[String] = [
	"res://resources/themes/forest.tres",
	"res://resources/themes/cave_grove.tres",
]


static func get_theme(index: int) -> LevelTheme:
	return load(THEMES[clampi(index, 0, THEMES.size() - 1)])


static func is_last(index: int) -> bool:
	return index >= THEMES.size() - 1


## For example "Level 2: Cave Grove".
static func get_title(index: int) -> String:
	return "Level %d: %s" % [index + 1, get_theme(index).title]


## The level where a creature lives, or the first one if it lives nowhere.
static func find_home(scene: PackedScene) -> LevelTheme:
	for i in THEMES.size():
		if get_theme(i).is_home_of(scene):
			return get_theme(i)
	return get_theme(0)
