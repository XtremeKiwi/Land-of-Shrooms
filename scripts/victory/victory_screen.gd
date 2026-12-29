class_name VictoryScreen
extends CanvasLayer
## What is written over the party: the title at the top, and after a while a sign at the bottom
## with how the run went and the ways to go on.

signal new_run_pressed
signal main_menu_pressed

@onready var _cover: ColorRect = $Cover
@onready var _title: Control = %Title
@onready var _sign: Control = %Sign
@onready var _summary: Label = %Summary
@onready var main_menu_button: Button = %MainMenuButton
@onready var new_run_button: Button = %NewRunButton


func _ready() -> void:
	main_menu_button.pressed.connect(main_menu_pressed.emit)
	new_run_button.pressed.connect(new_run_pressed.emit)
	_title.modulate.a = 0.0
	_sign.modulate.a = 0.0
	_sign.hide()


## Starts all black and fades in.
func open(summary: String, fade_time: float, delay: float) -> void:
	_summary.text = summary
	var tween := create_tween()
	tween.tween_property(_cover, "color:a", 0.0, fade_time)
	tween.tween_callback(func() -> void: _title.pivot_offset = _title.size / 2.0)
	tween.tween_property(_title, "modulate:a", 1.0, 0.25)
	tween.parallel().tween_property(_title, "scale", Vector2.ONE,
			0.7).from(Vector2.ONE * 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(delay)
	tween.tween_callback(func() -> void:
		_sign.show()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE)
	tween.tween_property(_sign, "modulate:a", 1.0, 0.5)
