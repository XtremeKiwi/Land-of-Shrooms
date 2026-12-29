class_name PlantSway
extends Node
## Tells the plants on the ground who is walking where, so they bend and wobble.
## One of these in a level is enough for all plants.

## These have to be the same as in the shader.
const MAX_WALKERS := 8
const MAX_STEPS := 16
## Creatures further away from the player than this do not count.
const MAX_DISTANCE := 26.0
const GROUPS: Array[StringName] = [AttackComponent.ALLIES, AggressiveMob.GROUP]
const REACH := 1.1
## Meters between two footsteps.
const STRIDE := 0.8
## Seconds until a plant stands still again.
const STEP_TIME := 1.3
## Nobody is higher above the ground than this when they touch a plant.
const TOUCH_HEIGHT := 0.8

var _last_steps: Dictionary[int, Vector3] = {}
## Each has a spot, a way, a strength and an age.
var _steps: Array[Dictionary] = []


func _exit_tree() -> void:
	_send(PackedVector4Array())


func _process(delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group(&"player")
	if player == null:
		return
	for step in _steps:
		step.age += delta
	_steps = _steps.filter(func(step: Dictionary) -> bool: return step.age < STEP_TIME)
	var walkers := PackedVector4Array()
	var known: Dictionary[int, Vector3] = {}
	for creature in _find_nearest(player):
		var spot := creature.get_global_transform_interpolated().origin
		walkers.append(Vector4(spot.x, spot.y, spot.z, REACH))
		known[creature.get_instance_id()] = _walk(creature, spot)
	_last_steps = known
	_send(walkers)


## Puts down a footstep every now and then. Returns where the last one was.
func _walk(creature: Node3D, spot: Vector3) -> Vector3:
	var last: Vector3 = _last_steps.get(creature.get_instance_id(), spot)
	var way := Vector3(spot.x - last.x, 0.0, spot.z - last.z)
	if way.length() < STRIDE:
		return last
	# Too far for a step: it was put somewhere else.
	if way.length() < STRIDE * 5.0 and _is_near_ground(creature):
		var speed: float = creature.velocity.length() if creature is CharacterBody3D else 5.0
		_steps.push_front({ "spot": spot, "way": way.normalized(), "strength": clampf(speed / 9.0, 0.4, 1.5), "age": 0.0 })
		if _steps.size() > MAX_STEPS:
			_steps.pop_back()
	return spot


func _is_near_ground(creature: Node3D) -> bool:
	if creature is CharacterBody3D and creature.is_on_floor():
		return true
	var ground: Variant = WorldQuery.find_ground(creature, creature.global_position)
	return ground != null and creature.global_position.y - ground.y < TOUCH_HEIGHT


## The player always comes first.
func _find_nearest(player: Node3D) -> Array[Node3D]:
	var found: Array[Node3D] = []
	for group in GROUPS:
		for creature: Node3D in get_tree().get_nodes_in_group(group):
			if creature is CollisionObject3D and creature.global_position.distance_to(player.global_position) < MAX_DISTANCE:
				found.append(creature)
	if found.size() <= MAX_WALKERS:
		return found
	found.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	return found.slice(0, MAX_WALKERS)


func _send(walkers: PackedVector4Array) -> void:
	var count := walkers.size()
	walkers.resize(MAX_WALKERS)
	var spots := PackedVector4Array()
	var ways := PackedVector4Array()
	for step in _steps:
		spots.append(Vector4(step.spot.x, step.spot.y, step.spot.z, step.age))
		ways.append(Vector4(step.way.x, step.way.z, step.strength, 0.0))
	spots.resize(MAX_STEPS)
	ways.resize(MAX_STEPS)
	for material in NatureShapes.get_ground_materials():
		material.set_shader_parameter(&"walkers", walkers)
		material.set_shader_parameter(&"walker_count", count)
		material.set_shader_parameter(&"steps", spots)
		material.set_shader_parameter(&"step_ways", ways)
		material.set_shader_parameter(&"step_count", _steps.size())
