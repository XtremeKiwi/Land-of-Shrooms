class_name GoldPickup
extends Node3D
## A coin. Flies to the nearest player with a WalletComponent who comes close.

const SCENE_PATH := "res://scenes/pickups/gold_pickup.tscn"
const COLLECT_DISTANCE := 0.7

@export var value := 1
@export var magnet_distance := 3.5
@export var fly_speed := 12.0
@export var spin_speed := 3.0

## Coins that just fell out of an enemy wait a moment, so you can see them.
var delay := 0.0

## Kept, because otherwise it would be read from the disk again whenever no coin is left.
static var _scene: PackedScene = null

@onready var coin: Node3D = $Coin


## Scatters coins that are together worth the given amount.
static func scatter(parent: Node3D, center: Vector3, total: int, reach := 0.9) -> void:
	if _scene == null:
		_scene = load(SCENE_PATH)
	while total > 0:
		var pickup: GoldPickup = _scene.instantiate()
		pickup.value = mini(3, total)
		pickup.delay = 0.4
		total -= pickup.value
		parent.add_child(pickup)
		pickup.global_position = center
		var landing := center + Vector3(randf_range(-reach, reach), 0.0, randf_range(-reach, reach))
		# Coins should lie on a slope, not in it.
		landing = WorldQuery.to_ground(pickup, landing, 0.0)
		pickup.create_tween().tween_property(pickup, "global_position", landing, 0.3).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	coin.rotate_y(spin_speed * delta)
	delay -= delta
	if delay > 0.0:
		return
	for collector: Node3D in get_tree().get_nodes_in_group(&"player"):
		var wallet: WalletComponent = Component.find(collector, WalletComponent)
		var target := collector.global_position + Vector3.UP * 0.4
		var distance := global_position.distance_to(target)
		if wallet == null or distance > magnet_distance + wallet.extra_reach:
			continue
		global_position = global_position.move_toward(target, fly_speed * delta)
		if distance < COLLECT_DISTANCE:
			wallet.add(value)
			queue_free()
			return
