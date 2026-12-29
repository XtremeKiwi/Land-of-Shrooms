class_name BigPuffAbility
extends CharacterAbility
## Pom blows himself up like a balloon. He bumps everyone away, hardly feels a thing,
## and floats down slowly. At the end he lets go of a cloud of spores.

const COLOR := Color(1.0, 0.93, 0.75)
const BUMP_INTERVAL := 0.4

@export var size := 1.9
@export var damage := 16.0
@export var radius := 2.5
@export var armor := 1.5
@export var hop := 9.0
@export var fall_speed := 3.0
@export var status: Status

var _time_to_bump := 0.0
var _tween: Tween = null


func _perform() -> void:
	player.can_dodge = false
	player.stats.add(StatsComponent.Stat.ARMOR, armor)
	player.velocity.y = hop
	_time_to_bump = 0.0
	_resize(size, 0.35)


func _process_active(delta: float) -> void:
	player.velocity.y = maxf(player.velocity.y, -fall_speed)
	_time_to_bump -= delta
	if _time_to_bump <= 0.0:
		_time_to_bump = BUMP_INTERVAL
		var bumped := WorldQuery.find_bodies(player, player.global_position + Vector3.UP * 0.8, radius).any(func(body: Node3D) -> bool:
			return body.is_in_group(AggressiveMob.GROUP))
		if bumped:
			Shockwave.spawn(player, radius, COLOR, 0.6)
			AttackComponent.hurt_area(player, player, player.global_position + Vector3.UP * 0.8, radius,
					scale_damage(damage), 15.0, AggressiveMob.GROUP)


func _finish() -> void:
	player.can_dodge = true
	player.stats.add(StatsComponent.Stat.ARMOR, -armor)
	_resize(1.0, 0.25)
	Shockwave.spawn(player, 3.6, COLOR)
	GroundZone.spawn(player, player.global_position, 3.4, 4.0, COLOR, scale_damage(damage * 0.4), status)


func _resize(factor: float, time: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(player.movement.model, "scale", Vector3.ONE * factor, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
