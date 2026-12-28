class_name Door
extends Node3D
## A cave entrance to another room. The sign with its pictures, the mushrooms and the light in the tunnel
## show what is behind it. Blocked by boulders and roots until open() is called.

signal entered
## Emitted when somebody breaks the boulders in front of a hidden passage.
signal found

const BOULDER_WALL := preload("res://scenes/breakables/boulder_wall.tscn")
const OPEN_OFFSET := -4.2
## The camera stays out of the rock until the player is this close to the entrance.
const CAMERA_DISTANCE := 2.6

## Gives every entrance its own shape. Set it before the door is added to a room.
var cave_seed := 0
var is_open := false
## Whether this looks like a pile of cracked boulders. Set it before the door is added to a room.
var is_hidden := false

var _boulders: BoulderWall = null

@onready var blockade: StaticBody3D = $Blockade
@onready var room_sign: RoomSign = $RoomSign
@onready var cave: CaveMouth = $CaveMouth
@onready var _camera_stop: StaticBody3D = $CameraStop


func _ready() -> void:
	cave.build(cave_seed)
	if is_hidden:
		_hide_passage()
	else:
		_build_blockade()
	$Trigger.body_entered.connect(_on_body_entered)


## The camera may only follow into the tunnel. From the room it would end up inside the rock.
func _physics_process(_delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group(&"player")
	if player:
		var is_entering := to_local(player.global_position).z < CAMERA_DISTANCE
		_camera_stop.collision_layer = 0 if is_open and is_entering else RoomBuilder.CAMERA_LAYER


## Shows which room this door leads to.
func show_target(target: RoomData) -> void:
	room_sign.show_room(target)
	# Nobody can leave during a fight, so there is nothing to choose yet.
	room_sign.visible = is_open
	cave.set_color(target.get_color())


## The boulders shake and sink into the ground.
func open() -> void:
	if is_hidden:
		# Not during a fight, because nobody may leave then.
		_boulders.make_breakable()
		return
	if is_open:
		return
	is_open = true
	room_sign.appear()
	var tween := create_tween()
	for i in 6:
		tween.tween_property(blockade, "position:x", 0.06 if i % 2 else -0.06, 0.04)
	tween.tween_property(blockade, "position:y", OPEN_OFFSET, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(blockade.hide)


func _hide_passage() -> void:
	cave.hide()
	room_sign.hide()
	blockade.collision_layer = 0
	_boulders = BOULDER_WALL.instantiate()
	add_child(_boulders)
	_boulders.build(cave_seed)
	_boulders.broken.connect(func() -> void:
		is_hidden = false
		is_open = true
		cave.show()
		room_sign.appear()
		found.emit())


func _build_blockade() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = cave_seed + 1
	for spot: Vector3 in [Vector3(-0.8, 0.6, 0.1), Vector3(0.75, 0.7, 0.0), Vector3(0.0, 1.5, -0.1),
			Vector3(-0.85, 2.1, -0.1), Vector3(0.8, 2.2, 0.1), Vector3(0.0, 2.8, 0.0)]:
		var rock := MeshInstance3D.new()
		rock.mesh = NatureShapes.get_mesh(NatureShapes.Kind.ROCK, rng.randi())
		rock.position = spot
		rock.scale = Vector3(rng.randf_range(0.75, 0.95), rng.randf_range(0.65, 0.85), 0.5)
		rock.rotation = Vector3(0.0, rng.randf_range(-0.3, 0.3), rng.randf() * TAU)
		blockade.add_child(rock)
	# Roots grow across it.
	var roots := ShapeBuilder.new()
	roots.faceted = true
	for i in 6:
		var from := Vector3(-1.5, rng.randf_range(0.2, 3.1), 0.55)
		var to := Vector3(1.5, rng.randf_range(0.2, 3.1), 0.55)
		var middle := (from + to) / 2.0 + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.5, 0.5), 0.2)
		roots.add_stick(from, middle, 0.11, 0.08, NatureShapes.BARK)
		roots.add_stick(middle, to, 0.08, 0.1, NatureShapes.BARK)
	var mesh := MeshInstance3D.new()
	mesh.mesh = roots.build()
	blockade.add_child(mesh)


func _on_body_entered(body: Node3D) -> void:
	if is_open and body is Player:
		entered.emit()
