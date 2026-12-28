class_name DodgeComponent
extends Component
## A quick dash that avoids all damage while it lasts. Needs a MovementComponent
## on the same object. Projectiles fly straight through something that is dodging.

signal dodged

@export var dodge_speed := 21.0
@export var duration := 0.22
@export var cooldown := 0.6
## Optional: the visual node that ducks during a dodge.
@export var model: Node3D

var _time_left := 0.0
var _cooldown_left := 0.0


## Returns false if it is not ready yet.
func dodge(direction: Vector3) -> bool:
	if _cooldown_left > 0.0 or not direction:
		return false
	_time_left = duration
	_cooldown_left = cooldown
	var movement: MovementComponent = Component.find(get_parent(), MovementComponent)
	movement.dash(direction.normalized(), dodge_speed, duration)
	_set_invulnerable(true)
	_play_duck()
	dodged.emit()
	return true


func _physics_process(delta: float) -> void:
	_cooldown_left -= delta
	if _time_left > 0.0:
		_time_left -= delta
		if _time_left <= 0.0:
			_set_invulnerable(false)


func _set_invulnerable(value: bool) -> void:
	var health: HealthComponent = Component.find(get_parent(), HealthComponent)
	if health:
		health.invulnerable = value


func _play_duck() -> void:
	if model == null:
		return
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(model, "scale", Vector3(1.1, 0.55, 1.1), duration * 0.4)
	tween.tween_property(model, "scale", Vector3.ONE, duration * 0.6 + 0.05)
