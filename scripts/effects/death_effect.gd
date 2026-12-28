class_name DeathEffect
extends Node3D
## Plays the end of a character: it falls over, its cap pops off, and it dissolves into spores.
## Takes over the character's model, so the character itself can be removed at once.

const FALL_TIME := 0.5
const SPORE_COUNT := 12

var _model: Node3D
var _cap_joint: Node3D = null
var _size := 1.0


## Slow is above 1 for something big. Without vanishing, the body stays where it fell.
static func play(source: Node3D, model: Node3D, slow := 1.0, vanishes := true) -> void:
	var effect := DeathEffect.new()
	source.get_parent().add_child(effect)
	effect.global_position = source.global_position
	model.reparent(effect)
	effect._fall_down()
	effect._model = model
	effect._start(slow, vanishes)


## Whoever dies in the air drops to the ground.
func _fall_down() -> void:
	var ground: Variant = WorldQuery.find_ground(self, global_position)
	if ground != null and global_position.y - ground.y > 0.3:
		var time := sqrt((global_position.y - ground.y) / 15.0)
		create_tween().tween_property(self, "global_position:y", ground.y, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _start(slow: float, vanishes: bool) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_size = _model.scale.y
	_pop_cap(slow)
	var normal_scale := _model.scale
	var tween := create_tween()
	# A last jolt, then over backwards.
	tween.tween_property(_model, "scale", normal_scale * Vector3(1.2, 0.75, 1.2), 0.09 * slow)
	tween.tween_property(_model, "scale", normal_scale, 0.12 * slow)
	tween.tween_callback(_clear_flash)
	tween.parallel().tween_property(_model, "rotation:x", PI / 2.0, FALL_TIME * slow).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_model, "position:y", 0.25 * _size, FALL_TIME * slow)
	for path in ["Rig/ArmLeft", "Rig/ArmRight"]:
		var arm: Node3D = _model.get_node_or_null(path)
		if arm:
			tween.parallel().tween_property(arm, "rotation:x", 2.4, FALL_TIME * slow).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not vanishes:
		return
	tween.tween_interval(0.35 * slow)
	tween.tween_callback(_release_spores.bind(slow))
	tween.tween_property(_model, "scale", normal_scale * 0.02, 0.4 * slow).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(_model.hide)
	tween.tween_interval(1.2)
	tween.tween_callback(queue_free)
	if _cap_joint:
		var cap_tween := create_tween()
		cap_tween.tween_interval((0.21 + FALL_TIME + 0.45) * slow)
		cap_tween.tween_property(_cap_joint, "scale", _cap_joint.scale * 0.02, 0.35 * slow)
		cap_tween.tween_callback(_cap_joint.hide)


## Throws the cap up. It tumbles and lands next to the body.
func _pop_cap(slow: float) -> void:
	_cap_joint = _model.get_node_or_null("Rig/Body/CapJoint")
	if _cap_joint == null:
		return
	_cap_joint.reparent(self)
	var start := _cap_joint.position
	var side := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized() * 0.9 * _size
	var up := create_tween()
	up.tween_property(_cap_joint, "position:y", start.y + 0.9 * _size, 0.28 * slow).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	up.tween_property(_cap_joint, "position:y", 0.12 * _size, 0.42 * slow).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var away := create_tween().set_parallel()
	away.tween_property(_cap_joint, "position:x", start.x + side.x, 0.7 * slow)
	away.tween_property(_cap_joint, "position:z", start.z + side.z, 0.7 * slow)
	away.tween_property(_cap_joint, "rotation", _cap_joint.rotation + Vector3(TAU, 1.5, 0.25), 0.7 * slow)


## The red flash belongs to a component that may be gone already.
func _clear_flash() -> void:
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = null


func _release_spores(slow: float) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.06 * _size
	ball.height = ball.radius * 2.0
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = Materials.glowing(Color(0.7, 0.97, 0.58), 1.2)
	for i in SPORE_COUNT:
		var spore := MeshInstance3D.new()
		spore.mesh = ball
		add_child(spore)
		var angle := TAU * i / SPORE_COUNT
		var around := Vector3(sin(angle), 0.0, cos(angle)) * _size
		spore.position = around * randf_range(0.1, 0.5) + Vector3.UP * 0.2 * _size
		var goal := around * randf_range(0.4, 1.1) + Vector3.UP * randf_range(1.0, 2.0) * _size
		var tween := create_tween().set_parallel()
		var time := randf_range(0.8, 1.3) * minf(slow, 1.3)
		tween.tween_property(spore, "position", goal, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spore, "scale", Vector3.ONE * 0.05, time).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
