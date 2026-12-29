class_name VictoryParty
extends Node3D
## The end of the game: back up in the forest the sun rises, and the player dances there with all
## companions, around the crown of the king. After a while a sign shows how the run went,
## with the ways to go on. The scene has a stage, a camera and the VictoryScreen.

const SCENE := "res://scenes/victory/victory_party.tscn"
## The party is far above everything else, so nothing from the level is in the picture.
const PLACE := Vector3(0.0, 300.0, 0.0)
## The dance has to fit the song: 132 beats per minute.
const BEATS_PER_SECOND := 132.02 / 60.0
## Companions stand in half circles around the player: how far away each one is, and for how many it is.
const ROWS: Array[Vector2] = [Vector2(2.3, 5), Vector2(3.9, 7), Vector2(5.5, 9), Vector2(7.1, 12), Vector2(8.7, 99)]
const FLIGHT_HEIGHT := 1.25
const FADE_TIME := 1.1
## The dance is worth watching for a moment before the buttons appear.
const SIGN_DELAY := 4.5

var _time := 0.0
var _camera_distance := 7.0

@onready var screen: VictoryScreen = $VictoryScreen
@onready var _camera: Camera3D = $Camera
@onready var _spotlights: Array[Node] = $Spotlights.get_children()
@onready var _crown: Node3D = $Stage/Crown


## Puts the party into a level and starts it. Whoever dances has to be in the level already.
static func start(level: Node3D, player: Player, summary: String) -> VictoryParty:
	var party: VictoryParty = load(SCENE).instantiate()
	party.position = PLACE
	level.add_child(party)
	party._begin(player, summary)
	return party


func _begin(player: Player, summary: String) -> void:
	Music.play(Music.VICTORY)
	_camera.make_current()
	_invite(player)
	var friends := player.companions.get_all()
	var row := 0
	var in_row := 0
	for i in friends.size():
		var left := friends.size() - (i - in_row)
		var count := mini(int(ROWS[row].y), left)
		# From one side to the other, behind the player. A single one stands next to the player.
		var angle := lerpf(-1.75, 1.75, (in_row + 0.5) / count) if count > 1 else 1.2
		_place_friend(friends[i], Vector3(sin(angle), 0.0, -cos(angle) * 0.85) * ROWS[row].x)
		in_row += 1
		if in_row >= count:
			in_row = 0
			row = mini(row + 1, ROWS.size() - 1)
	# Further away if there are many.
	_camera_distance = 5.6 + 0.75 * row + 0.08 * friends.size()
	_move_camera(0.0)
	screen.open(summary, FADE_TIME, SIGN_DELAY)


func _invite(player: Player) -> void:
	player.global_position = global_position + Vector3.UP * 0.02
	player.velocity = Vector3.ZERO
	player.movement.face(Vector3.BACK)
	player.reset_physics_interpolation()
	player.dancing.beats_per_second = BEATS_PER_SECOND
	player.dancing.start()


## From now on it does nothing else but dance.
func _place_friend(friend: Companion, spot: Vector3) -> void:
	friend.celebrate()
	friend.global_position = global_position + spot + Vector3.UP * (FLIGHT_HEIGHT if friend is FlyingCompanion else 0.02)
	friend.movement.face(Vector3.BACK)
	# So that it knows that it stands on the ground.
	friend.velocity = Vector3.DOWN * 0.1
	friend.move_and_slide()
	friend.velocity = Vector3.ZERO
	friend.reset_physics_interpolation()
	var dance := DanceComponent.new()
	dance.rig = friend.model.get_node("Rig")
	dance.beats_per_second = BEATS_PER_SECOND
	friend.add_child(dance)
	dance.start()


func _process(delta: float) -> void:
	_time += delta
	_move_camera(_time)
	_crown.rotate_y(delta * 0.8)
	var beat := _time * BEATS_PER_SECOND
	for i in _spotlights.size():
		var light: SpotLight3D = _spotlights[i]
		light.rotation = Vector3(-1.05 + sin(beat * 0.4 + i * 1.9) * 0.22, sin(beat * 0.25 + i * 2.1) * 0.7 + (i - 1.5) * 0.35, 0.0)
		light.light_energy = 7.0 + 7.0 * pow(1.0 - fmod(beat + i * 0.5, 1.0), 2.0)


## Slowly from side to side.
func _move_camera(time: float) -> void:
	var angle := sin(time * 0.22) * 0.42
	var closer := 1.0 + 0.5 * exp(-time * 0.7)
	_camera.position = Vector3(sin(angle), 0.0, cos(angle)) * _camera_distance * closer + Vector3.UP * (1.9 + _camera_distance * 0.13)
	_camera.look_at(global_position + Vector3(0.0, 0.95 + _camera_distance * 0.045, -0.9))
