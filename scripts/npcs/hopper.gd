class_name Hopper
extends AggressiveMob
## A grasshopper that never walks. It jumps in high arcs to where its target is about to be,
## and lands with a stomp.

@export var rest_time := Vector2(0.45, 0.9)
@export var jump_height := 3.2
@export var maximum_jump := 13.0
## How far it looks ahead, in seconds of the target's walk.
@export var foresight := 0.55

var _rest_left := randf_range(0.3, 1.2)
var _is_jumping := false
var _air_time := 0.0


func _behave(delta: float) -> void:
	chasing.get_direction()
	if _is_jumping:
		_air_time += delta
		movement.move(Vector3.ZERO, false, delta)
		if _air_time > 0.15 and is_on_floor():
			_land()
	elif chasing.target == null:
		super(delta)
	else:
		_rest_left -= delta
		movement.move(Vector3.ZERO, false, delta)
		movement.turn_towards(chasing.direction_to(chasing.target), delta)
		if _rest_left <= 0.0 and is_on_floor() and not attack.is_winding_up:
			_jump(chasing.target)


func _jump(target: Node3D) -> void:
	var goal := target.global_position
	if target is CharacterBody3D:
		goal += Vector3(target.velocity.x, 0.0, target.velocity.z) * foresight
	var way := goal - global_position
	way = Vector3(way.x, 0.0, way.z).limit_length(maximum_jump) + Vector3.UP * way.y
	_is_jumping = true
	_air_time = 0.0
	LeapComponent.launch(self, global_position + way, jump_height)


func _land() -> void:
	_is_jumping = false
	_rest_left = randf_range(rest_time.x, rest_time.y)
	movement.stop()
	if attack.attack(self, -model.global_basis.z):
		Shockwave.spawn(self, attack.attack_range, Color(0.65, 0.95, 0.35))
