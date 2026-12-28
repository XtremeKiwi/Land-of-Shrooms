class_name UpgradePool
extends LootPool
## Creates random companions or passive items: anything that an UpgradePickup can hold.
## Rarer ones start at a higher level. To add one to the game, add its scene to the list in the Inspector.

@export var contents: Array[PackedScene] = []
## The UpgradePickup scene that holds them.
@export var pickup_scene: PackedScene
## Prefers kinds that the user does not have yet.
@export var prefers_new := false


func get_choices() -> Array:
	return contents


func make(choice: Resource, rarity: Rarity, _rng: RandomNumberGenerator) -> Node3D:
	var pickup: UpgradePickup = pickup_scene.instantiate()
	pickup.content = choice
	pickup.levels = rarity + 1
	_label(pickup, rarity, _get_kind(choice))
	return pickup


func _pick(rng: RandomNumberGenerator, user: Node3D) -> Resource:
	var choices := contents
	if prefers_new and user:
		var sample: UpgradePickup = pickup_scene.instantiate()
		var collection := sample.get_collection(user)
		sample.free()
		var new_ones := contents.filter(func(scene: PackedScene) -> bool: return not collection.has_kind(_get_kind(scene)))
		if new_ones:
			choices = new_ones
	return RandomTools.pick(rng, choices)


func _get_kind(scene: PackedScene) -> String:
	var sample := scene.instantiate()
	var kind: String = sample.kind
	sample.free()
	return kind
