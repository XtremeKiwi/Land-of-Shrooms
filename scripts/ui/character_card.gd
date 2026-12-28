class_name CharacterCard
extends PanelContainer
## One character in the character menu. Dances when it is chosen.

signal chosen

@export var normal_style: StyleBox
@export var chosen_style: StyleBox

@onready var viewer: ModelViewer = %Viewer
@onready var button: Button = %NameButton


func show_character(scene: PackedScene, character_name: String) -> void:
	viewer.show_model(scene.instantiate())
	button.text = character_name


func _ready() -> void:
	button.pressed.connect(chosen.emit)
	button.focus_entered.connect(chosen.emit)
	gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed() and event.button_index == MOUSE_BUTTON_LEFT:
			button.grab_focus())


func set_chosen(is_chosen: bool) -> void:
	add_theme_stylebox_override("panel", chosen_style if is_chosen else normal_style)
	viewer.set_dancing(is_chosen)
	viewer.turn_speed = 0.0 if is_chosen else 0.45
	if is_chosen:
		viewer.turntable.rotation.y = deg_to_rad(190.0)
