class_name LevelRoster
extends RefCounted
## All levels of a run in order. Beating the boss of one opens the way to the next.

const THEMES: Array[String] = [
	"res://resources/themes/forest.tres",
	"res://resources/themes/cave_grove.tres",
	"res://resources/themes/emberwood.tres",
]


## Every theme that was needed so far. A theme holds everything that lives in its level, so reading it
## from the disk takes long enough to notice.
static var _themes: Dictionary[int, LevelTheme] = {}


static func get_theme(index: int) -> LevelTheme:
	index = clampi(index, 0, THEMES.size() - 1)
	if not _themes.has(index):
		var is_prepared := ResourceLoader.load_threaded_get_status(THEMES[index]) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		_themes[index] = ResourceLoader.load_threaded_get(THEMES[index]) if is_prepared else load(THEMES[index])
	return _themes[index]


## Starts reading the next level in the background, so the way there does not have to wait for it.
static func prepare(index: int) -> void:
	if index < THEMES.size() and not _themes.has(index):
		ResourceLoader.load_threaded_request(THEMES[index])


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
