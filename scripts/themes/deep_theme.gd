class_name DeepTheme
extends CaveTheme
## A forest of giant mushrooms far below the caves, between rivers of lava.


func create_builder(room: Node3D, rng: RandomNumberGenerator, layers: int) -> NatureBuilder:
	return DeepBuilder.new(room, rng, layers, wall_height)


func create_decorator(room: Node3D, shape: RoomShape, doors: Array[Vector2i], to_ground: Callable, is_free: Callable,
		rng_seed: int) -> RoomDecorator:
	return DeepDecorator.new(room, shape, doors, to_ground, is_free, rng_seed, wall_height)
