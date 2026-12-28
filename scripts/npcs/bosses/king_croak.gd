class_name KingCroak
extends Boss
## A giant frog. Leaps at its target and lands with a crash, several times in a row when it is
## angry. Its tongue catches whoever stands in its line and pulls them in for a bite,
## and it spits blobs that leave puddles of slime behind.

enum State { SITTING, CROUCHING, LEAPING, LICKING, BITING }

const TONGUE_COLOR := Color(1.0, 0.45, 0.6)
const SLIME_COLOR := Color(0.55, 0.85, 0.2)
## How far to both sides of the tongue someone is caught.
const TONGUE_WIDTH := 1.05

@export var leap_height := 6.0
@export var maximum_leap := 20.0
@export var crouch_time := 0.6
@export var tongue_length := 15.0
@export var tongue_warning := 0.6
@export var tongue_damage := 12
@export var slime_radius := 2.2
@export var slime_damage := 13
@export var slime_time := 6.0

var _state := State.SITTING
var _time_left := 1.5
var _air_time := 0.0
var _leaps_left := 0
var _direction := Vector3.FORWARD
var _breath := 0.0

@onready var slam: AttackComponent = $SlamAttackComponent
@onready var volley: ProjectileAttackComponent = $VolleyAttackComponent
@onready var mouth: Node3D = $Model/Rig/Body/Mouth
@onready var throat: Node3D = $Model/Rig/Body/Throat


func _behave(delta: float) -> void:
	chasing.get_direction()
	var target := chasing.target
	_time_left -= delta
	_breath += delta
	throat.scale = Vector3.ONE * (1.0 + 0.14 * maxf(sin(_breath * 4.0), 0.0) + (0.35 if _state == State.LICKING else 0.0))
	if target == null:
		movement.move(Vector3.ZERO, false, delta)
		return
	match _state:
		State.SITTING:
			movement.move(Vector3.ZERO, false, delta)
			movement.turn_towards(chasing.direction_to(target), delta)
			_wait_for_special(target, delta)
		State.CROUCHING:
			movement.move(Vector3.ZERO, false, delta)
			movement.turn_towards(chasing.direction_to(target), delta)
			if _time_left <= 0.0:
				_leap(target)
		State.LEAPING:
			_air_time += delta
			movement.move(Vector3.ZERO, false, delta)
			if _air_time > 0.2 and is_on_floor():
				_land(target)
		State.LICKING:
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0:
				_lash_out()
		State.BITING:
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0:
				_go(State.SITTING, 0.0)


func _start_special(target: Node3D) -> void:
	var distance := chasing.distance_to(target)
	var roll := randf()
	if roll < 0.35 and distance < tongue_length - 1.0:
		_aim_tongue(target)
	elif roll < 0.62:
		_spit(target)
	else:
		_leaps_left = [1, 2, 4][phase]
		_crouch(crouch_time)


# --- Leaping ---

func _crouch(time: float) -> void:
	_leaps_left -= 1
	_go(State.CROUCHING, time)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(model, "scale", _normal_scale * Vector3(1.2, 0.62, 1.15), time * 0.9)
	tween.tween_property(model, "scale", _normal_scale * Vector3(0.85, 1.25, 0.9), 0.1)
	tween.tween_property(model, "scale", _normal_scale, 0.3)


## Aims at where the target will be. The ring shows where it comes down.
func _leap(target: Node3D) -> void:
	var spot := target.global_position
	if target is CharacterBody3D:
		spot += Vector3(target.velocity.x, 0.0, target.velocity.z) * 0.45
	var way := (spot - global_position).limit_length(maximum_leap)
	_air_time = 0.0
	_go(State.LEAPING, 0.0)
	LeapComponent.launch(self, global_position + way, leap_height)
	Shockwave.spawn_at(self, global_position, 3.0, SLIME_COLOR)
	_warn_of_landing(global_position + way)


func _warn_of_landing(spot: Vector3) -> void:
	var marker := Node3D.new()
	get_parent().add_child(marker)
	var ground: Variant = WorldQuery.find_ground(marker, spot + Vector3.UP * 2.0)
	marker.global_position = ground if ground != null else spot
	Shockwave.spawn(marker, slam.attack_range, WARNING_COLOR, 0.12, 0.85, false)
	marker.create_tween().tween_callback(marker.queue_free).set_delay(1.2)


func _land(target: Node3D) -> void:
	movement.stop()
	slam.attack(self, Vector3.FORWARD)
	Shockwave.spawn(self, slam.attack_range, SLIME_COLOR)
	if is_furious:
		volley.fire_ring(self, 14, 0.0)
	if _leaps_left > 0:
		_crouch(crouch_time * 0.55)
	elif chasing.distance_to(target) < attack.attack_range + 0.5:
		_bite(target)
	else:
		_go(State.SITTING, 0.0)


# --- The tongue ---

func _aim_tongue(target: Node3D) -> void:
	_direction = chasing.direction_to(target)
	movement.face(_direction)
	Rope.flash(self, mouth.global_position, _get_tongue_end(), WARNING_COLOR, tongue_warning)
	_go(State.LICKING, tongue_warning * (1.0 - 0.15 * phase))


func _get_tongue_end() -> Vector3:
	return Vector3(global_position.x, global_position.y + 0.8, global_position.z) + _direction * tongue_length


## The first one in the way is caught and lands right in front of its mouth.
func _lash_out() -> void:
	var reach := tongue_length
	var caught: Node3D = null
	for someone: Node3D in get_tree().get_nodes_in_group(attack.target_group):
		if someone is not CollisionObject3D or someone.collision_layer == 0:
			continue
		var offset := someone.global_position - global_position
		var along := Vector3(offset.x, 0.0, offset.z).dot(_direction)
		var aside := (Vector3(offset.x, 0.0, offset.z) - _direction * along).length()
		if along > 0.0 and along < reach and aside < TONGUE_WIDTH and absf(offset.y) < 2.2:
			reach = along
			caught = someone
	_show_tongue(global_position + Vector3.UP * 0.8 + _direction * reach)
	if caught and AttackComponent.hurt(self, caught, _scale_damage(tongue_damage), 0.0, global_position):
		if caught is CharacterBody3D and Component.find(caught, MovementComponent):
			LeapComponent.launch(caught, global_position + _direction * 2.7, 0.8)
		_bite(caught)
		return
	_go(State.BITING, 0.5)


func _show_tongue(end: Vector3) -> void:
	var tip := Node3D.new()
	get_parent().add_child(tip)
	tip.global_position = mouth.global_position
	tip.add_child(Rope.create(mouth, TONGUE_COLOR, 0.17))
	var ball := MeshInstance3D.new()
	ball.mesh = ShapeBuilder.ball(12, 6)
	ball.material_override = Materials.plain(TONGUE_COLOR)
	ball.scale = Vector3.ONE * 0.38
	tip.add_child(ball)
	var tween := tip.create_tween()
	tween.tween_property(tip, "global_position", end, 0.09)
	tween.tween_property(tip, "global_position", mouth.global_position, 0.28).set_ease(Tween.EASE_IN)
	tween.tween_callback(tip.queue_free)


## There is just enough time to dodge.
func _bite(target: Node3D) -> void:
	attack.attack(self, chasing.direction_to(target))
	Shockwave.spawn(self, attack.attack_range, WARNING_COLOR, 0.1, attack.windup, false)
	_go(State.BITING, attack.windup + 0.35)


# --- Slime ---

## One blob falls where the target is going. Every one leaves a puddle.
func _spit(target: Node3D) -> void:
	volley.attack_started.emit()
	var spot := target.global_position
	if target is CharacterBody3D:
		spot += Vector3(target.velocity.x, 0.0, target.velocity.z) * 0.7
	for i in 3 + 2 * phase:
		var offset := Vector3.ZERO if i == 0 else Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-6.0, 6.0))
		var delay := 0.95 + 0.1 * i
		FallingBlob.drop(self, spot + offset, slime_radius, _scale_damage(slime_damage), delay, SLIME_COLOR, attack.target_group)
		create_tween().tween_callback(GroundZone.spawn_hostile.bind(self, spot + offset, slime_radius * 0.9, slime_time, SLIME_COLOR, _scale_damage(3))).set_delay(delay)
	_go(State.BITING, 0.7)


func _go(state: State, time: float) -> void:
	_state = state
	_time_left = time


func _play_attack() -> void:
	pass
