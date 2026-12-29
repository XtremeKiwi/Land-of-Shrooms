class_name WormBody
extends Node3D
## Moves the parts of a worm. The first child is the head, the others follow it.
## Standing up it sways; stretched out, the parts follow the path that the head took.

## Meters between two parts.
@export var spacing := 0.55
## The height of the head when standing.
@export var height := 3.3

var is_stretched := false

## Where the head was, newest first.
var _trail: Array[Vector3] = []
var _time := 0.0


## Call this when it leaves the ground. The body starts out below the hole.
func start_trail() -> void:
	_trail.clear()
	for i in 40:
		_trail.append(global_position + Vector3.DOWN * 0.25 * i)


func _physics_process(_delta: float) -> void:
	if is_stretched:
		_trail.push_front(global_position + Vector3.UP * 0.9)
		if _trail.size() > 120:
			_trail.pop_back()


func _process(delta: float) -> void:
	_time += delta
	var parts := get_children()
	for i in parts.size():
		var part: Node3D = parts[i]
		var goal := _find_on_trail(i * spacing * global_basis.get_scale().y) if is_stretched and _trail else global_transform * _get_standing_spot(i)
		part.global_position = part.global_position.lerp(goal, 1.0 - exp(-(40.0 if is_stretched else 14.0) * delta))


func _get_standing_spot(index: int) -> Vector3:
	var y := height - index * spacing
	var share := maxf(y, 0.0) / height
	# An S shape that bends more at the top.
	var bend := sin(share * 4.0 - 0.6) * 0.35 * share
	return Vector3(sin(_time * 1.7 - index * 0.5) * 0.28 * share, y, bend - 0.35 * share)


## The point on the path that is this far behind the head.
func _find_on_trail(distance: float) -> Vector3:
	for i in range(1, _trail.size()):
		var step := _trail[i - 1].distance_to(_trail[i])
		if distance <= step:
			return _trail[i - 1].lerp(_trail[i], distance / maxf(step, 0.001))
		distance -= step
	return _trail.back()
