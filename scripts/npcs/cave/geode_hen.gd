class_name GeodeHen
extends AggressiveMob
## A hen of stone. She stays away and lays eggs, and every egg hatches into a cross little chick.
## Do not leave her alone for too long.

const SHELL := Color(0.8, 0.65, 1.0)

@export var chick: PackedScene
@export var egg_pause := Vector2(3.4, 4.8)
@export var hatch_time := 1.1
## She stops after this many.
@export var eggs := 5

var _next_egg := randf_range(1.2, 2.5)

@onready var keeping_distance: KeepDistanceComponent = $KeepDistanceComponent


func _fight(target: Node3D, delta: float) -> void:
	_next_egg -= delta
	if _next_egg <= 0.0 and eggs > 0 and is_on_floor():
		_next_egg = randf_range(egg_pause.x, egg_pause.y)
		eggs -= 1
		_lay_egg()
	var to_target := chasing.direction_to(target)
	var distance := chasing.distance_to(target)
	if distance <= attack.attack_range and attack.attack(self, to_target):
		movement.face(to_target)
		movement.move(Vector3.ZERO, false, delta)
	elif keeping_distance.is_too_far(distance):
		follow(chasing.get_direction(), delta)
	else:
		move_safely(keeping_distance.get_direction(to_target, distance, delta), keeping_distance.is_too_close(distance), delta, target)


## If she is defeated before it hatches, the egg goes with her.
func _lay_egg() -> void:
	Sounds.play_at(Sounds.PLUCK, self, 0.8)
	var egg := MeshInstance3D.new()
	egg.mesh = ShapeBuilder.ball(12, 7)
	egg.material_override = Materials.glowing(SHELL, 0.35)
	egg.scale = Vector3(0.24, 0.3, 0.24)
	get_parent().add_child(egg)
	egg.global_position = global_position + model.global_basis.z.normalized() * 0.7 + Vector3.UP * 0.28
	egg.reset_physics_interpolation()
	tree_exiting.connect(egg.queue_free)
	var tween := egg.create_tween()
	for i in 4:
		tween.tween_property(egg, "rotation:z", 0.3 if i % 2 else -0.3, hatch_time / 4.0)
	tween.tween_callback(func() -> void:
		Shockwave.spawn(egg, 1.0, SHELL)
		reinforcements_wanted.emit(chick, 1, egg.global_position)
		tree_exiting.disconnect(egg.queue_free)
		egg.queue_free())


func _wants_to_leap(_target: Node3D) -> bool:
	return false
