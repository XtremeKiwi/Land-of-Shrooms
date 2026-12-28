class_name SproutEffect
extends AttackEffect
## Plants something that shoots by itself.

@export var sprout: PackedScene
@export var count := 1
@export var duration := 8.0
@export var damage_share := 0.6


func _happen(user: Node3D, _target: Node3D, spot: Vector3) -> void:
	for i in count:
		var offset := Vector3.ZERO if count == 1 else Vector3(1.8, 0.0, 0.0).rotated(Vector3.UP, TAU * i / count)
		var plant: Sprout = sprout.instantiate()
		user.get_parent().add_child(plant)
		plant.grow(user, spot + offset, _share(damage_share), duration)


func describe() -> String:
	return "Grows %d helper%s for %d s" % [count, "" if count == 1 else "s", duration]
