class_name CaveTheme
extends LevelTheme
## Rock, moss, crystals and mushrooms under a ceiling full of spikes.


func create_builder(room: Node3D, rng: RandomNumberGenerator, layers: int) -> NatureBuilder:
	return CaveBuilder.new(room, rng, layers, wall_height)


func create_decorator(room: Node3D, shape: RoomShape, doors: Array[Vector2i], to_ground: Callable, is_free: Callable,
		rng_seed: int) -> RoomDecorator:
	return CaveDecorator.new(room, shape, doors, to_ground, is_free, rng_seed, wall_height)
