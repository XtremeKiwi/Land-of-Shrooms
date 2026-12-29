class_name PassiveItem
extends Node3D
## Base class for passive items: they help by themselves and change how their user looks.
## The Looks node is moved onto the user's body when it is equipped.
## Extend it and override the functions at the bottom to make a new one.

@export var kind := "Passive item"
@export var description := "Helps you"
@export var color := Color.WHITE
## Size of the decoration at level 1.
@export var base_size := 1.0
## The joint of the model that carries the decoration, below Rig.
@export var joint := "Body"
## Whether it moves outwards until it sits on the surface of the body.
## Turn it off for things that go around the body or float beside it.
@export var sits_on_surface := true

const GROWTH_PER_LEVEL := 0.13
const MAX_GROWTH := 1.6

var level := 0
var user: Node3D = null
var events: CombatEventsComponent = null

var _place := Vector3.ZERO

@onready var looks: Node3D = $Looks


func equip(new_user: Node3D) -> void:
	user = new_user
	events = Component.find(user, CombatEventsComponent)
	var movement: MovementComponent = Component.find(user, MovementComponent)
	var place := movement.model.get_node_or_null("Rig/" + joint)
	if place:
		looks.reparent(place, false)
		if user is Player and place.name == "CapJoint":
			looks.position *= user.cap_size
	_place = looks.position
	_on_equipped()


## The decoration grows a bit with every level.
func gain_levels(count: int) -> void:
	level += count
	looks.scale = Vector3.ONE * base_size * minf(1.0 + GROWTH_PER_LEVEL * (level - 1), MAX_GROWTH)
	if sits_on_surface and looks.get_parent() != self:
		OrnamentFitter.fit(looks, _place)
	_on_level_changed()


func is_active() -> bool:
	return user != null and not get_user_health().is_dead()


func get_user_health() -> HealthComponent:
	return Component.find(user, HealthComponent)


## Damage including the user's bonus.
func scale_damage(amount: float) -> int:
	return roundi(amount * (1.0 + StatsComponent.get_bonus(user, StatsComponent.Stat.DAMAGE)))


## Override this to connect to events.
func _on_equipped() -> void:
	pass


## Override this if something has to be rebuilt.
func _on_level_changed() -> void:
	pass


func get_upgrade_text() -> String:
	return get_stat_line()


## Override this. Says what it does at its current level.
func get_stat_line() -> String:
	return description
