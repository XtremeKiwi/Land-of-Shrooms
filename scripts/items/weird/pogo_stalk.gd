class_name PogoStalk
extends Weapon
## Does nothing by itself: it hops, and hurts everything around the spot where it lands.
## The deeper the fall, the harder it hits. Special: a giant hop.

@export var hop_speed := 11.0
@export var big_hop_speed := 21.0
## Extra damage for every meter it fell. 0.3 means +30 %.
@export var bonus_per_meter := 0.3
@export var maximum_power := 3.2

## The attack that lands at the end of the current hop, or null.
var _landing_attack: AttackComponent = null
var _peak := 0.0
var _air_time := 0.0


func use(user: Node3D, _direction: Vector3) -> bool:
	return _hop(user, attack, hop_speed)


func use_special(user: Node3D, _direction: Vector3) -> bool:
	return _hop(user, special_attack, big_hop_speed)


func stow() -> void:
	_landing_attack = null
	super()


func _hop(user: Node3D, landing_attack: AttackComponent, speed: float) -> bool:
	if _landing_attack or landing_attack.get_cooldown_left() > 0.0 or not user.is_on_floor():
		return false
	_user = user
	_landing_attack = landing_attack
	_peak = user.global_position.y
	_air_time = 0.0
	user.velocity.y = speed
	var tween := _new_tween()
	tween.tween_property(visual, "position:y", -0.45, 0.08)
	return true


func _physics_process(delta: float) -> void:
	if _landing_attack == null or not is_instance_valid(_user):
		return
	_air_time += delta
	_peak = maxf(_peak, _user.global_position.y)
	if _air_time > 0.1 and _user.is_on_floor():
		_land()


func _land() -> void:
	var chosen := _landing_attack
	_landing_attack = null
	var fall := maxf(_peak - _user.global_position.y, 0.0)
	chosen.power = minf(1.0 + bonus_per_meter * fall, maximum_power)
	if chosen.attack(_user, Vector3.FORWARD):
		Shockwave.spawn(_user, chosen.attack_range, label_color.lerp(Color(1.0, 0.45, 0.5), 0.7))
	var tween := _new_tween()
	visual.scale = Vector3(1.3, 0.6, 1.3)
	tween.tween_property(visual, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
