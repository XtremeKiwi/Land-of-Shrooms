class_name FallingBlob
extends Node3D
## Something that drops from above: a blob, or a spike of stone. A ring on the ground shows where, in time to step aside.

const START_HEIGHT := 11.0
const WARNING_COLOR := Color(1.0, 0.1, 0.1, 0.9)


static func drop(attacker: Node3D, spot: Vector3, radius: float, damage: int, delay: float, color: Color, target_group: StringName, is_spike := false) -> void:
	var blob := FallingBlob.new()
	blob._is_spike = is_spike
	attacker.get_parent().add_child(blob)
	var ground: Variant = WorldQuery.find_ground(blob, spot + Vector3.UP * 3.0)
	blob.global_position = ground if ground != null else spot
	blob._fall(attacker, radius, damage, delay, color, target_group)


var _is_spike := false


func _fall(attacker: Node3D, radius: float, damage: int, delay: float, color: Color, target_group: StringName) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var ball := MeshInstance3D.new()
	ball.mesh = ShapeBuilder.ball(12, 6)
	ball.material_override = Materials.glowing(color, 0.5)
	ball.scale = Vector3.ONE * radius * 0.3
	ball.position.y = START_HEIGHT
	if _is_spike:
		ball.mesh = NatureShapes.get_mesh(NatureShapes.Kind.STALACTITE, randi())
		ball.material_override = null
		ball.scale = Vector3.ONE * radius * 0.42
	add_child(ball)
	Shockwave.spawn(self, radius, WARNING_COLOR, 0.12, delay, false)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(ball, "position:y", radius * 1.2 if _is_spike else 0.2, delay).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(_land.bind(attacker, radius, damage, color, target_group))


func _land(attacker: Variant, radius: float, damage: int, color: Color, target_group: StringName) -> void:
	Shockwave.spawn(self, radius, color)
	Sounds.play_at(Sounds.POT if _is_spike else Sounds.LAUNCH, self, clampf(1.9 / radius, 0.7, 1.4) * (0.7 if _is_spike else 1.0), -4.0)
	if is_instance_valid(attacker):
		AttackComponent.hurt_area(attacker, self, global_position + Vector3.UP * 0.4, radius, damage, 6.0, target_group)
	queue_free()
