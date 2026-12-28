class_name HealthComponent
extends Component
## Gives an object health that can be damaged and healed.

signal health_changed(current: int, maximum: int)
signal died

@export var max_health := 100
## Seconds without damage after a hit, so that a crowd cannot hit all at once.
@export var mercy_time := 0.0

## While false, damage and healing are ignored.
var enabled := true
## While true, damage is ignored but healing works, e.g. during a dodge.
var invulnerable := false

## The physics frame at which it can be hurt again.
var _mercy_until := 0
## Functions that can stop a hit. Each returns whether it did.
var _blockers: Array[Callable] = []

## Functions that can save the owner from a deadly hit. Each returns the health to go on with, or 0.
var _rescuers: Array[Callable] = []

@onready var health := max_health


## The function is called before every hit. If it returns true, nothing happens.
func add_blocker(blocker: Callable) -> void:
	_blockers.append(blocker)


func add_rescuer(rescuer: Callable) -> void:
	_rescuers.append(rescuer)


func remove_rescuer(rescuer: Callable) -> void:
	_rescuers.erase(rescuer)


func remove_blocker(blocker: Callable) -> void:
	_blockers.erase(blocker)


## Returns whether the damage was taken.
func take_damage(amount: int) -> bool:
	if not enabled or invulnerable or is_dead() or Engine.get_physics_frames() < _mercy_until:
		return false
	for blocker in _blockers:
		if blocker.call():
			return false
	var armor := StatsComponent.get_bonus(get_parent(), StatsComponent.Stat.ARMOR)
	health = maxi(health - maxi(roundi(amount / maxf(1.0 + armor, 0.2)), 1), 0)
	_mercy_until = Engine.get_physics_frames() + roundi(mercy_time * Engine.physics_ticks_per_second)
	if is_dead():
		for rescuer in _rescuers:
			health = rescuer.call()
			if health > 0:
				break
	health_changed.emit(health, max_health)
	if is_dead():
		died.emit()
	return true


## Takes health away without anything that could stop it, but never the last bit.
func lose(amount: int) -> void:
	if enabled and not is_dead():
		health = maxi(health - amount, 1)
		health_changed.emit(health, max_health)


## Dies at once, whatever protects it.
func kill() -> void:
	if is_dead():
		return
	health = 0
	health_changed.emit(health, max_health)
	died.emit()


## Returns false if nothing was healed, so pickups are not wasted at full health.
func heal(amount: int) -> bool:
	if not enabled or is_dead() or health >= max_health:
		return false
	health = mini(health + amount, max_health)
	health_changed.emit(health, max_health)
	return true


## Brings something dead back with this much health.
func revive(amount: int) -> void:
	if is_dead():
		health = clampi(amount, 1, max_health)
		health_changed.emit(health, max_health)


## Raises the maximum, and the current health by the same amount.
## Below zero it lowers them, but it never kills. Whoever is down stays down.
func increase_maximum(amount: int) -> void:
	max_health = maxi(max_health + amount, 10)
	if not is_dead():
		health = clampi(health + amount, 1, max_health)
	health_changed.emit(health, max_health)


func is_dead() -> bool:
	return health <= 0
