class_name Pitcher
extends AggressiveMob
## A pitcher plant that waddles around and throws its juice high into the air. It comes down
## where its target is about to be, and leaves a puddle that burns for a while.

const JUICE := Color(0.95, 0.45, 0.75)

@export var splash_radius := 2.1
@export var fall_time := 1.15
@export var puddle_time := 4.5
@export var puddle_damage := 5
## How far it looks ahead, in seconds of the target's walk.
@export var foresight := 0.7

@onready var keeping_distance: KeepDistanceComponent = $KeepDistanceComponent


func _ready() -> void:
	super()
	attack.attack_landed.connect(_throw)


func _fight(target: Node3D, delta: float) -> void:
	var to_target := chasing.direction_to(target)
	var distance := chasing.distance_to(target)
	if not keeping_distance.is_too_far(distance) and attack.attack(self, to_target):
		movement.move(Vector3.ZERO, false, delta)
		return
	if keeping_distance.is_too_far(distance):
		follow(chasing.get_direction(), delta)
	else:
		move_safely(keeping_distance.get_direction(to_target, distance, delta) * 0.6, false, delta)
		movement.turn_towards(to_target, delta)


func _throw() -> void:
	var target := chasing.target
	if target == null:
		return
	var spot := target.global_position
	if target is CharacterBody3D:
		spot += Vector3(target.velocity.x, 0.0, target.velocity.z) * foresight
	_show_throw(spot)
	FallingBlob.drop(self, spot, splash_radius, attack.damage, fall_time, JUICE, attack.target_group)
	# If it is defeated before the juice comes down, there is no puddle.
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(fall_time)
	tween.tween_callback(GroundZone.spawn_hostile.bind(self, spot, splash_radius, puddle_time, JUICE, puddle_damage))


## A ball that flies up out of its mouth, on its way to the spot.
func _show_throw(spot: Vector3) -> void:
	var ball := MeshInstance3D.new()
	ball.mesh = ShapeBuilder.ball(10, 5)
	ball.material_override = Materials.glowing(JUICE, 0.6)
	ball.scale = Vector3.ONE * 0.3
	get_parent().add_child(ball)
	ball.global_position = global_position + Vector3.UP * 1.3
	var goal := ball.global_position.lerp(spot, 0.35) + Vector3.UP * 9.0
	var tween := ball.create_tween()
	tween.tween_property(ball, "global_position", goal, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(ball, "scale", Vector3.ONE * 0.05, 0.45).set_ease(Tween.EASE_IN)
	tween.tween_callback(ball.queue_free)
