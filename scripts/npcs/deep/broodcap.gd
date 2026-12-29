class_name Broodcap
extends AggressiveMob
## A mother with a cap full of children. She shakes some of them off when she is hit, and the
## rest of them come out when she is defeated.

const SPORES := Color(0.95, 0.6, 0.8)

@export var child: PackedScene
## One of them jumps off whenever she has lost this share of her health.
@export var share_per_child := 0.2
@export var last_children := 2

var _next_share := 1.0 - share_per_child

@onready var _nests: Node3D = $Model/Rig/Body/CapJoint/Nests


func _on_hurt(current: int, maximum: int) -> void:
	super(current, maximum)
	while current > 0 and current <= maximum * _next_share and _next_share > 0.0:
		_next_share -= share_per_child
		_drop_children(1)
		if _nests.get_child_count() > 0:
			_nests.get_child(0).free()


func _drop_children(count: int) -> void:
	Shockwave.spawn(self, 1.6, SPORES)
	Sounds.play_at(Sounds.PLUCK, self, 1.2)
	reinforcements_wanted.emit(child, count, global_position)


func _die() -> void:
	_drop_children(last_children)
	super()
