class_name Gloomcap
extends AggressiveMob
## A mushroom that melts into the shadows and comes out behind its target. A ring shows where.
## After its attack it needs a moment before it can disappear again.

enum State { WALKING, HIDDEN, STRIKING }

const SHADOW := Color(0.42, 0.3, 0.7)

@export var pause := Vector2(1.6, 2.8)
@export var hidden_time := 0.65
@export var behind_distance := 1.7
@export var vanish_distance := 16.0

var _state := State.WALKING
var _time_left := randf_range(0.8, 2.0)
var _layer := 0


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	match _state:
		State.WALKING:
			if _time_left <= 0.0 and is_on_floor() and target.global_position.distance_to(global_position) < vanish_distance:
				_vanish(target)
			else:
				follow(chasing.get_direction(), delta)
		State.HIDDEN:
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0:
				_appear(target)
		State.STRIKING:
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0:
				_state = State.WALKING
				_time_left = randf_range(pause.x, pause.y)


func _vanish(target: Node3D) -> void:
	_state = State.HIDDEN
	_time_left = hidden_time
	Shockwave.spawn(self, 1.6, SHADOW)
	Sounds.play_at(Sounds.MYSTIC, self, 0.7)
	_layer = collision_layer
	collision_layer = 0
	health.invulnerable = true
	model.hide()
	global_position = _find_spot(target)
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	Shockwave.spawn(self, attack.attack_range, Color(1.0, 0.1, 0.1, 0.9), 0.12, hidden_time, false)


## Behind the target, or where it already is if something is in the way there.
func _find_spot(target: Node3D) -> Vector3:
	var back := chasing.direction_to(target)
	if target is Player:
		back = -target.get_look_direction()
	for turn: float in [0.0, 0.9, -0.9, 1.8, -1.8]:
		var spot := target.global_position + back.rotated(Vector3.UP, turn) * behind_distance
		var ground: Variant = WorldQuery.find_ground(self, spot + Vector3.UP * 0.8, 3.0)
		if ground == null or absf(ground.y - target.global_position.y) > 1.2:
			continue
		var is_free := WorldQuery.find_bodies(self, ground + Vector3.UP * 0.95, 0.4).all(func(other: Node3D) -> bool: return other is CharacterBody3D)
		if is_free:
			return ground + Vector3.UP * 0.05
	return global_position


func _appear(target: Node3D) -> void:
	_come_back()
	movement.face(chasing.direction_to(target))
	Shockwave.spawn(self, 1.4, SHADOW)
	attack.attack(self, chasing.direction_to(target))
	_state = State.STRIKING
	_time_left = attack.windup + 0.9


func _come_back() -> void:
	collision_layer = _layer
	health.invulnerable = false
	model.show()


func _idle(delta: float) -> void:
	if _state == State.HIDDEN:
		_come_back()
		_state = State.WALKING
	super(delta)


func _wants_to_leap(target: Node3D) -> bool:
	return _state == State.WALKING and super(target)
