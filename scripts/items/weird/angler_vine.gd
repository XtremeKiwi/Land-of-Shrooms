class_name AnglerVine
extends Weapon
## Throws a hook. What it catches is dragged to the user and slapped. Something too heavy
## to drag pulls the user over there instead. Special: the hook always pulls the user.

const PULL_TIME := 0.22
const STOP_DISTANCE := 1.5
const ROPE_COLOR := Color(0.45, 0.7, 0.25)

@export var slap_damage_share := 1.0
@export var slam_radius := 3.2

## True while the user flies towards the hook.
var _is_flying := false
var _flight_time := 0.0


func _ready() -> void:
	super()
	(attack as ProjectileAttackComponent).fired.connect(func(hook: Projectile) -> void:
		_tie(hook)
		hook.hit.connect(_on_caught))
	(special_attack as ProjectileAttackComponent).fired.connect(func(hook: Projectile) -> void:
		_tie(hook)
		hook.landed.connect(_on_hooked))


func stow() -> void:
	_is_flying = false
	super()


func _physics_process(delta: float) -> void:
	if not _is_flying or not is_instance_valid(_user):
		return
	_flight_time += delta
	if _flight_time > 0.12 and _user.is_on_floor():
		_is_flying = false
		Shockwave.spawn(_user, slam_radius, ROPE_COLOR)
		AttackComponent.hurt_area(_user, _user, _user.global_position + Vector3.UP * 0.5, slam_radius,
				special_attack.get_damage_of(_user), special_attack.knockback)


func _on_caught(target: Node3D) -> void:
	var movement: MovementComponent = Component.find(target, MovementComponent)
	var offset := _user.global_position - target.global_position
	if movement == null or movement.is_heavy():
		if offset.length() > STOP_DISTANCE * 2.0:
			_pull_user_to(target.global_position + offset.normalized() * STOP_DISTANCE)
		else:
			_slap(target)
		return
	offset.y = 0.0
	var way := maxf(offset.length() - STOP_DISTANCE, 0.0)
	movement.dash(offset.normalized(), way / PULL_TIME, PULL_TIME)
	target.velocity.y = 5.0
	# A tween of the target, so nothing happens if it is gone by then.
	var tween := target.create_tween()
	tween.tween_interval(PULL_TIME)
	tween.tween_callback(_slap.bind(target))


func _slap(target: Node3D) -> void:
	if not is_instance_valid(_user) or not is_in_hand:
		return
	_swing(0.06)
	AttackComponent.hurt(_user, target, roundi(attack.get_damage() * slap_damage_share), attack.knockback, _user.global_position)


func _on_hooked(spot: Vector3, touched_something: bool) -> void:
	if touched_something and is_in_hand:
		_pull_user_to(spot)


func _pull_user_to(spot: Vector3) -> void:
	_is_flying = true
	_flight_time = 0.0
	LeapComponent.launch(_user, spot, 0.8)


func _tie(hook: Projectile) -> void:
	hook.add_child(Rope.create(visual, ROPE_COLOR))
