class_name Burrower
extends AggressiveMob
## A mole that travels under the ground, where nothing can hurt it, and bursts out below its target.
## Then it needs a moment to get its bearings: that is the time to hit it.

const WARNING_COLOR := Color(1.0, 0.1, 0.1, 0.9)
const EARTH_COLOR := Color(0.6, 0.42, 0.25)

@export var surface_time := 2.3
## Comes up after this long underground, wherever it is.
@export var maximum_dig_time := 5.0

var _time_left := randf_range(0.4, 1.2)

@onready var burrowing: BurrowComponent = $BurrowComponent


func _ready() -> void:
	super()
	attack.attack_landed.connect(_burst_out)


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	if not burrowing.is_underground:
		movement.turn_towards(chasing.direction_to(target), delta)
		movement.move(Vector3.ZERO, false, delta)
		if _time_left <= 0.0 and is_on_floor():
			burrowing.dig()
			_time_left = maximum_dig_time
		return
	var offset := target.global_position - global_position
	offset.y = 0.0
	if offset.length() < 1.0 or _time_left <= 0.0:
		attack.attack(self, offset)
	else:
		follow(chasing.get_direction(), delta)


func _idle(delta: float) -> void:
	if burrowing.is_underground:
		burrowing.emerge()
	super(delta)


## It cannot jump out of the earth, and it is too clumsy to do it while digging in.
func _wants_to_leap(target: Node3D) -> bool:
	return not burrowing.is_underground and not burrowing.mound.visible and super(target)


func _play_attack() -> void:
	Shockwave.spawn(self, attack.attack_range, WARNING_COLOR, 0.12, attack.windup, false)


func _burst_out() -> void:
	burrowing.emerge()
	_time_left = surface_time
	Shockwave.spawn(self, attack.attack_range, EARTH_COLOR)
