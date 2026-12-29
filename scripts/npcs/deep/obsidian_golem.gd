class_name ObsidianGolem
extends AggressiveMob
## A giant of black glass. It pounds the ground, and rows of splinters race towards its target.
## At half of its health the glass breaks off: below it is softer, but also a lot faster.

const GLASS := Color(0.6, 0.45, 1.0)
const GLASS_ARMOR := 1.0

@export var slam_distance := 3.4
@export var rows := 3
@export var row_length := 7
@export var row_spread := 26.0
@export var row_pause := Vector2(2.2, 3.4)

var _next_rows := randf_range(1.2, 2.6)
var _is_broken := false

@onready var stats: StatsComponent = $StatsComponent
@onready var _plates: Node3D = $Model/Rig/Body/Plates


func _ready() -> void:
	super()
	stats.add(StatsComponent.Stat.ARMOR, GLASS_ARMOR)
	attack.attack_landed.connect(func() -> void: Shockwave.spawn(self, attack.attack_range, GLASS))


func _fight(target: Node3D, delta: float) -> void:
	_next_rows -= delta
	var distance := chasing.distance_to(target)
	if distance < slam_distance:
		if attack.attack(self, chasing.direction_to(target)):
			Shockwave.announce(self, attack.attack_range, attack.windup)
	elif _next_rows <= 0.0 and distance < row_length * 2.2 and is_on_floor():
		_next_rows = randf_range(row_pause.x, row_pause.y) * (0.65 if _is_broken else 1.0)
		_send_rows(chasing.direction_to(target))
		_play_attack()
	follow(chasing.get_direction() if distance > chasing.stop_distance else Vector3.ZERO, delta)


func _send_rows(direction: Vector3) -> void:
	Sounds.play_at(Sounds.LAND, self, 0.5, 3.0)
	for row in rows:
		var way := direction.rotated(Vector3.UP, deg_to_rad((row - (rows - 1) / 2.0) * row_spread))
		for i in row_length:
			RootSpike.erupt(self, global_position + way * (2.2 + i * 1.9), 1.05, ceili(attack.damage * 0.75),
					0.45 + 0.11 * i, attack.target_group, RootSpike.Look.CRYSTAL)


func _on_hurt(current: int, maximum: int) -> void:
	super(current, maximum)
	if _is_broken or current <= 0 or current > maximum / 2:
		return
	_is_broken = true
	stats.add(StatsComponent.Stat.ARMOR, -GLASS_ARMOR)
	stats.add(StatsComponent.Stat.MOVE_SPEED, 0.7)
	Shockwave.spawn(self, 3.0, GLASS)
	Sounds.play_at(Sounds.POT, self, 0.7, 3.0)
	# The pieces fly off.
	for plate: Node3D in _plates.get_children():
		var tween := plate.create_tween().set_parallel()
		tween.tween_property(plate, "position", plate.position * 2.6 + Vector3.DOWN * 1.2,
				0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(plate, "scale", Vector3.ONE * 0.02, 0.45)
		tween.chain().tween_callback(plate.queue_free)
