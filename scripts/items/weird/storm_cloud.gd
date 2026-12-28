class_name StormCloud
extends Node3D
## Hangs in the air and strikes a random enemy below it every now and then.

const BOLT_COLOR := Color(0.75, 0.9, 1.0)

@export var height := 3.4
@export var radius := 3.6
@export var interval := 0.5
@export var duration := 5.0

var _attacker: Node3D = null
var _damage := 0
var _time_to_strike := 0.3


func gather(attacker: Node3D, spot: Vector3, damage: int) -> void:
	_attacker = attacker
	_damage = damage
	var ground: Variant = WorldQuery.find_ground(self, spot)
	global_position = (ground if ground != null else spot) + Vector3.UP * height
	scale = Vector3.ONE * 0.1
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Strikes everything below at once and disappears.
func discharge(damage: int) -> void:
	for target in _find_targets():
		_strike(target, damage)
	Shockwave.spawn(self, radius, BOLT_COLOR, -height + 0.1)
	_vanish()


func _physics_process(delta: float) -> void:
	duration -= delta
	_time_to_strike -= delta
	if duration <= 0.0:
		_vanish()
	elif _time_to_strike <= 0.0:
		_time_to_strike = interval
		var targets := _find_targets()
		if targets:
			_strike(targets.pick_random(), _damage)


func _find_targets() -> Array[Node3D]:
	if not is_instance_valid(_attacker):
		return []
	return WorldQuery.find_bodies(self, global_position + Vector3.DOWN * height * 0.7, radius).filter(func(body: Node3D) -> bool:
		return body.is_in_group(AggressiveMob.GROUP))


func _strike(target: Node3D, damage: int) -> void:
	var bolt := Node3D.new()
	get_parent().add_child(bolt)
	bolt.global_position = target.global_position
	bolt.add_child(Rope.create(self, BOLT_COLOR, 0.07))
	Sounds.play_at(Sounds.ZAP, bolt, 0.9)
	bolt.create_tween().tween_callback(bolt.queue_free).set_delay(0.09)
	AttackComponent.hurt(_attacker, target, damage, 0.0, global_position)


func _vanish() -> void:
	set_physics_process(false)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, 0.2)
	tween.tween_callback(queue_free)
