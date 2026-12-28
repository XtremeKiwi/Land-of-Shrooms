class_name ItemHolderComponent
extends ProximityComponent
## Lets an object carry one item for each slot, such as a melee and a ranged weapon.
## One of them is in the hand and can be used; the other is stowed on the back.

## Emitted when the held weapon starts an attack.
signal attacked(attack: AttackComponent)
## Emitted when another item comes into the hand.
signal took_in_hand(item: Item)

@export var pickup_range := 2.0
## How far in front of the holder a dropped item lands.
@export var drop_distance := 1.0
## Where the item in use is attached.
@export var hand: Node3D
## Where the other item is attached.
@export var back: Node3D

## The item in the hand, or null.
var held_item: Item = null

var _items: Dictionary[Item.Slot, Item] = {}


func _init() -> void:
	target_group = Item.GROUP


## The item that pick_up() would take, or null if none is within reach.
func get_item_in_reach() -> Item:
	var item := find_nearest() as Item
	return item if item and distance_to(item) <= pickup_range else null


func get_item_in_slot(slot: Item.Slot) -> Item:
	return _items.get(slot)


## Everything that is carried.
func get_all() -> Array[Item]:
	return _items.values()


## The item that swap() would take in the hand, or null.
func get_stowed_item() -> Item:
	for item: Item in _items.values():
		if item != held_item:
			return item
	return null


## Picks up the nearest item and takes it in the hand.
## An item that was already in the same slot is dropped.
func pick_up() -> bool:
	var item := get_item_in_reach()
	if item == null:
		return false
	_drop_item(get_item_in_slot(item.slot))
	_items[item.slot] = item
	_hold(item)
	return true


## Swaps the item in the hand with the stowed one. Returns false if there is none.
func swap() -> bool:
	var stowed := get_stowed_item()
	if stowed == null:
		return false
	_hold(stowed)
	return true


## Drops the item in the hand and takes the stowed one, if there is one.
func drop() -> void:
	_drop_item(held_item)
	swap()


## Uses the held item, e.g. swings a sword. Returns false if nothing happened.
func use(direction: Vector3) -> bool:
	var was_used := held_item != null and held_item.use(body, direction)
	if was_used and held_item is Weapon:
		attacked.emit(held_item.attack)
	return was_used


## Uses the held item's special ability. Returns false if nothing happened.
func use_special(direction: Vector3) -> bool:
	var was_used := held_item != null and held_item.use_special(body, direction)
	if was_used and held_item is Weapon:
		attacked.emit(held_item.special_attack)
	return was_used


func _hold(item: Item) -> void:
	if held_item and held_item != item:
		held_item.stow()
		held_item.is_in_hand = false
		held_item.attach_to(back)
	held_item = item
	item.attach_to(hand)
	item.is_in_hand = true
	took_in_hand.emit(item)


func _drop_item(item: Item) -> void:
	if item == null:
		return
	var forward := -hand.global_basis.z
	forward.y = 0.0
	item.drop(body, body.global_position + forward.normalized() * drop_distance)
	item.is_in_hand = false
	_items.erase(item.slot)
	if held_item == item:
		held_item = null
