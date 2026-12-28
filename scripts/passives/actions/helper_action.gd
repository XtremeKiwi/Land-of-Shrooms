class_name HelperAction
extends PassiveAction
## Grows something that shoots by itself.

@export var sprout: PackedScene
@export var duration := 7.0


func act(item: PassiveItem, _target: Node3D, spot: Vector3) -> void:
	var plant: Sprout = sprout.instantiate()
	item.user.get_parent().add_child(plant)
	var place := get_spot(item, spot) + Vector3(randf_range(-1.6, 1.6), 0.0, randf_range(-1.6, 1.6))
	plant.grow(item.user, place, get_damage(item), duration + item.level)


func describe(item: PassiveItem) -> String:
	return "a helper for %d s, %d damage per shot" % [roundi(duration + item.level), get_damage(item)]
