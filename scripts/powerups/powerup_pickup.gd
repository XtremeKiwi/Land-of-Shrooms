class_name PowerupPickup
extends Pickup
## A powerup lying in a room. Anything with a StatsComponent can take it.

var powerup: Powerup
var amount := 0.0

@onready var gem: MeshInstance3D = $Gem


func _ready() -> void:
	_show_label("%s\n%s" % [item_name, StatsComponent.describe(powerup.stat, amount)])
	gem.material_override = Materials.glowing(color, 0.6)
	$Gem/GemBottom.material_override = gem.material_override


func _get_spinner() -> Node3D:
	return gem


func _collect(body: Node3D) -> bool:
	var stats: StatsComponent = Component.find(body, StatsComponent)
	if stats == null:
		return false
	stats.add(powerup.stat, amount)
	stats.powerup_added.emit(item_name, StatsComponent.describe(powerup.stat, amount))
	return true
