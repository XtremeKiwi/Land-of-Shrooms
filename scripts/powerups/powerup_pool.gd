class_name PowerupPool
extends LootPool
## Creates random powerups. To add one to the game, add a Powerup to the list in the Inspector.

const PICKUP_PATH := "res://scenes/powerups/powerup_pickup.tscn"

@export var powerups: Array[Powerup] = []


func get_choices() -> Array:
	return powerups


func make(choice: Resource, rarity: Rarity, _rng: RandomNumberGenerator) -> Node3D:
	var pickup: PowerupPickup = load(PICKUP_PATH).instantiate()
	pickup.powerup = choice
	pickup.amount = pickup.powerup.get_amount(rarity)
	_label(pickup, rarity, pickup.powerup.name)
	return pickup
