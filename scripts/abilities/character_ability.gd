class_name CharacterAbility
extends Component
## Base class for what makes a playable character special. The player uses it with its own key.
## Extend it and override _perform(), and _process_active() if it takes a while.

signal used

@export var title := "Ability"
@export_multiline var description := ""
@export var cooldown := 8.0
## How long it lasts. 0 means it is over at once.
@export var duration := 0.0
@export var sound: SoundEffect = Sounds.SPARKLE
@export var sound_pitch := 1.0

var is_active := false

var _cooldown_left := 0.0
var _time_left := 0.0

@onready var player: Player = get_parent()


## Returns false if it is not ready.
func use() -> bool:
	if is_active or _cooldown_left > 0.0:
		return false
	_cooldown_left = get_cooldown()
	_perform()
	used.emit()
	if duration > 0.0:
		is_active = true
		_time_left = duration
	return true


## Recharges faster with the same stat as special attacks.
func get_cooldown() -> float:
	return cooldown / (1.0 + StatsComponent.get_bonus(player, StatsComponent.Stat.SPECIAL_RECHARGE))


func recharge(seconds: float) -> void:
	_cooldown_left -= seconds


## Seconds until it can be used again.
func get_cooldown_left() -> float:
	return maxf(_cooldown_left, 0.0)


## Stops it early, for example at the end of the round.
func stop() -> void:
	if is_active:
		is_active = false
		_finish()


func scale_damage(amount: float) -> int:
	return roundi(amount * (1.0 + StatsComponent.get_bonus(player, StatsComponent.Stat.DAMAGE)))


func _physics_process(delta: float) -> void:
	_cooldown_left -= delta
	if not is_active:
		return
	_time_left -= delta
	_process_active(delta)
	if _time_left <= 0.0:
		stop()


## Override this.
func _perform() -> void:
	pass


## Override this. Called every physics frame while it lasts.
func _process_active(_delta: float) -> void:
	pass


## Override this. Must undo everything that _perform() changed.
func _finish() -> void:
	pass
