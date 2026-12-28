class_name DamageZone
extends Area3D
## Hurts anything with a HealthComponent: once on entry, then every tick while it stays inside.

@export var damage_per_tick := 5
@export var tick_interval := 0.5
## Extra damage added to each following tick. 0 keeps the damage steady.
@export var damage_growth := 0

## One entry per target inside, so everyone has their own timer.
var _targets: Dictionary[HealthComponent, Dictionary] = {}


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	# Loop over a copy: a target can die and leave the zone while being damaged.
	for health: HealthComponent in _targets.keys():
		if not _targets.has(health):
			continue
		var state := _targets[health]
		state.time_left -= delta
		if state.time_left <= 0.0:
			state.time_left += tick_interval
			var damage: int = damage_per_tick + damage_growth * state.ticks
			state.ticks += 1
			health.take_damage(damage)


func _on_body_entered(body: Node3D) -> void:
	var health: HealthComponent = Component.find(body, HealthComponent)
	if health:
		_targets[health] = { "time_left": 0.0, "ticks": 0 }


func _on_body_exited(body: Node3D) -> void:
	_targets.erase(Component.find(body, HealthComponent))
