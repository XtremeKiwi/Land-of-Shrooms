@tool
class_name SliderRow
extends SettingRow
## A setting that is a number, with a slider.

signal changed(value: float)

@export var minimum := 0.0
@export var maximum := 1.0
@export var step := 0.05
## How the number is written behind the slider.
@export var format := "%.2f"

@onready var slider: HSlider = $Slider
@onready var value_label: Label = $Value


func _ready() -> void:
	super()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value_changed.connect(_on_value_changed)


## Shows the current value, without reporting it as a change.
func show_value(value: float) -> void:
	slider.set_value_no_signal(value)
	value_label.text = format % slider.value


func _on_value_changed(value: float) -> void:
	show_value(value)
	changed.emit(value)
