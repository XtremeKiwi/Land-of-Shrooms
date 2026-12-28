class_name Sounds
extends RefCounted
## Every sound of the game, and the functions to play them from anywhere:
##   Sounds.play_at(Sounds.HIT, enemy)      somewhere in the world
##   Sounds.play(Sounds.COIN)               for the player, wherever it happens
##   Sounds.play_menu(Sounds.CLICK)         in menus, also while the game is paused

const EFFECTS_BUS := &"Effects"
const MENU_BUS := &"Menus"

# Attacks
const SWING := preload("res://resources/sounds/swing.tres")
const SHOOT := preload("res://resources/sounds/shoot.tres")
const LAUNCH := preload("res://resources/sounds/launch.tres")
const PLUCK := preload("res://resources/sounds/pluck.tres")
const ZAP := preload("res://resources/sounds/zap.tres")
const SPARKLE := preload("res://resources/sounds/sparkle.tres")
const BUBBLE := preload("res://resources/sounds/bubble.tres")
# Hits and deaths
const HIT := preload("res://resources/sounds/hit.tres")
const DEATH := preload("res://resources/sounds/death.tres")
const HURT := preload("res://resources/sounds/hurt.tres")
const ROAR := preload("res://resources/sounds/roar.tres")
const BOSS_DEATH := preload("res://resources/sounds/boss_death.tres")
# Moving
const JUMP := preload("res://resources/sounds/jump.tres")
const LAND := preload("res://resources/sounds/land.tres")
const BOING := preload("res://resources/sounds/boing.tres")
# Things
const FUSE := preload("res://resources/sounds/fuse.tres")
const EXPLOSION := preload("res://resources/sounds/explosion.tres")
const POT := preload("res://resources/sounds/pot.tres")
const CHEST := preload("res://resources/sounds/chest.tres")
const DOOR := preload("res://resources/sounds/door.tres")
const COIN := preload("res://resources/sounds/coin.tres")
const PICKUP := preload("res://resources/sounds/pickup.tres")
const POWERUP := preload("res://resources/sounds/powerup.tres")
const HEAL := preload("res://resources/sounds/heal.tres")
const DENIED := preload("res://resources/sounds/denied.tres")
const TICK := preload("res://resources/sounds/tick.tres")
const JACKPOT := preload("res://resources/sounds/jackpot.tres")
const MYSTIC := preload("res://resources/sounds/mystic.tres")
const CURSE := preload("res://resources/sounds/curse.tres")
# The run
const CLEARED := preload("res://resources/sounds/cleared.tres")
const SECRET := preload("res://resources/sounds/secret.tres")
const WIN := preload("res://resources/sounds/win.tres")
const LOSE := preload("res://resources/sounds/lose.tres")
# Menus
const HOVER := preload("res://resources/sounds/hover.tres")
const CLICK := preload("res://resources/sounds/click.tres")

## Creatures with this much health sound normal. More sounds lower, less higher.
const NORMAL_HEALTH := 70.0

static var _player: SoundPlayer = null


## Gets everything ready. Every menu and level that can be started calls this.
static func prepare() -> void:
	if not is_instance_valid(_player):
		_player = SoundPlayer.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_player)
	apply_volume()


## Plays a sound where something is. Volume is in dB, on top of the volume of the sound.
static func play_at(effect: SoundEffect, source: Node3D, pitch := 1.0, volume := 0.0) -> void:
	if _is_ready() and source.is_inside_tree():
		_player.play_at(effect, source, pitch, volume)


static func play(effect: SoundEffect, pitch := 1.0, volume := 0.0) -> void:
	if _is_ready():
		_player.play(effect, pitch, volume)


## How much echo everything in the level has, from 0 to 1.
static func set_echo(amount: float) -> void:
	var bus := AudioServer.get_bus_index(EFFECTS_BUS)
	for i in AudioServer.get_bus_effect_count(bus):
		var reverb := AudioServer.get_bus_effect(bus, i) as AudioEffectReverb
		if reverb:
			reverb.wet = amount
			reverb.room_size = 0.35 + amount


static func play_menu(effect: SoundEffect, pitch := 1.0) -> void:
	if _is_ready():
		_player.play_menu(effect, pitch)


## One of the effects as an example, also while the game is paused.
static func play_preview(effect: SoundEffect) -> void:
	if _is_ready():
		_player.play_preview(effect)


## How high somebody sounds: a small creature high, a big one low.
static func get_voice(creature: Node3D) -> float:
	var health: HealthComponent = Component.find(creature, HealthComponent)
	return clampf(pow(NORMAL_HEALTH / maxf(health.max_health, 1.0), 0.25), 0.6, 1.4) if health else 1.0


## The bigger the explosion, the lower it sounds and the louder it is.
static func play_explosion(source: Node3D, radius: float) -> void:
	play_at(EXPLOSION, source, clampf(3.2 / maxf(radius, 0.1), 0.75, 1.5), clampf((radius - 3.4) * 2.5, -7.0, 0.0))


static func apply_volume() -> void:
	_set_volume(EFFECTS_BUS, GameSettings.effects_volume)
	_set_volume(MENU_BUS, GameSettings.menu_volume)
	_set_volume(Music.BUS, GameSettings.music_volume)


static func _set_volume(bus_name: StringName, volume: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.001)))
		AudioServer.set_bus_mute(bus, volume <= 0.0)


static func _is_ready() -> bool:
	return is_instance_valid(_player) and _player.is_inside_tree()
