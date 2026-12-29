@tool
class_name HealthPickup
extends Pickup
## Heals anything with a HealthComponent. The amount sets which bottle it is, in the editor too.
## Stays where it is as long as the one who touches it is not hurt.

const STYLES := {
	10: { "scale": 1.2, "model": preload("res://resources/models/props/meshes/health_small.res") },
	25: { "scale": 1.2, "model": preload("res://resources/models/props/meshes/health_medium.res") },
	50: { "scale": 1.35, "model": preload("res://resources/models/props/meshes/health_large.res") },
}

@export_enum("Small (10 HP):10", "Medium (25 HP):25", "Large (50 HP):50") var heal_amount: int = 10:
	set(value):
		heal_amount = value
		if is_node_ready():
			_apply_style()

@onready var visual: Node3D = $Visual
@onready var label: Label3D = $Visual/Label3D
@onready var bottle: MeshInstance3D = $Visual/Bottle


func _ready() -> void:
	_apply_style()


func _get_spinner() -> Node3D:
	return bottle


func _collect(body: Node3D) -> bool:
	var health: HealthComponent = Component.find(body, HealthComponent)
	return health != null and health.heal(heal_amount)


func _apply_style() -> void:
	var style: Dictionary = STYLES[heal_amount]
	visual.scale = Vector3.ONE * float(style.scale)
	label.text = "+%d" % heal_amount
	bottle.mesh = style.model
