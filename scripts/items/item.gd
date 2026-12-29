class_name Item
extends Node3D
## Base class for things that can be picked up, used and dropped.
## Extend it and override use() and use_special() to make a new kind of item.

## Items that can be picked up right now are in this group. Held items are not.
const GROUP := &"items"

## A creature can carry one item for each slot.
enum Slot { MELEE, RANGED }

@export var item_name := "Item"
## A second line on the label. Weapons that explain nothing at least give a hint.
@export var hint := ""
## How it works, for the wiki.
@export_multiline var description := ""
@export var slot := Slot.MELEE
## What left click does, for the on-screen hint.
@export var use_text := "Use"
## What right click does. Leave empty if there is no special ability.
@export var special_text := ""
## How high the item floats while it lies in a room.
@export var ground_height := 0.0
@export var label_color := Color.WHITE
@export var spin_speed := 1.5

## What a shop asks for it.
var price := 0
## False on the back and on the ground.
var is_in_hand := false

@onready var visual: Node3D = $Visual
@onready var label: Label3D = $Label3D
@onready var _start_position := global_position


## Before any script looks for its nodes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SCENE_INSTANTIATED:
		ModelMerger.merge(self)


func _ready() -> void:
	label.text = "%s\n%s" % [item_name, hint] if hint else item_name
	label.modulate = label_color
	visual.position.y = ground_height
	add_to_group(GROUP)


func _process(delta: float) -> void:
	if is_in_group(GROUP):
		visual.rotate_y(spin_speed * delta)


## Override this. Returns whether the item was used.
func use(_user: Node3D, _direction: Vector3) -> bool:
	return false


## Override this. Returns whether the special ability was used.
func use_special(_user: Node3D, _direction: Vector3) -> bool:
	return false


## Override this if the special ability has a cooldown. 0 means ready.
func get_special_cooldown_left() -> float:
	return 0.0


func attach_to(hand: Node3D) -> void:
	remove_from_group(GROUP)
	label.hide()
	visual.transform = Transform3D.IDENTITY
	reparent(hand, false)
	transform = Transform3D.IDENTITY


## Override this to stop what the item is doing when it is put away.
func stow() -> void:
	pass


## Puts the item on the ground at the given spot, or below the holder if there is no ground there.
func drop(holder: Node3D, spot: Vector3) -> void:
	reparent(holder.get_parent(), false)
	rotation = Vector3.ZERO
	visual.transform = Transform3D(Basis.IDENTITY, Vector3.UP * ground_height)
	var ground: Variant = WorldQuery.find_ground(self, spot)
	if ground == null:
		ground = WorldQuery.find_ground(self, holder.global_position)
	# Dropped over the void: return to where it was first found.
	global_position = ground if ground != null else _start_position
	label.show()
	add_to_group(GROUP)
