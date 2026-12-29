class_name Room
extends Node3D
## One room of a run. Builds itself, spawns its enemies and rewards,
## and unlocks its doors when every enemy is dead.

signal cleared
## The speed bonus for clearing the room.
signal bonus_earned(gold: int)
signal door_entered(direction: Vector2i)
signal enemy_beaten

const WEAPON_CHEST := preload("res://scenes/rooms/loot_chest.tscn")
const RANGED_CHEST := preload("res://scenes/rooms/ranged_chest.tscn")
const SHOP := preload("res://scenes/shop/shop.tscn")
const FORTUNE_TELLER := preload("res://scenes/fortune/fortune_teller.tscn")
const SACRIFICE_ALTAR := preload("res://scenes/sacrifice/sacrifice_altar.tscn")
const GAMBLING_DEN := preload("res://scenes/gamble/gambling_den.tscn")
const POWERUP_CHEST := preload("res://scenes/rooms/powerup_chest.tscn")
const COMPANION_CHEST := preload("res://scenes/rooms/companion_chest.tscn")
const PASSIVE_CHEST := preload("res://scenes/rooms/passive_chest.tscn")
const HEALTH_PICKUP := preload("res://scenes/pickups/health_pickup.tscn")

## Which chest each reward comes in, and how rare its content is at least.
const CHESTS := {
	RoomData.Reward.WEAPON: { "scene": WEAPON_CHEST, "rarity": LootPool.Rarity.COMMON },
	RoomData.Reward.RARE_WEAPON: { "scene": WEAPON_CHEST, "rarity": LootPool.Rarity.RARE },
	RoomData.Reward.RANGED_WEAPON: { "scene": RANGED_CHEST, "rarity": LootPool.Rarity.COMMON },
	RoomData.Reward.POWERUP: { "scene": POWERUP_CHEST, "rarity": LootPool.Rarity.COMMON },
	RoomData.Reward.RARE_POWERUP: { "scene": POWERUP_CHEST, "rarity": LootPool.Rarity.RARE },
	RoomData.Reward.COMPANION: { "scene": COMPANION_CHEST, "rarity": LootPool.Rarity.COMMON },
	RoomData.Reward.PASSIVE: { "scene": PASSIVE_CHEST, "rarity": LootPool.Rarity.COMMON },
}

## No enemy appears closer than this to the door the player comes through.
const SAFE_DISTANCE := 12.0
## The main switch for how hard the game is: multiplies the health and damage of all enemies.
## 1.0 is normal. They also get a bit tougher in every room further from the start.
const DIFFICULTY := 1.3
const HEALTH_PER_ROOM := 0.05
const DAMAGE_PER_ROOM := 0.035

## The rooms are meant to be crowded.
const CROWD := 2
const MAX_ENEMY_POINTS := 13 * CROWD
## There are many of them, so each one drops a bit less.
const GOLD_SHARE := 0.6
## Seconds to clear a room: a base, plus one for this much enemy health.
const BASE_TIME := 30.0
const HEALTH_PER_SECOND := 9.0
## About how much health each of the little ones on a Budding Cap has.
const BUD_HEALTH := 25
## The biggest possible speed bonus: a base, plus one gold for this much enemy health.
## Gold in a secret room, if it holds no item.
const SECRET_GOLD := Vector2i(50, 80)
const BASE_BONUS := 15
const HEALTH_PER_GOLD := 19.0

var data: RoomData
var doors: Dictionary[Vector2i, Door] = {}
## Only set in the boss room.
var boss: Boss = null
## Only set in rooms with enemies.
var timer: RoomTimer = null
var is_cleared := false

var _builder: RoomBuilder
## The rooms behind the doors.
var _neighbors: Dictionary[Vector2i, RoomData] = {}
var _rng: RandomNumberGenerator
var _enemies_left := 0


## Builds the room. The entrance is the direction of the door the player comes through.
func setup(room_data: RoomData, entrance: Vector2i, rng: RandomNumberGenerator) -> void:
	data = room_data
	_rng = rng
	_builder = RoomBuilder.new(self, data, rng)
	doors = _builder.build()
	for direction in doors:
		doors[direction].entered.connect(door_entered.emit.bind(direction))
		doors[direction].found.connect(_on_secret_found.bind(direction))
	_spawn_inhabitants(get_entry_position(entrance))


## Call this every time the player comes in.
func enter(floor_rooms: Dictionary[Vector2i, RoomData]) -> void:
	data.visited = true
	data.discovered = true
	for direction in doors:
		var target := floor_rooms[data.cell + direction]
		doors[direction].show_target(target)
		_neighbors[direction] = target
		if not doors[direction].is_hidden:
			target.discovered = true
	if _enemies_left == 0:
		_clear()
	elif timer:
		timer.start()


func _on_secret_found(direction: Vector2i) -> void:
	data.hidden_doors.erase(direction)
	_neighbors[direction].discovered = true
	Sounds.play(Sounds.SECRET)
	Toast.announce(self, "A secret room!", "There was a passage behind the boulders")


## The color of the room behind a door.
func get_door_color(direction: Vector2i) -> Color:
	return _neighbors[direction].get_color() if _neighbors.has(direction) else Color.WHITE


## The ground in the middle, where rewards appear.
func get_center() -> Vector3:
	return _builder.to_ground(Vector3.ZERO)


## Where the player stands after coming through a door. (0, 0) means no door: near the center.
func get_entry_position(direction: Vector2i) -> Vector3:
	if direction == Vector2i.ZERO:
		return Vector3(0.0, 0.0, 6.0)
	var half := _builder.get_half_size() - Vector2.ONE * 5.5
	return _builder.to_ground(Vector3(direction.x * half.x, 0.0, direction.y * half.y)) + Vector3.UP * 0.05


## Writes down what is still lying here, for the map.
func update_leftovers() -> void:
	data.leftovers.clear()
	var objects := get_children()
	for child in get_children():
		# What was bought but not taken lies inside the shop.
		if child is Shop:
			objects.append_array(child.get_children())
	for object in objects:
		var kind := _get_leftover_kind(object)
		if kind >= 0 and kind not in data.leftovers:
			data.leftovers.append(kind)
	data.leftovers.sort()


## Returns a RoomData.Leftover, or -1 for things that cannot be taken.
func _get_leftover_kind(object: Node) -> int:
	if object.is_queued_for_deletion():
		return -1
	if object is HealthPickup:
		return RoomData.Leftover.HEALTH
	if object is GoldPickup:
		return RoomData.Leftover.GOLD
	if object is Item:
		return RoomData.Leftover.WEAPON
	if object is PowerupPickup:
		return RoomData.Leftover.POWERUP
	if object is CompanionPickup:
		return RoomData.Leftover.COMPANION
	if object is PassivePickup:
		return RoomData.Leftover.PASSIVE
	return RoomData.Leftover.CHEST if object is LootChest and not object.is_open else -1


func _spawn_inhabitants(entry: Vector3) -> void:
	match data.type:
		RoomData.Type.START, RoomData.Type.TREASURE, RoomData.Type.SECRET:
			_give_reward()
		RoomData.Type.REST:
			_add_health(50, Vector3.ZERO)
			for i in 3:
				_add_to_room(data.theme.animal.instantiate(), _builder.find_free_spot(entry, 4.0))
		RoomData.Type.SHOP:
			_add_shop.call_deferred()
		RoomData.Type.FORTUNE:
			_add_to_room.call_deferred(FORTUNE_TELLER.instantiate(), Vector3.ZERO)
		RoomData.Type.GAMBLE:
			_add_to_room.call_deferred(GAMBLING_DEN.instantiate(), Vector3.ZERO)
		RoomData.Type.SACRIFICE:
			_add_to_room.call_deferred(SACRIFICE_ALTAR.instantiate(), Vector3.ZERO)
		RoomData.Type.COMBAT:
			_spawn_enemies((5 + data.distance) * CROWD, entry)
		RoomData.Type.ELITE:
			var elite: AggressiveMob = _pick_enemy(4, true).scene.instantiate()
			elite.empower(2.5, 1.5, 1.35)
			elite.gold *= 4
			_add_enemy(elite, _builder.find_free_spot(entry, SAFE_DISTANCE))
			_spawn_enemies((4 + data.distance / 2) * CROWD, entry)
		RoomData.Type.BOSS:
			boss = RandomTools.pick(_rng, data.theme.bosses).instantiate()
			boss.summon_requested.connect(_spawn_helpers)
			_add_enemy(boss, Vector3.ZERO)
	if _enemies_left > 0:
		_create_timer()


## Gives rooms with more and tougher enemies more time and a bigger bonus.
func _create_timer() -> void:
	timer = RoomTimer.new()
	add_child(timer)
	var total_health := 0
	for child in get_children():
		if child is AggressiveMob:
			total_health += (Component.find(child, HealthComponent) as HealthComponent).max_health
		if child is BuddingCap:
			total_health += roundi(BUD_HEALTH * child.bud_count * data.theme.health_factor)
	if data.type == RoomData.Type.BOSS:
		timer.time_limit = data.theme.boss_time
		timer.max_bonus = 0
	else:
		timer.time_limit = snappedf(BASE_TIME + total_health / HEALTH_PER_SECOND, 5.0)
		timer.max_bonus = roundi(BASE_BONUS + total_health / HEALTH_PER_GOLD)


func _add_shop() -> void:
	var shop: Shop = SHOP.instantiate()
	add_child(shop)
	shop.stock(_rng)


## Spends points on a random mix of enemies.
func _spawn_enemies(points: int, entry: Vector3) -> void:
	points = mini(points, MAX_ENEMY_POINTS)
	while points > 0:
		var choice := _pick_enemy(points)
		points -= choice.cost
		_add_enemy(choice.scene.instantiate(), _builder.find_free_spot(entry, SAFE_DISTANCE))


## Returns a random enemy that is allowed here and costs at most this many points.
func _pick_enemy(points: int, is_elite := false) -> EnemyEntry:
	return RandomTools.pick_weighted(_rng, data.theme.enemies.filter(func(enemy: EnemyEntry) -> bool:
		return enemy.cost <= points and enemy.from <= data.distance and (enemy.can_be_elite or not is_elite)))


func _spawn_helpers(count: int, away_from: Vector3) -> void:
	for i in count:
		_add_enemy(boss.helper.instantiate(), _builder.find_free_spot(away_from, 5.0))


func _add_enemy(enemy: AggressiveMob, spot: Vector3) -> void:
	_enemies_left += 1
	enemy.empower(
		(DIFFICULTY + HEALTH_PER_ROOM * data.distance) * data.theme.health_factor,
		(DIFFICULTY + DAMAGE_PER_ROOM * data.distance) * data.theme.damage_factor, 1.0)
	# In a room there is no hiding: they attack as soon as the player comes in.
	var chasing: ChaseComponent = Component.find(enemy, ChaseComponent)
	chasing.detect_distance = INF
	chasing.lose_distance = INF
	_add_to_room(enemy, spot)
	var health: HealthComponent = Component.find(enemy, HealthComponent)
	health.died.connect(_on_enemy_died.bind(enemy))
	enemy.reinforcements_wanted.connect(_add_reinforcements)


## They count from now on, but can only be added after this physics step.
func _add_reinforcements(scene: PackedScene, count: int, spot: Vector3) -> void:
	_enemies_left += count
	(func() -> void:
		_enemies_left -= count
		for i in count:
			_add_enemy(scene.instantiate(), AggressiveMob.get_ring_spot(spot, i, count))).call_deferred()


func _on_enemy_died(enemy: AggressiveMob) -> void:
	GoldPickup.scatter.call_deferred(self, enemy.global_position, ceili(enemy.gold * GOLD_SHARE))
	_enemies_left -= 1
	enemy_beaten.emit()
	if _enemies_left == 0:
		_clear()


func _clear() -> void:
	for door: Door in doors.values():
		door.open()
	if is_cleared:
		return
	is_cleared = true
	if timer:
		Sounds.play(Sounds.DOOR)
		# After a boss there is a bigger one.
		if data.type != RoomData.Type.BOSS:
			Sounds.play(Sounds.CLEARED)
		timer.stop()
		if timer.max_bonus > 0:
			bonus_earned.emit(timer.get_bonus())
	if data.type == RoomData.Type.COMBAT or data.type == RoomData.Type.ELITE:
		_give_reward()
	cleared.emit()


func _give_reward() -> void:
	if data.reward == RoomData.Reward.HEALTH:
		_add_health(25, Vector3.ZERO)
	elif data.reward == RoomData.Reward.GOLD:
		_add_gold.call_deferred(_rng.randi_range(SECRET_GOLD.x, SECRET_GOLD.y))
	elif CHESTS.has(data.reward):
		_add_chest(CHESTS[data.reward].scene, CHESTS[data.reward].rarity)


func _add_chest(scene: PackedScene, minimum_rarity: LootPool.Rarity) -> void:
	var chest: LootChest = scene.instantiate()
	chest.minimum_rarity = minimum_rarity
	chest.rng = _rng
	# Deferred, because enemies die in the middle of a physics step.
	_add_to_room.call_deferred(chest, Vector3.ZERO)


## A heap of coins. The room has to be in the scene to know where the ground is.
func _add_gold(amount: int) -> void:
	if not is_inside_tree():
		await tree_entered
	GoldPickup.scatter(self, global_position + Vector3.UP * 0.3, amount, 2.0)


func _add_health(amount: int, spot: Vector3) -> void:
	var pickup: HealthPickup = HEALTH_PICKUP.instantiate()
	pickup.heal_amount = amount
	_add_to_room.call_deferred(pickup, spot)


func _add_to_room(object: Node3D, spot: Vector3) -> void:
	# The center is where rewards appear, and it can be on a hill.
	object.position = _builder.to_ground(spot) if spot == Vector3.ZERO else spot
	add_child(object)
