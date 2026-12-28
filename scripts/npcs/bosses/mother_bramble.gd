class_name MotherBramble
extends Boss
## A giant flower that never leaves her place. Rows of thorny roots shoot out of the ground, her
## petals fly in spirals, and her vines sweep away everyone who comes close. After a few attacks
## she closes up, and nothing can hurt her until she opens again.

enum State { WAITING, DANCING, CLOSED }

const PETAL := preload("res://scenes/projectiles/petal.tscn")
const PETAL_COUNT := 8
## The angle of the petals in degrees, when she is open and when she is closed.
const OPEN_ANGLE := 72.0
const CLOSED_ANGLE := -17.0

@export var attacks_until_closed := 5
@export var closed_time := 2.4
@export var root_radius := 1.35
@export var roots_per_row := 9
@export var petal_damage := 11
@export var petal_speed := 10.5
@export var spiral_time := 2.6

var _state := State.WAITING
var _time_left := 0.0
var _attacks_left := 5
var _spin := 0.0
var _spin_way := 1.0
var _next_petal := 0.0
var _openness := 1.0

@onready var slam: AttackComponent = $SlamAttackComponent
@onready var flower: Node3D = $Model/Rig/Body/CapJoint/Flower


func _ready() -> void:
	super()
	_pose_petals()


func _behave(delta: float) -> void:
	chasing.get_direction()
	var target := chasing.target
	_time_left -= delta
	movement.move(Vector3.ZERO, false, delta)
	_openness = move_toward(_openness, 0.0 if _state == State.CLOSED else 1.0, delta * 2.6)
	_pose_petals()
	if target == null:
		return
	match _state:
		State.WAITING:
			movement.turn_towards(chasing.direction_to(target), delta)
			if slam.is_winding_up:
				return
			if chasing.distance_to(target) < slam.attack_range - 0.8 and slam.get_cooldown_left() <= 0.0:
				_sweep(target)
			else:
				_wait_for_special(target, delta)
		State.DANCING:
			_shoot_petals(delta)
			if _time_left <= 0.0:
				_finish_attack()
		State.CLOSED:
			if _time_left <= 0.0:
				health.invulnerable = false
				_attacks_left = attacks_until_closed
				_state = State.WAITING


func _start_special(target: Node3D) -> void:
	var roll := randf()
	if roll < 0.4:
		_send_roots(target)
		_finish_attack()
	elif roll < 0.68:
		_build_cage(target)
		_finish_attack()
	else:
		_state = State.DANCING
		_time_left = spiral_time + 0.4 * phase
		_spin = randf() * TAU
		_spin_way = 1.0 if randf() < 0.5 else -1.0


# --- Roots ---
# Their damage is that of the AttackComponent.

## Rows run from her towards the target, one root after the other.
func _send_roots(target: Node3D) -> void:
	var offset := _get_expected_spot(target, 0.75) - global_position
	var direction := Vector3(offset.x, 0.0, offset.z).normalized()
	var rows: int = [2, 3, 5][phase]
	for row in rows:
		var way := direction.rotated(Vector3.UP, (row - (rows - 1) / 2.0) * 0.36)
		for i in roots_per_row + phase:
			_erupt(global_position + way * (2.6 + i * 2.1), 0.5 + i * 0.07)


## A ring around the target with a gap to get out, and then one right in the middle.
func _build_cage(target: Node3D) -> void:
	var center := _get_expected_spot(target, 0.45 + 0.1 * phase)
	var count := 9
	var gap := randi_range(0, count - 1)
	for i in count:
		if i != gap and (phase == 2 or i != (gap + 1) % count):
			_erupt(center + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / count) * 3.7, 0.75)
	_erupt(center, 1.25, 1.8)


## Where someone will be soon if they keep going.
func _get_expected_spot(target: Node3D, seconds: float) -> Vector3:
	if target is CharacterBody3D:
		return target.global_position + Vector3(target.velocity.x, 0.0, target.velocity.z) * seconds
	return target.global_position


func _erupt(spot: Vector3, delay: float, size := 1.0) -> void:
	RootSpike.erupt(self, spot, root_radius * size, attack.damage, delay, attack.target_group)


# --- Petals ---

func _shoot_petals(delta: float) -> void:
	flower.rotate_y(delta * 5.0 * _spin_way)
	_spin += delta * (1.5 + 0.25 * phase) * _spin_way
	_next_petal -= delta
	if _next_petal > 0.0:
		return
	_next_petal = 0.17
	var arms: int = [4, 5, 7][phase]
	for i in arms:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, _spin + TAU * i / arms)
		Projectile.shoot(PETAL, self, global_position + Vector3.UP * 0.9 + direction * 1.4, direction, _scale_damage(petal_damage), petal_speed, 24.0)


func _sweep(target: Node3D) -> void:
	slam.attack(self, chasing.direction_to(target))
	Shockwave.spawn(self, slam.attack_range, WARNING_COLOR, 0.12, slam.windup, false)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(slam.windup)
	tween.tween_callback(Shockwave.spawn.bind(self, slam.attack_range, RootSpike.COLOR))


# --- Opening and closing ---

func _finish_attack() -> void:
	_attacks_left -= 1
	_state = State.WAITING
	if _attacks_left <= 0:
		_close(closed_time)


func _close(time: float) -> void:
	_state = State.CLOSED
	_time_left = time
	health.invulnerable = true


## Safe for a moment while her helpers arrive.
func _on_phase_started() -> void:
	_close.call_deferred(closed_time * 0.6)


func _pose_petals() -> void:
	var angle := deg_to_rad(lerpf(CLOSED_ANGLE, OPEN_ANGLE, smoothstep(0.0, 1.0, _openness)))
	for i in PETAL_COUNT:
		var petal: Node3D = flower.get_node("Petal%d" % i)
		petal.rotation = Vector3(angle, TAU * i / PETAL_COUNT, 0.0)


func _play_attack() -> void:
	pass
