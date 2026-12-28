class_name RoomSymbols
extends RefCounted
## The pictures for every kind of room and everything that can be found in one.
## The signs above the caves, the map and the lucky wheel use the same ones.

const _START := preload("res://resources/ui/symbols/room_start.svg")
const _COMBAT := preload("res://resources/ui/symbols/room_combat.svg")
const _ELITE := preload("res://resources/ui/symbols/room_elite.svg")
const _TREASURE := preload("res://resources/ui/symbols/room_treasure.svg")
const _REST := preload("res://resources/ui/symbols/room_rest.svg")
const _SHOP := preload("res://resources/ui/symbols/room_shop.svg")
const _FORTUNE := preload("res://resources/ui/symbols/room_fortune.svg")
const _SACRIFICE := preload("res://resources/ui/symbols/room_sacrifice.svg")
const _SECRET := preload("res://resources/ui/symbols/room_secret.svg")
const _GAMBLE := preload("res://resources/ui/symbols/room_gamble.svg")
const _BOSS := preload("res://resources/ui/symbols/room_boss.svg")
const HEALTH := preload("res://resources/ui/symbols/reward_health.svg")
const WEAPON := preload("res://resources/ui/symbols/reward_weapon.svg")
const POWERUP := preload("res://resources/ui/symbols/reward_powerup.svg")
const COMPANION := preload("res://resources/ui/symbols/reward_companion.svg")
const PASSIVE := preload("res://resources/ui/symbols/reward_passive.svg")
const GOLD := preload("res://resources/ui/symbols/reward_gold.svg")
const NOTHING := preload("res://resources/ui/symbols/reward_nothing.svg")
const JACKPOT := preload("res://resources/ui/symbols/reward_jackpot.svg")

const ROOMS := {
	RoomData.Type.START: _START,
	RoomData.Type.COMBAT: _COMBAT,
	RoomData.Type.ELITE: _ELITE,
	RoomData.Type.TREASURE: _TREASURE,
	RoomData.Type.REST: _REST,
	RoomData.Type.SHOP: _SHOP,
	RoomData.Type.FORTUNE: _FORTUNE,
	RoomData.Type.SACRIFICE: _SACRIFICE,
	RoomData.Type.SECRET: _SECRET,
	RoomData.Type.GAMBLE: _GAMBLE,
	RoomData.Type.BOSS: _BOSS,
}
const REWARDS := {
	RoomData.Reward.HEALTH: HEALTH,
	RoomData.Reward.WEAPON: WEAPON,
	RoomData.Reward.RARE_WEAPON: WEAPON,
	RoomData.Reward.RANGED_WEAPON: WEAPON,
	RoomData.Reward.POWERUP: POWERUP,
	RoomData.Reward.RARE_POWERUP: POWERUP,
	RoomData.Reward.COMPANION: COMPANION,
	RoomData.Reward.PASSIVE: PASSIVE,
	RoomData.Reward.GOLD: GOLD,
}
## These get a star next to them.
const RARE: Array[RoomData.Reward] = [RoomData.Reward.RARE_WEAPON, RoomData.Reward.RARE_POWERUP]
