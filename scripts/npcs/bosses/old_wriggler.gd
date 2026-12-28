class_name OldWriggler
extends Boss
## A giant worm that lives under the ground. It jumps over its target from one hole to the next,
## or comes up next to it and spits mud. It can only be hurt while it is above the ground.

enum State { TRAVELLING, WARNING, JUMPING, STANDING }

const EARTH_COLOR := Color(0.6, 0.42, 0.25)

@export var travel_time := Vector2(1.3, 2.4)
@export var warning_time := 0.75
@export var standing_time := 4.2
@export var spit_interval := 1.4
@export var jump_height := 4.5
@export var maximum_jump := 19.0
@export var rock_damage := 18

var _state := State.STANDING
var _time_left := 1.6
var _next_spit := 1.0
var _will_jump := false
var _jumps_left := 0
var _air_time := 0.0

@onready var burrowing: BurrowComponent = $BurrowComponent
@onready var worm_body: WormBody = $Model/WormBody
@onready var slam: AttackComponent = $SlamAttackComponent
@onready var volley: ProjectileAttackComponent = $VolleyAttackComponent


func _behave(delta: float) -> void:
	var direction := chasing.get_direction()
	var target := chasing.target
	_time_left -= delta
	worm_body.is_stretched = _state == State.JUMPING
	if target == null:
		movement.move(Vector3.ZERO, false, delta)
		return
	match _state:
		State.TRAVELLING:
			movement.move(direction, true, delta)
			if burrowing.is_underground and _time_left <= 0.0:
				_prepare(target)
		State.WARNING:
			movement.move(Vector3.ZERO, false, delta)
			movement.face(chasing.direction_to(target))
			if _time_left <= 0.0:
				if _will_jump:
					_jump(target)
				else:
					_stand_up()
		State.JUMPING:
			_air_time += delta
			movement.move(Vector3.ZERO, false, delta)
			if _air_time > 0.2 and is_on_floor():
				_land()
		State.STANDING:
			movement.move(Vector3.ZERO, false, delta)
			movement.turn_towards(chasing.direction_to(target), delta)
			_next_spit -= delta
			if _next_spit <= 0.0 and _time_left > 0.6:
				_next_spit = spit_interval * (1.0 - 0.25 * phase)
				_spit(target)
			if _time_left <= 0.0:
				_dig(_roll_travel_time())


func _prepare(target: Node3D) -> void:
	var is_close := chasing.distance_to(target) < 6.0
	_will_jump = _jumps_left > 0 or randf() < (0.35 if is_close else 0.7)
	if _will_jump and _jumps_left <= 0:
		_jumps_left = [1, 3, 5][phase]
	_state = State.WARNING
	_time_left = warning_time
	Shockwave.spawn(self, slam.attack_range, WARNING_COLOR, 0.12, warning_time, false)


func _jump(target: Node3D) -> void:
	_jumps_left -= 1
	_state = State.JUMPING
	_air_time = 0.0
	burrowing.emerge(0.05)
	worm_body.start_trail()
	var way := (target.global_position - global_position).limit_length(maximum_jump)
	LeapComponent.launch(self, global_position + way, jump_height)
	(attack as TouchAttackComponent).touch(self, way, 3.0)
	Shockwave.spawn(self, 3.0, EARTH_COLOR)


func _land() -> void:
	attack.cancel()
	movement.stop()
	_burst()
	_dig(0.7 if _jumps_left > 0 else _roll_travel_time())


func _stand_up() -> void:
	_state = State.STANDING
	_time_left = standing_time
	_next_spit = 0.7
	burrowing.emerge(0.22)
	_burst()


## Less and less time to prepare.
func _roll_travel_time() -> float:
	return randf_range(travel_time.x, travel_time.y) * (1.0 - 0.2 * phase)


func _dig(time: float) -> void:
	_state = State.TRAVELLING
	_time_left = time + 0.4
	burrowing.dig(0.4)


## Hits everyone around the hole.
func _burst() -> void:
	slam.attack(self, Vector3.FORWARD)
	Shockwave.spawn(self, slam.attack_range, EARTH_COLOR)


func _spit(target: Node3D) -> void:
	volley.attack(self, target.global_position - global_position)
	if is_enraged:
		for i in 1 + 2 * phase:
			var offset := Vector3.ZERO if i == 0 else Vector3(randf_range(-5.0, 5.0), 0.0, randf_range(-5.0, 5.0))
			FallingBlob.drop(self, target.global_position + offset, 1.9, _scale_damage(rock_damage), 1.0 + 0.12 * i, EARTH_COLOR, attack.target_group)


func _play_attack() -> void:
	pass
