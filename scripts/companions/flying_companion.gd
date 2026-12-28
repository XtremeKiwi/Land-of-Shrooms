class_name FlyingCompanion
extends Companion
## A companion that flies. It circles around enemies and dives at them,
## or shoots from above if its attack fires projectiles.

@export var circle_radius := 2.6
@export var height := 1.7

var _angle := randf() * TAU
var _time_to_dive := 0.0

@onready var flight: FlightComponent = $FlightComponent


func _behave(delta: float) -> void:
	if is_knocked_out:
		super(delta)
		return
	if following.leader == null:
		return
	if following.is_lost():
		place(following.leader.global_position + Vector3.UP * 1.5)
	chasing.get_direction()
	_time_to_dive -= delta
	var target := chasing.target
	if target and attack is ProjectileAttackComponent:
		_shoot_from_above(target, delta)
	elif target:
		_attack_from_above(target, delta)
	elif not _run_errand(delta):
		_angle += delta * 1.4
		var spot := following.leader.global_position + Vector3(sin(_angle) * circle_radius, height, cos(_angle) * circle_radius)
		_go_to(spot, movement.sprint_speed * 0.8, delta)


## Override this. Something to do while there is nobody to fight. Returns whether there is.
func _run_errand(_delta: float) -> bool:
	return false


func _attack_from_above(target: Node3D, delta: float) -> void:
	_angle += delta * 2.6
	var is_diving := _time_to_dive <= 0.0
	var spot := target.global_position + Vector3.UP * 0.6
	if not is_diving:
		spot += Vector3(sin(_angle) * circle_radius, height, cos(_angle) * circle_radius)
	_go_to(spot, movement.sprint_speed * (1.5 if is_diving else 1.0), delta)
	if is_diving and global_position.distance_to(target.global_position) < attack.attack_range:
		if attack.attack(self, chasing.direction_to(target)):
			_time_to_dive = attack.cooldown


## Stays near its leader, so that it does not wander off into danger.
func _shoot_from_above(target: Node3D, delta: float) -> void:
	_angle += delta
	var leader := following.leader.global_position
	var way := (target.global_position - leader).limit_length(1.5)
	flight.fly_to(leader + way + Vector3(sin(_angle) * circle_radius, height, cos(_angle) * circle_radius), movement.sprint_speed, delta)
	movement.turn_towards(chasing.direction_to(target), delta)
	if (attack as ProjectileAttackComponent).has_clear_shot(self, target):
		attack.attack(self, target.global_position - global_position)


func _go_to(spot: Vector3, speed: float, delta: float) -> void:
	flight.fly_to(spot, speed, delta)
	movement.turn_towards(Vector3(velocity.x, 0.0, velocity.z), delta)
