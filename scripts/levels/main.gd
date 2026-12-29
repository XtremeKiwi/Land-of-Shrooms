extends Level
## The Dev Map: a level for trying things out, with a corner for everything in the game.
## Reaching the goal wins.

const POST := preload("res://scenes/devmap/dev_post.tscn")

@onready var goal: Goal = $Playground/Goal
@onready var shop: Shop = $ShopArea/Shop
@onready var fortune_teller: FortuneTeller = $SpecialRooms/FortuneTeller
@onready var gold_post: DevPost = $ShopArea/GoldPost
@onready var heal_post: DevPost = $ShopArea/HealPost
@onready var music_post: DevPost = $ShopArea/MusicPost


func _ready() -> void:
	super()
	goal.reached.connect(celebrate_victory.bind("This is what happens at the end of a real run"))
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	shop.stock(rng)
	# Here every look into the future is free.
	for i in fortune_teller.ball.prices.size():
		fortune_teller.ball.prices[i] = 0
	_add_character_posts()
	gold_post.pressed.connect(func(_user: Node3D) -> void: player.wallet.add(500))
	heal_post.pressed.connect(func(_user: Node3D) -> void: player.health.heal(player.health.max_health))
	music_post.pressed.connect(func(_user: Node3D) -> void: _play_next_song())


func _play_next_song() -> void:
	var songs := Music.TITLES.keys()
	var next: AudioStream = songs[(songs.find(Music.get_song()) + 1) % songs.size()]
	Music.play(next)
	toast.show_message("Song", Music.TITLES[next])


## Next to the start, one for everyone who can be played.
func _add_character_posts() -> void:
	for i in CharacterRoster.SCENES.size():
		var sample: Player = CharacterRoster.get_scene(i).instantiate()
		var post: DevPost = POST.instantiate()
		post.interact_text = "Play as %s" % sample.kind
		sample.free()
		add_child(post)
		post.position = Vector3((i - (CharacterRoster.SCENES.size() - 1) / 2.0) * 3.0, 0.0, 15.0)
		post.pressed.connect(func(_user: Node3D) -> void:
			GameSettings.character = i
			GameSettings.save()
			restart())
