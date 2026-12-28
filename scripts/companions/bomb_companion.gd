class_name BombCompanion
extends Companion
## Runs at enemies and bursts right in the middle of them. Then it has to puff itself up again.

@export var burst_radius := 3.4
@export var color := Color(0.85, 1.0, 0.5)


func _fight(target: Node3D, delta: float) -> void:
	if chasing.distance_to(target) <= attack.attack_range:
		_burst()
	else:
		follow(chasing.get_direction(), delta)


func get_stat_lines() -> PackedStringArray:
	var state := "puffing up, %d s" % ceili(_knockout_left) if is_knocked_out else "%d / %d HP" % [health.health, health.max_health]
	return PackedStringArray([state, "%d damage around it (%.1f m), every %d s" % [attack.damage, burst_radius, roundi(knockout_time)]])


func _burst() -> void:
	Shockwave.spawn(self, burst_radius, color)
	AttackComponent.hurt_area(self, self, global_position + Vector3.UP * 0.4, burst_radius, attack.damage, 11.0, AggressiveMob.GROUP)
	health.kill()
