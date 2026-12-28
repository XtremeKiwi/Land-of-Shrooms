class_name RespawnComponent
extends Component
## Puts a CharacterBody3D back where it started if it falls off the map.

@export var fall_limit := -10.0

@onready var body: CharacterBody3D = get_parent()
@onready var spawn_position := body.global_position


func _physics_process(_delta: float) -> void:
	if body.global_position.y < fall_limit:
		respawn()


func respawn() -> void:
	body.global_position = spawn_position
	body.velocity = Vector3.ZERO
