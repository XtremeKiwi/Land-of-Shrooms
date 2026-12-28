class_name RoomSign
extends Node3D
## A slice of a branch above a cave entrance. Its picture shows what kind of room is behind it,
## and the small one next to it what can be won there.

const VISITED_COLOR := Color(0.45, 0.45, 0.45)
const BOB_HEIGHT := 0.07

var _time := randf() * TAU

@onready var room_picture: Sprite3D = $Room
@onready var reward_picture: Sprite3D = $Reward
@onready var rare_star: Sprite3D = $RareStar
@onready var _height := room_picture.position.y


func show_room(room: RoomData) -> void:
	room_picture.texture = RoomSymbols.ROOMS[room.type]
	room_picture.modulate = VISITED_COLOR if room.visited else Color.WHITE
	# In a visited room the reward has already been won.
	reward_picture.visible = not room.visited and RoomSymbols.REWARDS.has(room.reward)
	rare_star.visible = reward_picture.visible and room.reward in RoomSymbols.RARE
	if reward_picture.visible:
		reward_picture.texture = RoomSymbols.REWARDS[room.reward]


## Pops up, for example when a fight is won.
func appear() -> void:
	show()
	scale = Vector3.ONE * 0.05
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	for picture: Sprite3D in [room_picture, reward_picture, rare_star]:
		picture.position.y = _height + sin(_time * 1.6) * BOB_HEIGHT
