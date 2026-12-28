class_name ProjectileMotion
extends Node
## Base class for the ways a projectile can behave. Add one or more as children of a projectile.
## Extend it and override what you need.

enum Answer {
	NOTHING, ## The projectile does what it normally does.
	STAY, ## It was handled. The projectile goes on in the next step.
	PASS, ## The projectile goes straight through.
}

@onready var projectile: Projectile = get_parent()


## Override this. Called every physics frame, before the projectile moves.
func steer(_delta: float) -> void:
	pass


## Override this. The projectile touches a wall, the ground or something else that is solid.
func touch_solid() -> Answer:
	return Answer.NOTHING


## Override this. Called when the projectile ends, just before it is gone.
func end() -> void:
	pass


func find_enemy(distance: float) -> Node3D:
	return AggressiveMob.find_nearest_to(projectile, projectile.global_position, distance)
