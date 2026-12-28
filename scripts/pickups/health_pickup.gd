@tool
class_name HealthPickup
extends Pickup
## Heals anything with a HealthComponent. The amount sets its size and color, in the editor too.
## Stays where it is as long as the one who touches it is not hurt.

const STYLES := {
	10: { "scale": 0.6, "color": Color(0.2, 0.85, 1.0) },
	25: { "scale": 1.0, "color": Color(1.0, 0.45, 0.05) },
	50: { "scale": 1.5, "color": Color(0.75, 0.2, 1.0) },
}

@export_enum("Small (10 HP):10", "Medium (25 HP):25", "Large (50 HP):50") var heal_amount: int = 10:
	set(value):
		heal_amount = value
		if is_node_ready():
			_apply_style()

@onready var visual: Node3D = $Visual
@onready var label: Label3D = $Visual/Label3D
@onready var cross: Node3D = $Visual/Cross


func _ready() -> void:
	_apply_style()


func _get_spinner() -> Node3D:
	return cross


func _collect(body: Node3D) -> bool:
	var health: HealthComponent = Component.find(body, HealthComponent)
	return health != null and health.heal(heal_amount)


func _apply_style() -> void:
	var style: Dictionary = STYLES[heal_amount]
	visual.scale = Vector3.ONE * float(style.scale)
	label.text = "+%d" % heal_amount
	var material := Materials.glowing(style.color, 0.35)
	for bar: MeshInstance3D in cross.get_children():
		bar.material_override = material
