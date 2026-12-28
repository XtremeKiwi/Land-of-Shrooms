class_name Heartbeet
extends Weapon
## A beet with a heartbeat. Hits on the beat get stronger and stronger, up to a point.
## Hits next to the beat are weak and start over. Special: turns the whole streak into one blast.

const BEAT_COLOR := Color(1.0, 0.25, 0.45)

## Seconds between two beats.
@export var beat := 0.75
## How far from the beat still counts, in seconds.
@export var tolerance := 0.14
@export var max_streak := 6
@export var power_per_streak := 0.25
## The damage of a hit next to the beat.
@export var missed_power := 0.55

var _time := 0.0
var _streak := 0

@onready var _heart: Node3D = $Visual/Heart
@onready var _normal_radius := special_attack.attack_range


func use(user: Node3D, direction: Vector3) -> bool:
	if not super(user, direction):
		return false
	if _get_distance_to_beat() <= tolerance:
		_streak = mini(_streak + 1, max_streak)
		attack.power = 1.0 + power_per_streak * _streak
		Shockwave.spawn(user, 0.8 + 0.25 * _streak, BEAT_COLOR, 1.0)
	else:
		_streak = 0
		attack.power = missed_power
	return true


func use_special(user: Node3D, direction: Vector3) -> bool:
	if special_attack.get_cooldown_left() > 0.0:
		return false
	special_attack.power = 1.0 + power_per_streak * _streak
	special_attack.attack_range = _normal_radius + 0.45 * _streak
	return super(user, direction)


func _on_special_landed(wielder: Node3D) -> void:
	Shockwave.spawn(wielder, special_attack.attack_range, BEAT_COLOR)
	_streak = 0


func stow() -> void:
	_streak = 0
	super()


func _get_distance_to_beat() -> float:
	return minf(_time, beat - _time)


func _process(delta: float) -> void:
	super(delta)
	# Big on the beat, small in between. A longer streak makes it beat harder.
	var strength := exp(-_time * 9.0) + exp(-(beat - _time) * 22.0)
	_heart.scale = Vector3.ONE * (1.0 + strength * (0.28 + 0.07 * _streak))


func _physics_process(delta: float) -> void:
	_time = fmod(_time + delta, beat)
