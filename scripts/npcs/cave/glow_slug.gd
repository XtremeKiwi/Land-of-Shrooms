class_name GlowSlug
extends AggressiveMob
## A slug that never stops crawling after its target. Its trail shines, and burns whoever steps in it.

const SLIME := Color(0.4, 1.0, 0.75)

## A new patch after this many meters.
@export var trail_step := 1.3
@export var trail_radius := 0.95
@export var trail_time := 4.0
## The damage of the trail, as a share of the bite.
@export var trail_share := 0.25

var _last_spot := Vector3.INF


func _fight(target: Node3D, delta: float) -> void:
	super(target, delta)
	if is_on_floor() and global_position.distance_to(_last_spot) > trail_step:
		_last_spot = global_position
		GroundZone.spawn_hostile(self, global_position, trail_radius, trail_time, SLIME, ceili(attack.damage * trail_share))
