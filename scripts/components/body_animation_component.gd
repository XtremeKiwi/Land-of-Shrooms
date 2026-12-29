class_name BodyAnimationComponent
extends Component
## Moves the body parts of any character: walking, attacking, being hurt and falling.
## It watches the other components of its owner, so nothing has to call it.
##
## The model needs a node called Rig with the joints below. Missing joints are skipped,
## so it works for two legs, four legs or none.
## Rig: Body, ArmLeft, ArmRight, LegLeft, LegRight, BackLegLeft, BackLegRight, BackLeg.
## Inside Body: CapJoint.

enum MeleeStyle {
	SWIPE, ## Both arms go up and claw down.
	PUNCH, ## Left and right in turn.
	SWING, ## One arm swings what it holds.
}

## Which part of a step each leg is in. Opposite legs move together.
const LEGS := {
	&"LegLeft": 0.0, &"LegRight": PI, &"BackLegLeft": PI, &"BackLegRight": 0.0, &"BackLeg": PI / 2.0,
}
const STRIKE_TIME := 0.07
const RECOVER_TIME := 0.28
const FLINCH_TIME := 0.32
## Being hit squeezes the whole body together and lets it bounce back: how much, how fast it
## bounces, and how quickly that dies down.
const SHOCK_SIZE := 0.34
const SHOCK_SPEED := 34.0
const SHOCK_CALM := 8.5
const SHOCK_TIME := 0.45
const SHOCK_HOP := 0.22

@export var model: Node3D
@export var melee_style := MeleeStyle.SWIPE
## Meters covered by one full step with both legs.
@export var stride := 2.0
## How far the legs swing, in degrees.
@export_range(0.0, 90.0) var leg_swing := 48.0
@export_range(0.0, 90.0) var arm_swing := 40.0
## How much it reacts to being hurt. Lower for big, heavy characters.
@export_range(0.0, 1.0) var flinch_strength := 1.0
## Whether a hit makes the whole body bounce. For enemies, so it is clear that they were hit.
@export var bounces_when_hit := false
## Characters that hold something keep that arm still.
@export var steady_right_arm := false

## The current attack pose. Animated by a tween, and added to the walk.
## Arms: rotation in radians, where x lifts them forward. Push moves them forward, in meters.
var arm_left := Vector3.ZERO
var arm_right := Vector3.ZERO
var leg_left := Vector3.ZERO
var leg_right := Vector3.ZERO
var push_left := 0.0
var push_right := 0.0
## Leaning back is positive x, turning left is positive y.
var lean := Vector3.ZERO
var shift := Vector3.ZERO
var stretch := Vector3.ONE

var _joints: Dictionary[StringName, Node3D] = {}
## Where each joint is at rest.
var _rest: Dictionary[StringName, Vector3] = {}
var _step := 0.0
var _walk := 0.0
var _air := 0.0
var _idle_time := randf() * TAU
var _flinch := 0.0
## Seconds since the last hit.
var _shock_time := SHOCK_TIME
var _rig: Node3D = null
var _rig_height := 0.0
var _cap_lag := Vector2.ZERO
var _punches_left := false
var _last_health := 0
var _tween: Tween = null

@onready var body: Node3D = get_parent()
@onready var _health: HealthComponent = Component.find(body, HealthComponent)


func _ready() -> void:
	_rig = model.get_node_or_null("Rig") if bounces_when_hit else null
	if _rig:
		_rig_height = _rig.position.y
	for joint: StringName in LEGS.keys() + [&"Body", &"ArmLeft", &"ArmRight", &"Body/CapJoint"]:
		var node: Node3D = model.get_node_or_null("Rig/" + joint)
		if node:
			_joints[joint] = node
			_rest[joint] = node.position
	for child in body.get_children():
		if child is AttackComponent:
			child.attack_started.connect(play_attack.bind(child))
		elif child is ItemHolderComponent:
			child.attacked.connect(play_attack)
	if _health:
		_last_health = _health.max_health
		_health.health_changed.connect(_on_health_changed)
		_health.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if _health and _health.is_dead():
		return
	_idle_time += delta
	_flinch = move_toward(_flinch, 0.0, delta / FLINCH_TIME)
	_update_shock(delta)
	_update_walk(delta)
	_pose_legs()
	_pose_body(delta)
	_pose_arms()


## Goes back to the normal pose from any other one.
func rest() -> void:
	leg_left = Vector3.ZERO
	leg_right = Vector3.ZERO
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_add_pose({}, 0.2, Tween.EASE_OUT)


## Winds up, strikes when the attack lands, and recovers.
func play_attack(attack: AttackComponent) -> void:
	if attack is TouchAttackComponent:
		# The dash is the attack, so the body dives forward right away.
		_play(0.08, { "lean": Vector3(-0.75, 0, 0), "arm_left": Vector3(-1.3, 0, 0), "arm_right": Vector3(-1.3, 0, 0) },
			{ "lean": Vector3(-0.6, 0, 0), "arm_left": Vector3(0.8, 0, 0), "arm_right": Vector3(0.8, 0, 0) }, attack.windup - 0.08)
	elif attack is ProjectileAttackComponent:
		_play_shot(attack.windup)
	elif melee_style == MeleeStyle.SWING:
		_play_swing(attack)
	elif attack.arc >= 360.0:
		_play(attack.windup,
			{ "lean": Vector3(0.32, 0, 0), "shift": Vector3(0, 0.16, 0.05), "arm_left": Vector3(2.9, 0, 0.25),
					"arm_right": Vector3(2.9, 0, -0.25) },
			{ "lean": Vector3(-0.5, 0, 0), "shift": Vector3(0, -0.1, -0.1), "arm_left": Vector3(0.35, 0, 0), "arm_right": Vector3(0.35, 0, 0) })
	elif melee_style == MeleeStyle.PUNCH:
		_play_punch(attack.windup)
	else:
		_play(attack.windup,
			{ "lean": Vector3(0.3, 0, 0), "shift": Vector3(0, 0.04, 0.12), "arm_left": Vector3(2.5, 0, 0.35),
					"arm_right": Vector3(2.5, 0, -0.35) },
			{ "lean": Vector3(-0.4, 0, 0), "shift": Vector3(0, 0, -0.3), "arm_left": Vector3(0.55, 0, -0.3),
					"arm_right": Vector3(0.55, 0, 0.3) })


## Creatures without hands breathe in and spit. Those with a weapon aim it and get pushed back.
func _play_shot(windup: float) -> void:
	if steady_right_arm:
		_play(windup, { "arm_left": Vector3(0.2, 0, 0), "arm_right": Vector3(0.12, 0, 0), "lean": Vector3(-0.08, 0, 0) },
			{ "arm_left": Vector3(0.45, 0, 0), "arm_right": Vector3(0.4, 0, 0), "lean": Vector3(0.16, 0, 0), "shift": Vector3(0, 0, 0.1) })
	else:
		_play(windup, { "lean": Vector3(0.45, 0, 0), "stretch": Vector3(1.22, 0.86, 1.15),
				"arm_left": Vector3(-0.8, 0, 0), "arm_right": Vector3(-0.8, 0, 0) },
			{ "lean": Vector3(-0.35, 0, 0), "stretch": Vector3(0.82, 1.12, 1.1), "shift": Vector3(0, 0, -0.12),
					"arm_left": Vector3(0.7, 0, 0), "arm_right": Vector3(0.7, 0, 0) })


func _play_swing(attack: AttackComponent) -> void:
	if attack.arc >= 360.0:
		_play(attack.windup, { "lean": Vector3(0.12, 0.5, 0), "arm_left": Vector3(0, 0, -0.5), "arm_right": Vector3(0.7, 0, 0) },
			{ "lean": Vector3(-0.2, -0.5, 0), "arm_left": Vector3(0, 0, -0.8), "arm_right": Vector3(0.2, 0, 0) })
	else:
		_play(attack.windup, { "lean": Vector3(0.12, -0.35, 0), "arm_right": Vector3(0.9, 0, 0), "arm_left": Vector3(0.5, 0, 0) },
			{ "lean": Vector3(-0.24, 0.4, 0), "shift": Vector3(0, 0, -0.12), "arm_right": Vector3(-0.35, 0, 0),
					"arm_left": Vector3(-0.8, 0, 0) })


func _play_punch(windup: float) -> void:
	_punches_left = not _punches_left
	var side := 1.0 if _punches_left else -1.0
	var hand := "left" if _punches_left else "right"
	_play(windup, { "lean": Vector3(0.1, 0.55 * side, 0), "push_" + hand: -0.22 },
		{ "lean": Vector3(-0.2, -0.6 * side, 0), "push_" + hand: 0.26, "shift": Vector3(0, 0, -0.26) })


## Moves to the first pose during the wind-up, to the second one when it lands, and back to rest.
func _play(windup: float, ready_pose: Dictionary, strike_pose: Dictionary, hold := 0.06) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_add_pose(ready_pose, maxf(windup, 0.02), Tween.EASE_OUT)
	_add_pose(strike_pose, STRIKE_TIME, Tween.EASE_IN)
	_tween.tween_interval(maxf(hold, 0.01))
	_add_pose({}, RECOVER_TIME, Tween.EASE_IN_OUT)


## Values that are not in the pose go back to rest.
func _add_pose(pose: Dictionary, duration: float, easing: Tween.EaseType) -> void:
	_tween.tween_interval(0.0)
	var values := { "arm_left": Vector3.ZERO, "arm_right": Vector3.ZERO, "push_left": 0.0, "push_right": 0.0,
		"lean": Vector3.ZERO, "shift": Vector3.ZERO, "stretch": Vector3.ONE }
	values.merge(pose, true)
	for value: String in values:
		_tween.parallel().tween_property(self, value, values[value], duration).set_trans(Tween.TRANS_QUAD).set_ease(easing)


## Flat and wide at once, then tall and thin with a little hop, and so on, less every time.
func _update_shock(delta: float) -> void:
	if _rig == null or _shock_time >= SHOCK_TIME:
		return
	_shock_time = minf(_shock_time + delta, SHOCK_TIME)
	var fade := exp(-_shock_time * SHOCK_CALM) * (1.0 - _shock_time / SHOCK_TIME) * flinch_strength
	var bounce := cos(_shock_time * SHOCK_SPEED) * fade
	_rig.scale = Vector3(1.0 + bounce * SHOCK_SIZE * 0.7, 1.0 - bounce * SHOCK_SIZE, 1.0 + bounce * SHOCK_SIZE * 0.7)
	_rig.position.y = _rig_height + sin(_shock_time / SHOCK_TIME * PI) * SHOCK_HOP * fade


func _update_walk(delta: float) -> void:
	var speed := 0.0
	var in_air := false
	if body is CharacterBody3D:
		speed = Vector2(body.velocity.x, body.velocity.z).length()
		in_air = not body.is_on_floor()
	_step = fmod(_step + speed * delta * TAU / stride, TAU)
	# Even a slow walk should be easy to see.
	var goal := clampf(speed / 3.0, 0.0, 1.0) if not in_air else 0.0
	_walk = move_toward(_walk, goal, delta * 7.0)
	_air = move_toward(_air, 1.0 if in_air else 0.0, delta * 8.0)


func _pose_legs() -> void:
	for leg: StringName in LEGS:
		if not _joints.has(leg):
			continue
		var phase: float = _step + LEGS[leg]
		var in_jump := 0.6 if LEGS[leg] == 0.0 else -0.5
		_joints[leg].rotation = leg_left if leg.ends_with("Left") else leg_right
		_joints[leg].rotation.x += sin(phase) * deg_to_rad(leg_swing) * _walk + in_jump * _air
		# The foot that moves forward is lifted.
		_joints[leg].position.y = _rest[leg].y + maxf(cos(phase), 0.0) * 0.07 * _walk


func _pose_body(delta: float) -> void:
	if not _joints.has(&"Body"):
		return
	var torso := _joints[&"Body"]
	var breath := sin(_idle_time * 2.2) * 0.018 * (1.0 - _walk)
	var bob := absf(sin(_step)) * 0.07 * _walk
	var sway := sin(_step) * 0.07 * _walk
	torso.position = _rest[&"Body"] + shift + Vector3(_get_shake(), bob, _flinch * 0.12)
	torso.rotation = lean + Vector3(_flinch * 0.5 - 0.1 * _walk, 0.0, sway)
	torso.scale = stretch * Vector3(1.0 - breath * 0.5 + _flinch * 0.1, 1.0 + breath - _flinch * 0.12, 1.0 - breath * 0.5 + _flinch * 0.1)
	if _joints.has(&"Body/CapJoint"):
		# The cap is heavy and floppy, so it follows a little later.
		_cap_lag = _cap_lag.lerp(Vector2(torso.rotation.x, torso.rotation.z), 1.0 - exp(-9.0 * delta))
		_joints[&"Body/CapJoint"].rotation = Vector3(
			(_cap_lag.x - torso.rotation.x) * 0.6, 0.0, (_cap_lag.y - torso.rotation.z) * 1.2 + sin(_idle_time * 1.6) * 0.02)


func _pose_arms() -> void:
	var swing := sin(_step) * deg_to_rad(arm_swing) * _walk
	var idle := sin(_idle_time * 2.2) * 0.05
	var spread := 0.7 * _flinch + 0.6 * _air
	_pose_arm(&"ArmLeft", arm_left + Vector3(-swing + idle, 0.0, -spread), push_left)
	var right_swing := swing * (0.15 if steady_right_arm else 1.0)
	_pose_arm(&"ArmRight", arm_right + Vector3(right_swing + idle, 0.0, spread * (0.2 if steady_right_arm else 1.0)), push_right)


func _pose_arm(arm: StringName, angles: Vector3, push: float) -> void:
	if _joints.has(arm):
		_joints[arm].rotation = angles
		_joints[arm].position = _rest[arm] + shift + Vector3(_get_shake(), 0.0, _flinch * 0.12 - push)


func _get_shake() -> float:
	return sin(_flinch * 28.0) * 0.06 * _flinch


func _on_health_changed(current: int, _maximum: int) -> void:
	if current < _last_health:
		_flinch = flinch_strength
		_shock_time = 0.0
	_last_health = current


func _on_died() -> void:
	if _tween:
		_tween.kill()
	# Ready for characters that get up again.
	for value: String in ["arm_left", "arm_right", "lean", "shift"]:
		set(value, Vector3.ZERO)
	push_left = 0.0
	push_right = 0.0
	stretch = Vector3.ONE
	_flinch = 0.0
	_shock_time = SHOCK_TIME
	if _rig:
		_rig.scale = Vector3.ONE
		_rig.position.y = _rig_height
