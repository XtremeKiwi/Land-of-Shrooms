class_name Music
extends RefCounted
## The songs of the game, and the functions to change them from anywhere:
##   Music.play(Music.MENU)      this song
##   Music.play_combat()         one of the songs for fighting in this level
##   Music.play_calm()           the song for rooms where nobody fights
##   Music.play_boss()
## Every level has its own songs, see LevelTheme.
## The song that was playing is mixed into the new one, see MusicPlayer.

const BUS := &"Music"
const MENU := preload("res://resources/music/menu.ogg")
# These all have the same tempo and their home in E, so the beat goes on when
# one fades into another. A new song for the rooms needs that too.
const CALM: Array[AudioStream] = [
	preload("res://resources/music/calm.ogg"),
	preload("res://resources/music/grotto.ogg"),
]
const BOSS: Array[AudioStream] = [
	preload("res://resources/music/boss.ogg"),
	preload("res://resources/music/mountain.ogg"),
]
const COMBAT: Array[AudioStream] = [
	preload("res://resources/music/rooms.ogg"),
	preload("res://resources/music/firefly.ogg"),
	preload("res://resources/music/swamp.ogg"),
	preload("res://resources/music/thorns.ogg"),
	preload("res://resources/music/canopy.ogg"),
	preload("res://resources/music/crystals.ogg"),
	preload("res://resources/music/echoes.ogg"),
	preload("res://resources/music/undertow.ogg"),
]
const TITLES: Dictionary[AudioStream, String] = {
	MENU: "First Light",
	COMBAT[0]: "Rolling Roots",
	COMBAT[1]: "Firefly Rush",
	COMBAT[2]: "Swamp Talk",
	COMBAT[3]: "Thorn Dance",
	COMBAT[4]: "Above the Leaves",
	COMBAT[5]: "Crystal Veins",
	COMBAT[6]: "Echo Hunters",
	COMBAT[7]: "Undertow",
	CALM[0]: "Quiet Clearing",
	CALM[1]: "Dripping Light",
	BOSS[0]: "The Old Ones Wake",
	BOSS[1]: "Heart of the Mountain",
}

static var _player: MusicPlayer = null
## The songs of this level.
static var _combat_songs: Array[AudioStream] = [COMBAT[0]]
static var _calm_song: AudioStream = CALM[0]
static var _boss_song: AudioStream = BOSS[0]
## The combat songs that have not been heard yet, in random order.
static var _queue: Array[AudioStream] = []
static var _combat_song: AudioStream = null


## Call this at the start of a level, before anything is played.
static func use_songs_of(theme: LevelTheme) -> void:
	if theme.combat_songs == _combat_songs:
		return
	_combat_songs = theme.combat_songs
	_calm_song = theme.calm_song
	_boss_song = theme.boss_song
	_queue.clear()
	_combat_song = null


static func play_calm() -> void:
	play(_calm_song)


static func play_boss() -> void:
	play(_boss_song)


static func play(song: AudioStream) -> void:
	if not is_instance_valid(_player):
		_player = MusicPlayer.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_player)
	_player.change_to(song)


## Another song for fighting, in random order. Every song has its turn before one comes back.
static func play_combat() -> void:
	if _queue.is_empty():
		_queue = _combat_songs.duplicate()
		_queue.shuffle()
		# Never the same one twice in a row.
		if _queue.back() == _combat_song and _queue.size() > 1:
			_queue.push_front(_queue.pop_back())
	_combat_song = _queue.pop_back()
	play(_combat_song)


## Goes on with the last song for fighting, e.g. in a room that is already empty.
static func resume_combat() -> void:
	if _combat_song:
		play(_combat_song)
	else:
		play_combat()


static func get_song() -> AudioStream:
	return _player.song if is_instance_valid(_player) else null


## Makes the music quiet for a while, so that something else can be heard.
static func hush(seconds: float) -> void:
	if is_instance_valid(_player):
		_player.hush(seconds)
