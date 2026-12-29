class_name MagmaToad
extends AggressiveMob
## A fat toad with a belly full of lava. It jumps on its target and shakes the ground.
## After every third jump it spits: lumps of lava fall around it and the ground breaks open.

enum State { SITTING, JUMPING }

const LAVA := Color(1.0, 0.42, 0.1)

@export var pause := Vector2(0.7, 1.3)
@export var jump_distance := 13.0
@export var land_radius := 2.6
@export var wave_reach := 8.5
@export var wave_speed := 9.0
@export var geysers := 4

var _state := State.SITTING
var _time_left := randf_range(0.6, 1.6)
var _jumps := randi_range(0, 2)


func _fight(target: Node3D, delta: float) -> void:
	_time_left -= delta
	match _state:
		State.SITTING:
			movement.turn_towards(chasing.direction_to(target), delta)
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0 and is_on_floor():
				_jump(target)
		State.JUMPING:
			movement.move(Vector3.ZERO, false, delta)
			if _time_left <= 0.0 and is_on_floor():
				_land(target)


func _jump(target: Node3D) -> void:
	_state = State.JUMPING
	_time_left = 0.35
	var way := target.global_position - global_position
	var spot := global_position + way.limit_length(jump_distance)
	leaping.leap_to(spot)
	Shockwave.warn(self, spot, land_radius, 0.75)
	Sounds.play_at(Sounds.BOING, self, 0.8)


func _land(target: Node3D) -> void:
	_state = State.SITTING
	_time_left = randf_range(pause.x, pause.y)
	_jumps += 1
	Shockwave.spawn(self, land_radius, LAVA)
	Sounds.play_explosion(self, land_radius)
	AttackComponent.hurt_area(self, self, global_position + Vector3.UP * 0.5, land_radius, attack.damage, attack.knockback, attack.target_group)
	if _jumps % 3 == 0:
		_time_left += 0.8
		_spit(target)
	else:
		RingWave.send(self, global_position, wave_reach, wave_speed, ceili(attack.damage * 0.7), LAVA, attack.target_group)


func _spit(target: Node3D) -> void:
	Sounds.play_at(Sounds.BUBBLE, self, 0.5, 3.0)
	var turn := randf() * TAU
	for i in geysers:
		var offset := Vector3.ZERO if i == 0 else Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * i / (geysers - 1)) * 3.4
		Geyser.erupt(self, target.global_position + offset, 1.6, ceili(attack.damage * 0.9), 0.8 + 0.12 * i, attack.target_group)


func _wants_to_leap(_target: Node3D) -> bool:
	return false
