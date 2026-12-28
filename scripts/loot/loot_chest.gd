class_name LootChest
extends StaticBody3D
## A chest that holds one random thing from a loot pool, such as a weapon, a powerup or a companion.

## How far in front of the chest the loot lands.
const LOOT_DISTANCE := 1.5

@export var loot: LootPool
@export var minimum_rarity := LootPool.Rarity.COMMON
@export var interact_text := "Open chest"

## Set this to make the content repeatable. Random by default.
var rng := RandomNumberGenerator.new()

var is_open := false

@onready var lid: Node3D = $Lid


func _ready() -> void:
	add_to_group(InteractComponent.GROUP)


func interact(user: Node3D) -> void:
	is_open = true
	Sounds.play_at(Sounds.CHEST, self)
	# A chest opens only once.
	remove_from_group(InteractComponent.GROUP)
	create_tween().tween_property(lid, "rotation:x", deg_to_rad(-110.0), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	var content := loot.create_loot(rng, minimum_rarity, user)
	get_parent().add_child(content)
	content.global_position = global_position + Vector3.UP * 0.5
	var spot := global_position + global_basis.z * LOOT_DISTANCE
	content.create_tween().tween_property(content, "global_position", spot, 0.35)
