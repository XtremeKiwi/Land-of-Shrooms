class_name BaronFang
extends Boss
## A giant bat in a fine cape. Swoops low through the whole cave along lines that light up first,
## screams in waves, and shakes the spikes loose from the ceiling. After a few attacks
## he lands to straighten his collar: that is the time to hit him.

enum State { CIRCLING, LINING_UP, SWOOPING, SCREAMING, RESTING }

const WAVE_COLOR := Color(0.8, 0.5, 1.0)
const STONE := Color(0.7, 0.75, 0.8)

@export var circle_radius := 9.0
@export var circle_height := 4.2
@export var warning_time := 0.8
@export var swoop_speed := 27.0
@export var swoop_length := 26.0
@export var scream_pause := 0.42
@export var spike_damage := 18
@export var spike_radius := 2.0
@export var rest_time := 3.6
@export var attacks_until_rest := 4

var _state := State.CIRCLING
var _time_left := 0.0
var _angle := 0.0
var _swoops_left := 0
var _screams_left := 0
var _attacks_left := 4
var _start := Vector3.ZERO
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
	match _state:
		State.CIRCLING:
			_angle += delta * movement.sprint_speed / circle_radius
			flight.fly_to(target.global_position + Vector3(sin(_angle) * circle_radius, circle_height, cos(_angle) * circle_radius), movement.sprint_speed, delta)
			movement.turn_towards(chasing.direction_to(target), delta)
			_wait_for_special(target, delta)
		State.LINING_UP:
			flight.fly_to(_start, swoop_speed, delta)
			movement.face(_direction)
			if _time_left <= 0.0:
				(attack as TouchAttackComponent).touch(self, _direction, swoop_length / swoop_speed)
				_go(State.SWOOPING, swoop_length / swoop_speed)
		State.SWOOPING:
			flight.fly_along(_direction, swoop_speed, delta)
			if _time_left <= 0.0:
				_swoops_left -= 1
				if _swoops_left > 0:
					_line_up(target)
				else:
					_finish_attack(target)
		State.SCREAMING:
			flight.fly_to(global_position, 2.0, delta)
			movement.turn_towards(chasing.direction_to(target), delta)
			if _time_left <= 0.0:
				_scream(target)
		State.RESTING:
			flight.fly_to(Vector3(global_position.x, flight.get_ground_height(), global_position.z), 8.0, delta)
			if _time_left <= 0.0:
				_attacks_left = attacks_until_rest + phase
				_go(State.CIRCLING, 0.0)


func _start_special(target: Node3D) -> void:
	var roll := randf()
	if roll < 0.42:
		_swoops_left = [2, 3, 5][phase]
		_line_up(target)
	elif roll < 0.72:
		_screams_left = [3, 4, 6][phase]
		Shockwave.spawn(self, 3.0, WARNING_COLOR, 0.8, 0.6, false)
		_go(State.SCREAMING, 0.6)
	else:
		_shake_ceiling(target)
		_finish_attack(target)


## Goes to one end of a line that leads right through the target.
func _line_up(target: Node3D) -> void:
	var time := warning_time * (1.0 - 0.16 * phase)
	var from := global_position - target.global_position
	from.y = 0.0
	from = from.normalized().rotated(Vector3.UP, randf_range(-0.9, 0.9))
	_direction = -from
	var height := Vector3.UP * 0.7
	_start = target.global_position + from * minf(swoop_length * 0.45, 11.0) + height
	Rope.flash(self, _start, _start + _direction * swoop_length, WARNING_COLOR, time)
	Shockwave.spawn_at(self, _start, 2.0, WAVE_COLOR)
	_go(State.LINING_UP, time)


## Every ring has gaps, and every next one is turned by half a gap.
func _scream(_target: Node3D) -> void:
	_screams_left -= 1
	var count := 16 + 4 * phase
	for i in count:
		var angle := TAU * (i + 0.5 * (_screams_left % 2)) / count
		Projectile.shoot(volley.projectile_scene, self, global_position + Vector3.UP * 0.4,
			Vector3.FORWARD.rotated(Vector3.UP, angle) + Vector3.DOWN * _get_slope(), _scale_damage(12), volley.speed, 24.0)
	Shockwave.spawn(self, 5.0, WAVE_COLOR, 0.6)
	Sounds.play_at(Sounds.ROAR, self, 1.7, -6.0)
	if _screams_left > 0:
		_time_left = scream_pause
	else:
		_finish_attack(chasing.target)


## The waves fly down to the ground on their way out.
func _get_slope() -> float:
	return clampf((global_position.y - flight.get_ground_height() - 0.4) / 11.0, 0.0, 0.5)


func _shake_ceiling(target: Node3D) -> void:
	FollowCamera.shake_near(self, target.global_position, 0.7, 40.0)
	Sounds.play_at(Sounds.ROAR, self, 0.7)
	for i in [9, 14, 20][phase]:
		var offset := Vector3.ZERO if i == 0 else Vector3(randf_range(-8.5, 8.5), 0.0, randf_range(-8.5, 8.5))
		if i % 4 == 3 and target is CharacterBody3D:
			offset = Vector3(target.velocity.x, 0.0, target.velocity.z) * 0.8
		FallingBlob.drop(self, target.global_position + offset, spike_radius, _scale_damage(spike_damage), 1.0 + 0.1 * i, STONE, attack.target_group, true)


func _finish_attack(target: Node3D) -> void:
	_attacks_left -= 1
	_angle = atan2(global_position.x - target.global_position.x, global_position.z - target.global_position.z)
	_go(State.RESTING if _attacks_left <= 0 else State.CIRCLING, rest_time * (1.0 - 0.15 * phase))


func _go(state: State, time: float) -> void:
	_state = state
	_time_left = time


func _play_attack() -> void:
	pass
