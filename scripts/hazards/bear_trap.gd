class_name BearTrap
extends Area3D
## Rusty jaws that snap shut around the first foot that touches them. That hurts once, and
## slows down for a short while. After some time the trap opens again.
## Catches anyone on the ground, also enemies.

## What happens to whoever is caught.
@export var status: Status
@export var damage := 12
## Seconds it stays shut.
@export var shut_time := 6.0
## How far the jaws turn up when they close, in degrees.
@export var shut_angle := 74.0

const SNAP_TIME := 0.07
const OPEN_TIME := 0.9

var is_open := true

@onready var _jaws: Array[MeshInstance3D] = [$LeftJaw, $RightJaw]
@onready var _turned: Array[Basis] = [_jaws[0].basis, _jaws[1].basis]


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not is_open or Component.find(body, MovementComponent) == null:
		return
	var health: HealthComponent = Component.find(body, HealthComponent)
	if health == null or health.is_dead():
		return
	_snap()
	# Whoever dodges through it only hears it.
	if AttackComponent.hurt(null, body, damage, 0.0, global_position):
		StatusComponent.give(body, status, null)


func _snap() -> void:
	is_open = false
	Sounds.play_at(Sounds.CHEST, self, 1.7, 2.0)
	Sounds.play_at(Sounds.HIT, self, 1.5)
	var tween := create_tween()
	tween.tween_method(_turn_jaws, 0.0, 1.0, SNAP_TIME)
	tween.tween_interval(shut_time)
	tween.tween_method(_turn_jaws, 1.0, 0.0, OPEN_TIME).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_open)


func _open() -> void:
	is_open = true
	Sounds.play_at(Sounds.TICK, self, 0.7)
	# Someone may still stand in it.
	for body in get_overlapping_bodies():
		_on_body_entered(body)


## 0 is flat on the ground, 1 is shut.
func _turn_jaws(share: float) -> void:
	for i in _jaws.size():
		_jaws[i].basis = _turned[i] * Basis(Vector3.BACK, deg_to_rad(shut_angle) * share)
