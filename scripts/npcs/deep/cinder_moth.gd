class_name CinderMoth
extends Flyer
## Flies in a straight line right over its target, and burning flakes fall from its wings.
## They land in the same line, so step to the side and not away.

enum State { CIRCLING, PASSING }

const FIRE := Color(1.0, 0.5, 0.18)

@export var height := 4.2
@export var circle_radius := 10.0
@export var pause := Vector2(1.6, 2.8)
@export var pass_length := 20.0
@export var flake_distance := 2.6
@export var flake_radius := 1.55
@export var flake_time := 0.7
@export var fire_time := 2.0

var _state := State.CIRCLING
var _time_left := randf_range(1.0, 2.6)
var _angle := randf() * TAU
var _way := Vector3.FORWARD
var _goal := Vector3.ZERO
var _last_flake := Vector3.ZERO


func _fly(target: Node3D, delta: float) -> void:
	_time_left -= delta
	match _state:
		State.CIRCLING:
			_angle += delta * movement.walk_speed / circle_radius
			var spot := target.global_position + Vector3(sin(_angle), 0.0, cos(_angle)) * circle_radius + Vector3.UP * height * 0.8
			flight.fly_to(spot, movement.sprint_speed * 0.8, delta)
			movement.turn_towards(chasing.direction_to(target), delta)
			if _time_left <= 0.0 and chasing.distance_to(target) < circle_radius * 1.7:
				_start_pass(target)
		State.PASSING:
			flight.fly_to(_goal, movement.sprint_speed * 1.5, delta)
			movement.turn_towards(_way, delta)
			var walked := global_position - _last_flake
			if Vector2(walked.x, walked.z).length() > flake_distance:
				_drop_flake(target)
			if _time_left <= 0.0 or global_position.distance_to(_goal) < 1.5:
				_state = State.CIRCLING
				_angle = atan2(-_way.x, -_way.z) + PI
				_time_left = randf_range(pause.x, pause.y)


func _start_pass(target: Node3D) -> void:
	_state = State.PASSING
	_time_left = 2.6
	_way = chasing.direction_to(target)
	_goal = global_position + _way * pass_length
	_goal.y = target.global_position.y + height
	_last_flake = global_position
	Sounds.play_at(Sounds.SPARKLE, self, 0.7)


func _drop_flake(target: Node3D) -> void:
	_last_flake = global_position
	var spot := Vector3(global_position.x, target.global_position.y, global_position.z)
	FallingBlob.drop(self, spot, flake_radius, attack.damage, flake_time, FIRE, attack.target_group)


func _play_attack() -> void:
	pass
