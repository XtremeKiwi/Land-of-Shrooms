class_name HitFlashComponent
extends Component
## Makes a model flash when its owner's HealthComponent loses health.

@export var model: Node3D
@export var color := Color(1.0, 0.1, 0.1, 0.65)
@export var duration := 0.15

var _material := StandardMaterial3D.new()
var _tween: Tween = null

@onready var _health: HealthComponent = Component.find(get_parent(), HealthComponent)
@onready var _last_health := _health.max_health


func _ready() -> void:
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.albedo_color = color
	_health.health_changed.connect(_on_health_changed)


func _on_health_changed(current: int, _maximum: int) -> void:
	if current < _last_health:
		_flash()
	_last_health = current


func _flash() -> void:
	_set_overlay(_material)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(duration)
	_tween.tween_callback(_set_overlay.bind(null))


func _set_overlay(material: Material) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = material
