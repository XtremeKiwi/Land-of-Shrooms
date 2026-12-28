class_name Beam
extends Node3D
## A straight ray of light or silk that hurts everyone it touches. Rocks and trees stop it.
## fire() is a single flash. start_sweep() is a ray that stays and turns around whoever makes it.

const WARNING_COLOR := Color(1.0, 0.1, 0.1, 0.9)
const FLASH_TIME := 0.28
## Rays that turn are this high above the ground, and only hurt whoever is lower than this.
const SWEEP_HEIGHT := 0.55
const JUMP_HEIGHT := 0.75
## Whoever was hit by a ray that turns is safe from it for this long.
const PAUSE := 0.6

var _owner: Node3D = null
var _length := 10.0
var _width := 0.5
var _damage := 10
var _group := &""
var _turn_speed := 0.0
var _time_left := 0.0
var _warning_left := 0.0
var _ray: MeshInstance3D = null
var _material: StandardMaterial3D = null
var _spared: Dictionary[Node3D, float] = {}


## How far a ray gets before something solid is in the way.
static func find_length(source: Node3D, from: Vector3, direction: Vector3, length: float) -> float:
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * length)
	# Only scenery is on this layer.
	query.collision_mask = RoomBuilder.CAMERA_LAYER
	var hit := source.get_world_3d().direct_space_state.intersect_ray(query)
	return length if hit.is_empty() else from.distance_to(hit.position)


## Shows a thin red line where a ray is about to be.
static func warn(source: Node3D, from: Vector3, direction: Vector3, length: float, time: float) -> void:
	Rope.flash(source, from, from + direction * find_length(source, from, direction, length), WARNING_COLOR, time)


## Hurts everyone in the way at once. Returns who was hit.
static func fire(attacker: Node3D, from: Vector3, direction: Vector3, length: float, width: float, damage: int, color: Color, group: StringName) -> Array[Node3D]:
	length = find_length(attacker, from, direction, length)
	var ray := Beam.new()
	attacker.get_parent().add_child(ray)
	ray.global_position = from
	ray.look_at(from + direction, Vector3.UP if absf(direction.y) < 0.99 else Vector3.RIGHT)
	ray._build(color, length, width)
	ray._fade()
	Sounds.play_at(Sounds.ZAP, attacker, 0.8)
	var hit: Array[Node3D] = []
	for target in _find_touched(attacker, from, direction, length, width, group):
		if AttackComponent.hurt(attacker, target, damage, 6.0, from):
			hit.append(target)
	return hit


## Everyone whose middle is close enough to the line.
static func _find_touched(source: Node3D, from: Vector3, direction: Vector3, length: float, width: float, group: StringName) -> Array[Node3D]:
	var touched: Array[Node3D] = []
	for someone: Node3D in source.get_tree().get_nodes_in_group(group):
		if someone is not CollisionObject3D or someone.collision_layer == 0:
			continue
		var offset := someone.global_position + Vector3.UP * 0.6 - from
		var along := clampf(offset.dot(direction), 0.0, length)
		if offset.distance_to(direction * along) < width + 0.45:
			touched.append(someone)
	return touched


## A ray that turns around its owner until the time is over. Jump over it.
## The angle is in radians, and the speed in radians per second. For a moment it is only a warning.
static func start_sweep(attacker: Node3D, angle: float, turn_speed: float, time: float, length: float, damage: int, color: Color, group: StringName, warning := 0.8) -> void:
	var ray := Beam.new()
	ray._owner = attacker
	ray._length = length
	ray._damage = damage
	ray._group = group
	ray._turn_speed = turn_speed
	ray._time_left = time
	ray._warning_left = warning
	attacker.get_parent().add_child(ray)
	ray.rotation.y = angle
	ray.global_position = attacker.global_position + Vector3.UP * SWEEP_HEIGHT
	ray._build(color, 1.0, 0.24)
	ray._ray.scale = Vector3(0.15, 0.15, length)
	ray.set_physics_process(true)


func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_physics_process(false)


func _build(color: Color, length: float, width: float) -> void:
	_width = width
	_material = Materials.glowing(Color(color, 0.8), 2.4)
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ray = MeshInstance3D.new()
	_ray.mesh = _get_mesh()
	_ray.material_override = _material
	_ray.scale = Vector3(width, width, length)
	_ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ray)


static var _mesh: ArrayMesh = null

## One meter long, from its owner towards -z.
static func _get_mesh() -> ArrayMesh:
	if _mesh == null:
		var shape := ShapeBuilder.new()
		shape.add(ShapeBuilder.cone(1.0, 1.0, 1.0, 10, 0), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.0, -0.5)), Color.WHITE)
		_mesh = shape.build()
	return _mesh


func _fade() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_ray, "scale:x", 0.01, FLASH_TIME)
	tween.tween_property(_ray, "scale:y", 0.01, FLASH_TIME)
	tween.tween_property(_material, "albedo_color:a", 0.0, FLASH_TIME)
	tween.chain().tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	var is_owner_gone := not is_instance_valid(_owner) or not _owner.is_inside_tree()
	_time_left -= delta if _warning_left <= 0.0 else 0.0
	if is_owner_gone or _time_left <= 0.0:
		set_physics_process(false)
		_fade()
		return
	global_position = _owner.global_position + Vector3.UP * SWEEP_HEIGHT
	if _warning_left > 0.0:
		_warning_left -= delta
		if _warning_left <= 0.0:
			_ray.scale = Vector3(_width, _width, _length)
			Sounds.play_at(Sounds.ZAP, _owner, 0.55)
		return
	rotation.y += _turn_speed * delta
	var direction := -global_basis.z
	var reach := find_length(_owner, global_position, direction, _length)
	_ray.scale.z = reach
	for target: Node3D in _spared.keys():
		_spared[target] -= delta
		if _spared[target] <= 0.0:
			_spared.erase(target)
	for target in _find_touched(_owner, global_position, direction, reach, _width, _group):
		if target in _spared or _is_above(target):
			continue
		if AttackComponent.hurt(_owner, target, _damage, 7.0, _owner.global_position):
			_spared[target] = PAUSE


func _is_above(target: Node3D) -> bool:
	var ground: Variant = WorldQuery.find_ground(target, target.global_position)
	return ground != null and target.global_position.y - ground.y > JUMP_HEIGHT
