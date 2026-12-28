class_name FlightComponent
extends Component
## Lets a CharacterBody3D fly. The owner decides where to go and calls fly_to() every physics frame.

@export var acceleration := 22.0
## Never closer to the ground than this, unless it is told to land.
@export var minimum_height := 0.6
## How far it bobs up and down.
@export var bobbing := 0.25

var _time := randf() * TAU
## Climbs over things that are in the way.
var _climb := 0.0

@onready var body: CharacterBody3D = get_parent()


func _ready() -> void:
	body.motion_mode = CharacterBody3D.MOTION_MODE_FLOATING


## Moves one physics frame towards a point.
func fly_to(point: Vector3, speed: float, delta: float) -> void:
	_time += delta
	point.y = maxf(point.y, get_ground_height() + minimum_height) + sin(_time * 3.0) * bobbing + _climb
	var way := point - body.global_position
	# Slows down close to the point, instead of circling around it.
	_steer(way.limit_length(1.0) * speed if way.length() > 0.05 else Vector3.ZERO, delta)


## Keeps going in one direction, whatever is there.
func fly_along(direction: Vector3, speed: float, delta: float) -> void:
	_steer(direction * speed, delta, 4.0)


func get_ground_height() -> float:
	var ground: Variant = WorldQuery.find_ground(body, body.global_position)
	return ground.y if ground != null else 0.0


func _steer(velocity: Vector3, delta: float, eagerness := 1.0) -> void:
	velocity *= maxf(1.0 + StatsComponent.get_bonus(body, StatsComponent.Stat.MOVE_SPEED), 0.0)
	body.velocity = body.velocity.move_toward(velocity, acceleration * eagerness * delta)
	body.move_and_slide()
	var is_blocked := body.is_on_wall() and body.get_real_velocity().length() < velocity.length() * 0.6
	_climb = minf(_climb + 5.0 * delta, 6.0) if is_blocked else maxf(_climb - 2.0 * delta, 0.0)
