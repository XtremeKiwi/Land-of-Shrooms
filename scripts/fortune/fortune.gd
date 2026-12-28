class_name Fortune
extends Resource
## One card of the fortune teller: something good or something bad that lasts for the whole run.

@export var title := ""
@export var is_good := true
## How often it comes up, compared to the others.
@export var weight := 1.0

@export_group("What it does")
## Only used if the amount is not zero.
@export var stat := StatsComponent.Stat.DAMAGE
@export var stat_amount := 0.0
## Coins to get, or to lose when below zero.
@export var gold := 0
## Share of the current gold that is lost.
@export_range(0.0, 1.0) var gold_lost := 0.0
## Share of the maximum health to heal, or to lose when below zero. It never kills.
@export_range(-1.0, 1.0) var health_share := 0.0
## Levels that every companion gains.
@export var companion_levels := 0


## Does it, and returns what happened in words.
func apply(user: Node3D) -> String:
	var parts := PackedStringArray()
	if stat_amount:
		(Component.find(user, StatsComponent) as StatsComponent).add(stat, stat_amount)
		parts.append(StatsComponent.describe(stat, stat_amount))
	var wallet: WalletComponent = Component.find(user, WalletComponent)
	if gold > 0:
		wallet.add(gold)
		parts.append("+%d gold" % gold)
	elif gold_lost > 0.0:
		var lost := roundi(wallet.gold * gold_lost)
		wallet.spend(lost)
		parts.append("-%d gold" % lost)
	var health: HealthComponent = Component.find(user, HealthComponent)
	if health_share > 0.0:
		health.heal(roundi(health.max_health * health_share))
		parts.append("Health restored")
	elif health_share < 0.0:
		health.lose(roundi(health.max_health * -health_share))
		parts.append("%d %% health" % roundi(health_share * 100.0))
	if companion_levels:
		var companions: CompanionHolderComponent = Component.find(user, CompanionHolderComponent)
		for companion: Companion in companions.get_all():
			companion.gain_levels(companion_levels)
		parts.append("Every companion +%d level" % companion_levels if companions.get_all() else "But you have no companions")
	return ", ".join(parts)
