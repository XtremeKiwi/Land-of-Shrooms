class_name HungrySnapper
extends Weapon
## A plant that bites. Every bite feeds it a little and every kill a lot. The fuller it is,
## the bigger and stronger it gets, but it digests. Special: spits everything out again.

const MAX_FOOD := 8.0
const FOOD_PER_BITE := 0.3
const FOOD_PER_KILL := 2.0

@export var power_per_food := 0.11
@export var reach_per_food := 0.09
@export var size_per_food := 0.1
## How much food it digests per second.
@export var hunger := 0.12

var _food := 0.0

@onready var _normal_reach := attack.attack_range
@onready var _head: Node3D = $Visual/Head


func _ready() -> void:
	super()
	attack.target_hit.connect(_on_bitten)


func _physics_process(delta: float) -> void:
	_set_food(_food - hunger * delta)


func use_special(user: Node3D, direction: Vector3) -> bool:
	(special_attack as ProjectileAttackComponent).count = 3 + roundi(_food * 2.0)
	return super(user, direction)


func _on_special_landed(_wielder: Node3D) -> void:
	_set_food(0.0)


func _on_bitten(target: Node3D) -> void:
	var health: HealthComponent = Component.find(target, HealthComponent)
	_set_food(_food + (FOOD_PER_KILL if health.is_dead() else FOOD_PER_BITE))


func _set_food(amount: float) -> void:
	_food = clampf(amount, 0.0, MAX_FOOD)
	attack.power = 1.0 + power_per_food * _food
	attack.attack_range = _normal_reach + reach_per_food * _food
	_head.scale = _head.scale.lerp(Vector3.ONE * (1.0 + size_per_food * _food), 0.2)


func _animate_attack(_wielder: Node3D) -> void:
	_stab(attack.windup, 0.05, 0.8)


func _animate_special(_wielder: Node3D) -> void:
	_stab(special_attack.windup, 0.2, 0.3)
