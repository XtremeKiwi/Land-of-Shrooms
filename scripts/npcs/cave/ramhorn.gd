class_name Ramhorn
extends AggressiveMob
## A beetle that charges in a straight line and cannot stop. Get out of its way, best in front of
## a wall or a rock: after a crash it is dizzy for a while.

enum State { WALKING, AIMING, CHARGING, DIZZY }

const WARNING_COLOR := Color(1.0, 0.1, 0.1, 0.9)

@export var charge_distance := 15.0
@export var aim_time := 0.7
@export var charge_speed := 17.0
@export var charge_time := 1.35
@export var pause := Vector2(1.0, 2.2)
@export var dizzy_time := 2.4

var _state := State.WALKING
var _time_left := randf_range(0.5, 1.5)
var _direction := Vector3.FORWARD


func _behave(delta: float) -> void:
	if _state == State.WALKING:
		super(delta)
		return
	chasing.get_direction()
	_time_left -= delta
	match _state:
		State.AIMING:
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0:
				(attack as TouchAttackComponent).touch(self, _direction, charge_time)
				_go(State.CHARGING, charge_time)
		State.CHARGING:
			movement.dash(_direction, charge_speed, 0.1)
			movement.face(_direction)
			movement.move(Vector3.ZERO, false, delta)
			if is_on_wall() and get_wall_normal().dot(_direction) < -0.5:
				_crash()
			elif _time_left <= 0.0:
				movement.stop()
				_go(State.WALKING, randf_range(pause.x, pause.y))
		State.DIZZY:
			movement.move(Vector3.ZERO, false, delta)
			model.rotation.y += sin(_time_left * 8.0) * delta * 3.0
			if _time_left <= 0.0:
				_go(State.WALKING, 0.4)


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0 and is_on_floor() and chasing.distance_to(target) < charge_distance and absf(target.global_position.y - global_position.y) < 2.5:
		_direction = chasing.direction_to(target)
		movement.face(_direction)
		Rope.flash(self, global_position + Vector3.UP * 0.4, global_position + Vector3.UP * 0.4 + _direction * charge_speed * charge_time * 0.8, WARNING_COLOR, aim_time)
		_go(State.AIMING, aim_time)
		_paw()
		movement.move(Vector3.ZERO, false, delta)
	else:
		follow(chasing.get_direction(), delta)


## Leans back twice, like a bull.
func _paw() -> void:
	var tween := create_tween()
	for i in 2:
		tween.tween_property(model, "rotation:x", 0.16, aim_time * 0.25)
		tween.tween_property(model, "rotation:x", 0.0, aim_time * 0.2)


func _crash() -> void:
	attack.cancel()
	movement.stop()
	Shockwave.spawn(self, 2.4, Color(0.75, 0.8, 0.85))
	Sounds.play_at(Sounds.POT, self, 0.55, 3.0)
	FollowCamera.shake_near(self, global_position, 0.3, 14.0)
	_go(State.DIZZY, dizzy_time)


func _go(state: State, time: float) -> void:
	_state = state
	_time_left = time


func _play_attack() -> void:
	pass
