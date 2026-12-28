class_name FollowCamera
extends Node3D
## A camera that chases its parent, turned with the mouse. It lags behind, leans into turns,
## opens up at high speed, and shakes when something hits hard. It moves every drawn frame
## instead of every physics step, so it stays smooth at any frame rate.
## None of that changes where the target aims.
## While orbiting, it turns around its target without changing where the target looks and aims.
## Needs a SpringArm3D with a Camera3D in it.

const GROUP := &"follow_cameras"
## How far away it can find something to aim at.
const AIM_DISTANCE := 60.0
## The speed at which everything is at its strongest, in m/s.
const FULL_SPEED := 14.0

## Radians per pixel of mouse movement, before the player's own setting.
@export var mouse_speed := 0.003
## How quickly it snaps back after orbiting.
@export var return_speed := 16.0
@export_range(-90.0, 0.0) var lowest_angle := -70.0
@export_range(0.0, 90.0) var highest_angle := 35.0
## Physics layers that never get in the way of aiming.
@export_flags_3d_physics var ignored_layers := 0

@export_group("Chase")
@export var distance := 5.4
## Extra distance at full speed.
@export var distance_at_speed := 0.9
## How quickly it catches up. Lower lags further behind.
@export var follow_speed := 11.0
@export var height_speed := 13.0
## It never falls further behind than this.
@export var maximum_lag := 2.2

@export_group("Speed")
## Extra degrees of view at full speed, and for a moment when dodging.
@export var view_at_speed := 13.0
@export var view_punch := 13.0
## Leaning when moving sideways and when turning, in degrees.
@export var lean := 2.6
@export var turn_lean := 1.1

@export_group("Shake")
## The strongest shake, in degrees.
@export var shake_angle := 2.4
@export var shake_fade := 2.4

## While true, the mouse moves the camera around the target.
var is_orbiting := false
## 0 when standing still, 1 at full speed. For effects on the screen.
var rush := 0.0
## How fast the view turns, in radians per second: x is around, y is up and down.
var turn_rate := Vector2.ZERO

## How far it is turned away from the normal view: x is up and down, y is around.
var _orbit := Vector2.ZERO
var _velocity := Vector3.ZERO
var _last_goal := Vector3.ZERO
var _last_angles := Vector2.ZERO
var _shake := 0.0
var _shake_time := 0.0
var _punch := 0.0
var _roll := 0.0
## A bump goes down and springs back, for landings and recoil. x turns up, y moves down.
var _bump := Vector2.ZERO
var _bump_speed := Vector2.ZERO
var _noise := FastNoiseLite.new()

@onready var target: PhysicsBody3D = get_parent()
@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var lens: Camera3D = $SpringArm3D/Camera3D
@onready var _offset := position


func _ready() -> void:
	add_to_group(GROUP)
	_noise.frequency = 1.0
	spring_arm.add_excluded_object(target.get_rid())
	top_level = true
	snap()


## Shakes every camera close to something heavy.
static func shake_near(source: Node3D, spot: Vector3, strength: float, reach: float) -> void:
	for camera: FollowCamera in source.get_tree().get_nodes_in_group(GROUP):
		var share := 1.0 - camera.global_position.distance_to(spot) / reach
		if share > 0.0:
			camera.shake(strength * share)


## Strength is from 0 to 1. A weaker shake never adds to a stronger one.
func shake(strength: float) -> void:
	_shake = maxf(_shake, clampf(strength, 0.0, 1.0))


## Opens up the view for a moment, for a sudden burst of speed.
func punch(strength := 1.0) -> void:
	_punch = maxf(_punch, strength)


## Up is the recoil of a weapon in degrees, down the impact of a landing in meters.
func bump(up: float, down := 0.0) -> void:
	_bump_speed += Vector2(up, down) * 22.0


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	_follow(delta)
	if not is_orbiting and _orbit:
		_return_from_orbit(delta)
	_measure_turning(delta)
	_apply_feel(delta)


## Goes to the target at once, instead of gliding there.
func snap() -> void:
	_last_goal = _get_goal()
	global_position = _last_goal
	_velocity = Vector3.ZERO
	spring_arm.spring_length = distance


func turn(mouse_motion: Vector2) -> void:
	mouse_motion *= mouse_speed * GameSettings.mouse_sensitivity
	var angle := clampf(spring_arm.rotation.x - mouse_motion.y, deg_to_rad(lowest_angle), deg_to_rad(highest_angle))
	if is_orbiting:
		_orbit += Vector2(angle - spring_arm.rotation.x, -mouse_motion.x)
	rotation.y -= mouse_motion.x
	spring_arm.rotation.x = angle


## Whether the view is not where the target looks.
func is_turned_away() -> bool:
	return is_orbiting or not _orbit.is_zero_approx()


func look_towards(direction: Vector3) -> void:
	spring_arm.rotation.x -= _orbit.x
	_orbit = Vector2.ZERO
	rotation.y = atan2(-direction.x, -direction.z)
	# A jump is not a turn.
	_last_angles = Vector2(rotation.y, spring_arm.rotation.x)


## How far the normal view is turned around, in radians. Orbiting does not change it.
func get_yaw() -> float:
	return rotation.y - _orbit.y


## The horizontal direction it is looking.
func get_look_direction() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, get_yaw())


## What is in the middle of the screen: its point and its object, which can be null.
## Starts next to the target, so that nothing behind it counts.
func find_aim() -> Dictionary:
	var view := _get_normal_view()
	var forward := -view.basis.z
	var start := view.origin + forward * maxf((target.global_position + Vector3.UP - view.origin).dot(forward), 0.0)
	var end := start + forward * AIM_DISTANCE
	var query := PhysicsRayQueryParameters3D.create(start, end)
	query.exclude = [target.get_rid()]
	query.collision_mask &= ~ignored_layers
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return { "point": end, "object": null }
	return { "point": hit.position, "object": hit.collider }


## Where the lens would be without orbiting, shaking and leaning.
func _get_normal_view() -> Transform3D:
	var turned := Basis(Vector3.UP, get_yaw()) * Basis(Vector3.RIGHT, spring_arm.rotation.x - _orbit.x)
	return Transform3D(turned, global_position + turned * Vector3(lens.h_offset, lens.v_offset, spring_arm.spring_length))


func _follow(delta: float) -> void:
	# The smooth position between two physics steps.
	var goal := _get_goal()
	_velocity = _velocity.lerp((goal - _last_goal) / delta, 1.0 - exp(-14.0 * delta))
	_last_goal = goal
	var spot := global_position.lerp(goal, 1.0 - exp(-follow_speed * delta))
	spot.y = lerpf(global_position.y, goal.y, 1.0 - exp(-height_speed * delta))
	global_position = goal + (spot - goal).limit_length(maximum_lag)


func _measure_turning(delta: float) -> void:
	var angles := Vector2(rotation.y, spring_arm.rotation.x)
	var rate := Vector2(wrapf(angles.x - _last_angles.x, -PI, PI), angles.y - _last_angles.y) / delta
	_last_angles = angles
	turn_rate = turn_rate.lerp(rate, 1.0 - exp(-30.0 * delta))


## Everything that only changes the picture.
func _apply_feel(delta: float) -> void:
	var flat := Vector3(_velocity.x, 0.0, _velocity.z)
	# Walking is not a rush yet.
	var wanted := smoothstep(0.45, 1.0, flat.length() / FULL_SPEED)
	rush = lerpf(rush, wanted, 1.0 - exp(-(9.0 if wanted > rush else 5.0) * delta))
	_punch = move_toward(_punch, 0.0, delta * 3.2)
	lens.fov = minf(GameSettings.field_of_view + rush * view_at_speed + _punch * _punch * view_punch, 130.0)
	spring_arm.spring_length = lerpf(spring_arm.spring_length, distance + rush * distance_at_speed, 1.0 - exp(-6.0 * delta))

	var sideways := flat.dot(global_basis.x) / FULL_SPEED
	var goal_roll := -sideways * lean + clampf(turn_rate.x * 0.35, -1.5, 1.5) * turn_lean
	_roll = lerpf(_roll, goal_roll, 1.0 - exp(-8.0 * delta))

	_bump_speed += (-_bump * 260.0 - _bump_speed * 24.0) * delta
	_bump += _bump_speed * delta
	spring_arm.position.y = -_bump.y

	_shake = move_toward(_shake, 0.0, shake_fade * delta * maxf(_shake, 0.25))
	_shake_time += delta * 26.0
	var amount := _shake * _shake * shake_angle * GameSettings.screen_shake
	lens.rotation_degrees = Vector3(
		_noise.get_noise_2d(_shake_time, 0.0) * amount + _bump.x,
		_noise.get_noise_2d(_shake_time, 40.0) * amount,
		_noise.get_noise_2d(_shake_time, 80.0) * amount * 1.4 + _roll)


func _return_from_orbit(delta: float) -> void:
	# Never more than half a turn, whichever way it went.
	var wrapped := wrapf(_orbit.y, -PI, PI)
	rotation.y += wrapped - _orbit.y
	_orbit.y = wrapped
	var remaining := _orbit * exp(-return_speed * delta)
	if remaining.length() < 0.004:
		remaining = Vector2.ZERO
	rotation.y += remaining.y - _orbit.y
	spring_arm.rotation.x += remaining.x - _orbit.x
	_orbit = remaining


func _get_goal() -> Vector3:
	return target.get_global_transform_interpolated().origin + _offset
