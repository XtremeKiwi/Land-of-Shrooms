class_name WikiEntry
extends RefCounted
## One page of the wiki, ready to be shown: made from a creature, from loot or from a written page.

const RARITY_ORDER: Array[LootPool.Rarity] = [LootPool.Rarity.COMMON, LootPool.Rarity.RARE, LootPool.Rarity.EPIC]

## How many rooms the boss usually is away from the start.
const BOSS_DISTANCE := 7

var title := ""
var text := ""
## Rows with a name and a value.
var stats: Array[PackedStringArray] = []
## Creates the thing in the picture. Not valid if there is no picture.
var make_model := Callable()


static func collect(category: WikiCategory) -> Array[WikiEntry]:
	var entries: Array[WikiEntry] = []
	for scene in category.creatures:
		entries.append(_from_creature(scene))
	for pool in category.pools:
		for choice: Resource in pool.get_choices():
			entries.append(_from_companion(pool, choice) if _is_companion(choice) else _from_loot(pool, choice))
	for page in category.pages:
		var entry := WikiEntry.new()
		entry.title = page.title
		entry.text = page.text
		if page.scene:
			entry.make_model = page.scene.instantiate
		entries.append(entry)
	return entries


func _add(stat_name: String, value: Variant) -> void:
	stats.append(PackedStringArray([stat_name, str(value)]))


## The sample never enters the game, so only its settings can be read.
static func _from_creature(scene: PackedScene) -> WikiEntry:
	var entry := WikiEntry.new()
	var sample: Node3D = scene.instantiate()
	if sample is Player:
		_fill_from_character(entry, sample)
		entry.make_model = scene.instantiate
		return entry
	entry.title = sample.kind
	entry.text = sample.description
	entry.make_model = scene.instantiate
	var health: HealthComponent = Component.find(sample, HealthComponent)
	var movement: MovementComponent = Component.find(sample, MovementComponent)
	var home := LevelRoster.find_home(scene)
	if sample is Boss:
		entry._add("Health", "about %d" % snappedi(roundi(health.max_health * (Room.DIFFICULTY + Room.HEALTH_PER_ROOM * BOSS_DISTANCE) * home.health_factor), 10))
	elif sample is AggressiveMob:
		# Enemies in a run are tougher than their settings.
		entry._add("Health", "%d in the first rooms, more later" % roundi(health.max_health * (Room.DIFFICULTY + Room.HEALTH_PER_ROOM) * home.health_factor))
	else:
		entry._add("Health", health.max_health)
	entry._add("Speed", "%.1f m per second" % movement.sprint_speed if movement.sprint_speed > 0.0 else "Never moves")
	for child in sample.get_children():
		if child is AttackComponent:
			var attack: AttackComponent = child
			var factor := (Room.DIFFICULTY + Room.DAMAGE_PER_ROOM) * home.damage_factor if sample is AggressiveMob else 1.0
			attack.damage = roundi(attack.damage * factor)
			entry._add(_name_attack(attack), _describe_attack(attack))
			for effect in _describe_effects(attack):
				entry._add("", effect)
		elif child is HealAuraComponent:
			entry._add("Healing", child.describe())
	if sample is Companion:
		entry._add("Each level", "+%d %% health and damage" % roundi(Companion.POWER_PER_LEVEL * 100.0))
		entry._add("Knocked out", "gets up after %d s" % sample.knockout_time)
	if sample is AggressiveMob:
		entry._add("Gold", sample.gold)
	sample.free()
	return entry


## "ChargeAttackComponent" becomes "Charge".
static func _name_attack(attack: AttackComponent) -> String:
	var attack_name := String(attack.name).trim_suffix("AttackComponent").capitalize()
	return attack_name if attack_name else "Attack"


static func _describe_attack(attack: AttackComponent) -> String:
	if attack is ProjectileAttackComponent and attack.count > 1:
		return "%d x %d damage" % [attack.count, attack.damage]
	return "%d damage" % attack.damage


static func _is_companion(choice: Resource) -> bool:
	if choice is not PackedScene:
		return false
	var sample: Node = choice.instantiate()
	var result := sample is Companion
	sample.free()
	return result


## A creature that is also for sale.
static func _from_companion(pool: LootPool, scene: PackedScene) -> WikiEntry:
	var entry := _from_creature(scene)
	entry._add("Shop price", "%d gold, %d if rare, %d if epic" % RARITY_ORDER.map(pool.get_price))
	return entry


static func _from_loot(pool: LootPool, choice: Resource) -> WikiEntry:
	var entry := WikiEntry.new()
	var rng := RandomNumberGenerator.new()
	entry.make_model = func() -> Node3D: return pool.make(choice, LootPool.Rarity.COMMON, rng)
	if choice is Powerup:
		entry.title = choice.name
		entry.text = "Works at once and for the rest of the run. You can stack as many as you find."
		for rarity in RARITY_ORDER:
			entry._add(_name_rarity(rarity), StatsComponent.describe(choice.stat, choice.get_amount(rarity)))
	elif pool is WeaponPool:
		_fill_from_weapon(entry, choice.instantiate())
	else:
		_fill_from_upgrade(entry, choice.instantiate())
	entry._add("Shop price", "%d gold, %d if rare, %d if epic" % RARITY_ORDER.map(pool.get_price))
	return entry


static func _fill_from_weapon(entry: WikiEntry, sample: Weapon) -> void:
	entry.title = sample.item_name
	entry.text = sample.description
	entry._add("Slot", "Ranged" if sample.slot == Item.Slot.RANGED else "Melee")
	var normal: AttackComponent = sample.get_node("AttackComponent")
	var special: AttackComponent = sample.get_node("SpecialAttackComponent")
	special.is_special = true
	for attack: AttackComponent in [normal, special]:
		entry._add(sample.use_text if attack == normal else sample.special_text, attack.describe(null))
		for effect in _describe_effects(attack):
			entry._add("", effect)
	for rarity: LootPool.Rarity in [LootPool.Rarity.RARE, LootPool.Rarity.EPIC]:
		entry._add(_name_rarity(rarity), "+%d %% damage and a bonus" % roundi((WeaponPool.DAMAGE_BY_RARITY[rarity] - 1.0) * 100.0))
	sample.free()


## Passive items say what they do at every level.
static func _fill_from_upgrade(entry: WikiEntry, sample: Node3D) -> void:
	entry.title = sample.kind
	entry.text = "%s.\nFinding it again makes it stronger. Rare ones start at level 2, epic ones at level 3." % sample.description
	if sample is PassiveItem:
		for level: int in [1, 2, 3, 5]:
			sample.level = level
			entry._add("Level %d" % level, sample.get_stat_line().trim_suffix(" (ready)"))
	sample.free()


static func _describe_effects(attack: AttackComponent) -> PackedStringArray:
	var lines := PackedStringArray()
	for child in attack.get_children():
		if child is AttackEffect or child is PowerRule:
			lines.append(child.describe())
	return lines


## Everything about someone who can be played. Also used by the character menu.
static func _fill_from_character(entry: WikiEntry, sample: Player) -> void:
	entry.title = sample.kind
	entry.text = sample.description
	var ability: CharacterAbility = Component.find(sample, CharacterAbility)
	entry._add("Ability", "%s: %s" % [ability.title, ability.description])
	entry._add("Recharge", "%d s" % ability.cooldown)
	entry._add("Health", (Component.find(sample, HealthComponent) as HealthComponent).max_health)
	entry._add("Speed", "%.1f m per second" % (Component.find(sample, MovementComponent) as MovementComponent).sprint_speed)
	for advantage in sample.advantages:
		entry._add("+", advantage)
	for weakness in sample.weaknesses:
		entry._add("-", weakness)
	sample.free()


static func _name_rarity(rarity: LootPool.Rarity) -> String:
	var rarity_name: String = LootPool.RARITIES[rarity].name
	return rarity_name if rarity_name else "Common"
