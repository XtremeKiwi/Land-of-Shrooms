class_name UpgradePickup
extends Pickup
## Something with levels that joins whoever touches it, such as a companion or a passive item.
## Which CollectionComponent it goes to is decided by get_collection().

@export var content: PackedScene
@export var levels := 1
@export var display_size := 1.0
## The part of the content that is shown here.
@export var looks_path := "Model"

## Milliseconds between two messages that there is no room for it.
const REFUSAL_INTERVAL := 3000

var _kind := ""
var _next_refusal := 0

@onready var display: Node3D = $Display


func _ready() -> void:
	# Only borrow the looks. The real thing is created when someone takes it.
	var sample := content.instantiate()
	_kind = sample.kind
	var looks: Node3D = sample.get_node(looks_path).duplicate()
	looks.position = Vector3.ZERO
	display.add_child(looks)
	display.scale = Vector3.ONE * display_size
	_show_label("%s\n%s" % [item_name if item_name else sample.kind, sample.description])
	sample.free()


func _collect(body: Node3D) -> bool:
	var collection := get_collection(body)
	if collection == null:
		return false
	if not collection.has_room_for(_kind):
		if Time.get_ticks_msec() >= _next_refusal:
			_next_refusal = Time.get_ticks_msec() + REFUSAL_INTERVAL
			collection.refuse(_kind)
		return false
	# Deferred, because nothing may be added in the middle of a physics step.
	collection.add.call_deferred(content, levels)
	return true


## Override this.
func get_collection(_body: Node3D) -> CollectionComponent:
	return null
