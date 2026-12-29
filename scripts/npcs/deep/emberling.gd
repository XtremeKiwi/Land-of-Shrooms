class_name Emberling
extends AggressiveMob
## A little mushroom on fire. It runs with its friends and jumps at its target: a ring shows
## where it comes down. The ground burns there for a while, and also where it is defeated.

const FIRE := Color(1.0, 0.45, 0.12)

@export var jump_distance := 7.0
@export var pause := Vector2(1.0, 2.0)
@export var blast_radius := 1.5
@export var fire_time := 2.4
## The damage of the fire, as a share of the jump.
@export var fire_share := 0.3

var _time_left := randf_range(0.3, 1.2)
var _is_jumping := false


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	if _is_jumping:
		movement.move(Vector3.ZERO, false, delta)
		if _time_left <= 0.0 and is_on_floor():
			_land()
		return
	if _time_left <= 0.0 and is_on_floor() and chasing.distance_to(target) < jump_distance:
		_jump(target)
	else:
		follow(chasing.get_direction(), delta)


func _jump(target: Node3D) -> void:
	_is_jumping = true
	_time_left = 0.3
	leaping.leap_to(target.global_position)
	Sounds.play_at(Sounds.JUMP, self, 1.5)
	Shockwave.warn(self, target.global_position, blast_radius, 0.55)


func _land() -> void:
	_is_jumping = false
	_time_left = randf_range(pause.x, pause.y)
	Shockwave.spawn(self, blast_radius, FIRE)
	AttackComponent.hurt_area(self, self, global_position + Vector3.UP * 0.4, blast_radius, attack.damage, attack.knockback, attack.target_group)
	_burn_ground()


func _burn_ground() -> void:
	GroundZone.spawn_hostile(self, global_position, blast_radius * 0.8, fire_time, FIRE, ceili(attack.damage * fire_share))


func _die() -> void:
	_burn_ground()
	super()



func _wants_to_leap(target: Node3D) -> bool:
	return not _is_jumping and super(target)
