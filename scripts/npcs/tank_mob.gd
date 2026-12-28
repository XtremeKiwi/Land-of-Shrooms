class_name TankMob
extends AggressiveMob
## Slow and hard to kill. Its attack is a slam that hits all around it.
## A ring on the ground shows where it is about to land.

const WARNING_COLOR := Color(1.0, 0.1, 0.1, 0.9)
const SLAM_COLOR := Color(1.0, 0.6, 0.25)


func _ready() -> void:
	super()
	attack.attack_landed.connect(_on_slam_landed)


func _play_attack() -> void:
	super()
	Shockwave.spawn(self, attack.attack_range, WARNING_COLOR, 0.1, attack.windup, false)


func _on_slam_landed() -> void:
	Shockwave.spawn(self, attack.attack_range, SLAM_COLOR)
