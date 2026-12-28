class_name Boss
extends AggressiveMob
## Base class for final bosses. A boss has three phases. At two thirds of its health it gets
## angry, and at one third furious. Every time it calls for help, attacks more often, and
## spores start to rain down. Extend it and override _start_special() for its own attacks.

## The room answers this by spawning the helpers.
signal summon_requested(count: int, away_from: Vector3)

const WARNING_COLOR := Color(1.0, 0.1, 0.1, 0.9)
const RAIN_COLOR := Color(0.95, 0.35, 0.9)
## The next phase starts below this share of its health.
const PHASE_STARTS: Array[float] = [0.66, 0.33]
## How far ahead the rain falls of someone who keeps running, in seconds.
const RAIN_LEAD := 0.8

## Seconds between special attacks, in every phase.
@export var special_interval := 3.0
@export var enraged_interval := 2.0
@export var furious_interval := 1.4
@export var summon_count := 3
## Who comes when it calls.
@export var helper: PackedScene
@export_group("Spore rain")
@export var rain_interval := 7.0
@export var rain_damage := 13
@export var rain_radius := 2.0
## Drops in the angry phase. There are twice as many when it is furious.
@export var rain_drops := 5

## 0 is calm, 1 is angry, 2 is furious.
var phase := 0
var is_enraged: bool:
	get:
		return phase >= 1
var is_furious: bool:
	get:
		return phase >= 2

var _time_to_special := 2.5
var _time_to_rain := 3.0
## For damage that does not come from an attack component.
var _damage_factor := 1.0


func _ready() -> void:
	super()
	health.health_changed.connect(_on_health_changed)


func empower(health_multiplier: float, damage_multiplier: float, size: float) -> void:
	super(health_multiplier, damage_multiplier, size)
	_damage_factor *= damage_multiplier


func _physics_process(delta: float) -> void:
	super(delta)
	if is_enraged and not health.is_dead() and chasing.target:
		_time_to_rain -= delta
		if _time_to_rain <= 0.0:
			_time_to_rain = rain_interval
			_let_it_rain(chasing.target)


func _play_death_sound() -> void:
	Sounds.play(Sounds.BOSS_DEATH)


## Counts down, and starts a special attack when it is time.
func _wait_for_special(target: Node3D, delta: float) -> void:
	_time_to_special -= delta
	if _time_to_special <= 0.0:
		_time_to_special = [special_interval, enraged_interval, furious_interval][phase]
		_start_special(target)


## Override this.
func _start_special(_target: Node3D) -> void:
	pass


## Override this to do more when a new phase starts.
func _on_phase_started() -> void:
	pass


## Damage as it should be for a boss this strong.
func _scale_damage(amount: int) -> int:
	return roundi(amount * _damage_factor)


## One drop falls where the target is going, the others around it.
func _let_it_rain(target: Node3D) -> void:
	var spot := target.global_position
	if target is CharacterBody3D:
		spot += Vector3(target.velocity.x, 0.0, target.velocity.z) * RAIN_LEAD
	for i in rain_drops * phase:
		var offset := Vector3.ZERO if i == 0 else Vector3(randf_range(-7.0, 7.0), 0.0, randf_range(-7.0, 7.0))
		FallingBlob.drop(self, spot + offset, rain_radius, _scale_damage(rain_damage), 1.0 + 0.09 * i, RAIN_COLOR, attack.target_group)


func _on_health_changed(current: int, maximum: int) -> void:
	# One strong hit can skip a phase.
	while phase < PHASE_STARTS.size() and current > 0 and current <= maximum * PHASE_STARTS[phase]:
		phase += 1
		Shockwave.spawn(self, 6.0 + phase * 2.0, WARNING_COLOR)
		Sounds.play_at(Sounds.ROAR, self, 1.0 + 0.12 * phase)
		_on_phase_started()
		summon_requested.emit.call_deferred(summon_count, global_position)
