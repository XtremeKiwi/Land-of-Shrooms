class_name Mossback
extends TankMob
## A golem of old, mossy rocks. Slams the ground like a Brute does, and throws boulders at
## whoever stays away from it.

const ROCK_COLOR := Color(0.62, 0.66, 0.68)

@export var throw_distance := 6.0
@export var throw_pause := Vector2(2.6, 4.0)
@export var throw_radius := 2.3
@export var throw_time := 1.15
@export var throw_share := 0.8
@export var foresight := 0.6

var _next_throw := randf_range(1.0, 3.0)
var _lift_left := 0.0

@onready var _rock: Node3D = $Model/Rig/Body/Rock


func _fight(target: Node3D, delta: float) -> void:
	_next_throw -= delta
	if _lift_left > 0.0:
		_lift_left -= delta
		movement.turn_towards(chasing.direction_to(target), delta)
		movement.move(Vector3.ZERO, false, delta)
		if _lift_left <= 0.0:
			_throw(target)
	elif _next_throw <= 0.0 and is_on_floor() and chasing.distance_to(target) > throw_distance:
		_lift_left = 0.6
		_rock.show()
		_rock.scale = Vector3.ONE * 0.2
		create_tween().tween_property(_rock, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		super(target, delta)


func _throw(target: Node3D) -> void:
	_rock.hide()
	_next_throw = randf_range(throw_pause.x, throw_pause.y)
	var spot := target.global_position
	if target is CharacterBody3D:
		spot += Vector3(target.velocity.x, 0.0, target.velocity.z) * foresight
	FallingBlob.drop(self, spot, throw_radius, roundi(attack.damage * throw_share), throw_time, ROCK_COLOR, attack.target_group)
	Sounds.play_at(Sounds.LAUNCH, self, 0.65)


func _wants_to_leap(target: Node3D) -> bool:
	return _lift_left <= 0.0 and super(target)
