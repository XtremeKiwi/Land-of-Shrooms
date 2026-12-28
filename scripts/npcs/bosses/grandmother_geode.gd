class_name GrandmotherGeode
extends Boss
## A giant tortoise with a mountain of crystals on her back. She stomps, and rings of shaking earth
## run through the cave: jump over them. Crystals shoot up in long rows, and when she has had
## enough she pulls in her head and slides from wall to wall. After that she is dizzy.

enum State { WALKING, STOMPING, SLIDING, DIZZY }

const STONE := Color(0.75, 0.7, 0.9)
## In her shell she takes this much less: 3 means a quarter of the damage.
const SHELL_ARMOR := 3.0

@export var stomp_time := 0.75
@export var next_stomp_time := 0.65
@export var wave_speed := 10.5
@export var wave_reach := 24.0
@export var wave_damage := 18
@export var slide_speed := 15.0
@export var slide_time := 3.6
@export var dizzy_time := 3.2
## She slides after this many other attacks.
@export var attacks_until_slide := 3

var _state := State.WALKING
var _time_left := 0.0
var _stomps_left := 0
var _attacks_left := 3
var _direction := Vector3.FORWARD

@onready var stats: StatsComponent = $StatsComponent
@onready var slide: TouchAttackComponent = $SlideAttackComponent
@onready var _soft: Node3D = $Model/Rig/Body/Soft
@onready var _shell: Node3D = $Model/Rig/Body/Shell


func _behave(delta: float) -> void:
	chasing.get_direction()
	var target := chasing.target
	if target == null:
		movement.move(Vector3.ZERO, false, delta)
		return
	_time_left -= delta
	match _state:
		State.WALKING:
			if attack.is_winding_up:
				movement.move(Vector3.ZERO, false, delta)
				return
			_wait_for_special(target, delta)
			if _state != State.WALKING:
				return
			var to_target := chasing.direction_to(target)
			if chasing.distance_to(target) < attack.attack_range - 0.6 and attack.attack(self, to_target):
				Shockwave.spawn(self, attack.attack_range, WARNING_COLOR, 0.12, attack.windup, false)
			movement.move(chasing.get_direction(), is_furious, delta)
		State.STOMPING:
			movement.move(Vector3.ZERO, false, delta)
			movement.turn_towards(chasing.direction_to(target), delta)
			if _time_left <= 0.0:
				_stomp()
		State.SLIDING:
			_slide(delta)
		State.DIZZY:
			movement.move(Vector3.ZERO, false, delta)
			model.rotation.y += sin(_time_left * 7.0) * delta * 1.6
			if _time_left <= 0.0:
				_state = State.WALKING


func _start_special(target: Node3D) -> void:
	_attacks_left -= 1
	if _attacks_left < 0:
		_attacks_left = attacks_until_slide
		_hide()
	elif randf() < 0.5:
		_stomps_left = [1, 2, 4][phase]
		_rear_up(stomp_time)
	else:
		_raise_crystals(target)


# --- Stomping ---

func _rear_up(time: float) -> void:
	_state = State.STOMPING
	_time_left = time
	_stomps_left -= 1
	Shockwave.spawn(self, 3.2, WARNING_COLOR, 0.12, time, false)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(model, "rotation:x", 0.32, time * 0.8).set_ease(Tween.EASE_OUT)
	tween.tween_property(model, "rotation:x", 0.0, time * 0.2)


func _stomp() -> void:
	RingWave.send(self, global_position, wave_reach, wave_speed + phase, _scale_damage(wave_damage), STONE, attack.target_group)
	Shockwave.spawn(self, 4.0, STONE)
	if _stomps_left > 0:
		_rear_up(next_stomp_time)
	else:
		_state = State.WALKING


# --- Crystals ---

## Rows in all directions. One of them always runs towards the target.
func _raise_crystals(target: Node3D) -> void:
	var spot := target.global_position
	if target is CharacterBody3D:
		spot += Vector3(target.velocity.x, 0.0, target.velocity.z) * 0.5
	var way := Vector3(spot.x - global_position.x, 0.0, spot.z - global_position.z).normalized()
	var rows: int = [5, 7, 9][phase]
	for row in rows:
		var direction := way.rotated(Vector3.UP, TAU * row / rows)
		for i in 8:
			RootSpike.erupt(self, global_position + direction * (3.6 + i * 2.1), 1.3, attack.damage, 0.6 + i * 0.09, attack.target_group, RootSpike.Look.CRYSTAL)
	Sounds.play_at(Sounds.SPARKLE, self, 0.6)


# --- Sliding ---

func _hide() -> void:
	_state = State.SLIDING
	# In the first moment she only turns.
	_time_left = slide_time + 0.8 + 0.6 * phase
	_direction = Vector3.ZERO
	stats.add(StatsComponent.Stat.ARMOR, SHELL_ARMOR)
	create_tween().tween_property(_soft, "scale", Vector3.ONE * 0.05, 0.3)
	Shockwave.spawn(self, 4.0, WARNING_COLOR, 0.12, 0.8, false)


func _slide(delta: float) -> void:
	_shell.rotate_y(delta * 12.0)
	if _time_left > slide_time + 0.6 * phase:
		movement.move(Vector3.ZERO, false, delta)
		return
	if _direction == Vector3.ZERO:
		_direction = chasing.direction_to(chasing.target)
		slide.touch(self, _direction, _time_left)
	movement.dash(_direction, slide_speed + 2.0 * phase, 0.1)
	movement.move(Vector3.ZERO, false, delta)
	if is_on_wall():
		var normal := get_wall_normal()
		normal.y = 0.0
		if normal.dot(_direction) < 0.0:
			_direction = _direction.bounce(normal.normalized())
			# Not only back and forth: a bit towards the target every time.
			_direction = _direction.slerp(chasing.direction_to(chasing.target), 0.35).normalized()
			slide.touch(self, _direction, maxf(_time_left, 0.05))
			FollowCamera.shake_near(self, global_position, 0.35, 20.0)
			Sounds.play_at(Sounds.POT, self, 0.5)
	if _time_left <= 0.0:
		_come_out()


func _come_out() -> void:
	_state = State.DIZZY
	_time_left = dizzy_time * (1.0 - 0.15 * phase)
	slide.cancel()
	movement.stop()
	stats.add(StatsComponent.Stat.ARMOR, -SHELL_ARMOR)
	var tween := create_tween().set_parallel()
	tween.tween_property(_soft, "scale", Vector3.ONE, 0.3)
	_shell.rotation.y = wrapf(_shell.rotation.y, -PI, PI)
	tween.tween_property(_shell, "rotation:y", 0.0, 0.4)


func _play_attack() -> void:
	pass
