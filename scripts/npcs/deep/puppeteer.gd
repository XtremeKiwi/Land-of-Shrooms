class_name Puppeteer
extends AggressiveMob
## A fungus that pulls the strings of the others. It picks one of its friends up and throws it at
## its target. A ring shows where that one comes down. Without friends it can only run away.

const STRING := Color(0.85, 0.9, 1.0)

@export var hurry: Status
@export var pause := Vector2(1.9, 2.9)
@export var string_length := 15.0
@export var land_radius := 2.2

var _time_left := randf_range(0.8, 1.6)
## Who is in the air, and for how long at least.
var _thrown: AggressiveMob = null
var _air_time := 0.0

@onready var keeping_distance: KeepDistanceComponent = $KeepDistanceComponent


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	_watch_thrown(delta)
	var to_target := chasing.direction_to(target)
	if _time_left <= 0.0 and _thrown == null:
		_time_left = randf_range(pause.x, pause.y)
		_throw_friend(target)
	movement.turn_towards(to_target, delta)
	keep_distance(keeping_distance, target, delta)


func _throw_friend(target: Node3D) -> void:
	var friend := _pick_friend(target)
	if friend == null:
		return
	_thrown = friend
	_air_time = 0.35
	_play_attack()
	Rope.flash(self, global_position + Vector3.UP * 1.6, friend.global_position + Vector3.UP * 0.8, STRING, 0.5)
	Sounds.play_at(Sounds.PLUCK, self, 0.6)
	LeapComponent.launch(friend, target.global_position, 3.2)
	Shockwave.warn(self, target.global_position, land_radius, 1.0)
	StatusComponent.give(friend, hurry, null)


## The closest one that stands on the ground and is not too heavy.
func _pick_friend(target: Node3D) -> AggressiveMob:
	var best: AggressiveMob = null
	var nearest := string_length
	for friend: Node3D in get_tree().get_nodes_in_group(GROUP):
		if friend == self or friend is not AggressiveMob or friend is Boss or friend is Flyer or friend is Puppeteer or friend is Rootmaw:
			continue
		var distance := friend.global_position.distance_to(global_position)
		if distance < nearest and friend.is_on_floor() and not friend.movement.is_heavy() and friend.global_position.distance_to(target.global_position) > 4.0:
			nearest = distance
			best = friend
	return best


func _watch_thrown(delta: float) -> void:
	if _thrown == null:
		return
	if not is_instance_valid(_thrown) or _thrown.is_queued_for_deletion():
		_thrown = null
		return
	_air_time -= delta
	if _air_time > 0.0 or not _thrown.is_on_floor():
		return
	Shockwave.spawn(_thrown, land_radius, STRING)
	Sounds.play_at(Sounds.LAND, _thrown, 0.7)
	AttackComponent.hurt_area(self, _thrown, _thrown.global_position + Vector3.UP * 0.4, land_radius, attack.damage,
			attack.knockback, attack.target_group)
	_thrown = null


func _wants_to_leap(_target: Node3D) -> bool:
	return false
