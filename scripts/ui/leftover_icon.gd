class_name LeftoverIcon
extends Control
## Draws the small symbols that show what was left behind in a room.
## The minimap uses draw_symbol(). As a node it shows one symbol, for example in a legend.

@export var kind := RoomData.Leftover.HEALTH


func _draw() -> void:
	draw_symbol(self, kind, size / 2.0, minf(size.x, size.y) / 2.0)


static func draw_symbol(canvas: CanvasItem, symbol: RoomData.Leftover, center: Vector2, radius: float) -> void:
	# A dark spot behind it, so that it stands out on every room color.
	canvas.draw_circle(center, radius * 1.3, Color(0.04, 0.05, 0.08, 0.9))
	var color: Color = RoomData.LEFTOVER_INFO[symbol].color
	var right := Vector2(radius, 0.0)
	var down := Vector2(0.0, radius)
	match symbol:
		RoomData.Leftover.HEALTH:
			canvas.draw_line(center - right, center + right, color, radius * 0.7)
			canvas.draw_line(center - down, center + down, color, radius * 0.7)
		RoomData.Leftover.GOLD:
			canvas.draw_circle(center, radius * 0.75, color)
		RoomData.Leftover.WEAPON:
			canvas.draw_line(center - right * 0.8 + down * 0.8, center + right * 0.8 - down * 0.8, color, radius * 0.45)
			canvas.draw_line(center - right * 0.8, center + down * 0.8, color, radius * 0.4)
		RoomData.Leftover.POWERUP:
			canvas.draw_colored_polygon(PackedVector2Array([center - down, center + right, center + down, center - right]), color)
		RoomData.Leftover.COMPANION:
			canvas.draw_circle(center - down * 0.4, radius * 0.45, color)
			canvas.draw_colored_polygon(PackedVector2Array([center, center + right * 0.8 + down * 0.9,
					center - right * 0.8 + down * 0.9]), color)
		RoomData.Leftover.PASSIVE:
			# A star.
			var star := PackedVector2Array()
			for i in 10:
				star.append(center + Vector2.UP.rotated(PI * i / 5.0) * radius * (1.1 if i % 2 == 0 else 0.5))
			canvas.draw_colored_polygon(star, color)
		RoomData.Leftover.CHEST:
			canvas.draw_rect(Rect2(center - right * 0.85 - down * 0.6, Vector2(1.7, 1.2) * radius), color)
