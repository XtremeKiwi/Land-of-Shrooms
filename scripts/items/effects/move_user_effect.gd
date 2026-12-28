class_name MoveUserEffect
extends AttackEffect
## Throws the user around.

enum Way {
	BACK, ## Away from where they aim, also up and down.
	FORWARD,
	UP,
	TO_SPOT, ## Straight to where it happened.
}

@export var way := Way.BACK
@export var strength := 12.0


func _happen(user: Node3D, _target: Node3D, spot: Vector3) -> void:
	var movement: MovementComponent = Component.find(user, MovementComponent)
	if movement == null:
		return
	match way:
		Way.UP:
			user.velocity.y = strength
		Way.TO_SPOT:
			Shockwave.spawn(user, 1.2, Color(0.8, 0.6, 1.0), 0.8)
			user.global_position = spot + Vector3.UP * 0.2
			user.velocity = Vector3.ZERO
			user.reset_physics_interpolation()
			Shockwave.spawn(user, 1.2, Color(0.8, 0.6, 1.0), 0.8)
		_:
			var push := attack.get_aim() * strength * (1.0 if way == Way.FORWARD else -1.0)
			movement.push(Vector3(push.x, maxf(push.y, 0.0), push.z))


func describe() -> String:
	return ["Pushes you back", "Pulls you forward", "Throws you up", "Takes you there"][way]
