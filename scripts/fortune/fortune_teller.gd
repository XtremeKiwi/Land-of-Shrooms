class_name FortuneTeller
extends Node3D
## The tent of Madame Morel. She sees the future, and she does not choose what it is.

const GOOD_LINES: Array[String] = ["Oh, how lovely!", "The spores smile at you.", "I knew it!"]
const BAD_LINES: Array[String] = ["Oh dear...", "Do not blame me, dear.", "The spores are cruel today."]

@onready var seer: Shopkeeper = $Seer
@onready var ball: CrystalBall = $CrystalBall


func _ready() -> void:
	ball.started.connect(func() -> void: seer.speech.text = "I see... I see...")
	ball.refused.connect(func() -> void: seer.speech.text = "The next look costs gold, dear.")
	ball.revealed.connect(func(fortune: Fortune) -> void:
		seer.speech.text = (GOOD_LINES if fortune.is_good else BAD_LINES).pick_random())
	ball.emptied.connect(func() -> void: seer.speech.text = "That is all I can see.\nGood luck, dear.")
