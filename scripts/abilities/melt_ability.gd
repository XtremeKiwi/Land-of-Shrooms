class_name MeltAbility
extends CharacterAbility
## Inky melts into a puddle of ink. Nothing can hurt him in there, he is faster,
## and everyone he flows under is hurt and gets stuck.

const INK := Color(0.16, 0.13, 0.28)
const HIT_INTERVAL := 0.3

@export var damage := 14.0
@export var radius := 1.7
@export var speed_bonus := 0.35
@export var status: Status

var _time_to_hit := 0.0
var _puddle: MeshInstance3D = null
var _tween: Tween = null


func _perform() -> void:
	player.can_fight = false
	player.health.invulnerable = true
	player.stats.add(StatsComponent.Stat.MOVE_SPEED, speed_bonus)
	_puddle = MeshInstance3D.new()
	_puddle.mesh = ShapeBuilder.ball(24, 6)
	_puddle.material_override = Materials.plain(INK, 0.15)
	_puddle.scale = Vector3(0.1, 0.05, 0.1)
	_puddle.position.y = 0.08
	player.add_child(_puddle)
	create_tween().tween_property(_puddle, "scale", Vector3(1.0, 0.12, 1.0), 0.2)
	_squash(Vector3(1.5, 0.04, 1.5), 0.18)
	Shockwave.spawn(player, radius, INK)


func _process_active(delta: float) -> void:
	# A dodge would take this away.
	player.health.invulnerable = true
	_time_to_hit -= delta
	if _time_to_hit > 0.0:
		return
	_time_to_hit = HIT_INTERVAL
	for body in WorldQuery.find_bodies(player, player.global_position + Vector3.UP * 0.4, radius):
		if body.is_in_group(AggressiveMob.GROUP):
			AttackComponent.hurt(player, body, scale_damage(damage), 0.0, player.global_position)
			StatusComponent.give(body, status, player)


func _finish() -> void:
	player.can_fight = true
	player.health.invulnerable = false
	player.stats.add(StatsComponent.Stat.MOVE_SPEED, -speed_bonus)
	_puddle.queue_free()
	_squash(Vector3.ONE, 0.22)
	Shockwave.spawn(player, 2.6, INK)
	AttackComponent.hurt_area(player, player, player.global_position + Vector3.UP * 0.4, 2.6,
			scale_damage(damage * 2.0), 8.0, AggressiveMob.GROUP)


func _squash(size: Vector3, time: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(player.movement.model, "scale", size,
			time).set_trans(Tween.TRANS_BACK if size == Vector3.ONE else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
