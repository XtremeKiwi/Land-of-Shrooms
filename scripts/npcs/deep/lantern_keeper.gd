class_name LanternKeeper
extends AggressiveMob
## An old mushroom who carries fire in lanterns, and throws them. Three land in a triangle around
## his target, and right after that one in the middle. So get out between two of them.

const FLAME := Color(1.0, 0.6, 0.2)

@export var burning: Status
@export var pause := Vector2(2.4, 3.4)
@export var triangle := 3.3
@export var lantern_radius := 1.9
@export var flight_time := 0.95
@export var fire_time := 3.2
@export var fire_share := 0.25
@export var reach := 19.0

var _time_left := randf_range(1.0, 2.4)

@onready var keeping_distance: KeepDistanceComponent = $KeepDistanceComponent


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	var to_target := chasing.direction_to(target)
	var distance := chasing.distance_to(target)
	if _time_left <= 0.0 and distance < reach:
		_time_left = randf_range(pause.x, pause.y)
		_throw(target.global_position)
	movement.turn_towards(to_target, delta)
	keep_distance(keeping_distance, target, delta)


func _throw(middle: Vector3) -> void:
	_play_attack()
	Sounds.play_at(Sounds.SWING, self, 0.7)
	var turn := randf() * TAU
	for i in 3:
		_throw_one(middle + Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * i / 3.0) * triangle, flight_time + 0.07 * i)
	_throw_one(middle, flight_time + 0.5)


func _throw_one(spot: Vector3, time: float) -> void:
	FallingBlob.drop(self, spot, lantern_radius, attack.damage, time, FLAME, attack.target_group)
	get_tree().create_timer(time, true, true).timeout.connect(_burn_ground.bind(spot))


func _burn_ground(spot: Vector3) -> void:
	if is_inside_tree() and not is_queued_for_deletion():
		GroundZone.spawn_hostile(self, spot, lantern_radius * 0.8, fire_time, FLAME, ceili(attack.damage * fire_share), burning)


func _wants_to_leap(_target: Node3D) -> bool:
	return false
