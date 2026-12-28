class_name FloorGenerator
extends RefCounted
## Creates a random floor: about 25 connected rooms on a grid, with the boss far from the start
## and a few secret rooms behind boulders.

const MIN_ROOMS := 22
const MAX_ROOMS := 28
const MIN_BOSS_DISTANCE := 6
## How often a new room may touch more than one other room, which creates loops.
const LOOP_CHANCE := 0.12
## Not every floor has these.
const FORTUNE_CHANCE := 0.7
const SACRIFICE_CHANCE := 0.6
const GAMBLE_CHANCE := 0.65
const MIN_SECRETS := 2
const MAX_SECRETS := 3
## Half of them hold gold, the others an item.
const SECRET_REWARDS: Array[RoomData.Reward] = [RoomData.Reward.GOLD, RoomData.Reward.GOLD, RoomData.Reward.GOLD,
	RoomData.Reward.PASSIVE, RoomData.Reward.RARE_WEAPON, RoomData.Reward.RARE_POWERUP]


## Returns all rooms by their position on the grid. The start is at (0, 0).
static func generate(rng: RandomNumberGenerator, theme: LevelTheme) -> Dictionary[Vector2i, RoomData]:
	# Some random shapes have no good place for the boss. Then simply try again.
	while true:
		var rooms := _create_shape(rng)
		_connect_rooms(rooms)
		_measure_distances(rooms)
		if _assign_types(rooms, rng, theme):
			return rooms
	return {}


## Grows the floor one room at a time from the start.
static func _create_shape(rng: RandomNumberGenerator) -> Dictionary[Vector2i, RoomData]:
	var rooms: Dictionary[Vector2i, RoomData] = { Vector2i.ZERO: RoomData.new() }
	var room_count := rng.randi_range(MIN_ROOMS, MAX_ROOMS)
	while rooms.size() < room_count:
		var from: Vector2i = RandomTools.pick(rng, rooms.keys())
		var cell := from + RoomData.DIRECTIONS[rng.randi_range(0, 3)]
		if rooms.has(cell):
			continue
		var neighbors := RoomData.DIRECTIONS.filter(
			func(direction: Vector2i) -> bool: return rooms.has(cell + direction))
		if neighbors.size() > 1 and rng.randf() > LOOP_CHANCE:
			continue
		var room := RoomData.new()
		room.cell = cell
		rooms[cell] = room
	return rooms


static func _connect_rooms(rooms: Dictionary[Vector2i, RoomData]) -> void:
	for cell in rooms:
		for direction in RoomData.DIRECTIONS:
			if rooms.has(cell + direction):
				rooms[cell].doors.append(direction)


static func _measure_distances(rooms: Dictionary[Vector2i, RoomData]) -> void:
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	var seen := { Vector2i.ZERO: true }
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for direction in rooms[cell].doors:
			var next := cell + direction
			if not seen.has(next):
				seen[next] = true
				rooms[next].distance = rooms[cell].distance + 1
				queue.append(next)


## Decides what each room is. Returns false if the shape is not suitable.
static func _assign_types(rooms: Dictionary[Vector2i, RoomData], rng: RandomNumberGenerator, theme: LevelTheme) -> bool:
	var dead_ends: Array[RoomData] = []
	var others: Array[RoomData] = []
	for room: RoomData in rooms.values():
		if room.distance == 0:
			room.type = RoomData.Type.START
			room.reward = RoomData.Reward.RANGED_WEAPON
		elif room.doors.size() == 1:
			dead_ends.append(room)
		else:
			others.append(room)

	dead_ends.sort_custom(func(a: RoomData, b: RoomData) -> bool: return a.distance > b.distance)
	if dead_ends.size() < 3 or dead_ends[0].distance < MIN_BOSS_DISTANCE:
		return false
	dead_ends.pop_front().type = RoomData.Type.BOSS

	# Special rooms go in dead ends first, because they are worth a detour.
	RandomTools.shuffle(rng, dead_ends)
	RandomTools.shuffle(rng, others)
	var candidates := dead_ends + others
	var special: Array[RoomData.Type] = [
		RoomData.Type.SHOP, RoomData.Type.TREASURE, RoomData.Type.REST, RoomData.Type.ELITE, RoomData.Type.ELITE,
		RoomData.Type.TREASURE, RoomData.Type.SHOP, RoomData.Type.REST, RoomData.Type.ELITE]
	if rng.randf() < FORTUNE_CHANCE:
		special.push_front(RoomData.Type.FORTUNE)
	if rng.randf() < SACRIFICE_CHANCE:
		special.push_front(RoomData.Type.SACRIFICE)
	if rng.randf() < GAMBLE_CHANCE:
		special.push_front(RoomData.Type.GAMBLE)
	for type in special:
		candidates.pop_front().type = type
	_assign_rewards(rooms, rng)
	_add_secrets(rooms, rng)
	for room: RoomData in rooms.values():
		room.theme = theme
		room.shape = RoomShape.create(room.type, room.doors, rng, theme.extra_tiles)
	return true


## Puts small rooms in empty places next to the others. Only boulders show where they are.
static func _add_secrets(rooms: Dictionary[Vector2i, RoomData], rng: RandomNumberGenerator) -> void:
	var places: Array[Dictionary] = []
	for host: RoomData in rooms.values():
		if host.type in [RoomData.Type.START, RoomData.Type.BOSS]:
			continue
		for direction in RoomData.DIRECTIONS:
			if not rooms.has(host.cell + direction):
				places.append({ "host": host, "direction": direction })
	RandomTools.shuffle(rng, places)
	var count := rng.randi_range(MIN_SECRETS, MAX_SECRETS)
	for place in places:
		var host: RoomData = place.host
		var cell: Vector2i = host.cell + place.direction
		# One secret for each room at most, and no two in the same place.
		if rooms.has(cell) or host.hidden_doors:
			continue
		var secret := RoomData.new()
		secret.cell = cell
		secret.type = RoomData.Type.SECRET
		secret.distance = host.distance + 1
		secret.doors = [-place.direction]
		secret.reward = RandomTools.pick(rng, SECRET_REWARDS)
		host.doors.append(place.direction)
		host.hidden_doors.append(place.direction)
		rooms[cell] = secret
		count -= 1
		if count == 0:
			return


static func _assign_rewards(rooms: Dictionary[Vector2i, RoomData], rng: RandomNumberGenerator) -> void:
	# Taking turns makes sure every floor has weapons, powerups and a companion to find.
	var treasures := [RoomData.Reward.COMPANION, RoomData.Reward.POWERUP]
	var elites := [RoomData.Reward.RARE_WEAPON, RoomData.Reward.RARE_POWERUP]
	for room: RoomData in rooms.values():
		match room.type:
			RoomData.Type.TREASURE: room.reward = _take_turn(treasures)
			RoomData.Type.REST: room.reward = RoomData.Reward.HEALTH
			RoomData.Type.ELITE: room.reward = _take_turn(elites)
			RoomData.Type.COMBAT: room.reward = _roll_combat_reward(rng)
	# One more companion and two passive items for certain, for winning fights.
	var fights := rooms.values().filter(func(room: RoomData) -> bool: return room.type == RoomData.Type.COMBAT)
	RandomTools.shuffle(rng, fights)
	var certain := [RoomData.Reward.COMPANION, RoomData.Reward.PASSIVE, RoomData.Reward.PASSIVE]
	for i in mini(certain.size(), fights.size()):
		fights[i].reward = certain[i]


## Returns the first value and moves it to the back.
static func _take_turn(values: Array) -> Variant:
	values.append(values.pop_front())
	return values.back()


static func _roll_combat_reward(rng: RandomNumberGenerator) -> RoomData.Reward:
	var roll := rng.randf()
	if roll < 0.12:
		return RoomData.Reward.HEALTH
	if roll < 0.36:
		return RoomData.Reward.POWERUP
	if roll < 0.5:
		return RoomData.Reward.WEAPON
	if roll < 0.7:
		return RoomData.Reward.PASSIVE
	return RoomData.Reward.COMPANION if roll < 0.82 else RoomData.Reward.NONE
