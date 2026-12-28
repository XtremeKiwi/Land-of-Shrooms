class_name LeapComponent
extends Component
## Lets a CharacterBody3D leap onto or down from something too high to walk to.
## Needs a MovementComponent on the same object.

## Only leap when the height difference is bigger than this.
@export var minimum_height := 1.5
@export var maximum_distance := 26.0
@export var cooldown := 2.0
## How far above the higher of the two points the leap goes.
@export var clearance := 1.3

var _cooldown_left := 1.0

@onready var body: CharacterBody3D = get_parent()


func _physics_process(delta: float) -> void:
	_cooldown_left -= delta


## Whether a leap to the target is useful and possible right now.
func can_leap_to(target: Node3D) -> bool:
	if _cooldown_left > 0.0 or not body.is_on_floor():
		return false
	# Wait until the target has landed, so a normal jump does not trigger it.
	if target is CharacterBody3D and not target.is_on_floor():
		return false
	var offset := target.global_position - body.global_position
	return absf(offset.y) > minimum_height and Vector2(offset.x, offset.z).length() < maximum_distance


## Jumps in an arc that ends at the given point.
func leap_to(point: Vector3) -> void:
	_cooldown_left = cooldown
	launch(body, point, clearance)


## Throws any body with a MovementComponent in an arc that ends at the given point.
static func launch(thrown: CharacterBody3D, point: Vector3, extra_height: float) -> void:
	var offset := point - thrown.global_position
	var movement: MovementComponent = Component.find(thrown, MovementComponent)
	var rise_gravity := movement.get_gravity(false)
	var rise := maxf(offset.y, 0.0) + extra_height
	var up_speed := sqrt(2.0 * rise_gravity * rise)
	var flight_time := up_speed / rise_gravity + sqrt(2.0 * (rise - offset.y) / movement.get_gravity(true))

	offset.y = 0.0
	thrown.velocity.y = up_speed
	movement.dash(offset.normalized(), offset.length() / flight_time, flight_time)
	movement.face(offset)
