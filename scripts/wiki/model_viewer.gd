class_name ModelViewer
extends SubViewportContainer
## Shows a turning 3D model of anything, always fitted to the picture.
## Characters and creatures breathe, and they can dance.

@export var turn_speed := 0.7
@export var start_angle := 205.0
## Shows what is behind it instead of a background of its own.
@export var is_transparent := false

var _model: Node3D = null
var _dance: DanceComponent = null

@onready var viewport: SubViewport = $SubViewport
@onready var turntable: Node3D = $SubViewport/Turntable
@onready var camera: Camera3D = $SubViewport/Camera3D


func _ready() -> void:
	if is_transparent:
		viewport.transparent_bg = true
		var world: WorldEnvironment = $SubViewport/WorldEnvironment
		world.environment = world.environment.duplicate()
		world.environment.background_mode = Environment.BG_CLEAR_COLOR
		# Glow would paint over the transparent parts.
		world.environment.glow_enabled = false


## Takes over the object. Null clears the picture.
func show_model(object: Node3D) -> void:
	if _model:
		_model.queue_free()
	_model = null
	_dance = null
	turntable.rotation.y = deg_to_rad(start_angle)
	if object == null:
		return
	_model = object
	if object.has_node("Model"):
		_model = ModelActor.create(object)
		_dance = _model.dance
	turntable.add_child(_model)
	_leave_groups(_model)
	_model.transform = Transform3D.IDENTITY
	for label: Label3D in _model.find_children("*", "Label3D", true, false):
		label.hide()
	_fit()


## It is only a picture: nobody may pick it up, use it or hit it.
func _leave_groups(node: Node) -> void:
	for group in node.get_groups():
		if not group.begins_with("_"):
			node.remove_from_group(group)
	for child in node.get_children():
		_leave_groups(child)


func set_dancing(is_dancing: bool) -> void:
	if _dance == null:
		return
	if is_dancing:
		_dance.start()
	else:
		_dance.stop()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		turntable.rotate_y(turn_speed * delta)


func _fit() -> void:
	# Everything but creatures is frozen: it is only a picture.
	if _dance == null and not _model.has_node("Model"):
		_model.process_mode = Node.PROCESS_MODE_DISABLED
	var bounds := AABB()
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if mesh.is_visible_in_tree() and mesh.mesh:
			var own := turntable.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
			bounds = own if bounds.size == Vector3.ZERO else bounds.merge(own)
	_model.position = -bounds.get_center()
	# Wide enough for the model at any angle.
	var radius := maxf(Vector2(bounds.size.x, bounds.size.z).length() / 2.0, bounds.size.y / 2.0)
	var distance := maxf(radius, 0.2) / tan(deg_to_rad(camera.fov / 2.0)) * 1.12 + radius * 0.4
	camera.look_at_from_position(Vector3(0.0, distance * 0.28, distance), Vector3.ZERO)
