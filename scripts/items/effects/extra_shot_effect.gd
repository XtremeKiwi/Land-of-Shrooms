class_name ExtraShotEffect
extends AttackEffect
## Fires other projectiles as well.

@export var projectile_scene: PackedScene
@export var count := 1
## 360 is all around.
@export var spread := 0.0
@export var speed := 20.0
@export var distance := 16.0
@export var damage_share := 0.5
@export var rise := 0.1


func _happen(user: Node3D, _target: Node3D, spot: Vector3) -> void:
	for i in count:
		var angle := TAU * i / count if spread >= 360.0 else deg_to_rad(spread) * ((i + 0.5) / count - 0.5)
		var direction := (attack.get_flat_aim() + Vector3.UP * rise).rotated(Vector3.UP, angle).normalized()
		Projectile.shoot(projectile_scene, user, spot + Vector3.UP * 0.9, direction, _share(damage_share), speed, distance)


func describe() -> String:
	return "Also lets go of %d more" % count
