class_name Shop
extends Node3D
## A shopkeeper with a row of stands. Fills the stands with random goods.

@export var weapons: LootPool
@export var powerups: LootPool
@export var passives: LootPool
@export var health_pickup: PackedScene
@export var health_amount := 50
@export var health_price := 50

@onready var shopkeeper: Shopkeeper = $Shopkeeper


## The stands get, from left to right: weapons, a powerup, a passive item, and health on the last one.
func stock(rng: RandomNumberGenerator) -> void:
	var stands := find_children("Stand*", "ShopStand")
	for i in stands.size():
		var stand: ShopStand = stands[i]
		stand.sold.connect(shopkeeper.on_sold)
		stand.refused.connect(shopkeeper.on_refused)
		if i == stands.size() - 1:
			var pickup: HealthPickup = health_pickup.instantiate()
			pickup.heal_amount = health_amount
			stand.offer(pickup, "%d health" % health_amount, health_price)
		else:
			var pool: LootPool = [weapons, weapons, powerups, passives][i]
			var goods := pool.create_loot(rng)
			stand.offer(goods, goods.item_name, goods.price)
