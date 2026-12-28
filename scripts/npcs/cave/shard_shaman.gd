class_name ShardShaman
extends RangedMob
## Covers the other enemies in a skin of crystal, which takes away half of the damage.
## A line of light shows who has one. Defeat the shaman first.

const LIGHT := Color(0.8, 0.55, 1.0)

@export var skin: Status
@export var skin_interval := 3.6
@export var skin_radius := 11.0
## At most this many at a time.
@export var skin_count := 4

var _next_skin := 1.2

@onready var _orb: Node3D = $Model/Rig/Body/CapJoint/Orb


func _fight(target: Node3D, delta: float) -> void:
	super(target, delta)
	_orb.rotate_y(delta * 2.0)
	_next_skin -= delta
	if _next_skin <= 0.0:
		_next_skin = skin_interval
		_protect()


func _protect() -> void:
	var count := 0
	for friend: Node3D in get_tree().get_nodes_in_group(GROUP):
		# Two shamans do not protect each other, or there would be no end to it.
		if friend is ShardShaman or friend.global_position.distance_to(global_position) > skin_radius:
			continue
		StatusComponent.give(friend, skin, null)
		Rope.flash(self, global_position + Vector3.UP * 1.5, friend.global_position + Vector3.UP * 0.6, LIGHT, 0.4)
		count += 1
		if count == skin_count:
			break
	if count > 0:
		Sounds.play_at(Sounds.MYSTIC, self, 1.4)
		Shockwave.spawn(self, 2.5, LIGHT, 0.12, 0.5)
