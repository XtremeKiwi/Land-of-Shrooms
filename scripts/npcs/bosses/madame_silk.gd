class_name MadameSilk
extends Boss
## A giant spider who sews the whole cave together. Her threads appear as thin red lines and
## tighten a moment later. She shoots silk that slows down, lays sticky webs, and jumps
## on whoever got stuck.

enum State { STANDING, CROUCHING, LEAPING, SEWING }

const SILK := Color(0.95, 0.93, 1.0)
const WEB := Color(0.85, 0.82, 1.0)

@export var silk: Status
@export var leap_height := 5.0
@export var maximum_leap := 22.0
@export var crouch_time := 0.55
@export var thread_damage := 15
@export var thread_warning := 0.85
@export var web_time := 7.0
@export var web_radius := 2.4

var _state := State.STANDING
var _time_left := 1.0
var _air_time := 0.0
var _leaps_left := 0
var _rounds_left := 0
var _threads: Array[Array] = []

@onready var slam: AttackComponent = $SlamAttackComponent
@onready var volley: ProjectileAttackComponent = $VolleyAttackComponent


func _ready() -> void:
	super()
	volley.fired.connect(func(shot: Projectile) -> void:
		shot.hit.connect(func(target: Node3D) -> void: StatusComponent.give(target, silk, null)))


func _behave(delta: float) -> void:
	var direction := chasing.get_direction()
	var target := chasing.target
	_time_left -= delta
	if target == null:
		movement.move(Vector3.ZERO, false, delta)
		return
	match _state:
		State.STANDING:
			if attack.is_winding_up or volley.is_winding_up:
				movement.move(Vector3.ZERO, false, delta)
				movement.turn_towards(chasing.direction_to(target), delta)
				return
			_wait_for_special(target, delta)
			if _state != State.STANDING:
				return
			var to_target := chasing.direction_to(target)
			if chasing.distance_to(target) < attack.attack_range - 0.5 and attack.attack(self, to_target):
				Shockwave.spawn(self, attack.attack_range, WARNING_COLOR, 0.12, attack.windup, false)
			movement.move(direction, true, delta)
		State.CROUCHING:
			movement.move(Vector3.ZERO, false, delta)
			movement.turn_towards(chasing.direction_to(target), delta)
			if _time_left <= 0.0:
				_leap(target)
		State.LEAPING:
			_air_time += delta
			movement.move(Vector3.ZERO, false, delta)
			if _air_time > 0.2 and is_on_floor():
				_land()
		State.SEWING:
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0:
				_tighten(target)


func _start_special(target: Node3D) -> void:
	# Someone who is stuck is too good to miss.
	var is_stuck := StatusComponent.has_status(target, silk)
	var roll := randf()
	if is_stuck or roll < 0.3:
		_leaps_left = [1, 2, 4][phase]
		_crouch(crouch_time)
	elif roll < 0.62:
		_rounds_left = [1, 2, 3][phase]
		_sew(target)
	else:
		volley.attack(self, target.global_position - global_position)
		if is_enraged:
			_lay_webs(target)


# --- Leaping ---

func _crouch(time: float) -> void:
	_leaps_left -= 1
	_state = State.CROUCHING
	_time_left = time
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(model, "scale", _normal_scale * Vector3(1.15, 0.65, 1.15), time * 0.9)
	tween.tween_property(model, "scale", _normal_scale, 0.2)


func _leap(target: Node3D) -> void:
	var spot := target.global_position
	if target is CharacterBody3D:
		spot += Vector3(target.velocity.x, 0.0, target.velocity.z) * 0.45
	var way := (spot - global_position).limit_length(maximum_leap)
	_state = State.LEAPING
	_air_time = 0.0
	LeapComponent.launch(self, global_position + way, leap_height)
	Shockwave.warn(self, global_position + way, slam.attack_range, 0.8)


func _land() -> void:
	movement.stop()
	slam.attack(self, Vector3.FORWARD)
	Shockwave.spawn(self, slam.attack_range, SILK)
	GroundZone.spawn_hostile(self, global_position, web_radius, web_time, WEB, _scale_damage(2), silk)
	if _leaps_left > 0:
		_crouch(crouch_time * 0.6)
	else:
		_state = State.STANDING


# --- Threads ---

## Threads from wall to wall. One runs through the target, and the others cross it nearby.
func _sew(target: Node3D) -> void:
	_rounds_left -= 1
	_state = State.SEWING
	_time_left = thread_warning * (1.0 - 0.12 * phase)
	_threads.clear()
	var count: int = [4, 5, 7][phase]
	var turn := randf() * PI
	for i in count:
		var center := target.global_position + Vector3.UP * 0.6
		if i > 0:
			center += Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-6.0, 6.0))
		var direction := Vector3.FORWARD.rotated(Vector3.UP, turn + PI * i / count)
		# From the middle to both sides, as far as there is room.
		var back := Beam.find_length(self, center, -direction, 18.0)
		_threads.append([center - direction * back, direction, back + 18.0])
		Beam.warn(self, center - direction * back, direction, back + 18.0, _time_left)
	Sounds.play_at(Sounds.PLUCK, self, 0.6)


func _tighten(target: Node3D) -> void:
	for thread in _threads:
		Beam.fire(self, thread[0], thread[1], thread[2], 0.13, _scale_damage(thread_damage), SILK, attack.target_group)
	if _rounds_left > 0:
		_sew(target)
	else:
		_state = State.STANDING


func _lay_webs(target: Node3D) -> void:
	for i in 2 + phase:
		var offset := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(3.0, 7.0)
		var spot := target.global_position + offset
		FallingBlob.drop(self, spot, web_radius, _scale_damage(8), 0.9 + 0.12 * i, WEB, attack.target_group)
		create_tween().tween_callback(GroundZone.spawn_hostile.bind(self, spot, web_radius, web_time, WEB, _scale_damage(2), silk)).set_delay(0.9 + 0.12 * i)


func _play_attack() -> void:
	pass
