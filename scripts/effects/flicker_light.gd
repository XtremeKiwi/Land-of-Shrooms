class_name FlickerLight
extends OmniLight3D
## A light that flickers like a fire.

## The share of its brightness that comes and goes.
@export_range(0.0, 1.0) var strength := 0.3
@export var speed := 7.0

var _time := randf() * 100.0

@onready var _energy := light_energy


func _process(delta: float) -> void:
	_time += delta * speed
	# Three waves that never line up look random.
	var wave := (sin(_time) + sin(_time * 1.73 + 1.0) + sin(_time * 2.91 + 2.0)) / 3.0
	light_energy = _energy * (1.0 + wave * strength)
