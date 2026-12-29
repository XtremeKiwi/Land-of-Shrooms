class_name GhostCap
extends Flyer
## The ghost of a mushroom. While it is faint, nearly everything goes right through it.
## To send its cold lights after someone it has to show itself: that is the time to shoot.

enum State { FAINT, APPEARING, SOLID }

const LIGHT := preload("res://scenes/projectiles/deep/ghost_light.tscn")
const GLOW := Color(0.6, 0.85, 1.0)
## While it is faint it takes this much less: 4 means a fifth of the damage.
const FAINT_ARMOR := 4.0

@export var distance := 7.0
@export var pause := Vector2(1.6, 2.6)
@export var appear_time := 0.5
@export var solid_time := 2.4
@export var lights := 3

var _state := State.SOLID
var _time_left := randf_range(0.5, 1.5)
var _side := 1.0 if randf() < 0.5 else -1.0

@onready var stats: StatsComponent = $StatsComponent
@onready var _parts: Array[Node] = $Model.find_children("*", "MeshInstance3D", true, false)


func _fly(target: Node3D, delta: float) -> void:
	_time_left -= delta
	movement.turn_towards(chasing.direction_to(target), delta)
	match _state:
		State.FAINT:
			var away := -chasing.direction_to(target).rotated(Vector3.UP, 0.9 * _side)
			flight.fly_to(target.global_position + away * distance + Vector3.UP * 0.8, movement.sprint_speed, delta)
			if _time_left <= 0.0:
				_go(State.APPEARING, appear_time)
				_fade(0.0)
				stats.add(StatsComponent.Stat.ARMOR, -FAINT_ARMOR)
				Sounds.play_at(Sounds.MYSTIC, self, 1.3)
		State.APPEARING:
			flight.fly_to(global_position, 1.0, delta)
			if _time_left <= 0.0:
				_scream(target)
				_go(State.SOLID, solid_time)
		State.SOLID:
			flight.fly_to(global_position, 1.0, delta)
			if _time_left <= 0.0:
				_side = -_side
				_go(State.FAINT, randf_range(pause.x, pause.y))
				_fade(0.78)
				stats.add(StatsComponent.Stat.ARMOR, FAINT_ARMOR)


func _scream(target: Node3D) -> void:
	Shockwave.spawn(self, 1.8, GLOW)
	Sounds.play_at(Sounds.CURSE, self, 1.4)
	var to_target := chasing.direction_to(target)
	for i in lights:
		var direction := to_target.rotated(Vector3.UP, (i - (lights - 1) / 2.0) * 0.9) + Vector3.UP * 0.25
		Projectile.shoot(LIGHT, self, global_position + Vector3.UP * 0.9, direction, attack.damage, 7.5, 28.0)


## 0 is solid, 1 cannot be seen at all.
func _fade(amount: float) -> void:
	var tween := create_tween().set_parallel()
	for part: MeshInstance3D in _parts:
		tween.tween_property(part, "transparency", amount, 0.35)


func _go(state: State, time: float) -> void:
	_state = state
	_time_left = time


func _play_attack() -> void:
	pass
