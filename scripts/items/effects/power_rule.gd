class_name PowerRule
extends Node
## Makes an attack stronger or weaker depending on something else.
## Add it as a child of any AttackComponent.

enum Depends {
	LOST_HEALTH, ## The less health the user has left.
	GOLD, ## Every 100 gold.
	WAITING, ## The time since the last attack, up to 2 seconds.
	LUCK, ## Different every time.
	AIR, ## Only while the user is in the air.
	SPEED, ## The faster the user moves.
	STREAK, ## Every hit within 2 seconds of the last one.
	CROWD, ## Every enemy close by.
	ALONE, ## Only if there is just one enemy close by.
}

@export var depends_on := Depends.LUCK
## The damage at the lowest and at the highest point. 1 is normal.
@export var lowest := 1.0
@export var highest := 2.5

var _last_attack := -99.0
var _last_hit := -99.0
var _streak := 0

@onready var attack: AttackComponent = get_parent()


func _ready() -> void:
	attack.rules.append(self)
	attack.attack_landed.connect(func() -> void: _streak = 0 if _now() - _last_hit > 2.0 else _streak)
	if attack is ProjectileAttackComponent:
		attack.fired.connect(func(projectile: Projectile) -> void: projectile.hit.connect(_count_hit))
	else:
		attack.target_hit.connect(_count_hit)


func _count_hit(_target: Node3D) -> void:
	_streak = _streak + 1 if _now() - _last_hit < 2.0 else 1
	_last_hit = _now()


## Called at the start of every attack.
func get_power(user: Node3D) -> float:
	var share := clampf(_get_share(user), 0.0, 1.0)
	_last_attack = _now()
	return lerpf(lowest, highest, share)


func _get_share(user: Node3D) -> float:
	match depends_on:
		Depends.LOST_HEALTH:
			var health: HealthComponent = Component.find(user, HealthComponent)
			return 1.0 - float(health.health) / health.max_health
		Depends.GOLD:
			var wallet: WalletComponent = Component.find(user, WalletComponent)
			return wallet.gold / 300.0 if wallet else 0.0
		Depends.WAITING:
			return (_now() - _last_attack - attack.cooldown) / 1.6
		Depends.LUCK:
			return pow(randf(), 1.6)
		Depends.AIR:
			return 0.0 if user.is_on_floor() else 1.0
		Depends.SPEED:
			return Vector2(user.velocity.x, user.velocity.z).length() / 11.0
		Depends.STREAK:
			return _streak / 10.0 if _now() - _last_hit < 2.0 else 0.0
		Depends.CROWD:
			return (_count_enemies(user) - 1) / 4.0
		Depends.ALONE:
			return 1.0 if _count_enemies(user) == 1 else 0.0
	return 0.0


func _count_enemies(user: Node3D) -> int:
	return WorldQuery.find_bodies(user, user.global_position, 7.0).filter(func(body: Node3D) -> bool:
		return body.is_in_group(AggressiveMob.GROUP)).size()


## Physics time, so it stands still while the game is paused.
func _now() -> float:
	return Engine.get_physics_frames() / float(Engine.physics_ticks_per_second)


func describe() -> String:
	var texts: Array[String] = ["the less health you have", "the more gold you have", "after waiting", "by luck",
		"in the air", "the faster you run", "with every hit in a row", "the more enemies are close", "against a single enemy"]
	return "Up to %.1f x damage %s" % [highest, texts[depends_on]]
