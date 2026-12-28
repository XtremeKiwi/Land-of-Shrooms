class_name JumpComponent
extends Component
## Lets a CharacterBody3D jump. Jump pads replace the jump strength while stood on.
## Two small helps make jumping feel reliable: pressing jump just before landing still
## counts, and so does pressing it just after walking off an edge.

## Emitted for a normal jump, not for one from a jump pad.
signal jumped

## 9.7 reaches about 2.2 m.
@export var jump_velocity := 9.7
## How long before landing a jump can be pressed.
@export var early_time := 0.12
## How long after leaving the ground a jump can be pressed.
@export var late_time := 0.1

## This many more jumps are possible in the air.
var extra_jumps := 0

## The jump pad the body is standing on, if any. Set by the pad itself.
var jump_pad: JumpPad = null

var _wanted_time_left := 0.0
var _extra_left := 0
var _ground_time_left := 0.0

@onready var body: CharacterBody3D = get_parent()
## Optional.
@onready var wall_jumping: WallJumpComponent = Component.find(body, WallJumpComponent)


func _physics_process(delta: float) -> void:
	_wanted_time_left -= delta
	_ground_time_left = late_time if body.is_on_floor() and body.velocity.y <= 0.1 else _ground_time_left - delta
	if _ground_time_left > 0.0:
		_extra_left = extra_jumps
	if _wanted_time_left <= 0.0:
		return
	if _ground_time_left > 0.0:
		_jump()
	elif wall_jumping and wall_jumping.jump():
		_wanted_time_left = 0.0
	elif _extra_left > 0:
		_extra_left -= 1
		_jump()


## Jumps now, or as soon as the body lands if that is almost the case.
func jump() -> void:
	_wanted_time_left = early_time


func _jump() -> void:
	_wanted_time_left = 0.0
	_ground_time_left = 0.0
	var bonus := StatsComponent.get_bonus(body, StatsComponent.Stat.JUMP)
	body.velocity.y = jump_pad.launch_velocity if jump_pad else jump_velocity * (1.0 + bonus)
	if jump_pad:
		jump_pad.bounce()
	else:
		jumped.emit()
