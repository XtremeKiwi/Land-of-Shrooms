class_name WeaponPool
extends LootPool
## Creates random weapons: a random type, a rarity, and a bonus for the better rarities.
## To add a weapon to the game, add its scene to one of the lists in the Inspector.

const DAMAGE_BY_RARITY := { Rarity.COMMON: 1.0, Rarity.RARE: 1.25, Rarity.EPIC: 1.6 }
## Rare and epic weapons get one of these. Values multiply the original.
const BONUSES: Array[Dictionary] = [
	{ "name": "Swift", "damage": 1.0, "cooldown": 0.7, "reach": 1.0, "knockback": 1.0 },
	{ "name": "Savage", "damage": 1.3, "cooldown": 1.0, "reach": 1.0, "knockback": 1.0 },
	{ "name": "Long", "damage": 1.0, "cooldown": 1.0, "reach": 1.3, "knockback": 1.0 },
	{ "name": "Forceful", "damage": 1.1, "cooldown": 1.0, "reach": 1.0, "knockback": 1.7 },
]

@export var ranged_weapons: Array[PackedScene] = []
@export var melee_weapons: Array[PackedScene] = []
## How often the weapon is a ranged one. 1 means always.
@export_range(0.0, 1.0) var ranged_chance := 0.7


func get_choices() -> Array:
	return ranged_weapons + melee_weapons


func make(choice: Resource, rarity: Rarity, rng: RandomNumberGenerator) -> Node3D:
	var weapon: Weapon = choice.instantiate()
	weapon.label_color = RARITIES[rarity].color
	weapon.price = get_price(rarity)
	if rarity == Rarity.COMMON:
		return weapon

	var bonus: Dictionary = RandomTools.pick(rng, BONUSES)
	weapon.apply_modifiers(DAMAGE_BY_RARITY[rarity] * bonus.damage, bonus.cooldown, bonus.reach, bonus.knockback)
	weapon.item_name = add_rarity_name(rarity, "%s %s" % [bonus.name, weapon.item_name])
	return weapon


func _pick(rng: RandomNumberGenerator, _user: Node3D) -> Resource:
	return RandomTools.pick(rng, ranged_weapons if rng.randf() < ranged_chance else melee_weapons)
