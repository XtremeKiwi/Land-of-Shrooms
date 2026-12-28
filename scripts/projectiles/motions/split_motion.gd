class_name SplitMotion
extends ProjectileMotion
## Falls apart into smaller projectiles when it ends.

@export var piece: PackedScene
@export var count := 6
@export var piece_speed := 16.0
@export var piece_distance := 8.0
@export_range(0.0, 2.0) var damage_share := 0.5
## How steeply the pieces fly up.
@export var rise := 0.35


func end() -> void:
	for i in count:
		var direction := Vector3(0.0, rise, -1.0).rotated(Vector3.UP, TAU * i / count + 0.3)
		projectile.spawn_other(piece, projectile.global_position + Vector3.UP * 0.2, direction.normalized(),
			roundi(projectile.damage * damage_share), piece_speed, piece_distance)
