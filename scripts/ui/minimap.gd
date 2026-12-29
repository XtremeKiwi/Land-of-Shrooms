class_name Minimap
extends Control
## Draws the rooms the player has visited, and the ones seen behind doors.
## Every room has its real shape. Small symbols show what was left behind in visited rooms,
## and an arrow shows where the player is and which way they look. North is up.
## A key makes it big. Then it shows the whole floor, with the names of the rooms.

const CELL := Vector2(32.0, 32.0)
const GAP := 4.0
const ARROW: PackedVector2Array = [Vector2(0.0, -7.5), Vector2(5.5, 6.0), Vector2(0.0, 3.0), Vector2(-5.5, 6.0)]
const SYMBOLS_PER_ROW := 3
const SYMBOL_RADIUS := 3.0
## The picture that shows what kind of room it is.
const PICTURE_SIZE := 17.0
const SYMBOL_STEP := 8.0
## Seconds between updates of the current room.
const UPDATE_TIME := 0.3
const TOGGLE_ACTION := &"toggle_map"
const GROW_TIME := 0.18
## Empty space around a big map, as a share of the screen.
const BIG_MARGIN := 0.1
const MAX_ZOOM := 5.0

var is_expanded := false:
	set(value):
		if value != is_expanded:
			is_expanded = value
			_grow()

var _rooms: Dictionary[Vector2i, RoomData] = {}
var _current := Vector2i.ZERO
var _current_room: Room = null
var _time_to_update := 0.0
var _player: Player = null
## 0 is the small map in the corner, 1 the big one.
var _growth := 0.0:
	set(value):
		_growth = value
		_update_rect()
var _tween: Tween = null
var _small_rect: Array[float] = []
var _zoom := 1.0
var _middle := Vector2.ZERO
## The biggest room, in meters from the middle. It fills a whole cell.
var _biggest_room := 25.0
## Moves over the map by itself, so the map does not have to be drawn again.
var _arrow := Control.new()


func _ready() -> void:
	# The pictures are much bigger than they are drawn.
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_arrow.draw.connect(_draw_arrow)
	_arrow.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_arrow)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		_small_rect.append(get_anchor(side))
		_small_rect.append(get_offset(side))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE_ACTION):
		get_viewport().set_input_as_handled()
		is_expanded = not is_expanded


func track(player: Player) -> void:
	_player = player


func show_rooms(rooms: Dictionary[Vector2i, RoomData], current: Room) -> void:
	_rooms = rooms
	_current_room = current
	_current = current.data.cell
	_time_to_update = 0.0
	_biggest_room = 1.0
	for room: RoomData in rooms.values():
		_biggest_room = maxf(_biggest_room, maxf(room.shape.half.x, room.shape.half.y))
	queue_redraw()


func _process(delta: float) -> void:
	_time_to_update -= delta
	if _time_to_update <= 0.0 and _current_room:
		_time_to_update = UPDATE_TIME
		_current_room.update_leftovers()
		queue_redraw()
	_move_arrow()


func _grow() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "_growth", 1.0 if is_expanded else 0.0, GROW_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## Moves from the corner to the middle of the screen.
func _update_rect() -> void:
	var big: Array[float] = [BIG_MARGIN, 0.0, BIG_MARGIN, 0.0, 1.0 - BIG_MARGIN, 0.0, 1.0 - BIG_MARGIN, 0.0]
	for side in 4:
		set_anchor(side, lerpf(_small_rect[side * 2], big[side * 2], _growth), false, false)
		set_offset(side, lerpf(_small_rect[side * 2 + 1], big[side * 2 + 1], _growth))
	queue_redraw()


## The small map keeps the current room in the middle. The big one fits everything that is known.
func _update_view() -> void:
	var known := Rect2(Vector2(_current), Vector2.ZERO)
	for cell in _rooms:
		if _rooms[cell].discovered:
			known = known.expand(Vector2(cell))
	var needed := (known.size + Vector2.ONE * 1.2) * (CELL + Vector2.ONE * GAP)
	var fitting := minf(minf(size.x / needed.x, (size.y - 40.0) / needed.y), MAX_ZOOM)
	_zoom = lerpf(1.0, fitting, _growth)
	_middle = Vector2(_current).lerp(known.get_center(), _growth)


func _draw() -> void:
	_update_view()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.085, 0.07, 0.05, lerpf(0.72, 0.93, _growth)))
	if _growth > 0.9:
		draw_string(get_theme_default_font(), Vector2(22.0, size.y - 20.0),
				"%s   close the map" % KeyNames.of_action(TOGGLE_ACTION), HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
				Color(1.0, 1.0, 1.0, 0.6))
	for cell in _rooms:
		if _rooms[cell].visited:
			_draw_doorways(cell)
	for cell in _rooms:
		if _rooms[cell].discovered:
			_draw_room(cell)


func _draw_room(cell: Vector2i) -> void:
	var room := _rooms[cell]
	var center := _get_center(cell)
	var outline := PackedVector2Array()
	for corner in room.shape.corners:
		outline.append(center + corner * _get_scale())
	var color := room.get_color()
	draw_colored_polygon(outline, color.darkened(0.35) if room.visited else Color(color.darkened(0.6), 0.75))
	outline.append(outline[0])
	var is_current := cell == _current
	draw_polyline(outline, Palette.CREAM if is_current else color, 2.5 if is_current else 1.5, true)
	if room.visited and room.leftovers:
		_draw_leftovers(room.leftovers, center)
	elif not is_current:
		var picture: Texture2D = RoomSymbols.ROOMS[room.type]
		var area := Vector2.ONE * PICTURE_SIZE * _zoom
		draw_texture_rect(picture, Rect2(center - area / 2.0, area), false, Color(1.0, 1.0, 1.0, 0.45 if room.visited else 1.0))
	if _growth > 0.9:
		var font_size := clampi(roundi(4.5 * _zoom), 11, 18)
		var below := center + Vector2(-CELL.x, CELL.y / 2.0) * _zoom
		draw_string_outline(get_theme_default_font(), below, RoomData.TYPE_INFO[room.type].name,
				HORIZONTAL_ALIGNMENT_CENTER, CELL.x * 2.0 * _zoom, font_size, 6, Color(0.02, 0.03, 0.05))
		draw_string(get_theme_default_font(), below, RoomData.TYPE_INFO[room.type].name, HORIZONTAL_ALIGNMENT_CENTER,
				CELL.x * 2.0 * _zoom, font_size, Color.WHITE)


## Short lines between rooms that have a door to each other.
func _draw_doorways(cell: Vector2i) -> void:
	for direction in _rooms[cell].doors:
		if direction in _rooms[cell].hidden_doors:
			continue
		draw_line(_get_center(cell), _get_center(cell + direction), Color(Palette.BARK.lightened(0.15), 0.9), 4.0)


func _move_arrow() -> void:
	_arrow.visible = _player != null and _current_room != null
	if not _arrow.visible:
		return
	var spot := Vector2(_player.global_position.x, _player.global_position.z)
	var look := _player.get_look_direction()
	_arrow.position = _get_center(_current) + spot * _get_scale()
	# It points up by itself, which is north.
	_arrow.rotation = Vector2(look.x, look.z).angle() + PI / 2.0
	_arrow.scale = Vector2.ONE * _get_symbol_size()


func _draw_arrow() -> void:
	_arrow.draw_colored_polygon(ARROW, Color(1.0, 0.95, 0.55))
	var outline := ARROW.duplicate()
	outline.append(outline[0])
	_arrow.draw_polyline(outline, Color(0.05, 0.05, 0.08), 1.5, true)


## Symbols do not have to grow as much as the rooms.
func _get_symbol_size() -> float:
	return lerpf(1.0, _zoom, 0.6)


## Pixels per meter.
func _get_scale() -> float:
	return CELL.x / 2.0 / _biggest_room * _zoom


func _draw_leftovers(leftovers: Array[RoomData.Leftover], center: Vector2) -> void:
	var rows := ceili(float(leftovers.size()) / SYMBOLS_PER_ROW)
	for i in leftovers.size():
		var row := i / SYMBOLS_PER_ROW
		var in_row := mini(leftovers.size() - row * SYMBOLS_PER_ROW, SYMBOLS_PER_ROW)
		var spot := Vector2(i % SYMBOLS_PER_ROW - (in_row - 1) / 2.0, row - (rows - 1) / 2.0) * SYMBOL_STEP * _get_symbol_size()
		LeftoverIcon.draw_symbol(self, leftovers[i], center + spot, SYMBOL_RADIUS * _get_symbol_size())


func _get_center(cell: Vector2i) -> Vector2:
	return size / 2.0 + (Vector2(cell) - _middle) * (CELL + Vector2.ONE * GAP) * _zoom
