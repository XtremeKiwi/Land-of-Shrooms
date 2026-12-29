class_name Companion
extends Fighter
## Base class for the player's helpers. Follows its leader and fights enemies.
## When it runs out of health it is knocked out, and gets up again after a while.

## Companions are on this physics layer. The player's body and aim ignore it.
const LAYER := 0b100
## Every level adds this share of the original health and damage.
const POWER_PER_LEVEL := 0.35

## Above 1, enemies would rather go for this one than for others.
@export var attention := 1.0
@export var knockout_time := 12.0
## Health after getting up, as a share of the maximum.
@export_range(0.0, 1.0) var recovered_health := 0.6

var level := 1
var is_knocked_out := false

var _knockout_left := 0.0

@onready var following: FollowComponent = $FollowComponent
@onready var _label: Label3D = $KnockoutLabel
@onready var _base_health := health.max_health
@onready var _base_damage := attack.damage


func _ready() -> void:
	super()
	_label.hide()
	_draw_attention()


## Enemies only hunt the player, unless somebody asks for it.
func _draw_attention() -> void:
	if attention > 1.0:
		add_to_group(ChaseComponent.DISTRACTIONS)


## Makes this companion follow someone.
func lead(leader: Node3D) -> void:
	following.leader = leader
	if leader is PhysicsBody3D:
		add_collision_exception_with(leader)


func gain_levels(count: int) -> void:
	if count <= 0:
		return
	level += count
	health.increase_maximum(roundi(_base_health * POWER_PER_LEVEL * count))
	attack.damage = roundi(_base_damage * (1.0 + POWER_PER_LEVEL * (level - 1)))


## Puts it somewhere else at once.
func place(spot: Vector3) -> void:
	global_position = spot
	movement.stop()
	(Component.find(self, RespawnComponent) as RespawnComponent).spawn_position = spot
	reset_physics_interpolation()


## Stops everything else for good, so that it can dance.
func celebrate() -> void:
	if is_knocked_out:
		_get_up()
	attack.cancel()
	health.enabled = false
	set_physics_process(false)
	velocity = Vector3.ZERO


func get_upgrade_text() -> String:
	return description


## What the stats screen says about it. Override to add more.
func get_stat_lines() -> PackedStringArray:
	var state := "knocked out, back in %d s" % ceili(_knockout_left) if is_knocked_out else "%d / %d HP" % [health.health, health.max_health]
	return PackedStringArray([state, attack.describe(self)])


func _behave(delta: float) -> void:
	if is_knocked_out:
		movement.move(Vector3.ZERO, false, delta)
		_knockout_left -= delta
		if _knockout_left <= 0.0:
			_get_up()
		return
	if following.is_lost():
		place(following.leader.global_position + Vector3.UP * 0.2)
	super(delta)


func _idle(delta: float) -> void:
	var leader := following.leader
	if leader == null:
		super(delta)
	elif movement.is_dashing():
		movement.move(Vector3.ZERO, false, delta)
	else:
		if leaping.can_leap_to(leader):
			_leap_next_to(leader)
		follow(following.get_direction(), delta)


func _leap_next_to(leader: Node3D) -> void:
	leaping.leap_to(leader.global_position - following.direction_to(leader) * 1.0)


## Instead of dying it lies down for a while.
func _die() -> void:
	is_knocked_out = true
	_knockout_left = knockout_time
	attack.cancel()
	Sounds.play_at(Sounds.HURT, self, 1.35, -4.0)
	if is_in_group(ChaseComponent.DISTRACTIONS):
		remove_from_group(ChaseComponent.DISTRACTIONS)
	_label.show()
	create_tween().tween_property(model, "rotation:z", PI / 2.0, 0.25)


func _get_up() -> void:
	Sounds.play_at(Sounds.HEAL, self, 1.2, -4.0)
	is_knocked_out = false
	_label.hide()
	_draw_attention()
	create_tween().tween_property(model, "rotation:z", 0.0, 0.25)
	health.revive(roundi(health.max_health * recovered_health))
