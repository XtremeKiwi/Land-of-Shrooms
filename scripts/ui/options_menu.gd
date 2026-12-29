class_name OptionsMenu
extends SubMenu
## The player's settings. Changes work at once and are saved on closing.

const UI_SIZES := { 0.6: "Small", 0.75: "Normal", 0.87: "Large", 1.0: "Very large" }

@onready var display_row: ChoiceRow = %DisplayRow
@onready var resolution_row: ChoiceRow = %ResolutionRow
@onready var ui_row: ChoiceRow = %UiRow
@onready var blur_row: SliderRow = %BlurRow
@onready var shake_row: SliderRow = %ShakeRow
@onready var music_row: SliderRow = %MusicRow
@onready var effects_row: SliderRow = %EffectsRow
@onready var menu_sound_row: SliderRow = %MenuSoundRow
@onready var sensitivity_row: SliderRow = %SensitivityRow
@onready var view_row: SliderRow = %ViewRow



func _ready() -> void:
	super()
	display_row.changed.connect(func(is_fullscreen: bool) -> void:
		GameSettings.is_fullscreen = is_fullscreen
		GameSettings.apply_display())
	resolution_row.changed.connect(func(resolution: Vector2i) -> void:
		GameSettings.resolution = resolution
		GameSettings.apply_display())
	ui_row.changed.connect(func(factor: float) -> void:
		GameSettings.ui_size = factor
		GameSettings.apply_display())
	blur_row.changed.connect(func(value: float) -> void: GameSettings.motion_blur = value / 100.0)
	shake_row.changed.connect(func(value: float) -> void: GameSettings.screen_shake = value / 100.0)
	music_row.changed.connect(func(value: float) -> void:
		GameSettings.music_volume = value / 100.0
		Sounds.apply_volume())
	effects_row.changed.connect(func(value: float) -> void:
		GameSettings.effects_volume = value / 100.0
		Sounds.apply_volume()
		Sounds.play_preview(Sounds.COIN))
	menu_sound_row.changed.connect(func(value: float) -> void:
		GameSettings.menu_volume = value / 100.0
		Sounds.apply_volume()
		Sounds.play_menu(Sounds.CLICK))
	sensitivity_row.changed.connect(func(value: float) -> void: GameSettings.mouse_sensitivity = value)
	view_row.changed.connect(_on_view_changed)


func open() -> void:
	display_row.show_choices({ true: "Full screen", false: "Window" }, GameSettings.is_fullscreen)
	var resolutions := {}
	for resolution in GameSettings.get_resolutions():
		resolutions[resolution] = "%d x %d" % [resolution.x, resolution.y]
	resolution_row.show_choices(resolutions, GameSettings.resolution)
	ui_row.show_choices(UI_SIZES, GameSettings.ui_size)
	blur_row.show_value(GameSettings.motion_blur * 100.0)
	shake_row.show_value(GameSettings.screen_shake * 100.0)
	music_row.show_value(GameSettings.music_volume * 100.0)
	effects_row.show_value(GameSettings.effects_volume * 100.0)
	menu_sound_row.show_value(GameSettings.menu_volume * 100.0)
	sensitivity_row.show_value(GameSettings.mouse_sensitivity)
	view_row.show_value(GameSettings.field_of_view)
	super()
	display_row.list.grab_focus()


func close() -> void:
	GameSettings.save()
	super()


func _on_view_changed(value: float) -> void:
	GameSettings.field_of_view = value
	# Show the effect right away, also while the game is paused.
	var camera := get_viewport().get_camera_3d()
	if camera:
		camera.fov = value
