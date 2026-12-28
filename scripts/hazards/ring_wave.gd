class_name RingWave
extends MultiMeshInstance3D
## A wall of shaking earth that runs outwards in a ring and follows the ground.
## It hurts everyone it passes who stands on the ground, so jump over it.

const PARTS := 40
const THICKNESS := 0.7

var _attacker: Node3D = null
var _center := Vector3.ZERO
var _radius := 0.8
var _maximum := 14.0
var _speed := 9.0
var _damage := 10
var _group := &""
var _already_hit: Array[Node3D] = []


static func send(attacker: Node3D, spot: Vector3, maximum: float, speed: float, damage: int, color: Color, group: StringName) -> void:
	var wave := RingWave.new()
	wave._attacker = attacker
	wave._center = spot
	wave._maximum = maximum
	wave._speed = speed
	wave._damage = damage
	wave._group = group
	wave.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.material_override = Materials.glowing(color, 0.9)
	attacker.get_parent().add_child(wave)
	wave.global_position = Vector3.ZERO
	Sounds.play_at(Sounds.LAUNCH, attacker, 0.6)


func _ready() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _get_mesh()
	multimesh.instance_count = PARTS


static var _mesh: ArrayMesh = null

static func _get_mesh() -> ArrayMesh:
	if _mesh == null:
		var shape := ShapeBuilder.new()
		shape.faceted = true
		shape.add(ShapeBuilder.cone(0.12, 0.55, 1.0, 5, 0), ShapeBuilder.at(Vector3(0.0, 0.3, 0.0)), Color.WHITE)
		shape.add(ShapeBuilder.cone(0.08, 0.4, 0.6, 5, 0), ShapeBuilder.at(Vector3(0.5, 0.15, 0.1)), Color.WHITE)
		_mesh = shape.build()
	return _mesh


func _physics_process(delta: float) -> void:
	_radius += _speed * delta
	if _radius > _maximum:
		queue_free()
		return
	# Gets lower towards the end.
	var height := clampf((_maximum - _radius) / 2.5, 0.05, 1.0)
	for i in PARTS:
		var angle := TAU * i / PARTS
		var spot := _center + Vector3(sin(angle), 0.0, cos(angle)) * _radius
		# Every second part only takes the height of the one before it.
		if i % 2 == 0:
			var ground: Variant = WorldQuery.find_ground(self, spot + Vector3.UP * 2.5, 9.0)
			spot.y = ground.y if ground != null else -50.0
		else:
			spot.y = multimesh.get_instance_transform(i - 1).origin.y
		var width := _radius * TAU / PARTS
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, angle).scaled_local(Vector3(width, height, 0.6)), spot))
	var source: Node3D = _attacker if is_instance_valid(_attacker) else null
	for someone: Node3D in get_tree().get_nodes_in_group(_group):
		if someone is not CharacterBody3D or someone in _already_hit or someone.collision_layer == 0:
			continue
		var offset := someone.global_position - _center
		var is_reached := absf(Vector2(offset.x, offset.z).length() - _radius) < THICKNESS
		if is_reached and someone.is_on_floor() and absf(offset.y) < 5.0:
			_already_hit.append(someone)
			AttackComponent.hurt(source, someone, _damage, 8.0, _center)
