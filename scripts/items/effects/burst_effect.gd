class_name BurstEffect
extends AttackEffect
## An explosion.

@export var radius := 2.5
@export var damage_share := 0.6
@export var knockback := 6.0
@export var color := Color(1.0, 0.6, 0.25)


func _happen(user: Node3D, _target: Node3D, spot: Vector3) -> void:
	Shockwave.spawn_at(user, spot, radius, color)
	Sounds.play_explosion(user, radius)
	AttackComponent.hurt_area(user, user, spot + Vector3.UP * 0.4, radius, _share(damage_share), knockback, AggressiveMob.GROUP)


func describe() -> String:
	return "Bursts for %d %% damage (%.1f m)" % [roundi(damage_share * 100.0), radius]
