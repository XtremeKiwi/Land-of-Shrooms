class_name Rattlecap
extends RangedMob
## The bones of a mushroom that will not lie down. It throws one of them, which comes back.
## The first time it is defeated it falls apart, and a moment later puts itself together again.

const DUST := Color(0.85, 0.8, 0.7)

@export var rebuild_time := 2.0
## The share of its health it has after that.
@export var rebuild_share := 0.5

var _rebuilds_left := 1
var _heap_left := 0.0


func _ready() -> void:
	super()
	health.add_rescuer(_fall_apart)


func _behave(delta: float) -> void:
	if _heap_left <= 0.0:
		super(delta)
		return
	_heap_left -= delta
	movement.move(Vector3.ZERO, false, delta)
	# The bones start to shake before they get up.
	if _heap_left < 0.7:
		model.rotation.z = sin(_heap_left * 50.0) * 0.12
	if _heap_left <= 0.0:
		_get_up()


## Called instead of dying. Returns the health to go on with, or 0.
func _fall_apart() -> int:
	if _rebuilds_left == 0:
		return 0
	_rebuilds_left -= 1
	_heap_left = rebuild_time
	attack.cancel()
	health.set_deferred(&"invulnerable", true)
	Sounds.play_at(Sounds.POT, self, 1.2)
	Shockwave.spawn(self, 1.4, DUST)
	create_tween().tween_property(model, "scale", _normal_scale * Vector3(1.5, 0.18, 1.5),
			0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return maxi(roundi(health.max_health * rebuild_share), 1)


func _get_up() -> void:
	health.invulnerable = false
	model.rotation.z = 0.0
	Sounds.play_at(Sounds.MYSTIC, self, 0.8)
	create_tween().tween_property(model, "scale", _normal_scale, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
