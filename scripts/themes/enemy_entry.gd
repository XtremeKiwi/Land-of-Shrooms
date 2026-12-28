class_name EnemyEntry
extends Resource
## One kind of enemy that can appear in a level.

@export var scene: PackedScene
## Points that the room pays for it. Stronger ones cost more.
@export var cost := 2
## How common it is.
@export var weight := 2.0
## It appears from this many rooms away from the start.
@export var from := 1
## Whether it can be the big one in an elite room.
@export var can_be_elite := true
