class_name LevelTheme
extends Resource
## Everything that makes one level different from the others: its name, light, ground and
## walls, the size of its rooms, its dangers, and what grows there.
## To add a level: make a script that extends this one, fill in a resource, and add it to LevelRoster.

@export var title := "Somewhere"
## Shown above the characters in the menu.
@export var question := "Who goes on an adventure?"
@export_multiline var description := ""

@export_group("Light")
@export var environment: Environment
@export var sun_color := Color.WHITE
@export var sun_energy := 0.36
## How much echo sounds have. 0 is none.
@export_range(0.0, 1.0) var echo := 0.13

@export_group("Rooms")
## How many tiles of 2 m rooms are wider than in the first level. Has to be even.
@export var extra_tiles := 0
@export var wall_height := 9.0
@export var wall_color := Color(0.13, 0.17, 0.13)
@export var floor_shader: Shader
@export var ground_color := Color(0.24, 0.35, 0.17)
@export var dark_ground_color := Color(0.12, 0.21, 0.13)

@export_group("Danger")
## How often a fighting room has a fire pit.
@export_range(0.0, 1.0) var fire_pit_chance := 0.35
## The least and most bear traps in a fighting room.
@export var bear_traps := Vector2i.ZERO
## The least and most rivers and pools of lava in a fighting room.
@export var lava_rivers := Vector2i.ZERO
@export var lava_pools := Vector2i.ZERO
## The switches for how hard a level is: they multiply the health and the damage of all enemies.
@export var health_factor := 1.0
@export var damage_factor := 1.0
## Seconds to defeat the boss.
@export var boss_time := 270.0

@export_group("Inhabitants")
## Everyone who can appear in fighting rooms.
@export var enemies: Array[EnemyEntry] = []
## The level ends with one of these.
@export var bosses: Array[PackedScene] = []
## Those that never come alone, but hatch from others.
@export var offspring: Array[PackedScene] = []
## The harmless ones in the rooms to rest.
@export var animal: PackedScene

@export_group("Music")
## Songs for fighting. They play in random order.
@export var combat_songs: Array[AudioStream] = []
@export var calm_song: AudioStream
@export var boss_song: AudioStream


## Whether this creature lives in this level.
func is_home_of(scene: PackedScene) -> bool:
	return scene in bosses or scene in offspring or enemies.any(func(entry: EnemyEntry) -> bool: return entry.scene == scene)


## Override this to build other solid things.
func create_builder(room: Node3D, rng: RandomNumberGenerator, layers: int) -> NatureBuilder:
	return NatureBuilder.new(room, rng, layers)


## Override this to decorate rooms in another way.
func create_decorator(_room: Node3D, _shape: RoomShape, _doors: Array[Vector2i], _to_ground: Callable,
		_is_free: Callable, _rng_seed: int) -> RoomDecorator:
	return null
