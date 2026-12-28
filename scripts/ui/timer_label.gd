class_name TimerLabel
extends Label
## A wooden sign that hangs from the top of the screen. Shows a room's countdown and the bonus for finishing right now. Hidden without a countdown.

const HURRY_TIME := 10.0
const HURRY_COLOR := Color(1.0, 0.25, 0.2)

var timer: RoomTimer = null


func _process(_delta: float) -> void:
	var was_visible := visible
	visible = is_instance_valid(timer) and timer.is_running
	if not visible:
		return
	if not was_visible:
		_swing_down()
	var seconds := ceili(timer.time_left)
	var words := "%d:%02d" % [seconds / 60, seconds % 60]
	if timer.max_bonus > 0:
		words += "   +%d gold" % timer.get_bonus()
	var hurry := timer.time_left < HURRY_TIME
	if words != text:
		if hurry:
			Sounds.play(Sounds.TICK, 0.7, 8.0)
		text = words
		reset_size()
	# Blinks during the last seconds.
	modulate = HURRY_COLOR if hurry else Color.WHITE
	modulate.a = 0.6 + 0.4 * cos(timer.time_left * TAU) if hurry else 1.0


## Drops into the picture and swings until it hangs still.
func _swing_down() -> void:
	pivot_offset = Vector2(size.x / 2.0, 0.0)
	rotation = 0.16
	var tween := create_tween()
	tween.tween_property(self, "rotation", 0.0, 1.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
