class_name CrystalEffect
extends AttackEffect
## Crystals shoot up out of the ground, in rows that start where it happened.

@export var rows := 1
## Total angle between the rows, in degrees. 360 is all around.
@export var spread := 0.0
@export var length := 5
@export var step := 1.6
@export var radius := 1.1
@export var damage_share := 0.8
@export var delay := 0.12
@export var pace := 0.05


func _happen(user: Node3D, _target: Node3D, spot: Vector3) -> void:
	raise(user, spot, attack.get_flat_aim(), rows, spread, length, step, radius, _share(damage_share), delay, pace)


## Also used by others, such as passive items.
static func raise(user: Node3D, spot: Vector3, direction: Vector3, row_count: int, angle: float, count: int, gap: float,
		size: float, damage: int, wait: float, wait_more: float) -> void:
	for row in row_count:
		var turn := TAU * row / row_count if angle >= 360.0 else deg_to_rad(angle) * ((row + 0.5) / row_count - 0.5)
		var way := direction.rotated(Vector3.UP, turn)
		for i in count:
			RootSpike.erupt(user, spot + way * gap * (i + 1), size, damage, wait + i * wait_more, AggressiveMob.GROUP, RootSpike.Look.CRYSTAL)


func describe() -> String:
	return "%d crystals shoot up" % (rows * length)
