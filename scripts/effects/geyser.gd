class_name Geyser
extends Node3D
## Lava that shoots out of the ground. The spot glows and a ring shows how wide it gets, in time to step aside.

const COLOR := Color(1.0, 0.45, 0.12)
const HEIGHT := 5.0
const STAY_TIME := 0.4


static func erupt(attacker: Node3D, spot: Vector3, radius: float, damage: int, delay: float, target_group: StringName) -> void:
	var geyser := Geyser.new()
	attacker.get_parent().add_child(geyser)
	geyser.global_position = WorldQuery.to_ground(geyser, spot)
	geyser._start(attacker, radius, damage, delay, target_group)


func _start(attacker: Node3D, radius: float, damage: int, delay: float, target_group: StringName) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Shockwave.announce(self, radius, delay)
	var spot := _add_part(_get_pool(), Vector3(0.05, 1.0, 0.05))
	var column := _add_part(_get_column(), Vector3(radius * 0.75, 0.02, radius * 0.75))
	column.hide()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(spot, "scale", Vector3(radius, 1.0, radius) * 0.8, delay)
	tween.tween_callback(column.show)
	tween.tween_callback(_hurt.bind(attacker, radius, damage, target_group))
	tween.tween_property(column, "scale:y", 1.0, 0.1).set_ease(Tween.EASE_OUT)
	tween.tween_interval(STAY_TIME)
	tween.tween_property(column, "scale", Vector3(0.05, 0.4, 0.05), 0.2)
	tween.parallel().tween_property(spot, "scale", Vector3(0.05, 1.0, 0.05), 0.3)
	tween.tween_callback(queue_free)


func _add_part(mesh: Mesh, stretch: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.scale = stretch
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
	return part


func _hurt(attacker: Variant, radius: float, damage: int, target_group: StringName) -> void:
	Shockwave.spawn(self, radius, COLOR, 0.1, 0.25)
	Sounds.play_at(Sounds.LAUNCH, self, 0.8, -3.0)
	if is_instance_valid(attacker):
		AttackComponent.hurt_area(attacker, self, global_position + Vector3.UP * 0.5, radius, damage, 7.0, target_group)


static var _pool: ArrayMesh = null
static var _column: ArrayMesh = null


static func _get_pool() -> ArrayMesh:
	if _pool == null:
		var shape := ShapeBuilder.new()
		shape.add(ShapeBuilder.cone(1.0, 1.0, 0.05, 20, 0), ShapeBuilder.at(Vector3.UP * 0.06), COLOR)
		_pool = shape.build(1.6)
	return _pool


## Wide at the foot, and with drops at the top.
static func _get_column() -> ArrayMesh:
	if _column == null:
		var shape := ShapeBuilder.new()
		shape.faceted = true
		shape.add(ShapeBuilder.cone(0.42, 0.95, HEIGHT * 0.5, 9, 1), ShapeBuilder.at(Vector3.UP * HEIGHT * 0.25), COLOR, 0.1)
		shape.add(ShapeBuilder.cone(0.6, 0.42, HEIGHT * 0.4, 9, 1), ShapeBuilder.at(Vector3.UP * HEIGHT * 0.7), COLOR.lightened(0.25), 0.1)
		for i in 9:
			var out := Vector3.FORWARD.rotated(Vector3.UP, i * 2.4)
			shape.add(ShapeBuilder.ball(6, 4),
					ShapeBuilder.at(out * (0.4 + 0.06 * i) + Vector3.UP * HEIGHT * (0.82 + 0.03 * (i % 4)),
					Vector3.ONE * (0.3 - 0.015 * i)), COLOR.lightened(0.4))
		_column = shape.build(1.5)
	return _column
