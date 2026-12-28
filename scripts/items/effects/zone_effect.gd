class_name ZoneEffect
extends AttackEffect
## Leaves a patch on the ground.

@export var radius := 2.2
@export var duration := 4.0
## Damage per second, as a share of the attack.
@export var damage_share := 0.5
@export var heal_per_second := 0.0
@export var status: Status
@export var color := Color(0.6, 0.9, 0.3)


func _happen(user: Node3D, _target: Node3D, spot: Vector3) -> void:
	var damage := _share(damage_share * GroundZone.TICK) if damage_share > 0.0 else 0
	GroundZone.spawn(user, spot, radius, duration, color, damage, status, ceili(heal_per_second * GroundZone.TICK))


func describe() -> String:
	return "Leaves a patch for %.1f s" % duration
