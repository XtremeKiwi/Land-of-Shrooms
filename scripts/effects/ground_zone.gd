class_name GroundZone
extends Node3D
## A patch on the ground that hurts, changes or heals whoever stands in it.

const TICK := 0.4

var _owner: Node3D = null
var _radius := 2.0
var _time_left := 3.0
var _damage_per_tick := 0
var _heal_per_tick := 0
var _status: Status = null
## Who it hurts.
var _target_group := AggressiveMob.GROUP
var _time_to_tick := 0.0


## Enemies in it are hurt and get the status. Friends in it are healed.
static func spawn(zone_owner: Node3D, spot: Vector3, radius: float, duration: float, color: Color, damage := 0, status: Status = null, heal := 0) -> void:
	var zone := GroundZone.new()
	zone._owner = zone_owner
	zone._radius = radius
	zone._time_left = duration
	zone._damage_per_tick = damage
	zone._status = status
	zone._heal_per_tick = heal
	zone_owner.get_parent().add_child(zone)
	var ground: Variant = WorldQuery.find_ground(zone, spot + Vector3.UP * 0.5)
	zone.global_position = ground if ground != null else spot
	zone._build(color)


## One that hurts the player and companions instead.
static func spawn_hostile(zone_owner: Node3D, spot: Vector3, radius: float, duration: float, color: Color, damage: int, status: Status = null) -> void:
	var zone := GroundZone.new()
	zone._status = status
	zone._owner = zone_owner
	zone._radius = radius
	zone._time_left = duration
	zone._damage_per_tick = damage
	zone._target_group = AttackComponent.ALLIES
	zone_owner.get_parent().add_child(zone)
	var ground: Variant = WorldQuery.find_ground(zone, spot + Vector3.UP * 0.5)
	zone.global_position = ground if ground != null else spot
	zone._build(color)


func _build(color: Color) -> void:
	var patch := MeshInstance3D.new()
	patch.mesh = _get_mesh()
	var material := Materials.glowing(Color(color, 0.42), 0.7)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch)
	scale = Vector3(0.2, 1.0, 0.2)
	create_tween().tween_property(self, "scale", Vector3(_radius, 1.0, _radius), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static var _mesh: ArrayMesh = null

## A flat disc with blobs around it. Built once and then shared.
static func _get_mesh() -> ArrayMesh:
	if _mesh == null:
		var shape := ShapeBuilder.new()
		shape.add(ShapeBuilder.cone(1.0, 1.0, 0.06, 28), ShapeBuilder.at(Vector3.UP * 0.07), Color.WHITE)
		for i in 7:
			var angle := TAU * i / 7.0
			shape.add(ShapeBuilder.ball(8, 4), ShapeBuilder.at(Vector3(sin(angle) * 0.75, 0.05, cos(angle) * 0.75), Vector3(0.28, 0.1, 0.28)), Color.WHITE)
		_mesh = shape.build()
	return _mesh


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		set_physics_process(false)
		var tween := create_tween()
		tween.tween_property(self, "scale", Vector3(0.05, 1.0, 0.05), 0.25)
		tween.tween_callback(queue_free)
		return
	_time_to_tick -= delta
	if _time_to_tick > 0.0:
		return
	_time_to_tick = TICK
	for body in WorldQuery.find_bodies(self, global_position + Vector3.UP * 0.4, _radius):
		if body.is_in_group(_target_group):
			_affect(body)
		elif _heal_per_tick > 0 and body.is_in_group(AttackComponent.ALLIES):
			(Component.find(body, HealthComponent) as HealthComponent).heal(_heal_per_tick)


func _affect(body: Node3D) -> void:
	var source: Node3D = _owner if is_instance_valid(_owner) else null
	if _damage_per_tick > 0:
		AttackComponent.hurt(source, body, _damage_per_tick, 0.0, global_position)
	StatusComponent.give(body, _status, source, _damage_per_tick)
