class_name Pot
extends Breakable
## A clay pot. Most of them have coins inside.

## Pots are on this physics layer. The player bumps into them, other creatures walk through,
## so a row of pots never blocks anybody's way.
const LAYER := 0b1000

@export var gold := 2
## The shapes a pot can have.
@export var models: Array[ArrayMesh] = []


func _ready() -> void:
	super()
	collision_layer = LAYER


## Picks a size, a shape and what is inside.
func roll(rng: RandomNumberGenerator) -> void:
	var size := rng.randf_range(0.8, 1.25)
	$Visual/Size.scale = Vector3(size, size * rng.randf_range(0.9, 1.2), size)
	$Visual/Size/Model.mesh = models[rng.randi_range(0, models.size() - 1)]
	rotation.y = rng.randf() * TAU
	var luck := rng.randf()
	gold = 0 if luck < 0.2 else rng.randi_range(8, 14) if luck > 0.95 else rng.randi_range(1, 4)


func _break() -> void:
	Sounds.play_at(Sounds.POT, self, 1.15 - ($Visual/Size.scale.x - 1.0))
	_throw_shards(9, 0.24)
	# Deferred, because it can break in the middle of a physics step.
	GoldPickup.scatter.call_deferred(get_parent(), global_position + Vector3.UP * 0.3, gold)
	queue_free()
