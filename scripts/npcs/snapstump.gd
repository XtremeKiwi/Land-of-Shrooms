class_name Snapstump
extends AggressiveMob
## Looks like any old tree stump until somebody comes close. Then it opens its eyes and jumps
## at them with its mouth wide open. After every bite it needs to catch its breath.

enum State { ASLEEP, HUNTING, AIMING, RESTING }

const WARNING_COLOR := Color(1.0, 0.1, 0.1, 0.9)

@export var wake_distance := 6.5
## Nobody has to search the whole room: after this many seconds it comes by itself.
@export var patience := 14.0
@export var bite_distance := 6.0
@export var aim_time := 0.45
@export var rest_time := 1.3

var _state := State.ASLEEP
var _time_left := 0.0

@onready var _lid: Node3D = $Model/Rig/Body/CapJoint
@onready var _face: Node3D = $Model/Rig/Body/Face


func _ready() -> void:
	super()
	_time_left = patience
	_face.scale = Vector3(1.0, 0.03, 1.0)
	model.position.y = -0.22


func _behave(delta: float) -> void:
	if _state != State.ASLEEP:
		super(delta)
		return
	chasing.get_direction()
	movement.move(Vector3.ZERO, false, delta)
	if chasing.target == null:
		return
	_time_left -= delta
	if _time_left <= 0.0 or chasing.distance_to(chasing.target) < wake_distance:
		_wake_up()


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	match _state:
		State.HUNTING:
			if chasing.distance_to(target) < bite_distance and is_on_floor():
				_state = State.AIMING
				_time_left = aim_time
				Shockwave.spawn(self, 1.4, WARNING_COLOR, 0.12, aim_time, false)
				_open_mouth(0.85, aim_time)
			else:
				follow(chasing.get_direction(), delta)
		State.AIMING:
			movement.turn_towards(chasing.direction_to(target), delta)
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0:
				attack.attack(self, chasing.direction_to(target))
				_state = State.RESTING
				_time_left = attack.windup + rest_time
				_open_mouth(0.0, attack.windup)
		State.RESTING:
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0:
				_state = State.HUNTING


## Being shot wakes it up too.
func _on_hurt(current: int, maximum: int) -> void:
	super(current, maximum)
	if _state == State.ASLEEP and current > 0:
		_wake_up()


func _wants_to_leap(target: Node3D) -> bool:
	return _state == State.HUNTING and super(target)


func _wake_up() -> void:
	_state = State.HUNTING
	Sounds.play_at(Sounds.CHEST, self, 0.7)
	Shockwave.spawn(self, 1.8, Color(0.7, 0.5, 0.3))
	var tween := create_tween().set_parallel()
	tween.tween_property(_face, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(model, "position:y", 0.0, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The top of the stump is its upper jaw. The body animation moves the joint around,
## so this turns what is inside of it.
func _open_mouth(angle: float, time: float) -> void:
	create_tween().tween_property(_lid.get_node("Lid"), "rotation:x", angle, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
