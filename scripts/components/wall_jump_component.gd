class_name WallJumpComponent
extends Component
## Lets a CharacterBody3D jump off walls, rocks, trees and the edges of platforms.
## The JumpComponent asks it when a jump is wanted in the air. Pressing against a wall
## also makes the fall slower.

signal jumped

## How far away a wall can be.
@export var reach := 0.85
@export var up_speed := 10.8
@export var push_speed := 9.5
## The push away cannot be steered for this long.
@export var push_time := 0.15
## Jumps in a row before the ground has to be touched again. Each one is a bit lower.
@export var maximum := 4
@export_range(0.0, 1.0) var strength_left := 0.9
## A wall still counts for this long after leaving it.
@export var late_time := 0.14
@export var slide_speed := 3.2

const RAYS := 12
## Heights to look at, from the feet up. The low one finds edges.
const HEIGHTS: Array[float] = [0.25, 0.9]

var _normal := Vector3.ZERO
var _time_left := 0.0
var _count := 0

@onready var body: CharacterBody3D = get_parent()
@onready var movement: MovementComponent = Component.find(body, MovementComponent)


## Returns false if there is no wall, or if it was used too often.
func jump() -> bool:
	if body.is_on_floor() or _time_left <= 0.0 or _count >= maximum:
		return false
	var bonus := StatsComponent.get_bonus(body, StatsComponent.Stat.JUMP)
	body.velocity.y = up_speed * pow(strength_left, _count) * (1.0 + bonus)
	_count += 1
	_time_left = 0.0
	# Away from the wall, but also along it if that is where the body was going.
	var along := Vector3(body.velocity.x, 0.0, body.velocity.z).slide(_normal).limit_length(movement.sprint_speed)
	var push := _normal * push_speed + along
	movement.dash(push.normalized(), push.length(), push_time)
	Shockwave.spawn_at(body, body.global_position - _normal * 0.4, 0.9, Color(0.85, 1.0, 0.8), 0.25)
	jumped.emit()
	return true


func _physics_process(delta: float) -> void:
	_time_left -= delta
	if body.is_on_floor():
		_count = 0
		_time_left = 0.0
		return
	var normal := _find_wall()
	if normal == Vector3.ZERO:
		return
	_normal = normal
	_time_left = late_time
	var is_pressing := body.velocity.dot(normal) < -0.5 or body.is_on_wall()
	if is_pressing and body.velocity.y < -slide_speed and _count < maximum:
		body.velocity.y = move_toward(body.velocity.y, -slide_speed, 90.0 * delta)


## Returns the direction away from the nearest wall, or Vector3.ZERO.
func _find_wall() -> Vector3:
	var space := body.get_world_3d().direct_space_state
	var nearest := reach
	var found := Vector3.ZERO
	for height in HEIGHTS:
		var origin := body.global_position + Vector3.UP * height
		for i in RAYS:
			var direction := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / RAYS)
			var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * reach, RoomBuilder.CAMERA_LAYER)
			var hit := space.intersect_ray(query)
			# Only what is solid as well as visible, and steep enough.
			if hit.is_empty() or hit.collider.collision_layer & 1 == 0 or absf(hit.normal.y) > 0.55:
				continue
			var distance := origin.distance_to(hit.position)
			if distance < nearest:
				nearest = distance
				found = Vector3(hit.normal.x, 0.0, hit.normal.z).normalized()
	return found
