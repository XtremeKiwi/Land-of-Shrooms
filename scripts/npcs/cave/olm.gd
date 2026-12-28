class_name Olm
extends AggressiveMob
## A pale salamander that swims through the mud. It comes up at some distance, spits two fans of
## bubbles and dives again. It can only be hurt while it is above the ground.

enum State { SWIMMING, SPITTING }

const WATER := Color(0.45, 0.8, 0.95)

@export var distances := Vector2(7.0, 11.0)
@export var maximum_swim := 3.2
@export var stay_time := 2.7
@export var spits := 2

var _state := State.SPITTING
var _time_left := randf_range(0.8, 1.8)
var _goal := Vector3.ZERO
var _spits_left := 1

@onready var burrowing: BurrowComponent = $BurrowComponent


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	match _state:
		State.SPITTING:
			movement.turn_towards(chasing.direction_to(target), delta)
			movement.move(Vector3.ZERO, false, delta)
			if _spits_left > 0 and _time_left < stay_time - 0.35 and attack.attack(self, target.global_position - global_position):
				_spits_left -= 1
			if _time_left <= 0.0 and is_on_floor():
				_dive(target)
		State.SWIMMING:
			var way := _goal - global_position
			way.y = 0.0
			movement.move(way.normalized() if burrowing.is_underground else Vector3.ZERO, true, delta)
			if burrowing.is_underground and (way.length() < 0.8 or _time_left <= 0.0):
				_come_up(target)


func _idle(delta: float) -> void:
	if burrowing.is_underground:
		burrowing.emerge()
	super(delta)


func _wants_to_leap(_target: Node3D) -> bool:
	return false


func _dive(target: Node3D) -> void:
	_state = State.SWIMMING
	_time_left = maximum_swim
	burrowing.dig(0.35)
	Shockwave.spawn(self, 1.6, WATER)
	Sounds.play_at(Sounds.BUBBLE, self, 0.7)
	# Somewhere else around the target, but not on the other side of it.
	var from_target := -chasing.direction_to(target).rotated(Vector3.UP, randf_range(-1.7, 1.7))
	_goal = target.global_position + from_target * randf_range(distances.x, distances.y)


func _come_up(target: Node3D) -> void:
	_state = State.SPITTING
	_time_left = stay_time
	_spits_left = spits
	burrowing.emerge(0.2)
	movement.stop()
	movement.face(chasing.direction_to(target))
	Shockwave.spawn(self, 2.0, WATER)
