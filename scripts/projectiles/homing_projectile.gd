class_name HomingProjectile
extends Projectile
## Slowly turns towards the nearest target, so it can be led around but not ignored.

## Radians per second.
@export var turn_speed := 1.6
@export var aim_height := 0.7


func _physics_process(delta: float) -> void:
	var target := _find_target()
	if target:
		var wanted := (target.global_position + Vector3.UP * aim_height - global_position).normalized()
		var angle := _direction.angle_to(wanted)
		if angle > 0.01:
			_direction = _direction.slerp(wanted, minf(turn_speed * delta / angle, 1.0)).normalized()
			_face_direction()
	super(delta)


func _find_target() -> Node3D:
	var nearest: Node3D = null
	for candidate: Node3D in get_tree().get_nodes_in_group(target_group):
		if nearest == null or global_position.distance_to(candidate.global_position) < global_position.distance_to(nearest.global_position):
			nearest = candidate
	return nearest
