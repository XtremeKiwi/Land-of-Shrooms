class_name Toast
extends PanelContainer
## Shows a short message on a banner of bark, such as the powerup you just got.

const GROUP := &"toasts"

@export var show_time := 2.4

var _tween: Tween = null

@onready var title_label: Label = %Title
@onready var text_label: Label = %Text


## Shows a message from anywhere in the game.
static func announce(source: Node, title: String, description: String) -> void:
	source.get_tree().call_group(GROUP, &"show_message", title, description)


func _ready() -> void:
	add_to_group(GROUP)
	modulate.a = 0.0


## The last message, also after it is gone.
func get_text() -> String:
	return "%s\n%s" % [title_label.text, text_label.text]


func show_message(title: String, description: String) -> void:
	title_label.text = title
	text_label.text = description
	reset_size()
	pivot_offset = size / 2.0
	if _tween:
		_tween.kill()
	# Unrolls, waits and fades away.
	modulate.a = 1.0
	scale = Vector2(0.3, 0.8)
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_interval(show_time)
	_tween.tween_property(self, "modulate:a", 0.0, 0.5)
