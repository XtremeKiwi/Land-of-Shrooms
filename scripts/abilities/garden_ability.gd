class_name GardenAbility
extends CharacterAbility
## Chantal plants a small garden around herself. The plants shoot at enemies,
## and whoever stands in the middle of it is healed a little.

const COLOR := Color(1.0, 0.8, 0.3)

@export var plant: PackedScene
@export var plant_count := 3
@export var plant_distance := 1.9
@export var plant_time := 9.0
@export var damage := 9.0
@export var healing := 1
@export var healing_radius := 2.6
@export var healing_time := 5.0


func _perform() -> void:
	Shockwave.spawn(player, healing_radius, COLOR, 0.8)
	GroundZone.spawn(player, player.global_position, healing_radius, healing_time, COLOR, 0, null, healing)
	for i in plant_count:
		var offset := Vector3(plant_distance, 0.0, 0.0).rotated(Vector3.UP, TAU * (i + 0.25) / plant_count)
		var sprout: Sprout = plant.instantiate()
		player.get_parent().add_child(sprout)
		sprout.grow(player, player.global_position + offset, scale_damage(damage), plant_time)
