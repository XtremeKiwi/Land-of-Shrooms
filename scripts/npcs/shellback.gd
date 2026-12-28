class_name Shellback
extends AggressiveMob
## A slow snail. Close to its target it hides in its shell, which makes it hard to hurt,
## and rolls around, bouncing off the walls. Afterwards it is dizzy.

enum State { CRAWLING, HIDING, ROLLING, DIZZY }

## In its shell it takes this much less: 3 means a quarter of the damage.
const SHELL_ARMOR := 3.0

@export var roll_distance := 9.0
@export var hide_time := 0.55
@export var roll_time := 3.2
@export var roll_speed := 13.5
@export var dizzy_time := 2.2

var _state := State.CRAWLING
var _time_left := 0.0
var _roll_direction := Vector3.FORWARD

@onready var stats: StatsComponent = $StatsComponent
@onready var _soft: Node3D = $Model/Rig/Body/Soft
@onready var _shell: Node3D = $Model/Rig/Body/Shell


func _behave(delta: float) -> void:
	if _state == State.CRAWLING:
		super(delta)
		return
	chasing.get_direction()
	_time_left -= delta
	match _state:
		State.HIDING:
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0:
				_start_rolling()
		State.ROLLING:
			_roll(delta)
		State.DIZZY:
			movement.move(Vector3.ZERO, false, delta)
			model.rotation.y += sin(_time_left * 9.0) * delta * 2.5
			if _time_left <= 0.0:
				_state = State.CRAWLING


func _fight(target: Node3D, delta: float) -> void:
	if chasing.distance_to(target) < roll_distance and is_on_floor():
		_hide()
	else:
		follow(chasing.get_direction(), delta)


func _hide() -> void:
	_go(State.HIDING, hide_time)
	stats.add(StatsComponent.Stat.ARMOR, SHELL_ARMOR)
	_scale_soft_parts(0.05)


func _start_rolling() -> void:
	_go(State.ROLLING, roll_time)
	_roll_direction = chasing.direction_to(chasing.target) if chasing.target else -model.global_basis.z
	(attack as TouchAttackComponent).touch(self, _roll_direction, roll_time)


func _roll(delta: float) -> void:
	movement.dash(_roll_direction, roll_speed, 0.1)
	movement.face(_roll_direction)
	movement.move(Vector3.ZERO, false, delta)
	_shell.rotate_x(-roll_speed * delta / 0.55)
	if is_on_wall():
		var normal := get_wall_normal()
		normal.y = 0.0
		if normal.dot(_roll_direction) < 0.0:
			_roll_direction = _roll_direction.bounce(normal.normalized())
			# After a bounce the same target can be hit again.
			(attack as TouchAttackComponent).touch(self, _roll_direction, maxf(_time_left, 0.05))
	if _time_left <= 0.0:
		_come_out()


func _come_out() -> void:
	_go(State.DIZZY, dizzy_time)
	movement.stop()
	stats.add(StatsComponent.Stat.ARMOR, -SHELL_ARMOR)
	_scale_soft_parts(1.0)
	create_tween().tween_property(_shell, "rotation:x", 0.0, 0.3)


func _go(state: State, time: float) -> void:
	_state = state
	_time_left = time


func _scale_soft_parts(size: float) -> void:
	create_tween().tween_property(_soft, "scale", Vector3.ONE * size, 0.25)


func _play_attack() -> void:
	pass
