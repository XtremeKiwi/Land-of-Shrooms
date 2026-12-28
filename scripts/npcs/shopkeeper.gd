class_name Shopkeeper
extends StaticBody3D
## Stands in the shop, looks at the player and comments on what they buy.

@export var greeting := "Welcome! Take a look."
@export var thanks: Array[String] = ["Good choice!", "A pleasure.", "That will serve you well."]
@export var refusal := "Come back with more gold!"
@export var turn_speed := 5.0

@onready var model: Node3D = $Model
@onready var speech: Label3D = $Speech


func _ready() -> void:
	speech.text = greeting


func _process(delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group(&"player")
	if player:
		var offset := player.global_position - global_position
		# In the world, because the stand itself can be turned as well.
		model.global_rotation.y = lerp_angle(model.global_rotation.y, atan2(-offset.x, -offset.z), turn_speed * delta)


func on_sold() -> void:
	speech.text = thanks.pick_random()


func on_refused() -> void:
	speech.text = refusal
