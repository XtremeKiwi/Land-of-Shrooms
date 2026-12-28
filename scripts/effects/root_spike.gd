class_name RootSpike
extends Node3D
## A thorny root, or a crystal, that shoots out of the ground. A ring shows where, in time to step aside.

enum Look { ROOT, CRYSTAL }

const COLOR := Color(0.5, 0.75, 0.25)
const CRYSTAL_COLOR := Color(0.45, 0.85, 1.0)
const HEIGHT := 2.6
const STAY_TIME := 0.45


static func erupt(attacker: Node3D, spot: Vector3, radius: float, damage: int, delay: float, target_group: StringName, look := Look.ROOT) -> void:
	var root := RootSpike.new()
	root._look = look
	attacker.get_parent().add_child(root)
	var ground: Variant = WorldQuery.find_ground(root, spot + Vector3.UP * 3.0)
	root.global_position = ground if ground != null else spot
	root._start(attacker, radius, damage, delay, target_group)


var _look := Look.ROOT


func _start(attacker: Node3D, radius: float, damage: int, delay: float, target_group: StringName) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Red only means danger for the player.
	var is_friendly := target_group == AggressiveMob.GROUP
	Shockwave.spawn(self, radius, CRYSTAL_COLOR if is_friendly else Boss.WARNING_COLOR, 0.12, delay, false)
	var spike := MeshInstance3D.new()
	spike.mesh = _build_mesh() if _look == Look.ROOT else NatureShapes.get_mesh(NatureShapes.Kind.CRYSTAL_SPIRES, randi())
	spike.scale = Vector3(radius * 0.7, HEIGHT / 2.6, radius * 0.7) if _look == Look.ROOT else Vector3(radius * 0.62, 0.5, radius * 0.62)
	spike.position.y = -HEIGHT - 0.3
	spike.rotation.y = randf() * TAU
	add_child(spike)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(delay)
	tween.tween_callback(_hurt.bind(attacker, radius, damage, target_group))
	tween.tween_property(spike, "position:y", -0.1, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(STAY_TIME)
	tween.tween_property(spike, "position:y", -HEIGHT - 0.3, 0.3).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


func _hurt(attacker: Variant, radius: float, damage: int, target_group: StringName) -> void:
	Shockwave.spawn(self, radius, COLOR if _look == Look.ROOT else CRYSTAL_COLOR, 0.1, 0.25)
	Sounds.play_at(Sounds.LAUNCH, self, 1.3, -4.0)
	if is_instance_valid(attacker):
		AttackComponent.hurt_area(attacker, self, global_position + Vector3.UP * 0.5, radius, damage, 7.0, target_group)


static var _mesh: ArrayMesh = null

## Three crooked thorns. Built once and then shared.
static func _build_mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var shape := ShapeBuilder.new()
	shape.faceted = true
	var bark := Color(0.33, 0.42, 0.18)
	for thorn: Array in [[Vector3.ZERO, Vector3(0.12, 1.4, 0.0), Vector3(-0.1, 2.6, 0.1), 0.34],
			[Vector3(0.45, 0.0, 0.2), Vector3(0.7, 0.8, 0.3), Vector3(0.75, 1.5, 0.2), 0.22],
			[Vector3(-0.4, 0.0, -0.25), Vector3(-0.65, 0.7, -0.4), Vector3(-0.6, 1.3, -0.5), 0.2]]:
		shape.add_stick(thorn[0], thorn[1], thorn[3], thorn[3] * 0.6, bark, 7)
		shape.add_stick(thorn[1], thorn[2], thorn[3] * 0.6, 0.02, bark.lightened(0.18), 7)
		for i in 3:
			var from: Vector3 = (thorn[0] as Vector3).lerp(thorn[1], 0.3 + i * 0.3)
			var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * 2.2) * thorn[3] * 1.7
			shape.add_stick(from, from + out + Vector3.UP * 0.1, 0.07, 0.01, Color(0.85, 0.78, 0.55), 5)
	_mesh = shape.build()
	return _mesh
