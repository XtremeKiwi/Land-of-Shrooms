class_name BeamEffect
extends AttackEffect
## A ray of light, or several, that burns everyone along the way. Rocks stop it.

@export var length := 24.0
@export var width := 0.2
@export var count := 1
## Total angle between the first and the last ray, in degrees. 360 is all around.
@export var spread := 0.0
@export var damage_share := 1.0
@export var status: Status
@export var color := Color(0.6, 0.95, 1.0)


func _happen(user: Node3D, _target: Node3D, spot: Vector3) -> void:
	# From where it happened if that is somewhere else than at the user.
	var from := spot + Vector3.UP * (1.0 if moment == When.ATTACK else 0.6)
	var aim := attack.get_aim() if moment == When.ATTACK else attack.get_flat_aim()
	for i in count:
		var angle := 0.0
		if spread >= 360.0:
			angle = TAU * i / count
		elif count > 1:
			angle = deg_to_rad(lerpf(-spread, spread, float(i) / (count - 1)) / 2.0)
		for target in Beam.fire(user, from, aim.rotated(Vector3.UP, angle), length, width, _share(damage_share), color, AggressiveMob.GROUP):
			StatusComponent.give(target, status, user, attack.get_damage())


func describe() -> String:
	return "%d ray%s of light, %d m far" % [count, "" if count == 1 else "s", roundi(length)]
