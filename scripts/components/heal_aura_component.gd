class_name HealAuraComponent
extends Component
## Regularly heals everything near its owner that is in a group. Only works during a fight,
## so nobody can get back to full health by waiting in an empty room.

## Emitted when somebody needed it, with everyone who was healed.
signal healed(targets: Array[Node3D])

@export var heal_amount := 4
@export var interval := 5.0
@export var radius := 14.0
@export var target_group := AttackComponent.ALLIES
## There is a fight while anything in this group is around.
@export var enemy_group := AggressiveMob.GROUP
@export var color := Color(0.35, 1.0, 0.5)

## Set this to false to pause it, e.g. while its owner is knocked out.
var active := true

@onready var body: Node3D = get_parent()
@onready var _time_left := interval


func _physics_process(delta: float) -> void:
	if not active or get_tree().get_first_node_in_group(enemy_group) == null:
		return
	_time_left -= delta
	if _time_left > 0.0:
		return
	_time_left = interval
	var targets: Array[Node3D] = []
	for target: Node3D in get_tree().get_nodes_in_group(target_group):
		var health: HealthComponent = Component.find(target, HealthComponent)
		if health and body.global_position.distance_to(target.global_position) <= radius and health.heal(heal_amount):
			Shockwave.spawn(target, 1.2, color)
			targets.append(target)
	if not targets.is_empty():
		healed.emit(targets)


func describe() -> String:
	return "Heals %d every %.1f s in fights" % [heal_amount, interval]
