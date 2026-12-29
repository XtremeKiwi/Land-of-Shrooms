class_name WhirlAbility
extends CharacterAbility
## Morris spins like a top. He drags everyone nearby towards him and hits them again and again,
## and at the end he throws them all away.

const COLOR := Color(1.0, 0.82, 0.5)
const HIT_INTERVAL := 0.25
const TURNS_PER_SECOND := 3.2

@export var damage := 9.0
@export var radius := 3.2
@export var pull := 5.0
@export var armor := 1.0
@export var final_damage := 26.0
@export var final_knockback := 17.0

var _time_to_hit := 0.0

@onready var _rig: Node3D = player.get_node("Model/Rig")


func _perform() -> void:
	player.can_fight = false
	player.stats.add(StatsComponent.Stat.ARMOR, armor)
	_time_to_hit = 0.0


func _process_active(delta: float) -> void:
	_rig.rotation.y -= TAU * TURNS_PER_SECOND * delta
	_time_to_hit -= delta
	if _time_to_hit > 0.0:
		return
	_time_to_hit = HIT_INTERVAL
	Shockwave.spawn(player, radius, COLOR, 0.35)
	Sounds.play_at(Sounds.SWING, player, 0.85, -3.0)
	# Pushing less than nothing is pulling.
	AttackComponent.hurt_area(player, player, player.global_position + Vector3.UP * 0.6, radius, scale_damage(damage),
			-pull, AggressiveMob.GROUP)


func _finish() -> void:
	player.can_fight = true
	player.stats.add(StatsComponent.Stat.ARMOR, -armor)
	_rig.rotation.y = 0.0
	Shockwave.spawn(player, radius + 0.4, COLOR)
	AttackComponent.hurt_area(player, player, player.global_position + Vector3.UP * 0.6, radius + 0.4,
			scale_damage(final_damage), final_knockback, AggressiveMob.GROUP)
