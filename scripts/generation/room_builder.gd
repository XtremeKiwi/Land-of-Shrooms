class_name RoomBuilder
extends RefCounted
## Fills a room with a random layout: uneven ground, walls, doors, obstacles, trees,
## jump pads, fire pits, bear traps and lava. The theme of the level decides what it all looks like. The room is divided into tiles of 2 x 2 m.
##
## Everything solid keeps at least one free tile to its neighbors and to the walls,
## so no part of the floor can ever be closed off.

const TILE := RoomShape.TILE
const WALL_THICKNESS := 1.0
const DOOR_WIDTH := 3.0
const DOOR_HEIGHT := 3.5
## Invisible walls above the visible ones, so jump pads cannot launch anyone out.
const BARRIER_HEIGHT := 22.0
## Scenery is on the normal layer and on layer 2, which is what the player's camera avoids.
## Creatures and invisible walls are not on layer 2, so they never push the camera around.
const SCENERY_LAYERS := 0b11
const CAMERA_LAYER := 0b10
## Low enough for a normal jump, which reaches about 2.2 m.
const STEP_HEIGHT := 1.6
## The highest hills, for each kind of room. Others are flat.
const HILL_HEIGHTS := {
	RoomData.Type.COMBAT: 3.6,
	RoomData.Type.ELITE: 3.6,
	RoomData.Type.BOSS: 2.0,
	RoomData.Type.TREASURE: 1.4,
	RoomData.Type.REST: 1.8,
}
## How often there is health on top of a tower or stairs.
const TOWER_HEALTH_CHANCE := 0.3
const STAIRS_HEALTH_CHANCE := 0.15
## Some fighting rooms stay flat for variety.
const FLAT_CHANCE := 0.12

## How often there are pots. Other kinds of rooms never have any.
const POT_CHANCES := {
	RoomData.Type.COMBAT: 0.6,
	RoomData.Type.ELITE: 0.6,
	RoomData.Type.REST: 0.7,
	RoomData.Type.TREASURE: 0.7,
	RoomData.Type.START: 0.5,
	RoomData.Type.SECRET: 1.0,
}
## How often there are explosive ones. Only where there is something to blow up.
const BLAST_CHANCES := {
	RoomData.Type.COMBAT: 0.5,
	RoomData.Type.ELITE: 0.6,
	RoomData.Type.BOSS: 0.5,
}
## The middle of these rooms is taken: half the size of that area in tiles.
const STAGES := {
	RoomData.Type.FORTUNE: Vector2i(3, 3),
	RoomData.Type.SACRIFICE: Vector2i(4, 4),
	RoomData.Type.GAMBLE: Vector2i(3, 3),
}

## Rooms with lava, if the level has any: how many rivers there are at most, and how far away
## from the middle in meters they stay. In fighting rooms the theme decides how many.
const LAVA_ROOMS := {
	RoomData.Type.COMBAT: { "center": 6.5 },
	RoomData.Type.ELITE: { "center": 7.5 },
	RoomData.Type.BOSS: { "center": 13.0, "rivers": 2, "pools": 0 },
	RoomData.Type.START: { "center": 9.5, "rivers": 1, "pools": 1 },
	RoomData.Type.REST: { "center": 7.0, "rivers": 1, "pools": 1 },
	RoomData.Type.TREASURE: { "center": 7.0, "rivers": 1, "pools": 0 },
}

const DOOR := preload("res://scenes/rooms/door.tscn")
const JUMP_PAD := preload("res://scenes/platforms/jump_pad.tscn")
const POT := preload("res://scenes/breakables/pot.tscn")
const BLAST_POT := preload("res://scenes/breakables/blast_pot.tscn")
const DAMAGE_ZONE := preload("res://scenes/hazards/damage_zone.tscn")
const HEALTH_PICKUP := preload("res://scenes/pickups/health_pickup.tscn")
const BEAR_TRAP := preload("res://scenes/hazards/bear_trap.tscn")
## How full of flowers and mushrooms each kind of room is. Others are 1.
const LUSHNESS := {
	RoomData.Type.REST: 2.4,
	RoomData.Type.TREASURE: 1.6,
	RoomData.Type.START: 1.4,
	RoomData.Type.BOSS: 0.7,
}

## Room size in tiles.
var size: Vector2i

var _shape: RoomShape
var _room: Node3D
var _data: RoomData
var _theme: LevelTheme
var _rng: RandomNumberGenerator
## Tiles that already hold something.
var _occupied: Dictionary[Vector2i, bool] = {}
## Where the ground must be level, because something stands there.
var _flat_areas: Array[Rect2] = []
## Things to build once the ground exists.
var _pending: Array[Callable] = []
## Empty in flat rooms.
var _terrain: Terrain = null
## Free tiles around everything. The boss is wide and needs more room.
var _margin := 1
## Tiles that creatures have to walk around.
var _blocked: Dictionary[Vector2i, bool] = {}
## Tiles with pots. No plants grow there.
var _pot_tiles: Dictionary[Vector2i, bool] = {}
## How many of the blocks in this room stand at an angle.
var _tilt_chance := 0.0
## Tiles that must stay free: the center and the paths in front of the doors.
var _reserved: Dictionary[Vector2i, bool] = {}
## Everything that burns. No tile close to it is used for anything else.
var _lava: Array[Lava] = []
var _bridges: Array[Transform2D] = []
## Where the ground has to be at height 0.
var _zero_areas: Array[Rect2] = []
var _floor_material := ShaderMaterial.new()
var _wall_material := StandardMaterial3D.new()
var _nature: NatureBuilder


func _init(room: Node3D, data: RoomData, rng: RandomNumberGenerator) -> void:
	_room = room
	_data = data
	_theme = data.theme
	_rng = rng
	_nature = _theme.create_builder(room, rng, SCENERY_LAYERS)
	if data.shape == null:
		data.shape = RoomShape.create(data.type, data.doors, rng, _theme.extra_tiles)
	_shape = data.shape
	size = _shape.size
	if data.type == RoomData.Type.BOSS:
		_margin = 2


## Builds everything and returns the doors by direction.
func build() -> Dictionary[Vector2i, Door]:
	_create_materials()
	_reserve_paths()
	_close_outside()
	# First decide where everything goes, then shape the ground around it, then build.
	_plan_layout()
	_build_ground()
	var doors := _build_walls()
	for build_part in _pending:
		build_part.call()
	_room.add_child(RoomPaths.new(size, TILE, _blocked.keys()))
	_decorate()
	return doors


## The size of half the room in meters.
func get_half_size() -> Vector2:
	return _shape.half


## Returns the position on the ground below or above a point.
func to_ground(spot: Vector3) -> Vector3:
	return Vector3(spot.x, _terrain.get_height(spot.x, spot.z) if _terrain else 0.0, spot.z)


## Returns a random free position on the ground, away from the given point.
func find_free_spot(away_from: Vector3, min_distance: float) -> Vector3:
	var spots: Array[Vector3] = []
	var limit := (size - Vector2i.ONE) / 2 - Vector2i.ONE
	for x in range(-limit.x, limit.x + 1):
		for y in range(-limit.y, limit.y + 1):
			var tile := Vector2i(x, y)
			var spot := _to_position(tile)
			if _occupied.has(tile) or _shape.get_distance_to_wall(Vector2(spot.x, spot.z)) < 2.5:
				continue
			if spot.distance_to(away_from) >= min_distance:
				spots.append(spot)
	if spots.is_empty():
		return Vector3.ZERO
	var chosen: Vector3 = RandomTools.pick(_rng, spots)
	_occupied[_to_tile(chosen)] = true
	return to_ground(chosen)


func _create_materials() -> void:
	# Tint each kind of room slightly, so you can tell where you are.
	var tint := _data.get_color()
	_floor_material.shader = _theme.floor_shader
	_floor_material.set_shader_parameter("moss", _theme.ground_color.lerp(tint, 0.07))
	_floor_material.set_shader_parameter("dark_moss", _theme.dark_ground_color.lerp(tint, 0.06))
	# Paths lead to the doors: up, right, down, left.
	var paths := Vector4()
	for i in RoomData.DIRECTIONS.size():
		paths[i] = 1.0 if _has_open_door(RoomData.DIRECTIONS[i]) else 0.0
	_floor_material.set_shader_parameter("doors", paths)
	_wall_material.albedo_color = _theme.wall_color.lerp(tint, 0.07)
	_wall_material.roughness = 1.0


## A path to a hidden door would give it away.
func _has_open_door(direction: Vector2i) -> bool:
	return direction in _data.doors and direction not in _data.hidden_doors


func _reserve_paths() -> void:
	var stage: Vector2i = STAGES.get(_data.type, Vector2i.ONE)
	_reserve(Rect2i(-stage, stage * 2 + Vector2i.ONE))
	var edge := (size - Vector2i.ONE) / 2
	for direction in _data.doors:
		for depth in 4:
			_reserve(Rect2i(direction * (edge - Vector2i.ONE * depth) - Vector2i.ONE, Vector2i(3, 3)))


## Tiles on or behind the slanted walls cannot be used.
func _close_outside() -> void:
	var edge := (size - Vector2i.ONE) / 2
	for tile in _tiles_in(Rect2i(-edge, size)):
		var distance := _shape.get_distance_to_wall(Vector2(tile) * TILE)
		if distance < 0.95:
			_occupied[tile] = true
		if distance < 0.7:
			_blocked[tile] = true


func _reserve(rect: Rect2i) -> void:
	for tile in _tiles_in(rect):
		_reserved[tile] = true


## Creatures walk around these tiles.
func _block(rect: Rect2i) -> void:
	for tile in _tiles_in(rect):
		_blocked[tile] = true


func _build_ground() -> void:
	var half := get_half_size()
	var hill_height: float = HILL_HEIGHTS.get(_data.type, 0.0)
	if _data.type == RoomData.Type.COMBAT and _rng.randf() < FLAT_CHANCE:
		hill_height = 0.0
	# A flat floor below everything. It reaches under the walls, so doorways have ground too.
	var top := -0.02 if hill_height > 0.0 else 0.0
	_add_box(Vector3(0.0, top - 0.5, 0.0), Vector3(half.x * 2.0 + 10.0, 1.0, half.y * 2.0 + 10.0), _floor_material)
	if hill_height <= 0.0:
		return

	for direction in _data.doors:
		_zero_areas.append(Rect2(Vector2(direction) * half, Vector2.ZERO).grow(DOOR_WIDTH))
	_flat_areas.append(Rect2(Vector2.ZERO, Vector2.ZERO).grow(TILE * 1.5))
	_terrain = Terrain.new(half, hill_height, _flat_areas, _zero_areas, _rng)
	var ground := _terrain.create_body(_floor_material)
	ground.collision_layer = SCENERY_LAYERS
	_room.add_child(ground)


func _build_walls() -> Dictionary[Vector2i, Door]:
	var doors: Dictionary[Vector2i, Door] = {}
	for i in _shape.get_wall_count():
		var wall := _shape.get_wall(i)
		var side := _shape.get_side(i)
		# Longer than needed, so there is no gap where two walls meet.
		var along := (wall[1] - wall[0]).normalized()
		var start := wall[0] - along * WALL_THICKNESS
		var end := wall[1] + along * WALL_THICKNESS
		_add_wall(start, end, _theme.wall_height, BARRIER_HEIGHT, null)
		if side not in _data.doors:
			_add_wall(start, end, 0.0, _theme.wall_height, _wall_material)
			continue

		# Two wall parts with the door between them, and one part above it.
		var middle := Vector2(side) * _shape.half
		var gap := along * DOOR_WIDTH / 2.0
		_add_wall(start, middle - gap, 0.0, _theme.wall_height, _wall_material)
		_add_wall(middle + gap, end, 0.0, _theme.wall_height, _wall_material)
		_add_wall(middle - gap, middle + gap, DOOR_HEIGHT, _theme.wall_height, _wall_material)
		var door: Door = DOOR.instantiate()
		door.position = _to_wall_center(middle, along)
		door.rotation.y = atan2(-side.x, -side.y)
		door.cave_seed = _rng.randi()
		door.is_hidden = side in _data.hidden_doors
		_room.add_child(door)
		doors[side] = door
	return doors


## A straight piece of wall between two points on the outline. Without a material it is invisible.
func _add_wall(start: Vector2, end: Vector2, bottom: float, top: float, material: Material) -> void:
	var along := (end - start).normalized()
	var center := _to_wall_center((start + end) / 2.0, along) + Vector3.UP * (bottom + top) / 2.0
	var box := _add_box(center, Vector3(start.distance_to(end), top - bottom, WALL_THICKNESS), material)
	box.rotation.y = -along.angle()


## Walls stand just outside the outline.
func _to_wall_center(spot: Vector2, along: Vector2) -> Vector3:
	var outward := Vector2(along.y, -along.x)
	spot += outward * WALL_THICKNESS / 2.0
	return Vector3(spot.x, 0.0, spot.y)


func _plan_layout() -> void:
	_tilt_chance = [0.0, 0.4, 0.8][_rng.randi_range(0, 2)]
	if _theme.lava_rivers.y > 0 and LAVA_ROOMS.has(_data.type):
		_add_lava(LAVA_ROOMS[_data.type])
	match _data.type:
		RoomData.Type.COMBAT, RoomData.Type.ELITE:
			_add_jump_tower()
			if _rng.randf() < 0.5:
				_add_jump_tower()
			for i in _rng.randi_range(1, 2):
				_add_stairs()
			if _rng.randf() < _theme.fire_pit_chance:
				_add_damage_zone()
			for i in _rng.randi_range(5, 8):
				_add_low_block()
			for i in _rng.randi_range(4, 7):
				_add_tree()
			for i in _rng.randi_range(_theme.bear_traps.x, _theme.bear_traps.y):
				_add_bear_trap()
		RoomData.Type.BOSS:
			_add_jump_tower()
			_add_jump_tower()
			for i in 3:
				_add_low_block()
			for i in 6:
				_add_tree()
		RoomData.Type.SHOP, RoomData.Type.SECRET:
			pass
		_:
			for i in 4:
				_add_tree()
	if _rng.randf() < POT_CHANCES.get(_data.type, 0.0):
		for i in _rng.randi_range(1, 3):
			_add_pots()
	if _rng.randf() < BLAST_CHANCES.get(_data.type, 0.0):
		for i in _rng.randi_range(1, 3):
			_add_blast_pots()


## Rivers with bridges, and round pools. They come first, because they need the most space.
func _add_lava(plan: Dictionary) -> void:
	var planner := LavaPlanner.new(_shape, _rng, func(spot: Vector2) -> bool:
		return _tiles_in(Rect2i(_to_tile(Vector3(spot.x, 0.0, spot.y)) - Vector2i.ONE, Vector2i(3, 3))).any(func(tile: Vector2i) -> bool: return _reserved.has(tile)))
	var rivers: Array[LavaPlanner.River] = []
	for i in plan.get("rivers", _rng.randi_range(_theme.lava_rivers.x, _theme.lava_rivers.y)):
		var river := planner.plan_river(plan.center, rivers)
		if river == null:
			break
		rivers.append(river)
		_claim_lava(Lava.create(river.points, river.widths))
		for bridge in river.bridges:
			_claim_bridge(bridge)
		var start := river.points[0]
		_pending.append(_build_lava_fall.bind(start))
	for i in plan.get("pools", _rng.randi_range(_theme.lava_pools.x, _theme.lava_pools.y)):
		var rect := _find_place(Vector2i(3, 3))
		if rect.has_area():
			var middle := _to_position(rect.position + Vector2i.ONE)
			_claim_lava(Lava.create([Vector2(middle.x, middle.z)], [_rng.randf_range(1.7, 2.7)]))


func _claim_lava(lava: Lava) -> void:
	_lava.append(lava)
	for spot in lava.get_spots():
		_zero_areas.append(Rect2(Vector2(spot.x, spot.y), Vector2.ZERO).grow(spot.z + 0.8))
	var edge := (size - Vector2i.ONE) / 2
	for tile in _tiles_in(Rect2i(-edge, size)):
		if lava.is_near(Vector2(tile) * TILE, 0.9):
			_occupied[tile] = true
	_pending.append(func() -> void:
		_room.add_child(lava)
		_nature.build_banks(lava, _is_on_bridge))


## Both ends of a bridge stay free.
func _claim_bridge(place: Transform2D) -> void:
	var half_length := LavaPlanner.WIDE + LavaPlanner.BRIDGE_REACH
	_bridges.append(place)
	for side: float in [-1.0, 1.0]:
		var foot := place.origin + place.x * side * (half_length + 0.8)
		_reserve(Rect2i(_to_tile(Vector3(foot.x, 0.0, foot.y)) - Vector2i.ONE, Vector2i(3, 3)))
		_zero_areas.append(Rect2(foot, Vector2.ZERO).grow(1.6))
	var number := _rng.randi()
	_pending.append(func() -> void:
		var bridge := LavaBridge.new()
		bridge.half_length = half_length
		bridge.number = number
		bridge.position = Vector3(place.origin.x, 0.0, place.origin.y)
		bridge.rotation.y = -place.x.angle()
		_room.add_child(bridge))


func _is_on_bridge(spot: Vector2) -> bool:
	return _bridges.any(func(bridge: Transform2D) -> bool:
		var local := bridge.affine_inverse() * spot
		return absf(local.y) < LavaBridge.WIDTH * 0.5 + 0.45 and absf(local.x) < LavaPlanner.WIDE + LavaPlanner.BRIDGE_REACH + 0.8)


## Where a river comes out of the wall.
func _build_lava_fall(start: Vector2) -> void:
	var nearest := 0
	for i in _shape.get_wall_count():
		if _get_wall_distance(start, i) > _get_wall_distance(start, nearest):
			nearest = i
	var outward := _shape.get_outward(nearest)
	# From behind the wall back onto it.
	var spot := start + outward * _get_wall_distance(start, nearest) * -1.0
	var fall := LavaFall.new()
	fall.setup(LavaPlanner.NARROW, _theme.wall_height * 0.8)
	fall.position = Vector3(spot.x, 0.0, spot.y)
	fall.rotation.y = atan2(-outward.x, -outward.y)
	_room.add_child(fall)


## Above 0 is behind it.
func _get_wall_distance(spot: Vector2, wall: int) -> float:
	return (spot - _shape.corners[wall]).dot(_shape.get_outward(wall))


## A platform that is too high to jump onto, with a jump pad next to it and health on top.
func _add_jump_tower() -> void:
	var is_wide := _rng.randf() < 0.5
	var rect := _find_place(Vector2i(5, 3) if is_wide else Vector2i(3, 5))
	if not rect.has_area():
		return
	var platform := Rect2i(rect.position, Vector2i(3, 3))
	var pad_offset := Vector2(3.5, 1.0) if is_wide else Vector2(1.0, 3.5)
	if _rng.randf() < 0.5:
		platform.position = rect.end - Vector2i(3, 3)
		pad_offset = Vector2(0.5, 1.0) if is_wide else Vector2(1.0, 0.5)
	var height := _rng.randf_range(4.0, 6.6)
	var kind := _nature.pick_solid()
	var tower_health := 25 if _rng.randf() < 0.5 else 10
	var has_health := _rng.randf() < TOWER_HEALTH_CHANCE
	var pad_position := _to_position(Vector2(rect.position) + pad_offset)
	_pending.append(func() -> void:
		var top := _build_block(platform, height, _roll_tilt(5.0), kind)
		if has_health:
			_build_health(tower_health, top)
		var pad: Node3D = JUMP_PAD.instantiate()
		pad.position = to_ground(pad_position)
		_room.add_child(pad))


## Two to four blocks that rise step by step.
func _add_stairs() -> void:
	var steps := _rng.randi_range(2, 4)
	var is_wide := _rng.randf() < 0.5
	var rect := _find_place(Vector2i(steps * 2, 2) if is_wide else Vector2i(2, steps * 2))
	if not rect.has_area():
		return
	var climbs_forward := _rng.randf() < 0.5
	var has_health := _rng.randf() < STAIRS_HEALTH_CHANCE
	# All steps are the same kind of thing.
	var kind := _nature.pick_solid()
	_pending.append(func() -> void:
		for i in steps:
			var offset := Vector2i(i * 2, 0) if is_wide else Vector2i(0, i * 2)
			var level := i + 1 if climbs_forward else steps - i
			var top := _build_block(Rect2i(rect.position + offset, Vector2i(2, 2)), level * STEP_HEIGHT, Basis.IDENTITY, kind)
			if level == steps and has_health:
				_build_health(10, top))


func _add_low_block() -> void:
	var rect := _find_place(Vector2i(_rng.randi_range(1, 3), _rng.randi_range(1, 3)))
	if rect.has_area():
		var height := _rng.randf_range(0.9, 1.9)
		_pending.append(func() -> void: _build_block(rect, height, _roll_tilt(16.0)))


func _add_tree() -> void:
	var rect := _find_place(Vector2i.ONE)
	if rect.has_area():
		_pending.append(func() -> void:
			_nature.build_tree(to_ground(_to_position(rect.position)), _roll_tilt(8.0))
			_block(rect))


## A little group of pots. Nobody has to walk around them, so they do not block the tile.
func _add_pots() -> void:
	var rect := _find_place(Vector2i.ONE)
	if not rect.has_area():
		return
	_pot_tiles[rect.position] = true
	var count := _rng.randi_range(2, 4)
	var turn := _rng.randf() * TAU
	_pending.append(func() -> void:
		for i in count:
			var pot: Pot = POT.instantiate()
			var offset := Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * i / count) * _rng.randf_range(0.5, 0.65)
			pot.position = to_ground(_to_position(rect.position) + offset)
			pot.roll(_rng)
			_room.add_child(pot))


## One or two explosive pots. Two of them set each other off.
func _add_blast_pots() -> void:
	var rect := _find_place(Vector2i.ONE)
	if not rect.has_area():
		return
	_pot_tiles[rect.position] = true
	var count := _rng.randi_range(1, 2)
	var side := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU) * 0.55
	_pending.append(func() -> void:
		for i in count:
			var pot: BlastPot = BLAST_POT.instantiate()
			var offset := side * (i * 2 - 1) if count > 1 else Vector3.ZERO
			pot.position = to_ground(_to_position(rect.position) + offset)
			pot.rotation.y = _rng.randf() * TAU
			_room.add_child(pot))


func _add_damage_zone() -> void:
	var rect := _find_place(Vector2i(3, 3))
	if rect.has_area():
		_pending.append(func() -> void:
			var zone: Node3D = DAMAGE_ZONE.instantiate()
			zone.position = to_ground(_to_position(rect.position + Vector2i.ONE))
			_room.add_child(zone)
			_block(rect))


## On one tile, so there is always a way around it.
func _add_bear_trap() -> void:
	var rect := _find_place(Vector2i.ONE)
	if not rect.has_area():
		return
	var turn := _rng.randf() * TAU
	_pending.append(func() -> void:
		var trap: BearTrap = BEAR_TRAP.instantiate()
		trap.position = to_ground(_to_position(rect.position))
		trap.rotation.y = turn
		_room.add_child(trap)
		_block(rect))


func _build_health(amount: int, spot: Vector3) -> void:
	var pickup: HealthPickup = HEALTH_PICKUP.instantiate()
	pickup.heal_amount = amount
	pickup.position = spot
	_room.add_child(pickup)


## Returns a random rotation: upright, or leaning up to the given angle and turned a little.
func _roll_tilt(max_degrees: float) -> Basis:
	if _rng.randf() >= _tilt_chance:
		return Basis.IDENTITY
	var axis := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
	var lean := deg_to_rad(_rng.randf_range(max_degrees * 0.4, max_degrees))
	var turn := deg_to_rad(_rng.randf_range(-12.0, 12.0))
	return Basis(axis, lean) * Basis(Vector3.UP, turn)


## Finds a random free area and claims it. Returns an empty area if there is no room.
func _find_place(area: Vector2i) -> Rect2i:
	var edge := (size - Vector2i.ONE) / 2
	var first := -edge + Vector2i.ONE * _margin
	var last := edge - area - Vector2i.ONE * (_margin - 1)
	for attempt in 40:
		var rect := Rect2i(Vector2i(_rng.randi_range(first.x, last.x), _rng.randi_range(first.y, last.y)), area)
		var is_free := _tiles_in(rect.grow(_margin)).all(func(tile: Vector2i) -> bool: return not _occupied.has(tile))
		if is_free and _tiles_in(rect).all(func(tile: Vector2i) -> bool: return not _reserved.has(tile)):
			for tile in _tiles_in(rect):
				_occupied[tile] = true
			_flat_areas.append(Rect2((Vector2(rect.position) - Vector2.ONE * 0.5) * TILE, Vector2(rect.size) * TILE))
			return rect
	return Rect2i()


func _tiles_in(rect: Rect2i) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			tiles.append(Vector2i(x, y))
	return tiles


func _to_position(tile: Vector2) -> Vector3:
	return Vector3(tile.x, 0.0, tile.y) * TILE


func _to_tile(spot: Vector3) -> Vector2i:
	return Vector2i(roundi(spot.x / TILE), roundi(spot.z / TILE))


## Builds something solid that rises the given height above the ground.
## Returns the middle of its top. Without a kind it picks something that fits.
func _build_block(rect: Rect2i, height: float, tilt := Basis.IDENTITY, kind := -1) -> Vector3:
	var middle := _to_position(Vector2(rect.position) + Vector2(rect.size - Vector2i.ONE) / 2.0)
	var ground := to_ground(middle)
	var area := Vector2(rect.size) * TILE
	_block(rect)
	if kind < 0:
		return _nature.build_block(ground, area, height, tilt)
	return _nature.build_solid(kind, ground, area, height, tilt)


func _decorate() -> void:
	var decorator := _theme.create_decorator(_room, _shape, _data.doors, to_ground, _is_open_ground, _rng.randi())
	decorator.decorate(LUSHNESS.get(_data.type, 1.0), _data.get_color())


## Whether nothing solid, no fire and no reward is at a spot, so plants can grow there.
func _is_open_ground(spot: Vector3) -> bool:
	if _blocked.has(_to_tile(spot)) or _pot_tiles.has(_to_tile(spot)) or Vector2(spot.x, spot.z).length() < 1.6:
		return false
	var flat_spot := Vector2(spot.x, spot.z)
	if _lava.any(func(lava: Lava) -> bool: return lava.is_near(flat_spot, 0.35)) or _is_on_bridge(flat_spot):
		return false
	var half := get_half_size()
	# The shop has a rug, and doors need to stay clear.
	if _data.type == RoomData.Type.SHOP and absf(spot.x) < 7.0 and absf(spot.z + 1.2) < 3.3:
		return false
	if STAGES.has(_data.type) and maxf(absf(spot.x), absf(spot.z)) < STAGES[_data.type].x * TILE:
		return false
	for direction in _data.doors:
		if Vector2(spot.x, spot.z).distance_to(Vector2(direction) * half) < 3.6:
			return false
	return _shape.get_distance_to_wall(Vector2(spot.x, spot.z)) > 0.1


## Adds a solid box. Without a material it is invisible.
func _add_box(center: Vector3, box_size: Vector3, material: Material) -> StaticBody3D:
	var box := StaticBody3D.new()
	box.position = center
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	collision.shape = shape
	box.add_child(collision)
	if material:
		box.collision_layer = SCENERY_LAYERS
		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = box_size
		mesh.material = material
		mesh_instance.mesh = mesh
		box.add_child(mesh_instance)
	_room.add_child(box)
	return box
