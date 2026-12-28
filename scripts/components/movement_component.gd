class_name MovementComponent
extends Component
## Walking, sprinting, turning and gravity for a CharacterBody3D.
## The owner decides where to go (keyboard, AI...) and calls move() every physics frame.

## Multiplies the world's gravity. Falling is heavier than rising, which makes jumps feel snappy.
const RISE_GRAVITY := 2.2
const FALL_GRAVITY := 3.4
const MAX_FALL_SPEED := 45.0
## How far the body is pulled down to stay on the ground when it runs downhill.
const FLOOR_SNAP := 0.6

@export var walk_speed := 6.5
@export var sprint_speed := 11.0
@export var acceleration := 75.0
@export var air_acceleration := 40.0
@export var turn_speed := 12.0
## How strongly knockback moves this body. 0 makes it immovable.
@export var knockback_multiplier := 1.0
## Optional: the visual node to turn.
@export var model: Node3D
## Turn the model towards where it moves. Off for creatures that look somewhere else while moving.
@export var faces_movement := true

var _dash_velocity := Vector3.ZERO
var _dash_time_left := 0.0

@onready var body: CharacterBody3D = get_parent()


func _ready() -> void:
	body.floor_snap_length = FLOOR_SNAP
	# Same speed uphill and downhill.
	body.floor_constant_speed = true
	# Slide along a wall on a slope instead of stopping at it.
	body.floor_block_on_wall = false


## Moves the body one physics frame. Use Vector3.ZERO as direction to stand still.
func move(direction: Vector3, sprinting: bool, delta: float) -> void:
	if not body.is_on_floor():
		body.velocity.y = maxf(body.velocity.y - get_gravity(body.velocity.y <= 0.0) * delta, -MAX_FALL_SPEED)

	var speed := sprint_speed if sprinting else walk_speed
	speed *= maxf(1.0 + StatsComponent.get_bonus(body, StatsComponent.Stat.MOVE_SPEED), 0.0)
	var rate := acceleration if body.is_on_floor() else air_acceleration
	var horizontal := Vector3(body.velocity.x, 0.0, body.velocity.z)
	if _dash_time_left > 0.0:
		_dash_time_left -= delta
		# Leave the dash at normal speed instead of sliding on.
		horizontal = _dash_velocity if _dash_time_left > 0.0 else direction * speed
	else:
		horizontal = horizontal.move_toward(direction * speed, rate * delta)
	body.velocity.x = horizontal.x
	body.velocity.z = horizontal.z

	if faces_movement:
		turn_towards(direction, delta)
	body.move_and_slide()


## Rushes in a direction for a short time. Covers dash_speed * duration meters.
func dash(direction: Vector3, dash_speed: float, duration: float) -> void:
	_dash_velocity = direction * dash_speed
	_dash_time_left = duration


## The strength of gravity for this body, in m/s2.
func get_gravity(is_falling: bool) -> float:
	return body.get_gravity().length() * (FALL_GRAVITY if is_falling else RISE_GRAVITY)


## Stops at once, also in the middle of a dash. Use it when the body is moved somewhere else.
func stop() -> void:
	body.velocity = Vector3.ZERO
	_dash_time_left = 0.0


## Whether it is so big that it cannot simply be dragged or lifted.
func is_heavy() -> bool:
	return knockback_multiplier < 0.5


func is_dashing() -> bool:
	return _dash_time_left > 0.0


## Knocks the body away, e.g. when it is hit.
func push(impulse: Vector3) -> void:
	body.velocity += impulse * knockback_multiplier


## Gradually turns the model towards a direction.
func turn_towards(direction: Vector3, delta: float) -> void:
	if model and direction.length() > 0.1:
		var target := atan2(-direction.x, -direction.z)
		model.rotation.y = lerp_angle(model.rotation.y, target, turn_speed * delta)


## Turns the model to a direction at once.
func face(direction: Vector3) -> void:
	if model and direction:
		model.rotation.y = atan2(-direction.x, -direction.z)
