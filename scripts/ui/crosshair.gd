class_name Crosshair
extends Control
## Four little seeds around the middle of the screen. They turn red when something can be hit there.

const GAP := 5.0
const LENGTH := 8.0
const WIDTH := 2.6
const OUTLINE := Color(0.08, 0.04, 0.02, 0.75)

var is_on_target := false:
	set(value):
		if value != is_on_target:
			is_on_target = value
			queue_redraw()


func _draw() -> void:
	var color := Palette.CAP_RED if is_on_target else Color(Palette.CREAM, 0.92)
	for i in 4:
		var way := Vector2.UP.rotated(i * PI / 2.0)
		draw_colored_polygon(_create_seed(way, 1.5), OUTLINE)
		draw_colored_polygon(_create_seed(way, 0.0), color)
	draw_circle(Vector2.ZERO, 2.2, OUTLINE)
	draw_circle(Vector2.ZERO, 1.2, color)


## Pointed inside and round outside.
func _create_seed(way: Vector2, extra: float) -> PackedVector2Array:
	var side := way.orthogonal() * (WIDTH / 2.0 + extra)
	return [way * (GAP - extra), way * (GAP + LENGTH * 0.6) + side, way * (GAP + LENGTH + extra) + side * 0.45,
		way * (GAP + LENGTH + extra) - side * 0.45, way * (GAP + LENGTH * 0.6) - side]
