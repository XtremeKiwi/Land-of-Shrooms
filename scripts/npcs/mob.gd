class_name Mob
extends CharacterBody3D
## Base class for creatures. Wanders around by default.
## Extend it and override _behave() to give a creature its own behavior.

## What it is called, and what it does. For the wiki and for signs.
@export var kind := "Creature"
@export_multiline var description := ""
## How slowly it falls when it dies. Above 1 for something big.
@export var death_slowness := 1.0

var _freezes := 0

@onready var health: HealthComponent = $HealthComponent
@onready var movement: MovementComponent = $MovementComponent
@onready var wandering: WanderComponent = $WanderComponent
@onready var avoidance: AvoidanceComponent = $AvoidanceComponent
@onready var model: Node3D = $Model


## Before any script looks for its nodes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SCENE_INSTANTIATED:
		ModelMerger.merge(self)


func _ready() -> void:
	health.died.connect(_die)


## Override this if something else should happen than disappearing.
func _die() -> void:
	_play_death_sound()
	DeathEffect.play(self, model, death_slowness)
	queue_free()


## Override this for a death that sounds different.
func _play_death_sound() -> void:
	Sounds.play_at(Sounds.DEATH, self, Sounds.get_voice(self))


## Turns this copy into a stronger version. Call it before the mob is added to a room.
func empower(health_multiplier: float, damage_multiplier: float, size: float) -> void:
	var own_health: HealthComponent = $HealthComponent
	own_health.max_health = roundi(own_health.max_health * health_multiplier)
	for child in get_children():
		if child is AttackComponent:
			child.damage = roundi(child.damage * damage_multiplier)
	$Model.scale *= size


## Stops everything it does. When it was frozen twice, it has to be released twice.
func set_frozen(is_frozen: bool) -> void:
	_freezes = maxi(_freezes + (1 if is_frozen else -1), 0)
	set_physics_process(_freezes == 0)
	velocity = Vector3.ZERO
	if is_frozen:
		for child in get_children():
			if child is AttackComponent:
				child.cancel()


func resize(factor: float) -> void:
	model.scale *= factor


func _physics_process(delta: float) -> void:
	_behave(delta)


## Decides what to do this frame. Must end in one call to move_safely().
func _behave(delta: float) -> void:
	move_safely(wandering.get_direction(delta), false, delta)


## Moves while steering around danger. An ignored body is not treated as an obstacle.
func move_safely(direction: Vector3, running: bool, delta: float, ignored: Node3D = null) -> void:
	direction = avoidance.get_safe_direction(direction, ignored)
	if direction:
		wandering.heading = direction
	movement.move(direction, running, delta)
