class_name EnemyArena
extends Node3D
## A fenced field with a post for every creature. Using a post puts that creature in the field.

const POST := preload("res://scenes/devmap/dev_post.tscn")

const ROW_DISTANCE := 2.4

@export var creatures: Array[PackedScene] = []
## The part of the field where they appear.
@export var area := Vector2(30.0, 10.0)
@export var post_spacing := 3.0

@onready var field: Marker3D = $Field
@onready var posts: Marker3D = $Posts


func _ready() -> void:
	for i in creatures.size():
		_add_post(i, _get_name(creatures[i]), _spawn.bind(creatures[i]))
	_add_post(creatures.size(), "Remove all", _clear)


func _get_name(scene: PackedScene) -> String:
	var sample: Mob = scene.instantiate()
	var creature_name := sample.kind
	sample.free()
	return creature_name


func _add_post(index: int, text: String, action: Callable) -> void:
	var post: DevPost = POST.instantiate()
	post.interact_text = text
	posts.add_child(post)
	# In two rows, the second one in between.
	post.position.x = (index - creatures.size() / 2.0) * post_spacing / 2.0
	post.position.z = ROW_DISTANCE * (index % 2)
	post.pressed.connect(func(_user: Node3D) -> void: action.call())


func _spawn(scene: PackedScene) -> void:
	_add(scene, field.global_position + Vector3(randf_range(-0.5, 0.5) * area.x, 0.1, randf_range(-0.5, 0.5) * area.y))


func _add(scene: PackedScene, spot: Vector3) -> void:
	var creature: Mob = scene.instantiate()
	creature.add_to_group(&"arena_creatures")
	add_child(creature)
	creature.global_position = spot
	creature.reset_physics_interpolation()
	if creature is AggressiveMob:
		creature.health.died.connect(func() -> void:
			GoldPickup.scatter.call_deferred(self, creature.global_position, creature.gold))
		creature.reinforcements_wanted.connect(func(bud: PackedScene, count: int, center: Vector3) -> void:
			for i in count:
				_add.call_deferred(bud, AggressiveMob.get_ring_spot(center, i, count)))
	if creature is Boss:
		creature.summon_requested.connect(func(count: int, _away_from: Vector3) -> void:
			for i in count:
				_spawn(creature.helper))


func _clear() -> void:
	for creature in get_tree().get_nodes_in_group(&"arena_creatures"):
		creature.queue_free()
