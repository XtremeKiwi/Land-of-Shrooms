class_name Sprout
extends Node3D
## A small plant that shoots at the nearest enemy for a while, and then withers.

@export var projectile_scene: PackedScene
@export var interval := 0.7
@export var distance := 15.0
@export var speed := 24.0

var _owner: Node3D = null
var _damage := 5
var _time_left := 8.0
var _time_to_shot := 0.5

@onready var head: Node3D = $Head


func grow(sprout_owner: Node3D, spot: Vector3, damage: int, duration: float) -> void:
	_owner = sprout_owner
	_damage = damage
	_time_left = duration
	var ground: Variant = WorldQuery.find_ground(self, spot + Vector3.UP * 0.5)
	global_position = ground if ground != null else spot
	scale = Vector3.ONE * 0.1
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0 or not is_instance_valid(_owner):
		set_physics_process(false)
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector3.ONE * 0.05, 0.3)
		tween.tween_callback(queue_free)
		return
	var enemy := AggressiveMob.find_nearest_to(self, global_position, distance)
	if enemy == null:
		return
	var way := enemy.global_position + Vector3.UP * 0.5 - head.global_position
	head.rotation.y = atan2(-way.x, -way.z)
	_time_to_shot -= delta
	if _time_to_shot <= 0.0:
		_time_to_shot = interval
		Projectile.shoot(projectile_scene, _owner, head.global_position, way.normalized(), _damage, speed, distance * 1.3)
