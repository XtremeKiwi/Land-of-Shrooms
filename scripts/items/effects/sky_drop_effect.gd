class_name SkyDropEffect
extends AttackEffect
## Lets things fall from the sky.

@export var count := 1
@export var spread := 3.0
@export var radius := 1.8
@export var delay := 0.6
@export var damage_share := 1.0
@export var color := Color(1.0, 0.6, 0.3)
## Spikes of stone instead of blobs.
@export var is_spike := false


func _happen(user: Node3D, _target: Node3D, spot: Vector3) -> void:
	for i in count:
		var offset := Vector3.ZERO if i == 0 else Vector3(randf_range(-spread, spread), 0.0, randf_range(-spread, spread))
		FallingBlob.drop(user, spot + offset, radius, _share(damage_share), delay + 0.08 * i, color, AggressiveMob.GROUP, is_spike)


func describe() -> String:
	return "%d fall%s from the sky" % [count, "s" if count == 1 else ""]
