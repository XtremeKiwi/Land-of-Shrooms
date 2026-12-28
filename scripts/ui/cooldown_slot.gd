class_name CooldownSlot
extends TextureRect
## A round hole in a branch with something in it, and a ring around it that fills up
## until it can be used again. Jumps a little at the moment it is ready.

const RING_COLOR := Palette.GOLD
const READY_COLOR := Color(0.55, 0.85, 0.3, 0.9)
const WIDTH := 0.07

## 0 is just used, 1 is ready.
var charge := 1.0:
	set(value):
		if value >= 1.0 and charge < 1.0:
			_jump()
		if not is_equal_approx(value, charge):
			charge = value
			queue_redraw()
## Without a ring it is only a place to show something.
@export var has_ring := true


func _draw() -> void:
	if not has_ring:
		return
	var middle := size / 2.0
	var radius := size.x * 0.385
	if charge < 1.0:
		draw_circle(middle, radius, Color(0.05, 0.03, 0.02, 0.45))
		draw_arc(middle, radius, -PI / 2.0, -PI / 2.0 + TAU * charge, 40, RING_COLOR, size.x * WIDTH, true)
	else:
		draw_arc(middle, radius, 0.0, TAU, 40, READY_COLOR, size.x * WIDTH * 0.7, true)


func _jump() -> void:
	pivot_offset = size / 2.0
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE * 1.14, 0.08)
	tween.tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
