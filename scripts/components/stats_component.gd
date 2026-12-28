class_name StatsComponent
extends Component
## Collects stat bonuses, such as those from powerups. Other components read them,
## so anything with this component can be made stronger. 0.1 means +10 %.

signal changed
signal powerup_added(powerup_name: String, description: String)

enum Stat { MAX_HEALTH, MOVE_SPEED, DAMAGE, ATTACK_SPEED, JUMP, ARMOR, SPECIAL_RECHARGE, LIFE_STEAL }

const STAT_NAMES := {
	Stat.MAX_HEALTH: "Max health",
	Stat.MOVE_SPEED: "Move speed",
	Stat.DAMAGE: "Damage",
	Stat.ATTACK_SPEED: "Attack speed",
	Stat.JUMP: "Jump power",
	Stat.ARMOR: "Armor",
	Stat.SPECIAL_RECHARGE: "Special recharge",
	Stat.LIFE_STEAL: "Life steal",
}

var _bonuses: Dictionary[Stat, float] = {}


## Returns an object's bonus, or 0 if it has none or cannot have any.
static func get_bonus(object: Node, stat: Stat) -> float:
	var stats: StatsComponent = Component.find(object, StatsComponent) if object else null
	return stats._bonuses.get(stat, 0.0) if stats else 0.0


## Returns "+20 Max health" or "+15 % Damage".
static func describe(stat: Stat, amount: float) -> String:
	if stat == Stat.MAX_HEALTH:
		return "%+d %s" % [roundi(amount), STAT_NAMES[stat]]
	return "%+d %% %s" % [roundi(amount * 100.0), STAT_NAMES[stat]]


func add(stat: Stat, amount: float) -> void:
	_bonuses[stat] = _bonuses.get(stat, 0.0) + amount
	if stat == Stat.MAX_HEALTH:
		var health: HealthComponent = Component.find(get_parent(), HealthComponent)
		if health:
			health.increase_maximum(roundi(amount))
	changed.emit()


## The bonus on a stat in words, also when it is still zero.
func get_text(stat: Stat) -> String:
	return describe(stat, _bonuses.get(stat, 0.0)).get_slice(" " + STAT_NAMES[stat], 0)


## One line for each bonus.
func get_summary() -> PackedStringArray:
	var lines := PackedStringArray()
	for stat in _bonuses:
		lines.append(describe(stat, _bonuses[stat]))
	return lines
