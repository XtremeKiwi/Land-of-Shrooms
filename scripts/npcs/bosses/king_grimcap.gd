class_name KingGrimcap
extends Boss
## The last boss: an evil old king with a crown of bones. He never does the same thing twice in a row:
## he leaps and sends out rings, blows spores in spirals, makes lava follow his target, calls up
## rows of roots, and lets the light of his crown turn around him. When he is furious he does two
## things at once, and lava starts to flood the room. Between two attacks he walks, and that is
## the best time to hurt him.

enum State { WALKING, LEAPING, BLOWING, CASTING, STAGGERED }
enum Special { LEAP, SPIRAL, LAVA, ROOTS, RAYS, CROWN }

const SPORE := preload("res://scenes/projectiles/deep/dark_spore.tscn")
const FIRE := Color(1.0, 0.48, 0.15)
const ROYAL := Color(0.95, 0.25, 0.3)

@export_group("Leap")
@export var ring_reach := 20.0
@export var ring_speed := 10.5
@export var ring_damage := 16
@export_group("Spirals")
@export var spore_damage := 11
@export var spore_speed := 8.0
@export var spiral_time := 2.8
@export var spiral_step := 0.13
@export_group("Lava")
@export var geyser_damage := 17
@export var geyser_radius := 1.9
## How often the ground breaks open below the target.
@export var geyser_step := 0.36
@export_group("Roots")
@export var root_damage := 17
@export_group("Rays")
@export var ray_damage := 18
@export var ray_time := 3.6
@export var ray_speed := 1.15
@export var ray_length := 24.0
@export_group("Flood")
@export var flood_interval := 6.5
@export var flood_radius := 3.0
@export var flood_time := 11.0
@export_group("")
## He cannot be hurt for this long when a new phase starts.
@export var roar_time := 1.6

var _state := State.WALKING
var _time_left := 0.0
var _last := -1
var _leaps_left := 0
var _angle := 0.0
var _next_shot := 0.0
var _geysers_left := 0
var _next_geyser := 0.0
var _next_flood := 2.0

@onready var slam: AttackComponent = $SlamAttackComponent
@onready var _crown: Node3D = $Model/Rig/Body/CapJoint/Crown


func _physics_process(delta: float) -> void:
	super(delta)
	if health.is_dead():
		return
	_crown.rotate_y(delta * (0.4 + phase * 0.8 + (3.0 if _state == State.CASTING else 0.0)))
	if chasing.target:
		_chase_with_lava(chasing.target, delta)
		if is_furious:
			_flood(chasing.target, delta)


func _behave(delta: float) -> void:
	# He keeps going during a leap, which counts as a dash.
	if _state != State.WALKING:
		chasing.get_direction()
		_continue(chasing.target, delta)
	else:
		super(delta)


func _fight(target: Node3D, delta: float) -> void:
	_wait_for_special(target, delta)
	if _state == State.WALKING:
		super(target, delta)


func _continue(target: Node3D, delta: float) -> void:
	_time_left -= delta
	movement.move(Vector3.ZERO, false, delta)
	if target and _state != State.STAGGERED:
		movement.turn_towards(chasing.direction_to(target), delta)
	match _state:
		State.LEAPING:
			if _time_left <= 0.0 and is_on_floor():
				_land(target)
			return
		State.BLOWING:
			_blow(delta)
	if _time_left <= 0.0:
		_state = State.WALKING


func _start_special(target: Node3D) -> void:
	_do(_pick(), target)
	if is_furious and _state != State.LEAPING:
		# The second one is always something that he does not have to stand still for.
		_do([Special.LAVA, Special.ROOTS, Special.CROWN][randi_range(0, 2)], target)


## Never the same twice in a row. The crown only burns after he got angry.
func _pick() -> Special:
	var choice := randi_range(0, Special.size() - (1 if is_enraged else 2))
	if choice == _last:
		choice = (choice + 1) % (Special.size() - (0 if is_enraged else 1))
	_last = choice
	return choice as Special


func _do(special: Special, target: Node3D) -> void:
	match special:
		Special.LEAP:
			_leaps_left = [1, 2, 3][phase]
			_leap(target)
		Special.SPIRAL:
			_go(State.BLOWING, spiral_time + 0.5)
			_next_shot = 0.5
			_angle = randf() * TAU
			Shockwave.announce(self, 4.0, 0.5)
			Sounds.play_at(Sounds.ROAR, self, 0.8)
		Special.LAVA:
			_geysers_left = [6, 9, 12][phase]
			_next_geyser = 0.2
			Sounds.play_at(Sounds.BUBBLE, self, 0.4, 4.0)
			if _state == State.WALKING:
				_go(State.CASTING, 0.9)
		Special.ROOTS:
			_call_roots(target)
			if _state == State.WALKING:
				_go(State.CASTING, 1.0)
		Special.RAYS:
			_shine()
			_go(State.CASTING, ray_time + 0.9)
		Special.CROWN:
			_burn_crown()
			if _state == State.WALKING:
				_go(State.CASTING, 1.1)


# --- Leap: a ring shows where he lands, then more rings run outwards. Jump over them. ---

func _leap(target: Node3D) -> void:
	_leaps_left -= 1
	_go(State.LEAPING, 0.4)
	var spot := WorldQuery.predict_spot(target, 0.35)
	var way := spot - global_position
	spot = global_position + Vector3(way.x, 0.0, way.z).limit_length(19.0)
	spot = WorldQuery.to_ground(self, spot, 4.0)
	LeapComponent.launch(self, spot, 4.2)
	Shockwave.warn(self, spot, slam.attack_range, 1.0)
	Sounds.play_at(Sounds.LAUNCH, self, 0.5, 3.0)


func _land(target: Node3D) -> void:
	movement.stop()
	slam.attack(self, Vector3.FORWARD)
	Shockwave.spawn(self, slam.attack_range, FIRE)
	Sounds.play_explosion(self, 6.0)
	FollowCamera.shake_near(self, global_position, 0.6, 40.0)
	for i in phase + 1:
		var tween := create_tween()
		tween.tween_interval(0.62 * i)
		tween.tween_callback(_send_ring)
	if _leaps_left > 0 and target:
		# A short breath, then the next one.
		_go(State.LEAPING, 99.0)
		var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.tween_interval(0.55)
		tween.tween_callback(func() -> void:
			# A new phase can start in between.
			if _state != State.LEAPING or health.is_dead():
				return
			if chasing.target:
				_leap(chasing.target)
			else:
				_go(State.WALKING, 0.0))
	else:
		_go(State.STAGGERED, [1.5, 1.2, 0.9][phase])


func _send_ring() -> void:
	RingWave.send(self, global_position, ring_reach, ring_speed + phase, _scale_damage(ring_damage), FIRE, attack.target_group)


# --- Spiral: arms of spores that turn. In every phase there is one more. ---

func _blow(delta: float) -> void:
	_next_shot -= delta
	if _next_shot > 0.0 or _time_left < 0.25:
		return
	_next_shot += spiral_step
	var arms: int = [3, 4, 5][phase]
	_angle += 0.21
	for i in arms:
		_shoot_spore(_angle + TAU * i / arms, spore_speed + phase * 0.6)
	if is_furious and Engine.get_physics_frames() % 2 == 0:
		# Some go the other way around.
		for i in 2:
			_shoot_spore(-_angle * 1.4 + PI * i, spore_speed * 0.8)
	Sounds.play_at(Sounds.SHOOT, self, 1.2, -9.0)


func _shoot_spore(angle: float, speed: float) -> void:
	var direction := Vector3.FORWARD.rotated(Vector3.UP, angle)
	# Low enough to hit someone small, and high enough to pass over uneven ground.
	Projectile.shoot(SPORE, self, global_position + Vector3.UP * 0.85 + direction * 1.4, direction, _scale_damage(spore_damage), speed, 30.0)


# --- Lava that follows the target. Keep moving, but not in a circle. ---

func _chase_with_lava(target: Node3D, delta: float) -> void:
	if _geysers_left <= 0:
		return
	_next_geyser -= delta
	if _next_geyser > 0.0:
		return
	_next_geyser += geyser_step
	_geysers_left -= 1
	# Every third one is where the target is going.
	var spot := WorldQuery.predict_spot(target, 0.8 if _geysers_left % 3 == 0 else 0.0)
	Geyser.erupt(self, spot, geyser_radius, _scale_damage(geyser_damage), 0.72, attack.target_group)


## From time to time the lava stays: a new pool, right where the target is.
func _flood(target: Node3D, delta: float) -> void:
	_next_flood -= delta
	if _next_flood <= 0.0:
		_next_flood = flood_interval
		LavaFlood.rise(self, target.global_position, flood_radius, 1.3, flood_time)


# --- Roots in rows, like the spokes of a wheel. Stand between two rows. ---

func _call_roots(target: Node3D) -> void:
	var rows: int = [5, 7, 9][phase]
	var start := chasing.direction_to(target)
	Sounds.play_at(Sounds.LAND, self, 0.4, 4.0)
	for row in rows:
		var way := start.rotated(Vector3.UP, TAU * row / rows)
		for i in 9:
			RootSpike.erupt(self, global_position + way * (3.4 + i * 2.1), 1.15, _scale_damage(root_damage), 0.6 + 0.09 * i, attack.target_group)
	if is_enraged:
		# And then where it was safe a moment ago.
		var tween := create_tween()
		tween.tween_interval(0.95)
		tween.tween_callback(func() -> void:
			for row in rows:
				var way := start.rotated(Vector3.UP, TAU * (row + 0.5) / rows)
				for i in 9:
					RootSpike.erupt(self, global_position + way * (3.4 + i * 2.1), 1.15, _scale_damage(root_damage),
							0.55 + 0.09 * i, attack.target_group))


# --- Rays from the crown. Jump over them. ---

func _shine() -> void:
	var rays: int = [2, 3, 4][phase]
	var way := 1.0 if randf() < 0.5 else -1.0
	var start := model.rotation.y + PI / rays
	Sounds.play_at(Sounds.SPARKLE, self, 0.5, 3.0)
	for i in rays:
		Beam.start_sweep(self, start + TAU * i / rays, ray_speed * way * (1.0 + 0.1 * phase), ray_time, ray_length,
				_scale_damage(ray_damage), ROYAL, attack.target_group)


# --- Burning crown: closed rings of spores with gaps, one after the other. ---

func _burn_crown() -> void:
	Shockwave.announce(self, 3.0, 0.6, 0.5)
	var waves := 1 + phase
	for wave in waves:
		var tween := create_tween()
		tween.tween_interval(0.6 + 0.7 * wave)
		tween.tween_callback(_shoot_ring.bind(randf() * TAU))


func _shoot_ring(start: float) -> void:
	var count := 30
	Sounds.play_at(Sounds.SHOOT, self, 0.7)
	for i in count:
		# Three gaps, each four spores wide.
		if i % 10 >= 6:
			continue
		_shoot_spore(start + TAU * i / count, spore_speed * 0.95)


## A new phase starts with a roar that throws everyone back.
func _on_phase_started() -> void:
	health.invulnerable = true
	_leaps_left = 0
	_go(State.STAGGERED, roar_time)
	velocity = Vector3.ZERO
	FollowCamera.shake_near(self, global_position, 0.8, 45.0)
	_send_ring()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(model, "scale", _normal_scale * 1.18, roar_time * 0.4).set_trans(Tween.TRANS_BACK)
	tween.tween_property(model, "scale", _normal_scale, roar_time * 0.6)
	tween.tween_callback(func() -> void: health.invulnerable = false)


func _go(state: State, time: float) -> void:
	_state = state
	_time_left = time


func _wants_to_leap(target: Node3D) -> bool:
	return _state == State.WALKING and super(target)
