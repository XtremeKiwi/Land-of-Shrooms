class_name GodModeComponent
extends Component
## For trying things out: K defeats everyone in the room, and makes the player nearly unbeatable
## from then on. Pressing it again when nobody is left turns that off.

signal changed(is_on: bool)

## Bonuses while it is on. 4 means +400 %.
@export var bonuses: Dictionary[StatsComponent.Stat, float] = {
	StatsComponent.Stat.DAMAGE: 4.0, StatsComponent.Stat.MOVE_SPEED: 0.3,
}
## Goes on this long, because some enemies fall apart into smaller ones.
@export var smite_time := 0.8

const GOLD := Color(1.0, 0.84, 0.4)

var is_on := false

var _smite_left := 0.0
var _light: OmniLight3D = null

@onready var body: Node3D = get_parent()
@onready var health: HealthComponent = Component.find(body, HealthComponent)
@onready var stats: StatsComponent = Component.find(body, StatsComponent)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("god_mode") or health.is_dead() or not health.enabled:
		return
	var has_enemies := not _find_enemies().is_empty()
	if has_enemies:
		_smite_left = smite_time
		Sounds.play(Sounds.EXPLOSION, 0.8, -4.0)
		FollowCamera.shake_near(body, body.global_position, 0.5, 10.0)
	# With enemies around it only ever turns on.
	if not is_on or not has_enemies:
		_set_on(not is_on)


func _physics_process(delta: float) -> void:
	if _smite_left <= 0.0:
		return
	_smite_left -= delta
	for enemy in _find_enemies():
		(Component.find(enemy, HealthComponent) as HealthComponent).kill()


func _find_enemies() -> Array[Node]:
	return get_tree().get_nodes_in_group(AggressiveMob.GROUP).filter(func(enemy: Node) -> bool:
		var enemy_health: HealthComponent = Component.find(enemy, HealthComponent)
		return enemy_health != null and not enemy_health.is_dead())


func _set_on(on: bool) -> void:
	is_on = on
	for stat in bonuses:
		stats.add(stat, bonuses[stat] if on else -bonuses[stat])
	if on:
		health.add_blocker(_block)
		_light = OmniLight3D.new()
		_light.light_color = GOLD
		_light.light_energy = 2.2
		_light.omni_range = 5.0
		_light.position.y = 1.4
		body.add_child(_light)
		Sounds.play(Sounds.JACKPOT)
		Toast.announce(self, "God mode on", "Nothing can hurt you, and you hit five times as hard")
	else:
		health.remove_blocker(_block)
		_light.queue_free()
		Sounds.play(Sounds.TICK)
		Toast.announce(self, "God mode off", "Be careful again")
	Journal.note("God mode %s" % ("on" if on else "off"))
	changed.emit(on)


func _block() -> bool:
	return true
