class_name StatusComponent
extends Component
## Keeps track of what is happening to its owner. It is added to a creature by itself,
## the first time something gives it a status.

const TICK := 0.5
## Heavy creatures are stopped for this share of the time, and not again for a while.
const HEAVY_STOP_SHARE := 0.3
const HEAVY_BREAK := 4.0

## For every status: time_left, stacks, damage and attacker.
var _active: Dictionary[Status, Dictionary] = {}
var _time_to_tick := TICK
var _cannot_be_stopped := 0.0
var _puffs: Array[MeshInstance3D] = []
var _angle := 0.0

@onready var body: Node3D = get_parent()


## Gives a creature a status. The damage is that of the hit that caused it.
static func give(target: Node3D, status: Status, attacker: Node3D, damage := 0) -> void:
	var health: HealthComponent = Component.find(target, HealthComponent)
	if health == null or health.is_dead() or status == null or target.is_in_group(Breakable.GROUP):
		return
	var statuses: StatusComponent = Component.find(target, StatusComponent)
	if statuses == null:
		statuses = StatusComponent.new()
		statuses.name = "StatusComponent"
		target.add_child(statuses)
	statuses._start(status, attacker, damage)


static func has_status(target: Node3D, status: Status) -> bool:
	var statuses: StatusComponent = Component.find(target, StatusComponent)
	return statuses != null and statuses._active.has(status)


func _start(status: Status, attacker: Node3D, damage: int) -> void:
	var movement: MovementComponent = Component.find(body, MovementComponent)
	var time := status.duration
	if status.stops:
		if movement == null or _cannot_be_stopped > 0.0:
			return
		if movement.is_heavy():
			time *= HEAVY_STOP_SHARE
			_cannot_be_stopped = time + HEAVY_BREAK
	if _active.has(status):
		var known := _active[status]
		known.time_left = time
		known.stacks = mini(known.stacks + 1, status.max_stacks)
		known.damage = maxi(known.damage, damage)
		return
	_active[status] = { "time_left": time, "stacks": 1, "damage": damage, "attacker": attacker }
	_change(status, 1.0)
	_show_puffs()


func _physics_process(delta: float) -> void:
	_cannot_be_stopped -= delta
	for status: Status in _active.keys():
		_active[status].time_left -= delta
		if _active[status].time_left <= 0.0:
			_active.erase(status)
			_change(status, -1.0)
			_show_puffs()
	_time_to_tick -= delta
	if _time_to_tick <= 0.0:
		_time_to_tick = TICK
		_hurt()


func _hurt() -> void:
	for status: Status in _active.keys():
		if status.damage_share <= 0.0 or not _active.has(status):
			continue
		var state := _active[status]
		var attacker: Node3D = state.attacker if is_instance_valid(state.attacker) else null
		var amount := maxi(roundi(state.damage * status.damage_share * state.stacks * TICK), 1)
		AttackComponent.hurt(attacker, body, amount, 0.0, body.global_position)


## Direction 1 starts it, -1 undoes it.
func _change(status: Status, direction: float) -> void:
	if status.stats:
		var stats: StatsComponent = Component.find(body, StatsComponent)
		if stats == null:
			stats = StatsComponent.new()
			body.add_child(stats)
		for stat in status.stats:
			stats.add(stat, status.stats[stat] * direction)
	if status.stops and body is Mob:
		body.set_frozen(direction > 0.0)
	if status.size != 1.0 and body is Mob:
		body.resize(status.size if direction > 0.0 else 1.0 / status.size)


## A few colored balls that circle around whoever has a status.
func _show_puffs() -> void:
	for puff in _puffs:
		puff.queue_free()
	_puffs.clear()
	for status: Status in _active:
		for i in 3:
			var puff := MeshInstance3D.new()
			puff.mesh = ShapeBuilder.ball(8, 4)
			puff.material_override = Materials.glowing(status.color, 1.0)
			puff.scale = Vector3.ONE * 0.075
			add_child(puff)
			_puffs.append(puff)


func _process(delta: float) -> void:
	_angle += delta * 4.0
	var center := body.get_global_transform_interpolated().origin
	for i in _puffs.size():
		var angle := _angle + TAU * i / _puffs.size()
		_puffs[i].global_position = center + Vector3(sin(angle) * 0.6, 1.0 + sin(_angle * 2.0 + i) * 0.25, cos(angle) * 0.6)
