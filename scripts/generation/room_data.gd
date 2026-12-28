class_name RoomData
extends RefCounted
## Describes one room on the floor map: where it is, what kind it is and what it gives.

enum Type { START, COMBAT, ELITE, TREASURE, REST, BOSS, SHOP, FORTUNE, SACRIFICE, SECRET, GAMBLE }
enum Reward { NONE, HEALTH, WEAPON, RARE_WEAPON, POWERUP, RARE_POWERUP, RANGED_WEAPON, COMPANION, PASSIVE, GOLD }
## Things that can still lie in a room when the player leaves.
enum Leftover { HEALTH, GOLD, WEAPON, POWERUP, COMPANION, CHEST, PASSIVE }

const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

const TYPE_INFO := {
	Type.START: { "name": "Start", "color": Color(0.75, 0.8, 0.85) },
	Type.COMBAT: { "name": "Combat", "color": Color(0.95, 0.55, 0.3) },
	Type.ELITE: { "name": "Elite", "color": Color(0.75, 0.4, 1.0) },
	Type.TREASURE: { "name": "Treasure", "color": Color(1.0, 0.82, 0.2) },
	Type.REST: { "name": "Rest", "color": Color(0.35, 0.9, 0.5) },
	Type.SHOP: { "name": "Shop", "color": Color(0.3, 0.75, 1.0) },
	Type.FORTUNE: { "name": "Fortune teller", "color": Color(1.0, 0.5, 0.85) },
	Type.SACRIFICE: { "name": "Sacrifice", "color": Color(0.75, 0.1, 0.4) },
	Type.GAMBLE: { "name": "Lucky wheel", "color": Color(0.65, 0.95, 0.25) },
	Type.SECRET: { "name": "Secret", "color": Color(0.95, 0.68, 0.35) },
	Type.BOSS: { "name": "BOSS", "color": Color(1.0, 0.15, 0.2) },
}
const LEFTOVER_INFO := {
	Leftover.HEALTH: { "name": "Health", "color": Color(1.0, 0.35, 0.35) },
	Leftover.GOLD: { "name": "Gold", "color": Color(1.0, 0.82, 0.2) },
	Leftover.WEAPON: { "name": "Weapon", "color": Color(0.95, 0.95, 1.0) },
	Leftover.POWERUP: { "name": "Powerup", "color": Color(0.3, 0.9, 1.0) },
	Leftover.COMPANION: { "name": "Companion", "color": Color(0.45, 1.0, 0.5) },
	Leftover.CHEST: { "name": "Closed chest", "color": Color(0.85, 0.55, 0.25) },
	Leftover.PASSIVE: { "name": "Passive item", "color": Color(0.85, 0.6, 1.0) },
}

var cell := Vector2i.ZERO
## What it looks like and how dangerous it is. The first level if nobody says otherwise.
var theme: LevelTheme = LevelRoster.get_theme(0)
var type := Type.COMBAT
var reward := Reward.NONE
## Number of rooms between this one and the start. Rooms get harder further away.
var distance := 0
## The directions that have a door.
var doors: Array[Vector2i] = []
## The doors behind boulders that nobody has broken yet.
var hidden_doors: Array[Vector2i] = []
## The outline of the room. The floor generator creates it.
var shape: RoomShape = null
var visited := false
## What is still lying there, each kind once.
var leftovers: Array[Leftover] = []
## True once the player has seen a door to this room, so the map can show it.
var discovered := false


func get_color() -> Color:
	return TYPE_INFO[type].color


## Whether nobody ever fights here. These rooms have music of their own.
func is_peaceful() -> bool:
	return type not in [Type.START, Type.COMBAT, Type.ELITE, Type.BOSS]
