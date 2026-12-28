class_name CombatEventsComponent
extends Component
## Tells what happens to its owner in a fight. Attacks report to it, and others,
## such as passive items, listen to it.

signal dealt_damage(target: Node3D, amount: int)
signal killed(target: Node3D)
signal was_hurt(attacker: Node3D, amount: int)


## Attacks call this after every hit. Works for things without this component too.
static func report(attacker: Node3D, target: Node3D, amount: int) -> void:
	var target_events: CombatEventsComponent = Component.find(target, CombatEventsComponent)
	if target_events and attacker:
		target_events.was_hurt.emit(attacker, amount)
	var attacker_events: CombatEventsComponent = Component.find(attacker, CombatEventsComponent) if attacker else null
	if attacker_events == null:
		return
	attacker_events.dealt_damage.emit(target, amount)
	if (Component.find(target, HealthComponent) as HealthComponent).is_dead():
		attacker_events.killed.emit(target)
