class_name GamblingDen
extends Node3D
## The corner of Lucky Lou and his wheel. He talks to whoever plays.

const SPIN_LINES: Array[String] = ["Round and round she goes!", "Come on, lucky seven!", "No refunds!", "I have a good feeling!"]
const WIN_LINES: Array[String] = ["We have a winner!", "Lady Luck likes you!", "Take it, before I change my mind!"]
const LOSE_LINES: Array[String] = ["Ooh, so close!", "Next time for sure!", "The wheel is fair, I swear.", "Unlucky! Once more?"]

@onready var host: Shopkeeper = $Host
@onready var wheel: LuckyWheel = $LuckyWheel


func _ready() -> void:
	wheel.prize_parent = get_parent()
	wheel.spun.connect(func() -> void: host.speech.text = SPIN_LINES.pick_random())
	wheel.refused.connect(func() -> void: host.speech.text = "No gold, no spin, friend.")
	wheel.stopped.connect(func(prize: LuckyWheel.Prize) -> void:
		if prize == LuckyWheel.Prize.NOTHING:
			host.speech.text = LOSE_LINES.pick_random()
			return
		host.speech.text = "JACKPOT! I am ruined!" if prize == LuckyWheel.Prize.JACKPOT else WIN_LINES.pick_random()
		Toast.announce(self, LuckyWheel.LOOKS[prize].name, "from the lucky wheel"))
