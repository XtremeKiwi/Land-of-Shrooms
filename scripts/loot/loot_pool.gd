class_name LootPool
extends Resource
## Base class for everything a chest can contain. Handles how rare something is.
## Extend it and override get_choices() and make() to make a new kind of loot.

enum Rarity { COMMON, RARE, EPIC }

const RARITIES := {
	Rarity.COMMON: { "name": "", "chance": 60.0, "price": 1.0, "color": Color(1.0, 1.0, 1.0) },
	Rarity.RARE: { "name": "Rare", "chance": 30.0, "price": 1.7, "color": Color(0.35, 0.7, 1.0) },
	Rarity.EPIC: { "name": "Epic", "chance": 10.0, "price": 2.7, "color": Color(0.8, 0.45, 1.0) },
}

## What a shop asks for something common. Rarer things cost more.
@export var base_price := 40


## Override this. Everything that can come out of it.
func get_choices() -> Array:
	return []


## Override this. Returns a new object of this choice.
func make(_choice: Resource, _rarity: Rarity, _rng: RandomNumberGenerator) -> Node3D:
	return null


## Returns a new random object that is at least as good as the given rarity.
## The user is whoever will get it, in case that matters.
func create_loot(rng: RandomNumberGenerator, minimum := Rarity.COMMON, user: Node3D = null) -> Node3D:
	var choice := _pick(rng, user)
	return make(choice, roll_rarity(rng, minimum), rng)


## Override this if not everything is equally likely.
func _pick(rng: RandomNumberGenerator, _user: Node3D) -> Resource:
	return RandomTools.pick(rng, get_choices())


func roll_rarity(rng: RandomNumberGenerator, minimum: Rarity) -> Rarity:
	var allowed := RARITIES.values().slice(minimum)
	return RARITIES.find_key(RandomTools.pick_weighted(rng, allowed, "chance"))


## Fills in the name, color and price of a pickup.
func _label(pickup: Pickup, rarity: Rarity, name: String) -> void:
	pickup.item_name = add_rarity_name(rarity, name)
	pickup.color = RARITIES[rarity].color
	pickup.price = get_price(rarity)


func get_price(rarity: Rarity) -> int:
	return roundi(base_price * RARITIES[rarity].price)


## Puts the rarity in front of a name, e.g. "Rare Sword".
func add_rarity_name(rarity: Rarity, name: String) -> String:
	return ("%s %s" % [RARITIES[rarity].name, name]).strip_edges()
