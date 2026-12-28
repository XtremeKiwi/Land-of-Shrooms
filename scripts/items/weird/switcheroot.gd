class_name Switcheroot
extends RangedWeapon
## Plants seeds on whatever it hits. The more seeds, the bigger the bang when they ripen.
## Special: the user and whoever is hit trade places, and a bang waits where the user was.

const CLUSTER := preload("res://scenes/items/weird/seed_cluster.tscn")
const COLOR := Color(0.95, 0.6, 1.0)

@export var swap_radius := 2.8

## By the instance id of the creature, because the creature can be gone before its cluster.
var _clusters := {}


func _ready() -> void:
	super()
	(attack as ProjectileAttackComponent).fired.connect(func(seed_shot: Projectile) -> void: seed_shot.hit.connect(_plant))
	(special_attack as ProjectileAttackComponent).fired.connect(func(root: Projectile) -> void: root.hit.connect(_trade_places))


func _plant(target: Node3D) -> void:
	for id: int in _clusters.keys():
		if not is_instance_valid(_clusters[id]) or _clusters[id].is_queued_for_deletion():
			_clusters.erase(id)
	var target_id := target.get_instance_id()
	if not _clusters.has(target_id):
		var cluster: SeedCluster = CLUSTER.instantiate()
		_user.get_parent().add_child(cluster)
		cluster.follow(_user, target)
		_clusters[target_id] = cluster
	_clusters[target_id].add_seed(attack.get_damage())


func _trade_places(target: Node3D) -> void:
	var movement: MovementComponent = Component.find(target, MovementComponent)
	if movement == null or movement.is_heavy() or not is_instance_valid(_user):
		return
	var user_spot := _user.global_position
	_user.global_position = target.global_position
	target.global_position = user_spot
	for body: Node3D in [_user, target]:
		body.velocity = Vector3.ZERO
		body.reset_physics_interpolation()
		Shockwave.spawn(body, 1.2, COLOR, 0.8)
	var bang := Node3D.new()
	_user.get_parent().add_child(bang)
	bang.global_position = user_spot
	var tween := bang.create_tween()
	tween.tween_interval(0.25)
	tween.tween_callback(_explode.bind(bang))
	tween.tween_callback(bang.queue_free)


func _explode(bang: Node3D) -> void:
	Shockwave.spawn(bang, swap_radius, COLOR)
	Sounds.play_explosion(bang, swap_radius)
	if is_instance_valid(_user):
		AttackComponent.hurt_area(_user, bang, bang.global_position + Vector3.UP * 0.5, swap_radius, special_attack.get_damage(), 8.0)
