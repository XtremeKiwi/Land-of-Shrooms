class_name Yesterblade
extends Weapon
## Every swing happens a second time, a moment later and in the same place.
## Special: all swings of the last seconds happen once more.

const ECHO_COLOR := Color(0.45, 0.75, 1.0)

@export var delay := 0.9
## How long it remembers a swing.
@export var memory := 6.0
@export var max_memories := 14

## The place, direction and age of every swing.
var _memories: Array[Dictionary] = []
var _swing_direction := Vector3.FORWARD


func use(user: Node3D, direction: Vector3) -> bool:
	if not super(user, direction):
		return false
	_swing_direction = Vector3(direction.x, 0.0, direction.z).normalized()
	return true


func _physics_process(delta: float) -> void:
	for swing in _memories:
		swing.age += delta
	_memories.assign(_memories.filter(func(swing: Dictionary) -> bool: return swing.age < memory))


func _on_attack_landed(wielder: Node3D) -> void:
	_memories.append({ "room": wielder.get_parent(), "spot": wielder.global_position, "direction": _swing_direction, "age": 0.0 })
	if _memories.size() > max_memories:
		_memories.pop_front()
	_repeat(_memories.back(), attack, delay)


func _on_special_landed(wielder: Node3D) -> void:
	var wait := 0.0
	for swing in _memories:
		if swing.room == wielder.get_parent():
			_repeat(swing, special_attack, wait)
			wait += 0.06
	_memories.clear()


func _repeat(swing: Dictionary, chosen: AttackComponent, wait: float) -> void:
	var echo := SwingEcho.new()
	_user.get_parent().add_child(echo)
	echo.start(_user, visual, swing.spot, swing.direction, wait, chosen.get_damage(), attack.attack_range, attack.arc,
			attack.knockback, ECHO_COLOR)
