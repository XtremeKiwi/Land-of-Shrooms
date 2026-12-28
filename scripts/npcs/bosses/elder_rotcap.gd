class_name ElderRotcap
extends Boss
## A huge beast. Besides biting it slams the ground, charges across the room
## and spits fans of projectiles. When angry it spits in all directions and charges twice,
## and when furious three times. Then every slam throws spores too.

const SLAM_COLOR := Color(1.0, 0.5, 0.15)

@export var enraged_volley_count := 20
## Mostly uses the slam when the player is closer than this.
@export var slam_distance := 5.0
## Warning time before a charge.
@export var charge_warning := 0.55

## Warning time before the next one, when it charges several times.
@export var next_charge_warning := 0.4

var _charge_warning_left := 0.0
var _charges_left := 0

@onready var slam: AttackComponent = $SlamAttackComponent
@onready var charge: DashAttackComponent = $ChargeAttackComponent
@onready var volley: ProjectileAttackComponent = $VolleyAttackComponent


func _ready() -> void:
	super()
	slam.attack_landed.connect(_on_slam_landed)


func _behave(delta: float) -> void:
	chasing.get_direction()
	var target := chasing.target
	if target == null:
		super(delta)
	elif _charge_warning_left > 0.0:
		_prepare_charge(target, delta)
	elif slam.is_winding_up or charge.is_winding_up or volley.is_winding_up:
		# Stand still, or let the dash carry it.
		if volley.is_winding_up:
			movement.turn_towards(chasing.direction_to(target), delta)
		movement.move(Vector3.ZERO, false, delta)
	elif _charges_left > 0:
		_warn_of_charge(next_charge_warning)
	else:
		if not attack.is_winding_up:
			_wait_for_special(target, delta)
		super(delta)


func _start_special(target: Node3D) -> void:
	# Not always the obvious choice, so the player has to stay alert.
	if chasing.distance_to(target) < slam_distance and randf() < 0.65:
		slam.attack(self, chasing.direction_to(target))
		Shockwave.spawn(self, slam.attack_range, WARNING_COLOR, 0.1, slam.windup, false)
		_crouch(slam.windup)
	elif randf() < 0.6 and volley.has_clear_shot(self, target):
		volley.attack(self, chasing.direction_to(target))
		_crouch(volley.windup)
	else:
		_charges_left = 1 + phase
		_warn_of_charge(charge_warning)


func _warn_of_charge(time: float) -> void:
	_charges_left -= 1
	_charge_warning_left = time
	Shockwave.spawn(self, 2.5, WARNING_COLOR, 0.1, time, false)
	_crouch(time)


## Keeps aiming at the player until the charge starts.
func _prepare_charge(target: Node3D, delta: float) -> void:
	var direction := chasing.direction_to(target)
	movement.turn_towards(direction, delta)
	movement.move(Vector3.ZERO, false, delta)
	_charge_warning_left -= delta
	if _charge_warning_left <= 0.0:
		movement.face(direction)
		charge.attack(self, direction)


func _crouch(duration: float) -> void:
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(model, "scale", _normal_scale * Vector3(1.15, 0.7, 1.05), duration * 0.9)
	tween.tween_property(model, "scale", _normal_scale, 0.15)


func _on_slam_landed() -> void:
	Shockwave.spawn(self, slam.attack_range, SLAM_COLOR)
	if is_furious and slam.get_attacker():
		volley.attack(self, slam.get_flat_aim())


func _on_phase_started() -> void:
	volley.count = enraged_volley_count + 6 * (phase - 1)
	volley.spread = 360.0
