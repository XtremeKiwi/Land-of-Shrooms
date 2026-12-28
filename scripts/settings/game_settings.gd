class_name GameSettings
extends RefCounted
## The player's own settings. Loaded automatically and kept on this computer.
## Read them from anywhere, e.g. GameSettings.field_of_view.

const PATH := "user://settings.cfg"
## Where the settings were kept before the game was called Land of Shrooms.
const OLD_FOLDER := "26-12-2026"

const CONTROLS := "controls"
const DISPLAY := "display"
const SOUND := "sound"
const GAME := "game"

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160),
]

## 1 is normal, 2 turns twice as fast.
static var mouse_sensitivity := 1.0
## Vertical field of view of the camera, in degrees.
static var field_of_view := 75.0
## 0 is off, 1 is normal.
static var motion_blur := 0.2
static var screen_shake := 0.2
## How loud sounds are. 0 is off, 1 is normal.
static var effects_volume := 0.7
static var menu_volume := 0.7
static var music_volume := 0.6
## The size of all texts, bars and menus.
static var ui_size := 0.75
## The place in the CharacterRoster of the character that was played last.
static var character := 0
## The place in the LevelRoster of the level that a new run starts in.
static var level := 0
static var is_fullscreen := true
## In a window this is the size of the window. In full screen the 3D world is drawn at this
## resolution and stretched over the screen, while the texts and menus stay sharp.
static var resolution := Vector2i(1920, 1080)


static func _static_init() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) != OK:
		file.load(OS.get_user_data_dir().get_base_dir().path_join(OLD_FOLDER).path_join("settings.cfg"))
	mouse_sensitivity = file.get_value(CONTROLS, "mouse_sensitivity", mouse_sensitivity)
	field_of_view = file.get_value(CONTROLS, "field_of_view", field_of_view)
	character = file.get_value(GAME, "character", character)
	level = file.get_value(GAME, "level", level)
	is_fullscreen = file.get_value(DISPLAY, "fullscreen", is_fullscreen)
	resolution = file.get_value(DISPLAY, "resolution", resolution)
	motion_blur = file.get_value(DISPLAY, "blur", motion_blur)
	screen_shake = file.get_value(DISPLAY, "shake", screen_shake)
	effects_volume = file.get_value(SOUND, "effects", effects_volume)
	menu_volume = file.get_value(SOUND, "menus", menu_volume)
	music_volume = file.get_value(SOUND, "music", music_volume)
	ui_size = file.get_value(DISPLAY, "ui_size", ui_size)


static func save() -> void:
	var file := ConfigFile.new()
	file.set_value(CONTROLS, "mouse_sensitivity", mouse_sensitivity)
	file.set_value(CONTROLS, "field_of_view", field_of_view)
	file.set_value(GAME, "character", character)
	file.set_value(GAME, "level", level)
	file.set_value(DISPLAY, "fullscreen", is_fullscreen)
	file.set_value(DISPLAY, "resolution", resolution)
	file.set_value(DISPLAY, "blur", motion_blur)
	file.set_value(DISPLAY, "shake", screen_shake)
	file.set_value(DISPLAY, "ui_size", ui_size)
	file.set_value(SOUND, "effects", effects_volume)
	file.set_value(SOUND, "menus", menu_volume)
	file.set_value(SOUND, "music", music_volume)
	file.save(PATH)


## The resolutions that fit this screen, from small to large.
static func get_resolutions() -> Array[Vector2i]:
	var screen := DisplayServer.screen_get_size(_get_window().current_screen)
	var list := RESOLUTIONS.filter(func(size: Vector2i) -> bool: return size.x <= screen.x and size.y <= screen.y)
	for size: Vector2i in [screen, resolution]:
		if size not in list:
			list.append(size)
	list.sort()
	return list


## Gives the window the chosen mode and size. Every menu and level that can be started calls this.
static func apply_display() -> void:
	var window := _get_window()
	window.content_scale_factor = ui_size
	if not window.size_changed.is_connected(_update_sharpness):
		window.size_changed.connect(_update_sharpness)
	# The Game tab of the Godot editor decides about its own size.
	if not Engine.is_embedded_in_editor():
		if is_fullscreen:
			window.mode = Window.MODE_FULLSCREEN
		else:
			window.mode = Window.MODE_WINDOWED
			_fit_window(window)
	_update_sharpness()


## Sets the size of the window. Makes it smaller if it would not fit between the edges and the taskbar.
static func _fit_window(window: Window) -> void:
	var room := DisplayServer.screen_get_usable_rect(window.current_screen)
	var border := window.get_size_with_decorations() - window.size
	var fit := Vector2(room.size - border) / Vector2(resolution)
	window.size = Vector2i(Vector2(resolution) * minf(minf(fit.x, fit.y), 1.0))
	var outer := window.size + border
	window.position = room.position + (room.size - outer) / 2 + Vector2i(border.x / 2, border.y - border.x / 2)


static func _update_sharpness() -> void:
	var window := _get_window()
	window.scaling_3d_scale = clampf(float(resolution.y) / window.size.y, 0.25, 1.0) if is_fullscreen else 1.0


static func _get_window() -> Window:
	return (Engine.get_main_loop() as SceneTree).root
