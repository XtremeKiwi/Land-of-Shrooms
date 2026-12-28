class_name TargetDummy
extends StaticBody3D
## Can be hit forever. Shows the last hit, and the damage per second while it is being hit.

## After this many seconds without a hit it starts counting from zero.
const PAUSE := 2.0

var _last_health := 0
var _total := 0
var _time := 0.0
var _time_since_hit := INF

@onready var health: HealthComponent = $HealthComponent
@onready var label: Label3D = $Label3D
@onready var visual: Node3D = $Visual


func _ready() -> void:
	# Companions, passive items and aiming help treat it as an enemy.
	add_to_group(AggressiveMob.GROUP)
	_last_health = health.max_health
	health.health_changed.connect(_on_health_changed)
	label.text = "Hit me!"


func _physics_process(delta: float) -> void:
	_time += delta
	_time_since_hit += delta
	if _time_since_hit > PAUSE and _total > 0:
		label.text += "\ntotal %d" % _total
		_total = 0
		health.heal(health.max_health)


func _on_health_changed(current: int, _maximum: int) -> void:
	var damage := _last_health - current
	_last_health = current
	if damage <= 0:
		return
	if _total == 0:
		_time = 0.0
	_total += damage
	_time_since_hit = 0.0
	# The first hits say nothing about a second yet.
	label.text = "%d" % damage
	if _time > 1.0:
		label.text += "\n%d per second" % roundi(_total / _time)
	var tween := create_tween()
	tween.tween_property(visual, "rotation:x", -0.22, 0.05)
	tween.tween_property(visual, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
