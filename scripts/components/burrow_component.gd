class_name BurrowComponent
extends Component
## Lets a creature disappear into the ground. Down there nothing can hit it, and only a
## moving heap of earth shows where it is.

@export var model: Node3D
@export var mound: Node3D
## How far down the model goes.
@export var depth := 2.0

var is_underground := false

var _layer := 0
var _tween: Tween = null
var _wobble := 0.0

@onready var body: CharacterBody3D = get_parent()
@onready var _health: HealthComponent = Component.find(body, HealthComponent)


func _ready() -> void:
	_layer = body.collision_layer
	mound.hide()


func dig(duration := 0.45) -> void:
	mound.show()
	_move_model(-depth, duration, _go_under)


func emerge(duration := 0.15) -> void:
	is_underground = false
	body.collision_layer = _layer
	_health.invulnerable = false
	model.show()
	for someone: Node3D in get_tree().get_nodes_in_group(AttackComponent.ALLIES):
		if someone is PhysicsBody3D:
			body.remove_collision_exception_with(someone)
	_move_model(0.0, duration, mound.hide)


func _go_under() -> void:
	is_underground = true
	model.hide()
	# Nobody can bump into it either.
	body.collision_layer = 0
	_health.invulnerable = true
	for someone: Node3D in get_tree().get_nodes_in_group(AttackComponent.ALLIES):
		if someone is PhysicsBody3D:
			body.add_collision_exception_with(someone)


func _move_model(height: float, duration: float, then: Callable) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(model, "position:y", height, duration)
	_tween.tween_callback(then)


func _process(delta: float) -> void:
	if mound.visible:
		_wobble += delta * 22.0
		mound.scale = Vector3(1.0 + sin(_wobble) * 0.07, 1.0 + cos(_wobble * 0.8) * 0.12, 1.0 - sin(_wobble) * 0.07)
