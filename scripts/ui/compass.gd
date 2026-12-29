class_name Compass
extends Control
## A line that shows which way the player looks. North is up on the map.
## Colored marks show where the doors of the current room are.

## How much of the full circle fits on the line, in degrees.
const VIEW := 200.0
const NAMES := { 0: "N", 45: "NE", 90: "E", 135: "SE", 180: "S", 225: "SW", 270: "W", 315: "NW" }
const LINE_COLOR := Color(0.95, 0.9, 0.78, 0.8)
const NORTH_COLOR := Color(1.0, 0.45, 0.4)
const FONT_SIZE := 12

var _player: Player = null
var _room: Room = null
## Where the player was and looked when it was drawn. Without a change there is nothing to draw.
var _drawn_view := Vector4.INF
## The names never change, so they are only measured once.
var _name_widths: Dictionary[String, float] = {}

@onready var _font := get_theme_default_font()


func track(player: Player) -> void:
	_player = player


func show_room(room: Room) -> void:
	_room = room
	_drawn_view = Vector4.INF


## The compass direction of a direction in the room: 0 is north (-z), 90 is east (+x).
static func get_bearing(direction: Vector3) -> float:
	return fposmod(rad_to_deg(atan2(direction.x, -direction.z)), 360.0)


func _process(_delta: float) -> void:
	if _player == null or _room == null:
		return
	var look := _player.get_look_direction()
	var view := Vector4(look.x, look.z, _player.global_position.x * 0.1, _player.global_position.z * 0.1)
	if (view - _drawn_view).length_squared() > 0.000004:
		_drawn_view = view
		queue_redraw()


func _draw() -> void:
	if _player == null:
		return
	var base := size.y - 6.0
	# A twig.
	draw_line(Vector2(3.0, base), Vector2(size.x - 3.0, base), Color(0.1, 0.06, 0.03), 7.0)
	draw_line(Vector2(4.0, base), Vector2(size.x - 4.0, base), Palette.BARK, 4.0)
	for angle in range(0, 360, 15):
		var is_named: bool = angle in NAMES
		var is_main := angle % 90 == 0
		var color := NORTH_COLOR if angle == 0 else LINE_COLOR
		_draw_tick(angle, 9.0 if is_main else 6.0 if is_named else 4.0, color, base)
		if is_named:
			_draw_name(angle, NAMES[angle], NORTH_COLOR if angle == 0 else Color(Color.WHITE, 1.0 if is_main else 0.6))
	_draw_doors(base)
	# The mark in the middle: straight ahead.
	var middle := size.x / 2.0
	draw_colored_polygon(PackedVector2Array([
		Vector2(middle - 5.0, 0.0), Vector2(middle + 5.0, 0.0), Vector2(middle, 7.0)]), Color.WHITE)


func _draw_doors(base: float) -> void:
	if _room == null:
		return
	for direction in _room.doors:
		var door := _room.doors[direction]
		if door.is_hidden:
			continue
		var x := _get_x(get_bearing(door.global_position - _player.global_position))
		if x != INF:
			var color := _room.get_door_color(direction)
			var spot := Vector2(x, base)
			_draw_mushroom(spot, color)


## Every door is a mushroom in its own color.
func _draw_mushroom(spot: Vector2, color: Color) -> void:
	var outline := Color(0.1, 0.06, 0.03)
	draw_line(spot + Vector2(0.0, 4.0), spot + Vector2(0.0, -4.0), outline, 6.0)
	draw_line(spot + Vector2(0.0, 3.0), spot + Vector2(0.0, -4.0), Palette.CREAM, 3.0)
	for part: Array in [[7.5, outline], [6.0, color]]:
		var cap := PackedVector2Array()
		for i in 9:
			cap.append(spot + Vector2(0.0, -3.0) + Vector2.LEFT.rotated(PI * i / 8.0) * part[0])
		draw_colored_polygon(cap, part[1])


func _draw_tick(angle: float, height: float, color: Color, base: float) -> void:
	var x := _get_x(angle)
	if x != INF:
		draw_line(Vector2(x, base), Vector2(x, base - height), Color(color, color.a * _get_fade(x)), 1.5)


func _draw_name(angle: float, text: String, color: Color) -> void:
	var x := _get_x(angle)
	if x == INF:
		return
	if not _name_widths.has(text):
		_name_widths[text] = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	draw_string(_font, Vector2(x - _name_widths[text] / 2.0, size.y - 17.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE,
		Color(color, color.a * _get_fade(x)))


## Where a compass direction is on the line, or INF if it is out of view.
func _get_x(angle: float) -> float:
	var offset := wrapf(angle - get_bearing(_player.get_look_direction()), -180.0, 180.0)
	return size.x / 2.0 + offset / VIEW * size.x if absf(offset) < VIEW / 2.0 - 4.0 else INF


## Things near the ends fade away.
func _get_fade(x: float) -> float:
	return clampf((size.x / 2.0 - absf(x - size.x / 2.0)) / 30.0, 0.0, 1.0)
