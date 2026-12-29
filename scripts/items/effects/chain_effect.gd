class_name ChainEffect
extends AttackEffect
## Jumps on to others that are close, from one to the next.

@export var jumps := 3
@export var distance := 6.0
@export var damage_share := 0.6
@export var color := Color(0.7, 0.9, 1.0)
@export var status: Status


func _happen(user: Node3D, target: Node3D, spot: Vector3) -> void:
	chain(user, target, spot, jumps, distance, _share(damage_share), color, status)


## Also used by others, such as passive items.
static func chain(user: Node3D, first: Node3D, spot: Vector3, jump_count: int, reach: float, damage: int,
		bolt_color: Color, given: Status = null) -> void:
	var done: Array[Node3D] = []
	if first:
		done.append(first)
	var from := spot + Vector3.UP * 0.6
	for i in jump_count:
		var next := AggressiveMob.find_nearest_to(user, from, reach, done)
		if next == null:
			return
		done.append(next)
		var to := next.global_position + Vector3.UP * 0.6
		Rope.flash(user, from, to, bolt_color)
		Sounds.play_at(Sounds.ZAP, next, 1.25, -5.0)
		AttackComponent.hurt(user, next, damage, 1.0, from)
		StatusComponent.give(next, given, user, damage)
		from = to


func describe() -> String:
	return "Jumps on to %d others" % jumps
