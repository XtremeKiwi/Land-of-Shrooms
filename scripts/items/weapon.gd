class_name Weapon
extends Item
## Base class for weapons: a normal attack on use() and a special attack on use_special().
## Damage, reach and speed are set on the two attack components.
## Extend it and override the _animate functions to give a weapon its own moves.

## What every upgrade adds, as a share of the original damage.
const UPGRADE_DAMAGE := 0.3
## Every weapon breaks pots and boulders this close in front of its user, whatever else it does.
const BREAK_DISTANCE := 3.4
const BREAK_ARC := 110.0

@onready var attack: AttackComponent = $AttackComponent
@onready var special_attack: AttackComponent = $SpecialAttackComponent

## Whoever used it last.
var _user: Node3D = null
var _tween: Tween = null
## How often it was upgraded.
var _upgrades := 0
var _base_name := ""
var _base_damage := Vector2i.ZERO


func _ready() -> void:
	super()
	special_attack.is_special = true
	attack.attack_landed.connect(func() -> void:
		if is_instance_valid(_user):
			_break_things(attack)
			_on_attack_landed(_user))
	special_attack.attack_landed.connect(func() -> void:
		if is_instance_valid(_user):
			_break_things(special_attack)
			_on_special_landed(_user))


## Makes this copy of the weapon better or worse. Each value multiplies the original.
## Call it before the weapon is added to a room.
func apply_modifiers(damage: float, cooldown: float, reach: float, knockback: float) -> void:
	for path in ["AttackComponent", "SpecialAttackComponent"]:
		var component: AttackComponent = get_node(path)
		component.damage = roundi(component.damage * damage)
		component.cooldown *= cooldown
		component.attack_range *= reach
		component.knockback *= knockback


## Makes it stronger for good, on top of everything else.
func upgrade(times: int) -> void:
	if _upgrades == 0:
		_base_name = item_name
		_base_damage = Vector2i(attack.damage, special_attack.damage)
	_upgrades += times
	var factor := 1.0 + UPGRADE_DAMAGE * _upgrades
	attack.damage = roundi(_base_damage.x * factor)
	special_attack.damage = roundi(_base_damage.y * factor)
	item_name = "%s +%d" % [_base_name, _upgrades]
	label.text = item_name


func use(user: Node3D, direction: Vector3) -> bool:
	_user = user
	return _start(attack, user, direction, _animate_attack)


func use_special(user: Node3D, direction: Vector3) -> bool:
	_user = user
	return _start(special_attack, user, direction, _animate_special)


## What the stats screen says about it, with the user's bonuses included.
func get_stat_lines(user: Node3D) -> PackedStringArray:
	return PackedStringArray(["%s: %s" % [use_text, attack.describe(user)], "%s: %s" % [special_text, special_attack.describe(user)]])


func get_special_cooldown_left() -> float:
	return special_attack.get_cooldown_left()


func drop(holder: Node3D, spot: Vector3) -> void:
	stow()
	super(holder, spot)


func stow() -> void:
	attack.cancel()
	special_attack.cancel()
	if _tween:
		_tween.kill()
	_reset_visual()


func _break_things(landed: AttackComponent) -> void:
	for thing in AttackComponent.find_in_arc(_user, _user, _user.global_position, landed.get_flat_aim(), BREAK_DISTANCE, BREAK_ARC):
		if thing is Breakable and not landed.has_hit(thing):
			AttackComponent.hurt(_user, thing, maxi(landed.get_damage(), 5), 0.0, _user.global_position)


## Override this. The hit lands after attack.windup seconds.
func _animate_attack(_wielder: Node3D) -> void:
	_swing(attack.windup)


## Override this. The hit lands after special_attack.windup seconds.
func _animate_special(_wielder: Node3D) -> void:
	_swing(special_attack.windup)


## Override this to do something at the moment the normal attack hits.
func _on_attack_landed(_wielder: Node3D) -> void:
	pass


## Override this to do something at the moment the special attack hits.
func _on_special_landed(_wielder: Node3D) -> void:
	pass


func _start(chosen: AttackComponent, user: Node3D, direction: Vector3, animate: Callable) -> bool:
	# One attack at a time.
	if attack.is_winding_up or special_attack.is_winding_up:
		return false
	if not chosen.attack(user, direction):
		return false
	animate.call(user)
	return true


## Raises the weapon, then swings it down so that it lands when the wind-up ends.
func _swing(windup: float, raise_angle := 0.5, end_angle := -1.9) -> void:
	var tween := _new_tween()
	tween.tween_property(visual, "rotation:x", raise_angle, windup * 0.6)
	tween.tween_property(visual, "rotation:x", end_angle, windup * 0.4 + 0.06)
	tween.tween_property(visual, "transform", Transform3D.IDENTITY, 0.2)


## Points the weapon forward, thrusts it out and holds it there for a moment.
func _stab(thrust_time: float, hold_time: float, distance := 0.6) -> void:
	var tween := _new_tween()
	visual.rotation.x = -PI / 2.0
	tween.tween_property(visual, "position:z", -distance, thrust_time)
	tween.tween_interval(hold_time)
	tween.tween_property(visual, "transform", Transform3D.IDENTITY, 0.08)


## Swings the weapon in full circles around the user.
func _spin(user: Node3D, turns: int, duration: float) -> void:
	var tween := _new_tween()
	tween.tween_method(_hold_outward.bind(user), 0.0, float(turns), duration)
	tween.tween_property(visual, "transform", Transform3D.IDENTITY, 0.1)


## Holds the weapon flat and pointing away from the user, at some point of the circle.
func _hold_outward(turn: float, user: Node3D) -> void:
	var outward := Vector3.FORWARD.rotated(Vector3.UP, turn * TAU)
	visual.global_position = user.global_position + Vector3.UP * 0.9 + outward * 0.6
	visual.global_basis = Basis(Vector3.UP, outward, Vector3.UP.cross(outward))


## Stops the current animation and puts the weapon back in its resting position.
func _new_tween() -> Tween:
	if _tween:
		_tween.kill()
	_reset_visual()
	_tween = create_tween()
	return _tween


func _reset_visual() -> void:
	visual.transform = Transform3D.IDENTITY
	visual.show()
