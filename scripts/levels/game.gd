extends Level
## The actual game: a run through all levels, each a random floor of rooms with a boss.
## The LevelTheme says what a level looks like. The chosen level is the first one.

const FADE_TIME := 0.18
## The boss falls slowly, and that is worth watching.
const BOSS_DEATH_TIME := 5.0
const LEVEL_EXIT := preload("res://scenes/rooms/level_exit.tscn")
## The share of the missing health that comes back on the way to the next level.
const REST_SHARE := 0.5

## Use the same number to get the same floors again. 0 means new random floors every run.
@export var fixed_seed := 0

var rooms: Dictionary[Vector2i, RoomData] = {}
var current_room: Room = null
## The place of the current level in the LevelRoster.
var level_index := 0
var theme: LevelTheme = null

var _rng := RandomNumberGenerator.new()
## Every room that has been built. Rooms the player left are kept here, outside the scene,
## so dropped weapons and opened chests are still there when the player comes back.
var _built_rooms: Dictionary[Vector2i, Room] = {}
var _is_changing_room := false

@onready var world: WorldEnvironment = $WorldEnvironment
@onready var sun: DirectionalLight3D = $Sun
@onready var minimap: Minimap = $HUD/Minimap
@onready var compass: Compass = $HUD/Compass
@onready var boss_bar: HealthBar = $HUD/BossBar
@onready var boss_name: Label = $HUD/BossBar/BossName
@onready var timer_label: TimerLabel = $HUD/TimerLabel
@onready var gold_label: Label = $HUD/GoldLabel
@onready var fade: ColorRect = $Fade/ColorRect


func _ready() -> void:
	super()
	player.wallet.changed.connect(_show_gold)
	_show_gold(player.wallet.gold)
	minimap.track(player)
	compass.track(player)
	stats_screen.toggled.connect(func(is_shown: bool) -> void:
		if is_shown:
			minimap.is_expanded = false)
	boss_bar.hide()
	# Short enough to write down.
	var level_seed := fixed_seed if fixed_seed else randi_range(1, 999999)
	_rng.seed = level_seed
	pause_menu.restart_button.text = "New Run"
	pause_menu.show_seed(level_seed)
	_start_level(clampi(GameSettings.level, 0, LevelRoster.THEMES.size() - 1))


## Creates a new floor and puts the player at its start, with everything they carry.
func _start_level(index: int) -> void:
	level_index = index
	theme = LevelRoster.get_theme(index)
	world.environment = theme.environment
	sun.light_color = theme.sun_color
	sun.light_energy = theme.sun_energy
	Sounds.set_echo(theme.echo)
	Music.use_songs_of(theme)
	rooms = FloorGenerator.generate(_rng, theme)
	_show_room(Vector2i.ZERO, Vector2i.ZERO)
	Journal.note(LevelRoster.get_title(index))
	toast.show_message(LevelRoster.get_title(index), theme.description)


## Leaves the old floor behind, and everything that still lies there.
func _go_to_next_level() -> void:
	if _is_changing_room or is_over:
		return
	_is_changing_room = true
	player.controls_enabled = false
	Sounds.play(Sounds.DOOR, 1.1, -2.0)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, FADE_TIME * 3.0)
	tween.tween_callback(_change_level)
	tween.tween_property(fade, "color:a", 0.0, FADE_TIME * 3.0)
	tween.tween_callback(func() -> void: _is_changing_room = false)


func _change_level() -> void:
	player.reparent(self)
	for companion in player.companions.get_all():
		companion.reparent(self)
	current_room = null
	for room: Room in _built_rooms.values():
		room.queue_free()
	_built_rooms.clear()
	player.health.heal(ceili((player.health.max_health - player.health.health) * REST_SHARE))
	_start_level(level_index + 1)


func _exit_tree() -> void:
	# Rooms outside the scene are not freed automatically.
	for room: Room in _built_rooms.values():
		if not room.is_inside_tree():
			room.queue_free()


func _on_door_entered(direction: Vector2i) -> void:
	if _is_changing_room or is_over:
		return
	_is_changing_room = true
	player.controls_enabled = false
	Sounds.play(Sounds.DOOR, 1.5, -4.0)
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 1.0, FADE_TIME)
	# The player comes in through the opposite side of the next room.
	tween.tween_callback(_change_room.bind(direction))
	tween.tween_property(fade, "color:a", 0.0, FADE_TIME)
	tween.tween_callback(func() -> void: _is_changing_room = false)


## Whoever dies on the doorstep stays there.
func _change_room(direction: Vector2i) -> void:
	if not is_over:
		_show_room(current_room.data.cell + direction, -direction)


func _show_room(cell: Vector2i, entrance: Vector2i) -> void:
	player.reparent(self)
	if current_room:
		current_room.update_leftovers()
		remove_child(current_room)
	current_room = _get_room(cell, entrance)
	add_child(current_room)
	# Inside the room, so that dropped items stay in that room.
	player.reparent(current_room)
	var inward := Vector3(-entrance.x, 0.0, -entrance.y) if entrance else Vector3.FORWARD
	player.place(current_room.get_entry_position(entrance), inward)
	if not is_over:
		player.controls_enabled = true
	_play_music(current_room.data)
	Journal.note("Room %s %s" % [cell, RoomData.TYPE_INFO[current_room.data.type].name])
	current_room.enter(rooms)
	minimap.show_rooms(rooms, current_room)
	compass.show_room(current_room)
	timer_label.timer = current_room.timer
	if current_room.boss:
		_show_boss_bar(current_room.boss)


## Every new fight gets another song. Call this before the player enters.
func _play_music(room: RoomData) -> void:
	if room.type == RoomData.Type.BOSS:
		Music.play_boss()
	elif room.is_peaceful():
		Music.play_calm()
	elif room.visited or room.type == RoomData.Type.START:
		Music.resume_combat()
	else:
		Music.play_combat()


func _get_room(cell: Vector2i, entrance: Vector2i) -> Room:
	if not _built_rooms.has(cell):
		var room := Room.new()
		room.setup(rooms[cell], entrance, _rng)
		room.door_entered.connect(_on_door_entered)
		room.bonus_earned.connect(_on_bonus_earned)
		if room.timer:
			room.timer.ran_out.connect(_on_time_ran_out)
		_built_rooms[cell] = room
	return _built_rooms[cell]


func _show_boss_bar(boss: Boss) -> void:
	boss_name.text = boss.kind
	boss_bar.track(boss.health)
	boss_bar.show()
	Sounds.play(Sounds.ROAR, 0.85)
	boss.health.died.connect(_on_boss_died)


func _on_bonus_earned(gold: int) -> void:
	player.wallet.add(gold)
	toast.show_message("Room cleared!", "+%d gold for speed" % gold)


func _on_time_ran_out() -> void:
	death_message = "Out of time"
	player.health.kill()


func _show_gold(gold: int) -> void:
	gold_label.text = str(gold)


func _on_boss_died() -> void:
	boss_bar.hide()
	current_room.timer.stop()
	if LevelRoster.is_last(level_index):
		win_round("New run", BOSS_DEATH_TIME)
		return
	# There is time to pick everything up first.
	var room := current_room
	var tween := room.create_tween()
	tween.tween_interval(BOSS_DEATH_TIME * 0.6)
	tween.tween_callback(_open_level_exit.bind(room))


func _open_level_exit(room: Room) -> void:
	var exit: LevelExit = LEVEL_EXIT.instantiate()
	exit.position = room.get_center()
	exit.lead_to(LevelRoster.get_title(level_index + 1))
	exit.used.connect(_go_to_next_level)
	room.add_child(exit)
	Sounds.play(Sounds.WIN)
	FollowCamera.shake_near(exit, exit.global_position, 0.5, 40.0)
	toast.show_message("Well done!", "The ground opened up. Climb down when you are ready")
