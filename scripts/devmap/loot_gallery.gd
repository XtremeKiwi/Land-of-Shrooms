class_name LootGallery
extends Node3D
## Shows everything that a loot pool can contain, one of each, in rows. New things in the pool
## appear here by themselves. A post in front changes how rare everything is.

## Names are only readable from this close. From further away they would cover each other.
const LABEL_DISTANCE := 15.0
const POST := preload("res://scenes/devmap/dev_post.tscn")

@export var title := "Loot"
@export var pool: LootPool
@export var per_row := 5
@export var spacing := Vector2(3.2, 4.0)

var _rarity := LootPool.Rarity.COMMON
var _rng := RandomNumberGenerator.new()
var _dispensers: Array[Dispenser] = []

@onready var sign_label: Label3D = $Sign


func _ready() -> void:
	var choices := pool.get_choices()
	for i in choices.size():
		var dispenser := Dispenser.new()
		add_child(dispenser)
		var row_length := mini(per_row, choices.size())
		dispenser.position = Vector3((i % per_row - (row_length - 1) / 2.0) * spacing.x, 0.0, -(i / per_row) * spacing.y)
		dispenser.dispense(_make.bind(choices[i]))
		_dispensers.append(dispenser)
	sign_label.text = title
	sign_label.position.z = -ceilf(float(choices.size()) / per_row) * spacing.y

	var post: DevPost = POST.instantiate()
	add_child(post)
	post.position = Vector3(0.0, 0.0, 3.0)
	post.pressed.connect(func(_user: Node3D) -> void: _set_rarity((_rarity + 1) % LootPool.Rarity.size(), post))
	_describe(post)


func _make(choice: Resource) -> Node3D:
	var thing := pool.make(choice, _rarity, _rng)
	for label: Label3D in thing.find_children("*", "Label3D", true, false):
		label.visibility_range_end = LABEL_DISTANCE
	return thing


func _set_rarity(rarity: LootPool.Rarity, post: DevPost) -> void:
	_rarity = rarity
	_describe(post)
	for dispenser in _dispensers:
		dispenser.refill()


func _describe(post: DevPost) -> void:
	var rarity_name: String = LootPool.RARITIES[_rarity].name
	post.interact_text = "Rarity: %s" % (rarity_name if rarity_name else "Common")
