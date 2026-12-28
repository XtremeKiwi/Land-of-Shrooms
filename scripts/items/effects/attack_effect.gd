class_name AttackEffect
extends Node
## Base class for extras that an attack can have, such as poison or an explosion.
## Add one or more as children of any AttackComponent. Extend it and override _happen().

enum When {
	ATTACK, ## Once for every attack, at the attacker.
	HIT, ## For everything that is hit.
	KILL, ## Only when a hit defeats someone.
	LAND, ## Where a projectile ends.
}

@export var moment := When.HIT
@export_range(0.0, 1.0) var chance := 1.0

@onready var attack: AttackComponent = get_parent()


func _ready() -> void:
	if moment == When.ATTACK:
		attack.attack_landed.connect(func() -> void: _try(null, attack.get_attacker()))
	elif attack is ProjectileAttackComponent:
		attack.fired.connect(_watch)
	else:
		attack.target_hit.connect(_on_hit)


func _watch(projectile: Projectile) -> void:
	if moment == When.LAND:
		projectile.landed.connect(func(spot: Vector3, _touched: bool) -> void: _try_at(null, spot))
	else:
		projectile.hit.connect(_on_hit)


func _on_hit(target: Node3D) -> void:
	if moment == When.KILL and not (Component.find(target, HealthComponent) as HealthComponent).is_dead():
		return
	_try(target, target)


func _try(target: Node3D, place: Node3D) -> void:
	if is_instance_valid(place):
		_try_at(target, place.global_position)


func _try_at(target: Node3D, spot: Vector3) -> void:
	var user := attack.get_attacker()
	if user and user.is_inside_tree() and randf() <= chance:
		_happen(user, target, spot)


## Override this. The target is null for ATTACK and LAND.
func _happen(_user: Node3D, _target: Node3D, _spot: Vector3) -> void:
	pass


## Override this. A few words for the wiki.
func describe() -> String:
	return ""


## A share of the damage of the attack.
func _share(amount: float) -> int:
	return maxi(roundi(attack.get_damage() * amount), 1)
