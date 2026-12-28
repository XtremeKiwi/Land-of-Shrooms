class_name JumpPad
extends Area3D
## A springy mushroom: anything with a JumpComponent that jumps while standing on it is launched high.

## Upward speed of the launch. 19 reaches about 8.4 m; a normal jump reaches about 2.2 m.
@export var launch_velocity := 19.0

var _tween: Tween = null

@onready var visual: Node3D = $Visual


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	var jumping: JumpComponent = Component.find(body, JumpComponent)
	if jumping:
		jumping.jump_pad = self


func _on_body_exited(body: Node3D) -> void:
	var jumping: JumpComponent = Component.find(body, JumpComponent)
	if jumping and jumping.jump_pad == self:
		jumping.jump_pad = null


## The cap is pressed flat and springs back.
func bounce() -> void:
	Sounds.play_at(Sounds.BOING, self)
	if _tween:
		_tween.kill()
	visual.scale = Vector3(1.12, 0.45, 1.12)
	_tween = create_tween()
	_tween.tween_property(visual, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
