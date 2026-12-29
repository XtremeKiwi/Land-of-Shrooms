class_name Powerup
extends Resource
## One kind of powerup: which stat it improves, and by how much for each rarity.

@export var name := "Powerup"
## What it looks like when it lies in a room.
@export var model: Mesh
@export var stat := StatsComponent.Stat.DAMAGE
## 0.1 means +10 %. For max health it is the number of points.
@export var common_amount := 0.1
@export var rare_amount := 0.18
@export var epic_amount := 0.3


func get_amount(rarity: LootPool.Rarity) -> float:
	match rarity:
		LootPool.Rarity.RARE: return rare_amount
		LootPool.Rarity.EPIC: return epic_amount
	return common_amount
