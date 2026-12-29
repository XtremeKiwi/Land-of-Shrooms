class_name AttackComponent
extends Component
## Base of all attacks. By itself it is a melee attack that hurts everything with a HealthComponent in front of the attacker.
## Put it on a creature, or on a weapon that any creature can use.

## Everything in this group is on the player's side. They cannot hurt each other.
const ALLIES := &"allies"
## A swing is heard this long before it lands.
const SWING_TIME := 0.09
## An attack with this cooldown sounds normal. Slower ones sound lower, and faster ones higher.
const NORMAL_COOLDOWN := 0.5
## Everybody but the player is a bit quieter, in dB. So is what fires very fast.
const OTHERS_VOLUME := -5.0
## The weapon of the player is heard all the time, so it stays in the background.
const PLAYER_VOLUME := -4.0
const RAPID_VOLUME := -4.0

signal attack_started
## Emitted when the hit lands, whether or not it hurt anything.
signal attack_landed
## Emitted for everything the attack hurts itself.
signal target_hit(target: Node3D)

@export var damage := 10
@export var attack_range := 1.5
## Width of the attack, in degrees.
@export_range(0.0, 360.0) var arc := 110.0
## Delay before the hit lands. Gives the target a chance to dodge.
@export var windup := 0.3
## Time between attacks, counted from the start of an attack.
@export var cooldown := 1.0
@export var knockback := 5.0
## Special attacks also recharge faster with the Special recharge stat.
@export var is_special := false
## Only hurt objects in this group. Leave empty to hurt anything.
@export var target_group := &""
## Leave empty for the sound that belongs to this kind of attack.
@export var sound: SoundEffect

var is_winding_up := false
## These change the power at the start of every attack.
var rules: Array[PowerRule] = []
## Multiplies the damage. For weapons that get stronger and weaker while they are used.
var power := 1.0

var _attacker: Node3D = null
var _already_hit: Array[Node3D] = []
## The exact direction, which may point up or down.
var _aim := Vector3.FORWARD
## The same direction without the height. Melee attacks use this one.
var _direction := Vector3.FORWARD
var _windup_left := 0.0
var _cooldown_left := 0.0
## Whether this attack still has to be heard.
var _is_silent := true


## Starts an attack. Returns false if the previous one is still cooling down.
func attack(attacker: Node3D, direction: Vector3) -> bool:
	if _cooldown_left > 0.0:
		return false
	_attacker = attacker
	_aim = direction.normalized()
	_direction = Vector3(direction.x, 0.0, direction.z).normalized()
	_windup_left = windup
	_cooldown_left = get_cooldown_of(attacker)
	is_winding_up = true
	_is_silent = false
	if rules:
		power = 1.0
		for rule in rules:
			power *= rule.get_power(attacker)
	_already_hit.clear()
	attack_started.emit()
	return true


## Lands the last attack once more, without a cooldown.
func land_again() -> void:
	if is_winding_up or get_attacker() == null or not _attacker.is_inside_tree():
		return
	_already_hit.clear()
	_play_sound()
	_hit_targets()
	attack_landed.emit()


## Stops an attack that has not landed yet.
func cancel() -> void:
	is_winding_up = false


## Whoever attacked last, or null if that one is gone.
func get_attacker() -> Node3D:
	return _attacker if is_instance_valid(_attacker) else null


## Whether the last attack already hurt this.
func has_hit(target: Node3D) -> bool:
	return target in _already_hit


func get_aim() -> Vector3:
	return _aim


func get_flat_aim() -> Vector3:
	return _direction


## The damage including the attacker's bonus.
func get_damage() -> int:
	return roundi(get_damage_of(_attacker) * power)


func get_damage_of(attacker: Node3D) -> int:
	return roundi(damage * (1.0 + StatsComponent.get_bonus(attacker, StatsComponent.Stat.DAMAGE)))


## Seconds between two attacks, including the attacker's bonus.
func get_cooldown_of(attacker: Node3D) -> float:
	var stat := StatsComponent.Stat.SPECIAL_RECHARGE if is_special else StatsComponent.Stat.ATTACK_SPEED
	return cooldown / (1.0 + StatsComponent.get_bonus(attacker, stat))


## The numbers of this attack in words, as they are for the given attacker.
func describe(attacker: Node3D) -> String:
	var parts := PackedStringArray(["%s damage" % _describe_damage(attacker)])
	if is_special:
		parts.append("every %.1f s" % get_cooldown_of(attacker))
	else:
		parts.append("%.1f per second" % (1.0 / get_cooldown_of(attacker)))
	parts.append("reach %.1f m" % attack_range)
	return ", ".join(parts)


## Override this if one attack can hit more than once.
func _describe_damage(attacker: Node3D) -> String:
	return str(get_damage_of(attacker))


## Whether an attack that only hurts one group hurts this. What hurts enemies also breaks things.
static func is_target(target: Node3D, group: StringName) -> bool:
	if not group or target.is_in_group(group):
		return true
	return group == AggressiveMob.GROUP and target.is_in_group(Breakable.GROUP)


static func are_friends(one: Node3D, other: Node3D) -> bool:
	return one.is_in_group(ALLIES) and other.is_in_group(ALLIES)


## Makes the next attack possible sooner.
func recharge(seconds: float) -> void:
	_cooldown_left -= seconds


## Seconds until the next attack is possible. 0 means ready.
func get_cooldown_left() -> float:
	return maxf(_cooldown_left, 0.0)


func _physics_process(delta: float) -> void:
	_cooldown_left -= delta
	if not is_winding_up:
		return
	_windup_left -= delta
	if not _is_silent and _windup_left <= _get_sound_lead() and is_instance_valid(_attacker):
		_play_sound()
	if _windup_left <= 0.0:
		is_winding_up = false
		if is_instance_valid(_attacker):
			_hit_targets()
			attack_landed.emit()


## Override this for another kind of attack. Without a sound it is silent.
func _get_default_sound() -> SoundEffect:
	return Sounds.SWING


## How long before the attack lands its sound starts.
func _get_sound_lead() -> float:
	return SWING_TIME


func _play_sound() -> void:
	_is_silent = true
	var chosen := sound if sound else _get_default_sound()
	if chosen == null:
		return
	var pitch := 0.8 if is_special else clampf(pow(NORMAL_COOLDOWN / maxf(cooldown, 0.05), 0.4), 0.7, 1.3)
	var volume := PLAYER_VOLUME if _attacker.is_in_group(&"player") else OTHERS_VOLUME
	if cooldown < 0.2:
		volume += RAPID_VOLUME
	Sounds.play_at(chosen, _attacker, pitch, volume)


## Hurts everything in reach, but each target only once per attack.
func _hit_targets() -> void:
	for target in _find_targets():
		if target not in _already_hit:
			_already_hit.append(target)
			if hurt(_attacker, target, get_damage(), knockback, _attacker.global_position):
				target_hit.emit(target)


func _find_targets() -> Array[Node3D]:
	return find_in_arc(_attacker, _attacker, _attacker.global_position, _direction, attack_range, arc, target_group)


## Returns everything that a swing at this spot would hit. Friends of the attacker are left out.
static func find_in_arc(attacker: Node3D, source: Node3D, spot: Vector3, direction: Vector3, radius: float,
		width: float, group := &"") -> Array[Node3D]:
	var targets: Array[Node3D] = []
	for target in WorldQuery.find_bodies(source, spot + Vector3.UP * 0.5, radius):
		if target == attacker or are_friends(attacker, target):
			continue
		if not is_target(target, group):
			continue
		var offset := target.global_position - spot
		offset.y = 0.0
		if width >= 360.0 or offset.length() < 0.1 or offset.angle_to(direction) <= deg_to_rad(width / 2.0):
			targets.append(target)
	return targets


## Damages a target and knocks it away from a point. Used by every kind of attack.
## The attacker may be null, for example if it died before its arrow landed.
static func hurt(attacker: Node3D, target: Node3D, amount: int, knock: float, from: Vector3) -> bool:
	var health: HealthComponent = Component.find(target, HealthComponent)
	if health == null or not health.take_damage(amount):
		return false
	# There is nothing to gain from fighting pots.
	if target.is_in_group(Breakable.GROUP):
		return true
	# The player and everything that dies have a sound of their own.
	if not health.is_dead() and not target.is_in_group(&"player"):
		Sounds.play_at(Sounds.HIT, target, Sounds.get_voice(target), 0.0 if attacker and attacker.is_in_group(&"player") else OTHERS_VOLUME)
	var movement: MovementComponent = Component.find(target, MovementComponent)
	if movement:
		var push := target.global_position - from
		push.y = 0.0
		movement.push(push.normalized() * knock + Vector3.UP * knock * 0.4)
	if attacker:
		_steal_life(attacker, amount)
	CombatEventsComponent.report(attacker, target, amount)
	return true


static func _steal_life(attacker: Node3D, amount: int) -> void:
	var share := StatsComponent.get_bonus(attacker, StatsComponent.Stat.LIFE_STEAL)
	var health: HealthComponent = Component.find(attacker, HealthComponent)
	if share > 0.0 and health:
		health.heal(maxi(roundi(amount * share), 1))


## Hurts everything around a point, with a ring to show it. For explosions and bursts.
## Friends of the attacker are spared. Without a group it hurts anything else.
## Returns everything that was in reach.
static func hurt_area(attacker: Node3D, source: Node3D, center: Vector3, radius: float, amount: int, knock: float,
		group := &"") -> Array[Node3D]:
	var targets := WorldQuery.find_bodies(source, center, radius)
	for target in targets:
		if target == attacker or (attacker and are_friends(attacker, target)):
			continue
		if is_target(target, group):
			hurt(attacker, target, amount, knock, center)
	return targets
