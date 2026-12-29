class_name Projectile
extends Node3D
## Flies straight ahead and hurts what it hits. The attack that fires it sets its values.
## Extend it and override the _hit functions for projectiles that do something else.

## All projectiles that are in the air.
const GROUP := &"projectiles"

signal hit(target: Node3D)
## Emitted when it ends. It touched something unless it flew as far as it could.
signal landed(spot: Vector3, touched_something: bool)

## Size of the part that hits things.
@export var radius := 0.2
## Turns per second around its flight direction or, for thrown things, end over end.
@export var tumble := 0.0
@export var explosion_color := Color(1.0, 0.5, 0.15)

var damage := 10
var knockback := 3.0
var speed := 25.0
var distance_left := 20.0
var pierce := 0
var explosion_radius := 0.0
var target_group := &""

var _attacker: Node3D = null
## Remembered, because the attacker may be gone when the projectile lands.
var _is_from_ally := false
var _direction := Vector3.FORWARD
var _already_hit: Array[Node3D] = []

var _motions: Array[ProjectileMotion] = []
var _is_finished := false

@onready var visual: Node3D = $Visual


## Fires one from anywhere, without an attack.
static func shoot(scene: PackedScene, attacker: Node3D, origin: Vector3, direction: Vector3, shot_damage: int,
		shot_speed: float, distance: float) -> Projectile:
	var projectile: Projectile = scene.instantiate()
	projectile.damage = shot_damage
	projectile.speed = shot_speed
	projectile.distance_left = distance
	projectile.target_group = AggressiveMob.GROUP if attacker.is_in_group(AttackComponent.ALLIES) else AttackComponent.ALLIES
	attacker.get_parent().add_child(projectile)
	projectile.launch(attacker, origin, direction)
	return projectile


func _ready() -> void:
	add_to_group(GROUP)
	for child in get_children():
		if child is ProjectileMotion:
			_motions.append(child)


func launch(attacker: Node3D, origin: Vector3, direction: Vector3) -> void:
	_attacker = attacker
	_is_from_ally = attacker.is_in_group(AttackComponent.ALLIES)
	_direction = direction.normalized()
	global_position = origin
	_face_direction()
	reset_physics_interpolation()


func _face_direction() -> void:
	look_at(global_position + _direction, Vector3.UP if absf(_direction.y) < 0.99 else Vector3.RIGHT)


func _physics_process(delta: float) -> void:
	visual.rotate_x(-tumble * TAU * delta)
	for motion in _motions:
		motion.steer(delta)
		if _is_finished:
			return
	# Move in small steps, so fast projectiles cannot skip over something thin.
	var way := minf(speed * delta, distance_left)
	distance_left -= way
	# At least once, also when something else moves it.
	while true:
		var step := minf(way, radius)
		way -= step
		global_position += _direction * step
		if _check_hits():
			return
		if way <= 0.0:
			break
	if distance_left <= 0.0:
		_finish()


## Returns true if the projectile stopped.
func _check_hits() -> bool:
	for target in WorldQuery.find_bodies(self, global_position, radius):
		if _is_finished:
			return true
		if target == _attacker or target in _already_hit or _is_friend(target):
			continue
		var health: HealthComponent = Component.find(target, HealthComponent)
		if health == null:
			if _hit_solid():
				return true
			continue
		if not AttackComponent.is_target(target, target_group):
			continue
		# A dodge lets it pass, and so does someone who is already down.
		if health.invulnerable or health.is_dead():
			continue
		_already_hit.append(target)
		if _hit_creature(target):
			return true
	return false


## Override this. Returns true if the projectile should not move on in this step.
func _hit_solid() -> bool:
	for motion in _motions:
		var answer := motion.touch_solid()
		if answer != ProjectileMotion.Answer.NOTHING:
			return answer == ProjectileMotion.Answer.STAY
	_finish()
	return true


## Override this. Returns true if the projectile should not move on in this step.
func _hit_creature(target: Node3D) -> bool:
	if explosion_radius <= 0.0:
		_hurt(target)
		pierce -= 1
	if explosion_radius > 0.0 or pierce < 0:
		_finish()
		return true
	return false


func _hurt(target: Node3D) -> void:
	AttackComponent.hurt(_get_attacker(), target, damage, knockback, global_position - _direction)
	hit.emit(target)


## Ends it here. Motions can call this.
func finish() -> void:
	if not _is_finished:
		_finish()


func get_direction() -> Vector3:
	return _direction


func turn_to(direction: Vector3) -> void:
	_direction = direction
	_face_direction()


## Lets it hit the same targets again.
func forget_hits() -> void:
	_already_hit.clear()


## From now on only this motion counts.
func keep_only(motion: ProjectileMotion) -> void:
	_motions = [motion]


func get_thrower() -> Node3D:
	return _get_attacker()


func spawn_other(scene: PackedScene, origin: Vector3, direction: Vector3, other_damage: int, other_speed: float, distance: float) -> void:
	if _get_attacker():
		shoot(scene, _attacker, origin, direction, other_damage, other_speed, distance)


## Turns an enemy's projectile around. It belongs to somebody else from now on.
func send_back(new_owner: Node3D, direction: Vector3) -> void:
	if _is_from_ally == new_owner.is_in_group(AttackComponent.ALLIES):
		return
	_attacker = new_owner
	_is_from_ally = not _is_from_ally
	target_group = AggressiveMob.GROUP if _is_from_ally else AttackComponent.ALLIES
	damage *= 2
	distance_left = 30.0
	forget_hits()
	turn_to(direction)


func _finish() -> void:
	_is_finished = true
	for motion in _motions:
		motion.end()
	if explosion_radius > 0.0:
		Shockwave.spawn(self, explosion_radius, explosion_color)
		Sounds.play_explosion(self, explosion_radius)
		for target in WorldQuery.find_bodies(self, global_position, explosion_radius):
			if target != _attacker and not _is_friend(target) and AttackComponent.is_target(target, target_group):
				AttackComponent.hurt(_get_attacker(), target, damage, knockback, global_position)
	landed.emit(global_position, distance_left > 0.0)
	queue_free()


func _is_friend(target: Node3D) -> bool:
	return _is_from_ally and target.is_in_group(AttackComponent.ALLIES)


## The attacker may have died while the projectile was in the air.
func _get_attacker() -> Node3D:
	return _attacker if is_instance_valid(_attacker) else null
