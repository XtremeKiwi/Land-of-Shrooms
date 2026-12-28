class_name DanceComponent
extends Component
## A dance for characters with a BodyAnimationComponent. It goes on until something stops it.

const STEPS := 4
const BEATS_PER_STEP := 4.0

## The part of the model that spins around and jumps.
@export var rig: Node3D
@export var beats_per_second := 2.3

var is_dancing := false

var _beat := 0.0

@onready var _animation: BodyAnimationComponent = Component.find(get_parent(), BodyAnimationComponent)
@onready var _health: HealthComponent = Component.find(get_parent(), HealthComponent)


func _ready() -> void:
	if _health:
		_health.health_changed.connect(func(_current: int, _maximum: int) -> void: stop())


func toggle() -> void:
	if is_dancing:
		stop()
	else:
		start()


func start() -> void:
	is_dancing = true
	_beat = 0.0


func stop() -> void:
	if not is_dancing:
		return
	is_dancing = false
	_animation.rest()
	var tween := create_tween().set_parallel()
	tween.tween_property(rig, "rotation:y", 0.0, 0.2)
	tween.tween_property(rig, "position:y", 0.0, 0.2)


func _physics_process(delta: float) -> void:
	if not is_dancing:
		return
	_beat += beats_per_second * delta
	var pulse := sin(_beat * PI)
	var bounce := absf(pulse)
	var pose := _animation
	pose.stretch = Vector3(1.0 + 0.08 * (1.0 - bounce), 0.9 + 0.17 * bounce, 1.0 + 0.08 * (1.0 - bounce))
	pose.shift = Vector3(0.0, bounce * 0.1, 0.0)
	pose.lean = Vector3.ZERO
	pose.leg_left = Vector3.ZERO
	pose.leg_right = Vector3.ZERO
	var spin := 0.0
	var jump := 0.0
	match int(_beat / BEATS_PER_STEP) % STEPS:
		0: # Sways its hips and waves its arms.
			pose.lean = Vector3(0.0, pulse * 0.25, pulse * 0.3)
			pose.shift.x = pulse * 0.13
			pose.arm_left = Vector3(1.6 + pulse * 0.9, 0.0, -0.5)
			pose.arm_right = Vector3(1.6 - pulse * 0.9, 0.0, 0.5)
		1: # Jumps up and down with its arms in the air.
			jump = bounce * 0.38
			pose.arm_left = Vector3(2.7, 0.0, -0.4 - bounce * 0.5)
			pose.arm_right = Vector3(2.7, 0.0, 0.4 + bounce * 0.5)
			pose.leg_left = Vector3(0.0, 0.0, -0.5 * bounce)
			pose.leg_right = Vector3(0.0, 0.0, 0.5 * bounce)
		2: # Spins around like a flower in the wind.
			spin = fmod(_beat, BEATS_PER_STEP) / BEATS_PER_STEP * TAU * 2.0
			pose.arm_left = Vector3(0.3, 0.0, -1.5)
			pose.arm_right = Vector3(0.3, 0.0, 1.5)
			pose.lean = Vector3(0.12, 0.0, 0.1)
		3: # Kicks its legs in turn.
			pose.leg_left = Vector3(maxf(pulse, 0.0) * 1.3, 0.0, 0.0)
			pose.leg_right = Vector3(maxf(-pulse, 0.0) * 1.3, 0.0, 0.0)
			pose.lean = Vector3(0.22, pulse * 0.35, 0.0)
			pose.arm_left = Vector3(-0.3 - pulse * 0.8, 0.0, -0.7)
			pose.arm_right = Vector3(-0.3 + pulse * 0.8, 0.0, 0.7)
	# The whole body, so the legs come along.
	rig.rotation.y = spin
	rig.position.y = jump
