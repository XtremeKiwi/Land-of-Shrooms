class_name OldKingOlm
extends Boss
## The blind king of the lake below the cave. He swims under the ground and comes up with a wave.
## Then he opens his mouth, and rays of light turn around him: jump over them. He can only
## be hurt while he is above the ground.

enum State { SWIMMING, WARNING, STANDING }

const PEARL := preload("res://scenes/projectiles/pearl.tscn")
const WATER := Color(0.4, 0.8, 1.0)
const RAY := Color(0.55, 1.0, 0.95)

@export var swim_time := Vector2(1.1, 2.0)
@export var warning_time := 0.8
@export var standing_time := 5.6
@export var wave_reach := 17.0
@export var wave_speed := 9.5
@export var wave_damage := 16
@export var ray_damage := 18
@export var ray_length := 19.0
@export var ray_time := 3.4
## Radians per second.
@export var ray_speed := 1.15
@export var pearl_damage := 13

var _state := State.STANDING
var _time_left := 1.4
var _next_attack := 1.2
var _last_attack := -1

@onready var burrowing: BurrowComponent = $BurrowComponent
@onready var slam: AttackComponent = $SlamAttackComponent
@onready var volley: ProjectileAttackComponent = $VolleyAttackComponent


func _behave(delta: float) -> void:
	var direction := chasing.get_direction()
	var target := chasing.target
	_time_left -= delta
	if target == null:
		movement.move(Vector3.ZERO, false, delta)
		return
	match _state:
		State.SWIMMING:
			# Not right below the target, but close.
			var is_near := chasing.distance_to(target) < 5.0
			movement.move(Vector3.ZERO if is_near else direction, true, delta)
			if burrowing.is_underground and _time_left <= 0.0:
				_state = State.WARNING
				_time_left = warning_time
				Shockwave.spawn(self, slam.attack_range, WARNING_COLOR, 0.12, warning_time, false)
		State.WARNING:
			movement.move(Vector3.ZERO, false, delta)
			movement.face(chasing.direction_to(target))
			if _time_left <= 0.0:
				_come_up()
		State.STANDING:
			movement.move(Vector3.ZERO, false, delta)
			movement.turn_towards(chasing.direction_to(target), delta)
			_next_attack -= delta
			if _next_attack <= 0.0 and _time_left > 1.4:
				_attack_from_above(target)
			if _time_left <= 0.0:
				_dive()


func _come_up() -> void:
	_state = State.STANDING
	_time_left = standing_time
	_next_attack = 0.75
	burrowing.emerge(0.2)
	slam.attack(self, Vector3.FORWARD)
	Shockwave.spawn(self, slam.attack_range, WATER)
	_send_wave()
	if is_furious:
		create_tween().tween_callback(_send_wave).set_delay(0.65)


func _send_wave() -> void:
	RingWave.send(self, global_position, wave_reach, wave_speed + phase, _scale_damage(wave_damage), WATER, attack.target_group)


func _dive() -> void:
	_state = State.SWIMMING
	_time_left = randf_range(swim_time.x, swim_time.y) * (1.0 - 0.2 * phase) + 0.4
	burrowing.dig(0.4)
	Sounds.play_at(Sounds.BUBBLE, self, 0.5)


## Never the same twice in a row.
func _attack_from_above(target: Node3D) -> void:
	var choice := randi_range(0, 2)
	if choice == _last_attack:
		choice = (choice + 1) % 3
	_last_attack = choice
	match choice:
		0:
			_shine()
			_next_attack = ray_time + 1.2
			# Stays until the light goes out.
			_time_left = maxf(_time_left, ray_time + 1.6)
		1:
			volley.attack(self, target.global_position - global_position)
			_next_attack = [1.3, 1.0, 0.8][phase]
		2:
			_blow_pearls()
			_next_attack = [1.7, 1.4, 1.1][phase]


func _shine() -> void:
	var rays: int = [2, 3, 4][phase]
	var way := 1.0 if randf() < 0.5 else -1.0
	var angle := model.rotation.y + PI / rays
	for i in rays:
		Beam.start_sweep(self, angle + TAU * i / rays, ray_speed * way * (1.0 + 0.12 * phase), ray_time, ray_length, _scale_damage(ray_damage), RAY, attack.target_group)


## They follow slowly and burst when they touch something.
func _blow_pearls() -> void:
	var count: int = [4, 6, 9][phase]
	for i in count:
		var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / count + randf() * 0.3) + Vector3.UP * 0.35
		Projectile.shoot(PEARL, self, global_position + Vector3.UP * 2.0, direction, _scale_damage(pearl_damage), 6.0 + phase * 0.7, 34.0)
	Sounds.play_at(Sounds.BUBBLE, self, 0.8)


func _play_attack() -> void:
	pass
