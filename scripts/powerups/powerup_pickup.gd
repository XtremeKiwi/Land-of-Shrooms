class_name PowerupPickup
extends Pickup
## A powerup lying in a room. Anything with a StatsComponent can take it.

var powerup: Powerup
var amount := 0.0

@onready var shape: MeshInstance3D = $Shape
## Shows how rare it is.
@onready var ring: MeshInstance3D = $Ring


func _ready() -> void:
	_show_label("%s\n%s" % [item_name, StatsComponent.describe(powerup.stat, amount)])
	shape.mesh = powerup.model
	ring.material_override = Materials.glowing(color, 1.0)


func _get_spinner() -> Node3D:
	return shape


func _collect(body: Node3D) -> bool:
	var stats: StatsComponent = Component.find(body, StatsComponent)
	if stats == null:
		return false
	stats.add(powerup.stat, amount)
	stats.powerup_added.emit(item_name, StatsComponent.describe(powerup.stat, amount))
	return true
