class_name InkWeeper
extends AggressiveMob
## A sad old ink cap. Its tears fall from above where its target is going, and leave puddles
## of ink that are hard to get out of.

const INK := Color(0.22, 0.16, 0.42)

@export var ink: Status
@export var pause := Vector2(1.8, 2.8)
@export var tears := 3
@export var tear_radius := 1.7
@export var fall_time := 0.95
@export var puddle_time := 5.0
@export var reach := 20.0

var _time_left := randf_range(0.8, 2.0)

@onready var keeping_distance: KeepDistanceComponent = $KeepDistanceComponent


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	var to_target := chasing.direction_to(target)
	var distance := chasing.distance_to(target)
	if _time_left <= 0.0 and distance < reach:
		_time_left = randf_range(pause.x, pause.y)
		_weep(target)
	movement.turn_towards(to_target, delta)
	keep_distance(keeping_distance, target, delta)


func _weep(target: Node3D) -> void:
	_play_attack()
	Sounds.play_at(Sounds.BUBBLE, self, 0.7)
	var way := WorldQuery.predict_spot(target, 1.0) - target.global_position
	for i in tears:
		# One where the target is, one where it will be, and one in between or beside it.
		var spot := target.global_position + way * 0.75 * i / maxf(tears - 1, 1.0)
		if way.length() < 1.0 and i > 0:
			spot += Vector3(randf_range(-2.6, 2.6), 0.0, randf_range(-2.6, 2.6))
		FallingBlob.drop(self, spot, tear_radius, attack.damage, fall_time + 0.16 * i, INK, attack.target_group)
		get_tree().create_timer(fall_time + 0.16 * i, true, true).timeout.connect(_leave_puddle.bind(spot))


func _leave_puddle(spot: Vector3) -> void:
	if is_inside_tree() and not is_queued_for_deletion():
		GroundZone.spawn_hostile(self, spot, tear_radius, puddle_time, INK, 0, ink)


func _wants_to_leap(_target: Node3D) -> bool:
	return false
