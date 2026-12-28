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
const RADIUS := 0.62
const TEETH := 8
const RUST := Color(0.5, 0.36, 0.28)
const STEEL := Color(0.72, 0.74, 0.78)

## All traps share these.
static var _base_mesh: ArrayMesh = null
static var _jaw_mesh: ArrayMesh = null

var is_open := true

@onready var _base: MeshInstance3D = $Base
@onready var _jaws: Array[MeshInstance3D] = [$LeftJaw, $RightJaw]
@onready var _turned: Array[Basis] = [_jaws[0].basis, _jaws[1].basis]


func _ready() -> void:
	if _base_mesh == null:
		_base_mesh = _create_base()
		_jaw_mesh = _create_jaw()
	_base.mesh = _base_mesh
	for jaw in _jaws:
		jaw.mesh = _jaw_mesh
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


static func _create_base() -> ArrayMesh:
	var shape := ShapeBuilder.new()
	shape.faceted = true
	shape.add(ShapeBuilder.cone(0.2, 0.22, 0.05, 10, 0), ShapeBuilder.at(Vector3.UP * 0.02), STEEL.darkened(0.25))
	shape.add_stick(Vector3(0.0, 0.0, -0.78), Vector3(0.0, 0.0, 0.78), 0.05, 0.05, RUST.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		shape.add(ShapeBuilder.ball(8, 5), ShapeBuilder.at(Vector3(0.0, 0.03, side * 0.66), Vector3(0.12, 0.08, 0.12)), RUST)
	# A chain to a peg in the ground.
	for i in 5:
		shape.add(ShapeBuilder.ball(6, 4), ShapeBuilder.at(Vector3(0.06 * (i % 2), -0.02, 0.82 + i * 0.09), Vector3(0.05, 0.03, 0.06)), STEEL.darkened(0.35))
	shape.add(ShapeBuilder.cone(0.06, 0.04, 0.24, 6, 0), ShapeBuilder.at(Vector3(0.0, 0.05, 1.3)), RUST.darkened(0.3))
	return shape.build()


## Half a ring on the +x side with teeth that point up. It turns around the z axis.
static func _create_jaw() -> ArrayMesh:
	var shape := ShapeBuilder.new()
	shape.faceted = true
	var last := Vector3(0.0, 0.0, -RADIUS)
	for i in range(1, TEETH + 1):
		var angle := PI * i / TEETH
		var next := Vector3(sin(angle), 0.0, -cos(angle)) * RADIUS
		shape.add_stick(last, next, 0.045, 0.045, RUST, 6)
		var middle := (last + next) / 2.0
		shape.add_stick(middle, middle * 0.94 + Vector3.UP * 0.21, 0.05, 0.004, STEEL, 5)
		last = next
	return shape.build()
