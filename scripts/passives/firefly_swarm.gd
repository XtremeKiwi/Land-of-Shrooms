class_name FireflySwarm
extends PassiveItem
## Fireflies, or something else, circle around the user and hurt every enemy they touch.

const HIT_RADIUS := 0.45
## The same enemy can be burned again after this time.
const HIT_INTERVAL := 0.45

@export var orbiter: PackedScene = preload("res://scenes/passives/firefly.tscn")
## What they are called.
@export var noun := "fireflies"
## There is one more with every level, up to the maximum.
@export var first_count := 3
@export var maximum := 9
@export var damage := 5.0
@export var damage_per_level := 3.0
@export var status: Status
## They also stop enemy shots.
@export var stops_shots := false
@export var orbit_radius := 2.1
@export var orbit_speed := 2.6

var _fireflies: Array[Node3D] = []
var _angle := 0.0
## When each enemy can be hit again.
var _next_hit: Dictionary[int, float] = {}
var _time := 0.0


func get_damage() -> int:
	return scale_damage(damage + damage_per_level * level)


func get_stat_line() -> String:
	return "%d %s, %d damage on touch%s" % [_get_count(), noun, get_damage(), ", and they stop shots" if stops_shots else ""]


func _on_level_changed() -> void:
	while _fireflies.size() < _get_count():
		var firefly: Node3D = orbiter.instantiate()
		add_child(firefly)
		_fireflies.append(firefly)


func _get_count() -> int:
	return mini(first_count + level - 1, maximum)


func _process(delta: float) -> void:
	if user == null:
		return
	visible = is_active()
	_angle += orbit_speed * delta
	var center := user.get_global_transform_interpolated().origin
	for i in _fireflies.size():
		_fireflies[i].global_position = center + _get_offset(i)


func _physics_process(delta: float) -> void:
	_time += delta
	# Every third step is enough, and saves a lot of work.
	if not is_active() or Engine.get_physics_frames() % 3 != 0:
		return
	for i in _fireflies.size():
		var spot := user.global_position + _get_offset(i)
		for target in WorldQuery.find_bodies(user, spot, HIT_RADIUS):
			var id := target.get_instance_id()
			if target.is_in_group(AggressiveMob.GROUP) and _time >= _next_hit.get(id, 0.0):
				_next_hit[id] = _time + HIT_INTERVAL
				AttackComponent.hurt(user, target, get_damage(), 1.0, user.global_position)
				StatusComponent.give(target, status, user, get_damage())
		if stops_shots:
			_stop_shots(spot)


func _stop_shots(spot: Vector3) -> void:
	for shot: Projectile in get_tree().get_nodes_in_group(Projectile.GROUP):
		if shot.global_position.distance_to(spot) < HIT_RADIUS + 0.4:
			Shockwave.spawn_at(user, spot, 0.7, color)
			shot.queue_free()


## Each one flies at its own height and distance, so it looks alive.
func _get_offset(index: int) -> Vector3:
	var angle := _angle + TAU * index / _fireflies.size()
	var distance := orbit_radius + sin(_angle * 1.7 + index * 2.1) * 0.35
	return Vector3(sin(angle) * distance, 0.85 + sin(_angle * 2.3 + index * 1.3) * 0.4, cos(angle) * distance)
