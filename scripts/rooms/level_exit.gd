class_name LevelExit
extends Node3D
## A hole in the ground that leads to the next level. Appears where a boss was beaten.

signal used

const ROCKS := 11
const RADIUS := 1.75

## Shown on the screen when the player is close.
var interact_text := "Climb down"

var _is_used := false

@onready var _label: Label3D = $Label3D


## The name of the place it leads to.
func lead_to(title: String) -> void:
	interact_text = "Climb down to %s" % title
	if is_node_ready():
		_label.text = title


func _ready() -> void:
	_label.text = interact_text.trim_prefix("Climb down to ")
	for i in ROCKS:
		var angle := TAU * i / ROCKS
		var size := randf_range(0.34, 0.6)
		_add_shape(NatureShapes.Kind.BOULDER, Vector3(sin(angle), 0.02, cos(angle)) * RADIUS, Vector3(size, size * 0.6, size))
	for i in 4:
		var angle := TAU * (i + 0.5) / 4.0
		_add_shape(NatureShapes.Kind.LANTERN_MUSHROOM, Vector3(sin(angle), 0.0, cos(angle)) * (RADIUS + 0.6),
				Vector3.ONE * randf_range(1.4, 2.0))
	# It opens like something that caves in.
	scale = Vector3.ONE * 0.05
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	add_to_group(InteractComponent.GROUP)


func interact(_user: Node3D) -> void:
	if _is_used:
		return
	_is_used = true
	Sounds.play(Sounds.SECRET, 0.8)
	used.emit()


func _add_shape(kind: NatureShapes.Kind, spot: Vector3, stretch: Vector3) -> void:
	var mesh := MeshInstance3D.new()
	mesh.mesh = NatureShapes.get_mesh(kind, randi())
	mesh.position = spot
	mesh.scale = stretch
	mesh.rotation.y = randf() * TAU
	add_child(mesh)
