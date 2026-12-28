class_name TouchAttackComponent
extends AttackComponent
## Hurts everything it touches for as long as the wind-up lasts, each target once.
## For creatures that ram, roll or dive into someone.


## Starts to hurt for a certain time.
func touch(attacker: Node3D, direction: Vector3, duration: float) -> void:
	_cooldown_left = 0.0
	windup = duration
	attack(attacker, direction)


## It hurts from the start, so it is heard from the start.
func _get_sound_lead() -> float:
	return INF


func _physics_process(delta: float) -> void:
	if is_winding_up and is_instance_valid(_attacker):
		_hit_targets()
	super(delta)
