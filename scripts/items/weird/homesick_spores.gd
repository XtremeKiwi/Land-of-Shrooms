class_name HomesickSpores
extends LingeringWeapon
## Fires spores that hardly hurt, and stay wherever they land.
## Special: they all fly home at once, right through everything in between.


func _ready() -> void:
	super()
	(attack as ProjectileAttackComponent).fired.connect(remember)


func _trigger(thing: Node3D, _wielder: Node3D) -> void:
	(thing as HomesickSpore).come_home(special_attack.get_damage())
