class_name LordBuzz
extends Boss
## A giant fly. Circles around, dives at its target, lets goo rain down and blows everyone away
## with its wings. After a few attacks it has to sit down and rest: that is the time to hit it.

enum State { CIRCLING, AIMING, DIVING, GUSTING, RESTING }

const GOO_COLOR := Color(0.65, 0.9, 0.2)

@export var circle_radius := 8.0
@export var circle_height := 3.0
@export var aim_time := 0.6
@export var dive_speed := 21.0
@export var dive_time := 0.85
@export var gust_time := 1.4
@export var gust_strength := 26.0
@export var rest_time := 3.4
## Rests after this many attacks.
@export var attacks_until_rest := 4
@export var goo_damage := 16
@export var goo_radius := 2.1

var _state := State.CIRCLING
var _time_left := 0.0
var _angle := 0.0
var _dives_left := 0
var _attacks_left := 4
var _direction := Vector3.FORWARD

@onready var flight: FlightComponent = $FlightComponent
@onready var volley: ProjectileAttackComponent = $VolleyAttackComponent


func _behave(delta: float) -> void:
	chasing.get_direction()
	var target := chasing.target
	if target == null:
		flight.fly_to(global_position, 2.0, delta)
		return
	_time_left -= delta
	if _state != State.DIVING and _state != State.RESTING:
		movement.turn_towards(chasing.direction_to(target), delta)
	match _state:
		State.CIRCLING:
			_angle += delta * movement.sprint_speed / circle_radius
			flight.fly_to(target.global_position + _get_circle_offset(), movement.sprint_speed, delta)
			_wait_for_special(target, delta)
		State.AIMING:
			flight.fly_to(global_position, 3.0, delta)
			if _time_left <= 0.0:
				_direction = (target.global_position + Vector3.UP * 0.3 - global_position).normalized()
				movement.face(_direction)
				(attack as TouchAttackComponent).touch(self, _direction, dive_time)
				_go(State.DIVING, dive_time)
		State.DIVING:
			var up := 0.0 if _time_left > dive_time * 0.5 else 0.6
			flight.fly_along((_direction + Vector3.UP * up).normalized(), dive_speed, delta)
			if _time_left <= 0.0:
				_dives_left -= 1
				if _dives_left > 0:
					_aim(aim_time * 0.6)
				else:
					_finish_attack(target)
		State.GUSTING:
			flight.fly_to(global_position, 2.0, delta)
			_blow(delta)
			if _time_left <= 0.0:
				_finish_attack(target)
		State.RESTING:
			var ground := flight.get_ground_height()
			flight.fly_to(Vector3(global_position.x, ground, global_position.z), 7.0, delta)
			if _time_left <= 0.0:
				_attacks_left = attacks_until_rest
				_go(State.CIRCLING, 0.0)


func _start_special(target: Node3D) -> void:
	var roll := randf()
	if roll < 0.42:
		_dives_left = [1, 3, 4][phase]
		_aim(aim_time)
	elif roll < 0.72:
		_rain(target)
		_finish_attack(target)
	else:
		volley.attack(self, target.global_position - global_position)
		_go(State.GUSTING, gust_time)


func _aim(time: float) -> void:
	Shockwave.spawn(self, 2.4, WARNING_COLOR, 0.8, time, false)
	_go(State.AIMING, time)


## One drop falls right on the target, the others around it.
func _rain(target: Node3D) -> void:
	for i in [8, 13, 18][phase]:
		var offset := Vector3.ZERO if i == 0 else Vector3(randf_range(-7.5, 7.5), 0.0, randf_range(-7.5, 7.5))
		FallingBlob.drop(self, target.global_position + offset, goo_radius, _scale_damage(goo_damage), 0.95 + 0.09 * i, GOO_COLOR, attack.target_group)


func _blow(delta: float) -> void:
	for someone: Node3D in get_tree().get_nodes_in_group(attack.target_group):
		var pushed: MovementComponent = Component.find(someone, MovementComponent)
		if pushed and global_position.distance_to(someone.global_position) < 16.0:
			var away := someone.global_position - global_position
			away.y = 0.0
			pushed.push(away.normalized() * gust_strength * 3.0 * delta)
	if Engine.get_physics_frames() % 12 == 0:
		Shockwave.spawn(self, 7.0, Color(0.85, 0.95, 1.0, 0.5), 0.2, 0.4)


func _finish_attack(target: Node3D) -> void:
	_attacks_left -= 1
	_angle = atan2(global_position.x - target.global_position.x, global_position.z - target.global_position.z)
	if _attacks_left <= 0:
		_go(State.RESTING, rest_time * (1.0 - 0.2 * phase))
	else:
		_go(State.CIRCLING, 0.0)


func _get_circle_offset() -> Vector3:
	return Vector3(sin(_angle) * circle_radius, circle_height, cos(_angle) * circle_radius)


func _go(state: State, time: float) -> void:
	_state = state
	_time_left = time


func _on_phase_started() -> void:
	volley.count += 4
	attacks_until_rest += 1


func _play_attack() -> void:
	pass
