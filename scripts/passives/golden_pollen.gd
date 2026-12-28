class_name GoldenPollen
extends PassiveItem
## Every bit of gold the user gets is also thrown at the nearest enemies.

const MAX_COINS := 8

@export var projectile_scene: PackedScene

var _wallet: WalletComponent = null
var _last_gold := 0


func get_damage() -> int:
	return scale_damage(8.0 + 7.0 * level)


func get_stat_line() -> String:
	return "Picking up gold throws a coin for %d damage" % get_damage()


func _on_equipped() -> void:
	_wallet = Component.find(user, WalletComponent)
	_last_gold = _wallet.gold
	_wallet.changed.connect(_on_gold_changed)


func _on_gold_changed(gold: int) -> void:
	var gained := gold - _last_gold
	_last_gold = gold
	for i in mini(gained, MAX_COINS):
		var enemy := AggressiveMob.find_nearest_to(user, user.global_position, 22.0)
		if enemy == null:
			return
		var origin := user.global_position + Vector3(randf_range(-0.5, 0.5), 1.4 + 0.15 * i, randf_range(-0.5, 0.5))
		Projectile.shoot(projectile_scene, user, origin, enemy.global_position + Vector3.UP * 0.5 - origin, get_damage(), 26.0, 26.0)
