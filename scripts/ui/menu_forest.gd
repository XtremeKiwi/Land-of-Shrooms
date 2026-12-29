class_name MenuForest
extends Node3D
## The clearing behind the main menu. A real room of the game, with everyone who can be played,
## some animals, and a camera that follows the mouse a little. It is a new forest every time.

const ANIMAL := preload("res://scenes/npcs/neutral_mob.tscn")
const PLACES: Array[Vector3] = [Vector3(1.2, 0.0, 3.7), Vector3(3.55, 0.0, 3.1), Vector3(5.3, 0.0, 3.7),
	Vector3(3.15, 0.0, 1.4), Vector3(6.3, 0.0, 1.2)]
const CAMERA_SPOT := Vector3(-0.2, 1.75, 8.6)
const CAMERA_GOAL := Vector3(1.4, 1.35, 0.0)
## Seconds between two dances, and how long one takes.
const DANCE_PAUSE := Vector2(2.5, 6.0)
const DANCE_TIME := 5.0

var _actors: Array[ModelActor] = []
var _time := 0.0
var _look := Vector2.ZERO

@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var data := RoomData.new()
	data.theme = LevelRoster.get_theme(0)
	# This kind has no trees in the middle that could stand in front of the camera.
	data.type = RoomData.Type.SECRET
	data.shape = RoomShape.create(RoomData.Type.REST, RoomData.DIRECTIONS, rng)
	var builder := RoomBuilder.new(self, data, rng)
	builder.build()
	for child in get_children():
		if child is Pot or child is Pickup:
			child.queue_free()
	for i in CharacterRoster.SCENES.size():
		var actor := ModelActor.create(CharacterRoster.get_scene(i).instantiate())
		add_child(actor)
		actor.position = builder.to_ground(PLACES[i])
		# Towards the camera.
		var offset := CAMERA_SPOT - actor.position
		actor.rotation.y = atan2(-offset.x, -offset.z)
		_actors.append(actor)
		_dance_now_and_then(actor)
	for i in 3:
		var animal: Node3D = ANIMAL.instantiate()
		animal.position = builder.to_ground(Vector3(rng.randf_range(-4.0, 6.0), 0.0, rng.randf_range(-6.0, -1.0))) + Vector3.UP * 0.1
		add_child(animal)
	camera.position = builder.to_ground(CAMERA_SPOT) + Vector3.UP * CAMERA_SPOT.y


func _process(delta: float) -> void:
	_time += delta
	var area := get_viewport().get_visible_rect().size
	var mouse := (get_viewport().get_mouse_position() / area - Vector2.ONE * 0.5).clampf(-0.5, 0.5)
	_look = _look.lerp(mouse, 1.0 - exp(-3.0 * delta))
	var drift := Vector3(sin(_time * 0.23) * 0.35 + _look.x * 0.9, sin(_time * 0.31) * 0.1 - _look.y * 0.3, 0.0)
	camera.look_at(CAMERA_GOAL + drift + Vector3.UP * (camera.position.y - CAMERA_SPOT.y))


func _dance_now_and_then(actor: ModelActor) -> void:
	if actor.dance == null:
		return
	while true:
		# These stop by themselves when the menu is left.
		var tween := create_tween()
		tween.tween_interval(randf_range(DANCE_PAUSE.x, DANCE_PAUSE.y))
		await tween.finished
		actor.dance.start()
		tween = create_tween()
		tween.tween_interval(DANCE_TIME)
		await tween.finished
		actor.dance.stop()
