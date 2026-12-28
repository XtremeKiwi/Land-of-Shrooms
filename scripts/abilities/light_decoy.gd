class_name LightDecoy
extends Node3D
## A copy made of light. Enemies go for it instead of the real one, until it bursts.

const COLOR := Color(0.45, 1.0, 0.92)

## Enemies prefer whoever has a higher number.
var attention := 8.0

var _owner: Node3D = null


func shine(decoy_owner: Player, time: float, damage: int, radius: float, status: Status) -> void:
	_owner = decoy_owner
	add_to_group(ChaseComponent.DISTRACTIONS)
	global_transform = decoy_owner.movement.model.global_transform
	# Without scripts and groups, or the weapon in her hand would be a second, real one.
	var copy: Node3D = decoy_owner.movement.model.get_node("Rig").duplicate(0)
	add_child(copy)
	var material := Materials.glowing(Color(COLOR, 0.45), 1.3)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for mesh: GeometryInstance3D in copy.find_children("*", "GeometryInstance3D", true, false):
		mesh.material_override = material
	Shockwave.spawn(self, radius, COLOR, 0.12, time, false)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(time)
	tween.tween_callback(_burst.bind(damage, radius, status))


func _burst(damage: int, radius: float, status: Status) -> void:
	Shockwave.spawn(self, radius, COLOR)
	Sounds.play_explosion(self, radius)
	if is_instance_valid(_owner):
		for body in AttackComponent.hurt_area(_owner, self, global_position + Vector3.UP * 0.5, radius, damage, 10.0, AggressiveMob.GROUP):
			if body.is_in_group(AggressiveMob.GROUP):
				StatusComponent.give(body, status, _owner)
	queue_free()
