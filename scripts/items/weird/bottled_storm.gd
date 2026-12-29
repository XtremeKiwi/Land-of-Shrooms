class_name BottledStorm
extends LingeringWeapon
## The shot itself does nothing, but where it lands a thundercloud appears.
## Special: every cloud lets go of everything at once, and is gone.

const CLOUD := preload("res://scenes/items/weird/storm_cloud.tscn")


func _ready() -> void:
	super()
	(attack as ProjectileAttackComponent).fired.connect(func(bottle: Projectile) -> void:
		bottle.landed.connect(func(spot: Vector3, _touched: bool) -> void: _make_cloud(spot)))


func _make_cloud(spot: Vector3) -> void:
	if not is_instance_valid(_user):
		return
	var cloud: StormCloud = CLOUD.instantiate()
	_user.get_parent().add_child.call_deferred(cloud)
	cloud.gather.call_deferred(_user, spot, attack.get_damage())
	remember.call_deferred(cloud)


func _trigger(thing: Node3D, _wielder: Node3D) -> void:
	(thing as StormCloud).discharge(special_attack.get_damage())
