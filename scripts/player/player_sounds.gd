class_name PlayerSounds
extends Node
## Listens to the components of the player and plays the sounds that belong to them.

## Coins taken right after each other sound higher and higher.
const STREAK_TIME := 700
const STREAK_STEP := 0.04
const STREAK_MAXIMUM := 12
## Falling faster than this is heard on landing, in m/s.
const LANDING_SPEED := 7.0
## Healing less than this at once is not heard, such as stolen life.
const HEARD_HEALING := 5

var _last_health := 0
var _last_maximum := 0
var _last_gold := 0
var _streak := 0
var _streak_end := 0
var _fall_speed := 0.0

@onready var player: Player = get_parent()


func _ready() -> void:
	# After the player, whose components are not ready before.
	await player.ready
	_last_health = player.health.health
	_last_maximum = player.health.max_health
	_last_gold = player.wallet.gold
	player.health.health_changed.connect(_on_health_changed)
	player.health.died.connect(func() -> void: Sounds.play(Sounds.LOSE))
	player.wallet.changed.connect(_on_gold_changed)
	player.jumping.jumped.connect(func() -> void: Sounds.play(Sounds.JUMP))
	player.wall_jumping.jumped.connect(func() -> void: Sounds.play(Sounds.JUMP, 1.3))
	player.dodging.dodged.connect(func() -> void: Sounds.play(Sounds.SWING, 0.75))
	player.items.took_in_hand.connect(func(_item: Item) -> void: Sounds.play(Sounds.PICKUP))
	player.ability.used.connect(func() -> void: Sounds.play(player.ability.sound, player.ability.sound_pitch))
	player.stats.powerup_added.connect(func(_title: String, _text: String) -> void: Sounds.play(Sounds.POWERUP))
	for collection: CollectionComponent in [player.companions, player.passives]:
		collection.gained.connect(func(_title: String, _text: String) -> void: Sounds.play(Sounds.POWERUP, 1.19))
		collection.refused.connect(func(_title: String, _text: String) -> void: Sounds.play(Sounds.DENIED))


func _physics_process(_delta: float) -> void:
	if player.is_on_floor():
		if _fall_speed > LANDING_SPEED:
			Sounds.play(Sounds.LAND, clampf(1.25 - _fall_speed * 0.02, 0.7, 1.1), clampf((_fall_speed - 20.0) * 0.4, -5.0, 2.0))
		_fall_speed = 0.0
	else:
		_fall_speed = maxf(-player.velocity.y, 0.0)


func _on_health_changed(current: int, maximum: int) -> void:
	var change := current - _last_health
	# More maximum health comes with a sound of its own.
	if change < 0 and current > 0 and maximum >= _last_maximum:
		Sounds.play(Sounds.HURT)
	elif change >= HEARD_HEALING and maximum == _last_maximum:
		Sounds.play(Sounds.HEAL)
	_last_health = current
	_last_maximum = maximum


func _on_gold_changed(gold: int) -> void:
	var is_more := gold > _last_gold
	_last_gold = gold
	if not is_more:
		Sounds.play(Sounds.COIN, 0.75)
		return
	var now := Time.get_ticks_msec()
	_streak = mini(_streak + 1, STREAK_MAXIMUM) if now < _streak_end else 0
	_streak_end = now + STREAK_TIME
	Sounds.play(Sounds.COIN, 1.0 + _streak * STREAK_STEP)
