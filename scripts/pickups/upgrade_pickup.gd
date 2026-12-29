class_name UpgradePickup
extends Pickup
## Something with levels that joins whoever touches it, such as a companion or a passive item.
## Which CollectionComponent it goes to is decided by get_collection().

@export var content: PackedScene
@export var levels := 1
@export var display_size := 1.0
## The part of the content that is shown here.
@export var looks_path := "Model"

@onready var display: Node3D = $Display


func _ready() -> void:
	# Only borrow the looks. The real thing is created when someone takes it.
	var sample := content.instantiate()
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
	# Deferred, because nothing may be added in the middle of a physics step.
	collection.add.call_deferred(content, levels)
	return true


## Override this.
func get_collection(_body: Node3D) -> CollectionComponent:
	return null
