class_name Dandelion
extends Flyer
## Drifts through the air at a distance and lets go of seeds that slowly follow their target.
## When it is defeated, all its seeds fly out at once.

@export var drift_height := 1.6
@export var burst_count := 9

@onready var keeping_distance: KeepDistanceComponent = $KeepDistanceComponent


func _fly(target: Node3D, delta: float) -> void:
	var to_target := chasing.direction_to(target)
	var distance := chasing.distance_to(target)
	var direction := keeping_distance.get_direction(to_target, distance, delta)
	if keeping_distance.is_too_far(distance):
		direction = to_target
	var spot := global_position + direction * 2.0
	spot.y = target.global_position.y + drift_height
	flight.fly_to(spot, movement.sprint_speed, delta)
	movement.turn_towards(to_target, delta)
	attack.attack(self, target.global_position - global_position)


func _die() -> void:
	(attack as ProjectileAttackComponent).fire_ring(self, burst_count, 0.35)
	super()
