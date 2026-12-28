class_name ShieldAction
extends PassiveAction
## A shell of crystal that stops the next hit completely.

@export var maximum := 1
## One more at the same time after this many levels.
@export var levels_for_more := 3

var _charges := 0
var _item: PassiveItem = null
var _bubble: MeshInstance3D = null


func prepare(item: PassiveItem) -> void:
	_item = item
	item.get_user_health().add_blocker(_block)
	_bubble = MeshInstance3D.new()
	_bubble.mesh = ShapeBuilder.ball(10, 6)
	var material := Materials.glowing(Color(color, 0.16), 0.5)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bubble.material_override = material
	_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bubble.scale = Vector3(0.85, 1.05, 0.85)
	_bubble.position.y = 0.85
	_bubble.hide()
	item.user.add_child(_bubble)


func act(item: PassiveItem, _target: Node3D, _spot: Vector3) -> void:
	if _charges < _get_maximum(item):
		_charges += 1
		_bubble.show()
		Shockwave.spawn(item.user, 1.3, color)


func _block() -> bool:
	if _charges <= 0:
		return false
	_charges -= 1
	_bubble.visible = _charges > 0
	Shockwave.spawn(_item.user, 2.0, color, 0.8)
	Sounds.play_at(Sounds.POT, _item.user, 1.4)
	return true


func _get_maximum(item: PassiveItem) -> int:
	return maximum + item.level / levels_for_more


func describe(item: PassiveItem) -> String:
	return "a shell that stops one hit (up to %d)" % _get_maximum(item)
