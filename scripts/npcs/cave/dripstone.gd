class_name Dripstone
extends Flyer
## A living stalactite. It glides along the ceiling until it is right above its target, and drops.
## Afterwards its tip is stuck in the ground for a while: that is the time to hit it.

enum State { GLIDING, AIMING, FALLING, STUCK, RISING }

const STONE_COLOR := Color(0.7, 0.75, 0.8)

@export var hover_height := 6.0
@export var aim_time := 0.6
@export var fall_speed := 26.0
@export var stuck_time := 2.1
@export var rise_time := 1.0

var _state := State.GLIDING
var _time_left := randf_range(0.8, 2.2)

@onready var _thread: Node3D = $Model/Thread


func _fly(target: Node3D, delta: float) -> void:
	_time_left -= delta
	match _state:
		State.GLIDING:
			var goal := target.global_position
			if target is CharacterBody3D:
				goal += Vector3(target.velocity.x, 0.0, target.velocity.z) * 0.3
			flight.fly_to(goal + Vector3.UP * hover_height, movement.sprint_speed, delta)
			var offset := goal - global_position
			if _time_left <= 0.0 and Vector2(offset.x, offset.z).length() < 1.2 and offset.y < -hover_height * 0.6:
				Shockwave.warn(self, Vector3(global_position.x, target.global_position.y, global_position.z), attack.attack_range, aim_time)
				_go(State.AIMING, aim_time)
		State.AIMING:
			velocity = Vector3.ZERO
			model.rotation.z = sin(_time_left * 60.0) * 0.05
			if _time_left <= 0.0:
				model.rotation.z = 0.0
				_thread.hide()
				_go(State.FALLING, 1.2)
		State.FALLING:
			velocity = Vector3.DOWN * fall_speed
			move_and_slide()
			if global_position.y - flight.get_ground_height() < 0.35 or get_slide_collision_count() > 0 or _time_left <= 0.0:
				_land()
		State.STUCK:
			velocity = Vector3.ZERO
			model.rotation.z = sin(_time_left * 14.0) * 0.12 * maxf(1.0 - _time_left, 0.0)
			if _time_left <= 0.0:
				_thread.show()
				_go(State.RISING, rise_time)
		State.RISING:
			flight.fly_to(global_position + Vector3.UP * 3.0, movement.sprint_speed * 1.3, delta)
			if _time_left <= 0.0:
				_go(State.GLIDING, randf_range(0.4, 1.4))


func _land() -> void:
	attack.attack(self, Vector3.FORWARD)
	Shockwave.spawn(self, attack.attack_range, STONE_COLOR)
	Sounds.play_at(Sounds.POT, self, 0.6)
	_go(State.STUCK, stuck_time)


func _go(state: State, time: float) -> void:
	_state = state
	_time_left = time


func _play_attack() -> void:
	pass
