class_name BubblePipe
extends LingeringWeapon
## Blows slow bubbles. Whoever is caught in one floats up helplessly, until it pops and they fall.
## Something too heavy just gets a wet face. Special: pops all bubbles at once, with a bang.

const TRAP := preload("res://scenes/items/weird/bubble_trap.tscn")

## The damage when somebody heavy is hit, because that does not get the fall.
@export var heavy_damage_share := 1.3


func _ready() -> void:
	super()
	(attack as ProjectileAttackComponent).fired.connect(func(bubble: Projectile) -> void: bubble.hit.connect(_catch))


func _catch(target: Node3D) -> void:
	for trap: BubbleTrap in get_things():
		if trap.target == target:
			trap.pop()
			return
	var movement: MovementComponent = Component.find(target, MovementComponent)
	var health: HealthComponent = Component.find(target, HealthComponent)
	if movement == null or movement.is_heavy():
		AttackComponent.hurt(_user, target, roundi(attack.get_damage() * heavy_damage_share), 0.0, _user.global_position)
	elif not health.is_dead():
		var trap: BubbleTrap = TRAP.instantiate()
		_user.get_parent().add_child(trap)
		trap.catch(_user, target, roundi(attack.get_damage() * 1.8))
		remember(trap)


func _trigger(thing: Node3D, _wielder: Node3D) -> void:
	(thing as BubbleTrap).pop(special_attack.get_damage(), 3.5)


func _end(thing: Node3D) -> void:
	(thing as BubbleTrap).pop()
