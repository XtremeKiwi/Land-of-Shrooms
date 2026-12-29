class_name ReaperMorel
extends AggressiveMob
## It comes for everyone. A red line shows where it is about to rush through with its scythe.
## At close range it swings around itself, and from far away it throws the blade of its shadow.

enum State { WALKING, AIMING, RUSHING, RESTING }

const BLADE := preload("res://scenes/projectiles/deep/reaper_blade.tscn")
const SHADOW := Color(0.55, 0.9, 0.75)

@export var pause := Vector2(1.4, 2.4)
@export var aim_time := 0.6
@export var rush_length := 13.0
@export var rush_speed := 27.0
@export var rest_time := 0.8
@export var blade_speed := 13.0

var _state := State.WALKING
var _time_left := randf_range(0.8, 1.8)
var _direction := Vector3.FORWARD
var _rushes_left := 0

@onready var _touch: TouchAttackComponent = $RushAttackComponent


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	match _state:
		State.WALKING:
			_walk(target, delta)
		State.AIMING:
			movement.move(Vector3.ZERO, false, delta)
			movement.face(_direction)
			if _time_left <= 0.0:
				_go(State.RUSHING, rush_length / rush_speed)
				_touch.touch(self, _direction, _time_left)
				Sounds.play_at(Sounds.SWING, self, 0.6, 3.0)
		State.RUSHING:
			movement.dash(_direction, rush_speed, 0.1)
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0 or is_on_wall():
				_end_rush(target)
		State.RESTING:
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0:
				_go(State.WALKING, randf_range(pause.x, pause.y))


func _behave(delta: float) -> void:
	# A rush counts as a dash, and would take the controls away from it.
	if _state == State.RUSHING and chasing.target:
		_fight(chasing.target, delta)
	else:
		super(delta)


func _walk(target: Node3D, delta: float) -> void:
	var distance := chasing.distance_to(target)
	if distance < attack.attack_range * 0.85 and attack.attack(self, chasing.direction_to(target)):
		Shockwave.announce(self, attack.attack_range, attack.windup)
		return
	if _time_left <= 0.0 and is_on_floor():
		if distance < rush_length:
			_rushes_left = 2
			_aim(target)
		else:
			_go(State.RESTING, 0.4)
			_throw_blades(target)
		return
	follow(chasing.get_direction(), delta)


func _aim(target: Node3D) -> void:
	_rushes_left -= 1
	_direction = chasing.direction_to(target)
	Beam.warn(self, global_position + Vector3.UP * 0.35, _direction, rush_length, aim_time)
	_go(State.AIMING, aim_time)


func _end_rush(target: Node3D) -> void:
	movement.stop()
	Shockwave.spawn(self, 1.8, SHADOW)
	if _rushes_left > 0:
		_aim(target)
	else:
		_go(State.RESTING, rest_time)


func _throw_blades(target: Node3D) -> void:
	_play_attack()
	for turn: float in [-0.22, 0.22]:
		Projectile.shoot(BLADE, self, global_position + Vector3.UP * 0.8,
				chasing.direction_to(target).rotated(Vector3.UP, turn), ceili(attack.damage * 0.7), blade_speed, 26.0)
	Sounds.play_at(Sounds.SWING, self, 0.8)


func _go(state: State, time: float) -> void:
	_state = state
	_time_left = time


func _wants_to_leap(target: Node3D) -> bool:
	return _state == State.WALKING and super(target)
