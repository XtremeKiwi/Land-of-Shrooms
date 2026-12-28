class_name GemCrab
extends AggressiveMob
## Runs sideways around its target, as crabs do, and then hammers its claw on the ground.
## A row of crystals shoots up from there towards its target. Step out of the line of red rings.

@export var crystals := 7
@export var crystal_distance := 1.7
@export var crystal_radius := 1.05
## Seconds between two crystals of a row, and before the first one.
@export var crystal_pace := 0.075
@export var crystal_delay := 0.45
@export var foresight := 0.45

var _direction := Vector3.FORWARD

@onready var keeping_distance: KeepDistanceComponent = $KeepDistanceComponent


func _ready() -> void:
	super()
	attack.attack_landed.connect(_raise_crystals)


func _fight(target: Node3D, delta: float) -> void:
	var to_target := chasing.direction_to(target)
	var distance := chasing.distance_to(target)
	if keeping_distance.is_too_far(distance):
		follow(chasing.get_direction(), delta)
		movement.turn_towards(chasing.get_direction(), delta)
		return
	if is_on_floor() and attack.attack(self, to_target):
		movement.move(Vector3.ZERO, false, delta)
		return
	move_safely(keeping_distance.get_direction(to_target, distance, delta), true, delta, target)
	movement.turn_towards(to_target, delta)


func _raise_crystals() -> void:
	var target := chasing.target
	if target == null:
		return
	var spot := target.global_position
	if target is CharacterBody3D:
		spot += Vector3(target.velocity.x, 0.0, target.velocity.z) * foresight
	_direction = Vector3(spot.x - global_position.x, 0.0, spot.z - global_position.z).normalized()
	Shockwave.spawn(self, 1.5, RootSpike.CRYSTAL_COLOR)
	for i in crystals:
		RootSpike.erupt(self, global_position + _direction * (1.8 + i * crystal_distance), crystal_radius,
			attack.damage, crystal_delay + i * crystal_pace, attack.target_group, RootSpike.Look.CRYSTAL)
