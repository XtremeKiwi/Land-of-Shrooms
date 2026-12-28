class_name ProjectileAttackComponent
extends AttackComponent
## An attack that fires projectiles. attack_range is how far they fly,
## and arc is how far to each side it looks for something to aim at.

## Emitted for every projectile, so the weapon can listen to what happens to it.
signal fired(projectile: Projectile)

@export var projectile_scene: PackedScene
## If there are any, every shot is a random one of these and the one above.
@export var other_scenes: Array[PackedScene] = []
@export var speed := 28.0
@export var count := 1
## Total angle between the first and the last projectile, in degrees. 360 fires all around.
@export_range(0.0, 360.0) var spread := 0.0
## How many targets one projectile can go through before it stops.
@export var pierce := 0
## If above 0, projectiles explode and hurt everything this close.
@export var explosion_radius := 0.0

## How well it aims ahead of a moving target. 0 aims at where it is now, 1 at where it will be.
@export_range(0.0, 1.0) var prediction := 0.0

## Where projectiles start, and where they are aimed at, above the feet.
const FIRE_HEIGHT := 1.0
const TARGET_HEIGHT := 0.45


func _get_default_sound() -> SoundEffect:
	return Sounds.LAUNCH if explosion_radius > 0.0 else Sounds.SHOOT


func _get_sound_lead() -> float:
	return 0.0


func _hit_targets() -> void:
	var origin := _attacker.global_position + Vector3.UP * FIRE_HEIGHT
	var aim := _find_aim(origin)
	for i in count:
		var angle := 0.0
		if spread >= 360.0:
			angle = TAU * i / count
		elif count > 1:
			angle = deg_to_rad(lerpf(-spread, spread, float(i) / (count - 1)) / 2.0)
		_fire(origin, aim.rotated(Vector3.UP, angle))


## Fires all around at once, without aiming or waiting. For example when the attacker dies.
func fire_ring(attacker: Node3D, projectile_count: int, rise: float) -> void:
	_attacker = attacker
	_play_sound()
	for i in projectile_count:
		var direction := Vector3(0.0, rise, -1.0).rotated(Vector3.UP, TAU * i / projectile_count)
		_fire(attacker.global_position + Vector3.UP * FIRE_HEIGHT, direction.normalized())


func describe(attacker: Node3D) -> String:
	var text := super(attacker)
	if pierce > 0:
		text += ", pierces"
	if explosion_radius > 0.0:
		text += ", explodes (%.1f m)" % explosion_radius
	return text


func _describe_damage(attacker: Node3D) -> String:
	return "%d x %s" % [count, super(attacker)] if count > 1 else super(attacker)


## Whether nothing solid is between the attacker and the target.
func has_clear_shot(attacker: Node3D, target: Node3D) -> bool:
	var origin := attacker.global_position + Vector3.UP * FIRE_HEIGHT
	var query := PhysicsRayQueryParameters3D.create(origin, target.global_position + Vector3.UP * TARGET_HEIGHT)
	if attacker is CollisionObject3D:
		query.exclude = [attacker.get_rid()]
	query.collision_mask &= ~Pot.LAYER
	var hit := attacker.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == target or hit.collider is CharacterBody3D


func _pick_scene() -> PackedScene:
	var choice := randi_range(-1, other_scenes.size() - 1)
	return projectile_scene if choice < 0 else other_scenes[choice]


func _fire(origin: Vector3, direction: Vector3) -> void:
	var projectile: Projectile = _pick_scene().instantiate()
	projectile.damage = get_damage()
	projectile.knockback = knockback
	projectile.speed = speed
	projectile.distance_left = attack_range
	projectile.pierce = pierce
	projectile.explosion_radius = explosion_radius
	projectile.target_group = target_group
	_attacker.get_parent().add_child(projectile)
	projectile.launch(_attacker, origin, direction)
	fired.emit(projectile)


## Helps a little with aiming: if something worth hitting is within half the arc of the aim,
## returns the exact direction to it. Otherwise returns the aim itself.
func _find_aim(origin: Vector3) -> Vector3:
	var best := _aim
	var best_angle := deg_to_rad(arc / 2.0)
	for target in WorldQuery.find_bodies(_attacker, origin, attack_range):
		if not _is_worth_aiming_at(target):
			continue
		var to_target := (_predict(target, origin) + Vector3.UP * TARGET_HEIGHT - origin).normalized()
		var angle := to_target.angle_to(_aim)
		if angle < best_angle and has_clear_shot(_attacker, target):
			best_angle = angle
			best = to_target
	return best


## Where the target will be when the projectile gets there.
func _predict(target: Node3D, origin: Vector3) -> Vector3:
	if prediction <= 0.0 or target is not CharacterBody3D:
		return target.global_position
	# Jumps are too short to aim at.
	var walk := Vector3(target.velocity.x, 0.0, target.velocity.z) * prediction
	var spot := target.global_position
	# The distance changes while the target moves, so the second guess is better than the first.
	for i in 2:
		spot = target.global_position + walk * origin.distance_to(spot) / speed
	return spot


## Without a target group, only aim at things that can fight back, not at harmless animals.
func _is_worth_aiming_at(target: Node3D) -> bool:
	if AttackComponent.are_friends(_attacker, target):
		return false
	if target_group:
		return target.is_in_group(target_group)
	return target.is_in_group(AggressiveMob.GROUP) or Component.find(target, AttackComponent) != null
