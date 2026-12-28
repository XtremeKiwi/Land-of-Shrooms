class_name CrawlMotion
extends ProjectileMotion
## Runs over the ground towards the nearest enemy, and jumps at one that flies.

@export var height := 0.25
@export var turn_speed := 5.0
@export var distance := 16.0
## Goes under walls and rocks instead of turning back.
@export var is_underground := false
## Little hops, in meters.
@export var hop := 0.0

@export_group("Jumping at flyers")
## Something this high above the ground has to be jumped at.
@export var jump_from_height := 0.8
@export var jump_distance := 4.5
## How fast it covers that distance, in m/s.
@export var jump_speed := 11.0

const JUMP_GRAVITY := 22.0

var _time := randf() * TAU
var _run_speed := 0.0
var _is_jumping := false
var _velocity := Vector3.ZERO
var _time_to_jump := 0.0


func steer(delta: float) -> void:
	_time += delta
	_time_to_jump -= delta
	if _is_jumping:
		_fly_on(delta)
		return
	var direction := projectile.get_direction()
	direction.y = 0.0
	var enemy := find_enemy(distance)
	if enemy:
		if _can_jump_at(enemy):
			_jump_at(enemy)
			return
		var wanted := enemy.global_position - projectile.global_position
		wanted.y = 0.0
		if wanted.length() > 0.1:
			direction = direction.normalized().slerp(wanted.normalized(), minf(turn_speed * delta, 1.0))
	projectile.turn_to(direction.normalized() if direction else Vector3.FORWARD)
	var ground: Variant = WorldQuery.find_ground(projectile, projectile.global_position + Vector3.UP * 0.6, 12.0)
	if ground != null:
		projectile.global_position.y = ground.y + height + absf(sin(_time * 9.0)) * hop


func _can_jump_at(enemy: Node3D) -> bool:
	if _time_to_jump > 0.0:
		return false
	var offset := enemy.global_position - projectile.global_position
	return offset.y + height > jump_from_height and Vector2(offset.x, offset.z).length() < jump_distance


## In an arc to where the enemy will be when it gets there.
func _jump_at(enemy: Node3D) -> void:
	var goal := enemy.global_position + Vector3.UP * 0.4
	var time := clampf(projectile.global_position.distance_to(goal) / jump_speed, 0.16, 0.6)
	if enemy is CharacterBody3D:
		goal += enemy.velocity * time
	_velocity = (goal - projectile.global_position) / time + Vector3.UP * JUMP_GRAVITY * time / 2.0
	_run_speed = projectile.speed
	_is_jumping = true
	_apply_jump()


func _fly_on(delta: float) -> void:
	_velocity.y -= JUMP_GRAVITY * delta
	var ground: Variant = WorldQuery.find_ground(projectile, projectile.global_position + Vector3.UP * 0.6, 12.0)
	if _velocity.y < 0.0 and ground != null and projectile.global_position.y <= ground.y + height + 0.1:
		_is_jumping = false
		_time_to_jump = 0.35
		projectile.speed = _run_speed
		projectile.turn_to(Vector3(_velocity.x, 0.0, _velocity.z).normalized())
		return
	_apply_jump()


func _apply_jump() -> void:
	projectile.speed = _velocity.length()
	projectile.turn_to(_velocity.normalized())


func touch_solid() -> Answer:
	if _is_jumping:
		return Answer.PASS
	if is_underground:
		return Answer.PASS
	var normal := WorldQuery.find_normal(projectile, projectile.global_position, projectile.radius * 1.2)
	if absf(normal.y) < 0.6 and normal != Vector3.ZERO and normal.dot(projectile.get_direction()) < 0.0:
		projectile.turn_to(projectile.get_direction().bounce(Vector3(normal.x, 0.0, normal.z).normalized()))
		return Answer.STAY
	return Answer.PASS
