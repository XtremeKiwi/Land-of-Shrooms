class_name ShotAction
extends PassiveAction
## Lets projectiles go: at the nearest enemies, or all around.

@export var projectile_scene: PackedScene
@export var count := 3
@export var count_per_level := 1.0
@export var is_ring := false
@export var speed := 20.0
@export var distance := 18.0
@export var rise := 0.0
@export var status: Status
## What they are called.
@export var noun := "shards"


func get_count(item: PassiveItem) -> int:
	return count + floori(count_per_level * (item.level - 1))


func act(item: PassiveItem, _target: Node3D, spot: Vector3) -> void:
	var origin := get_spot(item, spot) + Vector3.UP * 0.9
	var amount := get_count(item)
	if is_ring:
		var start := randf() * TAU
		for i in amount:
			_shoot(item, origin, Vector3(0.0, rise, -1.0).rotated(Vector3.UP, start + TAU * i / amount))
		return
	var enemies := find_nearest(item, origin, distance, amount)
	for i in amount:
		if enemies.is_empty():
			return
		var way := enemies[i % enemies.size()].global_position + Vector3.UP * 0.5 - origin
		_shoot(item, origin, way.normalized().rotated(Vector3.UP, randf_range(-0.12, 0.12)) + Vector3.UP * rise)


func _shoot(item: PassiveItem, origin: Vector3, direction: Vector3) -> void:
	var shot := Projectile.shoot(projectile_scene, item.user, origin, direction.normalized(), get_damage(item), speed, distance)
	if status:
		var user := item.user
		var amount := get_damage(item)
		shot.hit.connect(func(target: Node3D) -> void: StatusComponent.give(target, status, user, amount))


func describe(item: PassiveItem) -> String:
	var count_text := "%d %s" % [get_count(item), noun if get_count(item) > 1 else noun.trim_suffix("s")]
	return "%s, %d damage each" % [count_text, get_damage(item)]
