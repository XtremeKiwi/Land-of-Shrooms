class_name CompanionHolderComponent
extends CollectionComponent
## Lets an object have companions that follow it.

## Where companions stand after gather(). In front instead of behind the leader,
## because there is a wall behind someone who just came in.
const PLACES: Array[Vector3] = [Vector3(-1.5, 0.2, -0.2), Vector3(1.5, 0.2, -0.2), Vector3(0.0, 0.2, -1.6),
	Vector3(-2.2, 0.2, -1.6), Vector3(2.2, 0.2, -1.6), Vector3(-1.2, 0.2, -2.8), Vector3(1.2, 0.2, -2.8), Vector3(0.0, 0.2, -4.0)]


## Brings all companions to the leader, also from another room.
func gather() -> void:
	for companion: Companion in get_all():
		if companion.get_parent() != body.get_parent():
			companion.reparent(body.get_parent(), false)
		_place(companion)


func _welcome(companion: Node3D, levels: int) -> void:
	body.get_parent().add_child(companion)
	companion.gain_levels(levels - 1)
	companion.lead(body)
	_place(companion)


func _get_welcome_title(kind: String) -> String:
	return "%s joins you" % kind


func _place(companion: Companion) -> void:
	var facing := Basis.IDENTITY
	if body is Player:
		facing = Basis(Vector3.UP, body.camera.get_yaw())
	var index := get_all().find(companion)
	companion.place(body.global_position + facing * PLACES[index % PLACES.size()])
