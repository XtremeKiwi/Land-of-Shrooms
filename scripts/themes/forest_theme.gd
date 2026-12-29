class_name ForestTheme
extends LevelTheme
## Trees, grass and flowers under the night sky.


func create_decorator(room: Node3D, shape: RoomShape, doors: Array[Vector2i], to_ground: Callable, is_free: Callable,
		rng_seed: int) -> RoomDecorator:
	return ForestDecorator.new(room, shape, doors, to_ground, is_free, rng_seed)
