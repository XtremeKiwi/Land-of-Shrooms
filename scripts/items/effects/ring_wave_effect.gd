class_name RingWaveEffect
extends AttackEffect
## Shaking earth that runs outwards in a ring. It cannot reach anyone who flies.

@export var radius := 9.0
@export var speed := 12.0
@export var damage_share := 0.8
@export var color := Color(0.75, 0.8, 0.9)


func _happen(user: Node3D, _target: Node3D, spot: Vector3) -> void:
	RingWave.send(user, spot, radius, speed, _share(damage_share), color, AggressiveMob.GROUP)


func describe() -> String:
	return "A wave runs %d m far" % roundi(radius)
