class_name SwingEcho
extends Node3D
## A see-through copy of a weapon that waits, swings once by itself, and disappears.

const SWING_TIME := 0.12


func start(attacker: Node3D, looks: Node3D, spot: Vector3, direction: Vector3, wait: float, damage: int, reach: float,
		arc: float, knockback: float, color: Color) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_position = spot + Vector3.UP * 0.8
	rotation.y = atan2(-direction.x, -direction.z)
	var copy: Node3D = looks.duplicate()
	add_child(copy)
	# Lying flat, pointing away from where the attacker stood.
	copy.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.FORWARD * 0.6)
	copy.show()
	_make_see_through(copy, color)

	var side := deg_to_rad(arc / 2.0)
	var middle := rotation.y
	rotation.y = middle + side
	var tween := create_tween()
	tween.tween_interval(wait)
	tween.tween_property(self, "rotation:y", middle, SWING_TIME / 2.0)
	tween.tween_callback(_hit.bind(attacker, spot, direction, reach, arc, damage, knockback))
	tween.tween_property(self, "rotation:y", middle - side, SWING_TIME / 2.0)
	tween.tween_property(self, "scale", Vector3.ONE * 0.05, 0.12)
	tween.tween_callback(queue_free)


func _hit(attacker: Variant, spot: Vector3, direction: Vector3, reach: float, arc: float, damage: int, knockback: float) -> void:
	if not is_instance_valid(attacker):
		return
	for target in AttackComponent.find_in_arc(attacker, self, spot, direction, reach, arc):
		AttackComponent.hurt(attacker, target, damage, knockback, spot)


func _make_see_through(looks: Node3D, color: Color) -> void:
	var material := Materials.glowing(Color(color, 0.35), 0.8)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for mesh: GeometryInstance3D in looks.find_children("*", "GeometryInstance3D", true, false):
		mesh.material_override = material
