class_name HealthBar
extends ProgressBar
## A hollow log that shows the health of any object with a HealthComponent.
## What was just lost stays visible for a moment.

const LOST_COLOR := Color(1.0, 0.93, 0.78, 0.9)
const CATCH_UP_TIME := 0.45
const INSET := 2.0

## Marks at these shares of the bar, for example where a boss gets angry.
@export var marks: Array[float] = []

## The share that is still shown as lost.
var _trail := 1.0
var _wait := 0.0

@onready var label: Label = $HealthLabel
@onready var cap: TextureRect = $Cap


func track(health: HealthComponent) -> void:
	health.health_changed.connect(_update)
	_update(health.health, health.max_health)
	_trail = ratio


func _update(current: int, maximum: int) -> void:
	var before := value / max_value
	max_value = maximum
	value = current
	label.text = "%d / %d" % [current, maximum]
	if ratio < before:
		_wait = 0.25
		_jump()


func _process(delta: float) -> void:
	_wait -= delta
	if _trail < ratio:
		_trail = ratio
	elif _trail > ratio and _wait <= 0.0:
		_trail = move_toward(_trail, ratio, delta / CATCH_UP_TIME * maxf(_trail - ratio, 0.12))
		queue_redraw()


func _draw() -> void:
	if _trail > ratio:
		draw_rect(Rect2(ratio * size.x, INSET, (_trail - ratio) * size.x, size.y - INSET * 2.0), LOST_COLOR)
	for mark in marks:
		draw_line(Vector2(mark * size.x, 0.0), Vector2(mark * size.x, size.y), Color(0.1, 0.06, 0.03, 0.85), 3.0)


## The little mushroom flinches.
func _jump() -> void:
	if not cap.visible:
		return
	cap.pivot_offset = cap.size * Vector2(0.5, 0.9)
	var tween := create_tween()
	tween.tween_property(cap, "scale", Vector2(1.2, 0.8), 0.06)
	tween.tween_property(cap, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
