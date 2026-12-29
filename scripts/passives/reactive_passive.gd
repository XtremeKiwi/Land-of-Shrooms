class_name ReactivePassive
extends PassiveItem
## A passive item that waits for something to happen, and then does something.
## What it does are PassiveActions: add one or more as children. So most new
## passive items need no script at all, only a scene.

enum Trigger {
	HIT, ## The user hurts someone.
	KILL,
	HURT, ## Someone hurts the user.
	JUMP,
	LAND, ## After a jump or a fall.
	DODGE,
	ATTACK, ## With any weapon, whether it hits or not.
	GOLD, ## Every single piece.
	CLEARED, ## The last enemy of a room is gone.
	FIGHTING, ## All the time during a fight.
	ABILITY, ## The user uses what only their character can do.
	RUNNING, ## Every meter on the ground during a fight.
}

@export var trigger := Trigger.HIT
## It has to happen this many times. For FIGHTING these are seconds, and for RUNNING meters.
@export var every := 1.0
## Every level needs this many less.
@export var less_per_level := 0.0
@export_range(0.0, 1.0) var chance := 1.0
## It never happens again within this many seconds.
@export var pause := 0.0

const TEXTS: Dictionary[Trigger, Array] = {
	Trigger.HIT: ["Every hit", "Every %s hits"],
	Trigger.KILL: ["Every defeated enemy", "Every %s defeated enemies"],
	Trigger.HURT: ["Getting hurt", "Getting hurt %s times"],
	Trigger.JUMP: ["Jumping", "Every %s jumps"],
	Trigger.LAND: ["Landing", "Every %s landings"],
	Trigger.DODGE: ["Dodging", "Every %s dodges"],
	Trigger.ATTACK: ["Every attack", "Every %s attacks"],
	Trigger.GOLD: ["Every piece of gold", "Every %s gold you find"],
	Trigger.CLEARED: ["Clearing a room", "Clearing %s rooms"],
	Trigger.FIGHTING: ["Every second in fights", "Every %s s in fights"],
	Trigger.ABILITY: ["Using your ability", "Using your ability %s times"],
	Trigger.RUNNING: ["Every meter you run", "Every %s m you run in fights"],
}
## A fall shorter than this is no landing.
const MINIMUM_FALL := 1.0
## This often it looks whether there is a fight.
const CHECK_TIME := 0.25

var _count := 0.0
var _pause_left := 0.0
var _check_left := 0.0
var _is_fighting := false
## What an action does must not set off the same item again.
var _is_acting := false
var _last_gold := 0
var _peak := 0.0
var _was_in_air := false

@onready var _actions: Array[PassiveAction] = []


func get_needed() -> float:
	return maxf(every - less_per_level * maxi(level - 1, 0), 1.0)


func get_stat_line() -> String:
	var parts := PackedStringArray()
	for action in _get_actions():
		parts.append(action.describe(self))
	return "%s: %s" % [_describe_trigger(), ", ".join(parts)]


func _describe_trigger() -> String:
	var needed := get_needed()
	var text: String = TEXTS[trigger][0]
	if needed > 1.0:
		text = TEXTS[trigger][1] % (str(snappedf(needed, 0.1)).trim_suffix(".0") if trigger == Trigger.FIGHTING else str(ceili(needed)))
	if chance < 1.0:
		text += " (%d %%)" % roundi(chance * 100.0)
	if pause >= 1.0:
		text += " (at most every %d s)" % roundi(pause)
	return text


## The wiki asks before it is in the game.
func _get_actions() -> Array[PassiveAction]:
	if _actions.is_empty():
		for child in get_children():
			if child is PassiveAction:
				_actions.append(child)
	return _actions


func _on_equipped() -> void:
	match trigger:
		Trigger.HIT:
			events.dealt_damage.connect(func(target: Node3D, _amount: int) -> void: _happen(target))
		Trigger.KILL:
			events.killed.connect(_happen)
		Trigger.HURT:
			events.was_hurt.connect(func(attacker: Node3D, _amount: int) -> void: _happen(attacker))
		Trigger.JUMP:
			(Component.find(user, JumpComponent) as JumpComponent).jumped.connect(_happen.bind(null))
		Trigger.DODGE:
			(Component.find(user, DodgeComponent) as DodgeComponent).dodged.connect(_happen.bind(null))
		Trigger.ATTACK:
			(Component.find(user, ItemHolderComponent) as ItemHolderComponent).attacked.connect(func(_attack: AttackComponent) -> void: _happen(null))
		Trigger.GOLD:
			var wallet: WalletComponent = Component.find(user, WalletComponent)
			_last_gold = wallet.gold
			wallet.changed.connect(_on_gold_changed)
		Trigger.ABILITY:
			(Component.find(user, CharacterAbility) as CharacterAbility).used.connect(_happen.bind(null))
	for action in _get_actions():
		action.prepare(self)


func _on_level_changed() -> void:
	for action in _get_actions():
		action.update(self)


func _on_gold_changed(gold: int) -> void:
	var gained := gold - _last_gold
	_last_gold = gold
	# Not for spending it, and not for what the item itself gives.
	if gained > 0 and not _is_acting:
		_happen(null, gained)


func _physics_process(delta: float) -> void:
	_pause_left -= delta
	if not is_active():
		return
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_TIME
		var is_fighting := get_tree().get_first_node_in_group(AggressiveMob.GROUP) != null
		if trigger == Trigger.CLEARED and _is_fighting and not is_fighting:
			_happen(null)
		_is_fighting = is_fighting
	match trigger:
		Trigger.FIGHTING:
			if _is_fighting:
				_happen(null, delta)
		Trigger.RUNNING:
			if _is_fighting and user.is_on_floor():
				_happen(null, Vector2(user.velocity.x, user.velocity.z).length() * delta)
		Trigger.LAND:
			_check_landing()


func _check_landing() -> void:
	var height := user.global_position.y
	if not user.is_on_floor():
		_peak = maxf(_peak, height) if _was_in_air else height
		_was_in_air = true
	elif _was_in_air:
		_was_in_air = false
		if _peak - height >= MINIMUM_FALL:
			_happen(null)


func _happen(target: Node3D, amount := 1.0) -> void:
	if _is_acting or not is_active():
		return
	_count += amount
	if _count < get_needed() or _pause_left > 0.0:
		return
	_count = 0.0
	if chance < 1.0 and randf() > chance:
		return
	_pause_left = pause
	var spot := target.global_position if is_instance_valid(target) else user.global_position
	# After this step, because somebody may still be in the middle of an attack.
	_act.call_deferred(target, spot)


func _act(target: Variant, spot: Vector3) -> void:
	if not is_active() or not user.is_inside_tree():
		return
	_is_acting = true
	for action in _get_actions():
		action.act(self, target if is_instance_valid(target) else null, spot)
	_is_acting = false
