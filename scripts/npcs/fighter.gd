class_name Fighter
extends Mob
## Base class for creatures that fight, friend or foe. Hunts the target of its ChaseComponent
## and attacks when close enough. It leaps when the target is somewhere it cannot walk to.
## Extend it and override _fight() to give a creature its own way of fighting,
## or _idle() to decide what it does when there is nothing to fight.

## After trying to move for this long without getting anywhere, it hops out.
const STUCK_TIME := 1.0

var _stuck_time := 0.0

@onready var _normal_scale := model.scale
@onready var chasing: ChaseComponent = $ChaseComponent
@onready var attack: AttackComponent = $AttackComponent
@onready var leaping: LeapComponent = $LeapComponent


func _ready() -> void:
	super()
	attack.attack_started.connect(_play_attack)
	health.health_changed.connect(_on_hurt)


func resize(factor: float) -> void:
	super(factor)
	_normal_scale *= factor


func _behave(delta: float) -> void:
	chasing.get_direction()
	var target := chasing.target
	if target == null:
		_idle(delta)
		# Those that keep looking at their target in a fight still look where they walk.
		if not movement.faces_movement:
			movement.turn_towards(Vector3(velocity.x, 0.0, velocity.z), delta)
		return

	wandering.rest()
	if movement.is_dashing():
		movement.move(Vector3.ZERO, false, delta)
	elif attack.is_winding_up:
		# Stand still during an attack, so the target can step aside.
		movement.turn_towards(chasing.direction_to(target), delta)
		move_safely(Vector3.ZERO, false, delta)
	else:
		if _wants_to_leap(target):
			_leap_at(target)
		_fight(target, delta)


## Override this. Called every physics frame while there is no target.
func _idle(delta: float) -> void:
	move_safely(wandering.get_direction(delta), false, delta)


## Override this. Called every physics frame while there is a target and nothing else going on.
func _fight(target: Node3D, delta: float) -> void:
	var direction := chasing.get_direction()
	var to_target := chasing.direction_to(target)
	if chasing.distance_to(target) <= attack.attack_range:
		movement.turn_towards(to_target, delta)
		if attack.attack(self, to_target):
			direction = Vector3.ZERO
	follow(direction, delta)


## Runs in a direction that comes from the ChaseComponent. If that already leads around
## obstacles, steering around them again would only get in the way.
func follow(direction: Vector3, delta: float) -> void:
	_escape_if_stuck(direction, delta)
	if chasing.knows_the_way():
		movement.move(direction, true, delta)
	else:
		move_safely(direction, true, delta, chasing.target)


## Comes closer when the target is too far away. Otherwise it walks sideways, or backs away.
func keep_distance(footwork: KeepDistanceComponent, target: Node3D, delta: float, runs_away := true) -> void:
	var distance := chasing.distance_to(target)
	if footwork.is_too_far(distance):
		follow(chasing.get_direction(), delta)
		return
	var direction := footwork.get_direction(chasing.direction_to(target), distance, delta)
	move_safely(direction, runs_away and footwork.is_too_close(distance), delta, target)


## Uneven rocks can have a gap that something small falls into.
func _escape_if_stuck(direction: Vector3, delta: float) -> void:
	var is_stuck := not direction.is_zero_approx() and get_real_velocity().length() < 0.4
	_stuck_time = _stuck_time + delta if is_stuck else 0.0
	if _stuck_time > STUCK_TIME:
		_stuck_time = 0.0
		# Not always the same way, in case that one is blocked too.
		leaping.leap_to(global_position + direction.rotated(Vector3.UP, randf_range(-1.6, 1.6)) * 3.0)


func _wants_to_leap(target: Node3D) -> bool:
	return leaping.can_leap_to(target)


func _leap_at(target: Node3D) -> void:
	var point := target.global_position
	# On the way down, land in front of the target instead of on its head.
	if point.y < global_position.y:
		point -= chasing.direction_to(target) * chasing.stop_distance
	leaping.leap_to(point)


## Being shot from far away wakes it up.
func _on_hurt(_current: int, _maximum: int) -> void:
	if chasing.target == null:
		chasing.alert()


## Crouches during the wind-up, then snaps forward.
func _play_attack() -> void:
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(model, "scale", _normal_scale * Vector3(1.15, 0.7, 0.85), attack.windup * 0.8)
	tween.tween_property(model, "scale", _normal_scale * Vector3(0.9, 1.1, 1.3), 0.08)
	tween.tween_property(model, "scale", _normal_scale, 0.2)
