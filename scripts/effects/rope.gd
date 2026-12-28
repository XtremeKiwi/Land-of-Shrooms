class_name Rope
extends MeshInstance3D
## A line between its parent and another object. Only for show.

var _other_end: Node3D = null


static func create(other_end: Node3D, color: Color, thickness := 0.035) -> Rope:
	var rope := Rope.new()
	rope._other_end = other_end
	rope.mesh = ShapeBuilder.cone(thickness, thickness, 1.0, 6, 0)
	rope.material_override = Materials.plain(color)
	rope.top_level = true
	rope.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return rope


## Shows a line between two points for a moment.
static func flash(source: Node3D, from: Vector3, to: Vector3, color: Color, duration := 0.12) -> void:
	var ends: Array[Node3D] = [Node3D.new(), Node3D.new()]
	for i in 2:
		source.get_parent().add_child(ends[i])
		ends[i].global_position = [from, to][i]
	ends[1].add_child(create(ends[0], color, 0.05))
	for end in ends:
		end.create_tween().tween_callback(end.queue_free).set_delay(duration)


func _process(_delta: float) -> void:
	visible = is_instance_valid(_other_end) and _other_end.is_inside_tree()
	if not visible:
		return
	var from := _other_end.global_position
	var to: Vector3 = (get_parent() as Node3D).get_global_transform_interpolated().origin
	var way := to - from
	visible = way.length() > 0.1
	if visible:
		var turn := Basis(Quaternion(Vector3.UP, way.normalized()))
		global_transform = Transform3D(turn.scaled_local(Vector3(1.0, way.length(), 1.0)), (from + to) / 2.0)
