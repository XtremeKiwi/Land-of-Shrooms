class_name LadyLumina
extends Boss
## The mushroom that lights the deepest cave. She disappears and comes out somewhere else, and
## the place she left bursts. Her spores fly in spirals. When she gathers all the light,
## only the bright circles are safe: be inside of one when it goes off.

enum State { FLOATING, HIDDEN, DANCING, GATHERING }

const SPORE := preload("res://scenes/projectiles/light_spore.tscn")
const LIGHT := Color(1.0, 0.85, 0.45)
const SAFE := Color(0.4, 1.0, 0.6)

@export var hidden_time := 0.75
@export var burst_radius := 4.6
@export var burst_time := 1.0
@export var burst_damage := 20
@export var spore_damage := 12
@export var spore_speed := 9.0
@export var dance_time := 2.8
@export var gather_time := 2.7
@export var flash_damage := 28
@export var flash_reach := 40.0
@export var safe_radius := 2.6

var _state := State.FLOATING
var _time_left := 0.0
var _jumps_left := 0
var _spin := 0.0
var _spin_way := 1.0
var _next_spore := 0.0
var _layer := 0
var _safe_spots: Array[Vector3] = []

@onready var slam: AttackComponent = $SlamAttackComponent
@onready var _lantern: OmniLight3D = $Model/Lantern


func _behave(delta: float) -> void:
	var direction := chasing.get_direction()
	var target := chasing.target
	_time_left -= delta
	if target == null:
		movement.move(Vector3.ZERO, false, delta)
		return
	match _state:
		State.FLOATING:
			movement.turn_towards(chasing.direction_to(target), delta)
			if slam.is_winding_up:
				movement.move(Vector3.ZERO, false, delta)
				return
			movement.move(direction * 0.6, false, delta)
			if chasing.distance_to(target) < slam.attack_range - 1.0 and slam.attack(self, chasing.direction_to(target)):
				Shockwave.spawn(self, slam.attack_range, WARNING_COLOR, 0.12, slam.windup, false)
			else:
				_wait_for_special(target, delta)
		State.HIDDEN:
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0:
				_appear(target)
		State.DANCING:
			movement.move(Vector3.ZERO, false, delta)
			model.rotation.y += delta * 5.0 * _spin_way
			_shoot_spores(delta)
			if _time_left <= 0.0:
				_state = State.FLOATING
		State.GATHERING:
			movement.move(Vector3.ZERO, false, delta)
			_lantern.light_energy = lerpf(12.0, 1.4, clampf(_time_left / gather_time, 0.0, 1.0))
			if _time_left <= 0.0:
				_flash()


func _start_special(target: Node3D) -> void:
	var roll := randf()
	if roll < 0.4:
		_jumps_left = [1, 2, 4][phase]
		_vanish(target)
	elif roll < 0.72:
		_dance()
	else:
		_gather(target)


# --- Disappearing ---

func _vanish(target: Node3D) -> void:
	_jumps_left -= 1
	_state = State.HIDDEN
	_time_left = hidden_time * (1.0 - 0.12 * phase)
	_layer = collision_layer
	collision_layer = 0
	health.invulnerable = true
	model.hide()
	Sounds.play_at(Sounds.MYSTIC, self, 0.6)
	_burst_later(global_position)
	# On another side of the target, never too far from the middle of the room.
	var around := (Vector3.FORWARD * randf_range(6.5, 9.5)).rotated(Vector3.UP, randf() * TAU)
	var spot := (target.global_position + around).limit_length(15.0)
	var ground: Variant = WorldQuery.find_ground(self, spot + Vector3.UP * 3.0)
	global_position = (ground if ground != null else spot) + Vector3.UP * 0.1
	velocity = Vector3.ZERO
	reset_physics_interpolation()
	Shockwave.spawn(self, 2.5, LIGHT, 0.12, _time_left, false)


func _burst_later(spot: Vector3) -> void:
	Shockwave.warn(self, spot, burst_radius, burst_time)
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_callback(func() -> void:
		Shockwave.spawn_at(self, spot, burst_radius, LIGHT)
		Sounds.play_explosion(self, burst_radius)
		AttackComponent.hurt_area(self, self, spot + Vector3.UP * 0.5, burst_radius, _scale_damage(burst_damage), 9.0, attack.target_group)
	).set_delay(burst_time)


func _appear(target: Node3D) -> void:
	collision_layer = _layer
	health.invulnerable = false
	model.show()
	movement.face(chasing.direction_to(target))
	Shockwave.spawn(self, 3.0, LIGHT)
	_shoot_ring(8 + 4 * phase)
	if _jumps_left > 0:
		_vanish.call_deferred(target)
	else:
		_state = State.FLOATING


# --- Spores ---

func _dance() -> void:
	_state = State.DANCING
	_time_left = dance_time + 0.4 * phase
	_spin = randf() * TAU
	_spin_way = 1.0 if randf() < 0.5 else -1.0


func _shoot_spores(delta: float) -> void:
	_spin += delta * (1.2 + 0.2 * phase) * _spin_way
	_next_spore -= delta
	if _next_spore > 0.0:
		return
	_next_spore = 0.19
	var arms: int = [4, 5, 6][phase]
	for i in arms:
		_shoot(_spin + TAU * i / arms)
		# When she is angry a second spiral turns the other way.
		if is_enraged and i % 2 == 0:
			_shoot(-_spin * 0.8 + TAU * i / arms)


func _shoot_ring(count: int) -> void:
	for i in count:
		_shoot(TAU * i / count)


func _shoot(angle: float) -> void:
	var direction := Vector3.FORWARD.rotated(Vector3.UP, angle)
	Projectile.shoot(SPORE, self, global_position + Vector3.UP * 0.9 + direction * 1.3, direction, _scale_damage(spore_damage), spore_speed, 24.0)


# --- The flash ---

## Fewer and fewer circles are safe.
func _gather(target: Node3D) -> void:
	_state = State.GATHERING
	_time_left = gather_time
	_safe_spots.clear()
	var count: int = [4, 3, 2][phase]
	var turn := randf() * TAU
	for i in count:
		var spot := target.global_position + (Vector3.FORWARD * randf_range(4.5, 7.5)).rotated(Vector3.UP, turn + TAU * i / count)
		var ground: Variant = WorldQuery.find_ground(self, spot.limit_length(17.0) + Vector3.UP * 3.0)
		_safe_spots.append(ground if ground != null else spot)
		GroundZone.spawn_hostile(self, _safe_spots[i], safe_radius, gather_time, SAFE, 0)
	Toast.announce(self, "Lady Lumina gathers the light", "Quick, into a green circle!")
	Sounds.play_at(Sounds.FUSE, self, 0.6)
	Shockwave.spawn(self, 14.0, LIGHT, 0.12, gather_time, false)


func _flash() -> void:
	_state = State.FLOATING
	_lantern.light_energy = 1.4
	Shockwave.spawn(self, flash_reach * 0.6, LIGHT, 0.4, 0.5)
	Sounds.play_explosion(self, 6.0)
	for someone: Node3D in get_tree().get_nodes_in_group(attack.target_group):
		var is_safe := _safe_spots.any(func(spot: Vector3) -> bool:
			return Vector2(someone.global_position.x - spot.x, someone.global_position.z - spot.z).length() < safe_radius + 0.3)
		if not is_safe and someone.global_position.distance_to(global_position) < flash_reach:
			AttackComponent.hurt(self, someone, _scale_damage(flash_damage), 6.0, global_position)


func _play_attack() -> void:
	pass
