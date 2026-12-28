class_name SeedCluster
extends Node3D
## Grows on a creature. When it is ripe it bursts, much harder with every extra seed.

const COLOR := Color(0.95, 0.6, 1.0)
const MAX_SEEDS := 5

## Seconds without a new seed until it bursts.
@export var ripening_time := 1.3
## The damage is this share of one shot, times the number of seeds squared.
@export var burst_share := 0.45

var _attacker: Node3D = null
var _target: Node3D = null
var _damage := 0
var _seeds := 0
var _time_left := 0.0


func follow(attacker: Node3D, target: Node3D) -> void:
	_attacker = attacker
	_target = target
	global_position = target.global_position + Vector3.UP


func add_seed(damage: int) -> void:
	_damage = damage
	_seeds += 1
	_time_left = 0.15 if _seeds >= MAX_SEEDS else ripening_time
	create_tween().tween_property(self, "scale", Vector3.ONE * (0.5 + 0.35 * _seeds), 0.12)


func _physics_process(delta: float) -> void:
	_time_left -= delta
	# It bursts early when its creature dies, which can take others along.
	var is_alive := is_instance_valid(_target) and not _target.is_queued_for_deletion()
	if is_alive:
		global_position = _target.global_position + Vector3.UP
	if _time_left <= 0.0 or not is_alive:
		_burst()


func _burst() -> void:
	var radius := 1.4 + 0.3 * _seeds
	Shockwave.spawn(self, radius, COLOR, 0.0)
	Sounds.play_explosion(self, radius)
	if is_instance_valid(_attacker):
		AttackComponent.hurt_area(_attacker, self, global_position, radius, roundi(_damage * burst_share * _seeds * _seeds), 3.0)
	queue_free()
