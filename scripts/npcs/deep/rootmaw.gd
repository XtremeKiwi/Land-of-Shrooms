class_name Rootmaw
extends AggressiveMob
## A mouth full of teeth that swims below the ground, right under the feet of its target.
## When the ring appears there is just enough time to leave. Then it gapes, and can be hurt.

enum State { SWIMMING, WARNING, GAPING }

const EARTH := Color(0.75, 0.4, 0.3)

@export var warn_time := 0.7
@export var gape_time := 2.1
@export var maximum_swim := 4.0

var _state := State.GAPING
var _time_left := randf_range(0.6, 1.4)

@onready var burrowing: BurrowComponent = $BurrowComponent


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	match _state:
		State.GAPING:
			movement.move(Vector3.ZERO, false, delta)
			movement.turn_towards(chasing.direction_to(target), delta)
			if _time_left <= 0.0 and is_on_floor():
				_state = State.SWIMMING
				_time_left = maximum_swim
				burrowing.dig(0.35)
				Shockwave.spawn(self, 1.8, EARTH)
		State.SWIMMING:
			var is_below := chasing.distance_to(target) < 0.9
			movement.move(Vector3.ZERO if is_below or not burrowing.is_underground else chasing.direction_to(target), true, delta)
			if burrowing.is_underground and (is_below or _time_left <= 0.0) and _time_left < maximum_swim - 0.7:
				_state = State.WARNING
				_time_left = warn_time
				Shockwave.announce(self, attack.attack_range, warn_time)
				Sounds.play_at(Sounds.LAUNCH, self, 0.5)
		State.WARNING:
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0:
				_state = State.GAPING
				_time_left = gape_time
				burrowing.emerge(0.12)
				attack.attack(self, chasing.direction_to(target))
				Shockwave.spawn(self, attack.attack_range, EARTH)


func _idle(delta: float) -> void:
	if burrowing.is_underground:
		burrowing.emerge()
	super(delta)


func _wants_to_leap(_target: Node3D) -> bool:
	return false
