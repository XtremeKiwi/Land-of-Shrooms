class_name Music
extends RefCounted
## The songs of the game, and the functions to change them from anywhere:
##   Music.play(Music.MENU)      this song
##   Music.play_combat()         one of the songs for fighting in this level
##   Music.play_calm()           the song for rooms where nobody fights
##   Music.play_boss()
## Every level has its own songs, see LevelTheme.
## The song that was playing is mixed into the new one, see MusicPlayer.
## To add a song: turn on Loop in its import settings, fill in its BPM, and add it to a list and to TITLES.

const BUS := &"Music"
const MENU := preload("res://resources/music/blissful_trance.ogg")
## For the party at the end.
const VICTORY := preload("res://resources/music/techno_celebration.ogg")
const CALM: Array[AudioStream] = [
	preload("res://resources/music/puzzle_game_3.ogg"),
	preload("res://resources/music/cryptic_dreams.ogg"),
	preload("res://resources/music/game_menu.ogg"),
]
const BOSS: Array[AudioStream] = [
	preload("res://resources/music/techno_grunge.ogg"),
	preload("res://resources/music/electric_rain.ogg"),
	preload("res://resources/music/mayhem.ogg"),
]
const COMBAT: Array[AudioStream] = [
	preload("res://resources/music/happy_trancin.ogg"),
	preload("res://resources/music/technotronic.ogg"),
	preload("res://resources/music/technotronic_2.ogg"),
	preload("res://resources/music/quirky_runner.ogg"),
	preload("res://resources/music/neon_runner.ogg"),
	preload("res://resources/music/techno_randomness.ogg"),
	preload("res://resources/music/techno_dreaming.ogg"),
	preload("res://resources/music/future_funk.ogg"),
	preload("res://resources/music/snake_trance.ogg"),
	preload("res://resources/music/techno_gameplay.ogg"),
	preload("res://resources/music/steamtech_mayhem.ogg"),
]
## All of them are by ARTIST, who wants to be named in the game: see the Credits menu.
const TITLES: Dictionary[AudioStream, String] = {
	MENU: "Blissful Trance",
	COMBAT[0]: "Happy Trancin'",
	COMBAT[1]: "TechnoTronic",
	COMBAT[2]: "TechnoTronic 2",
	COMBAT[3]: "Quirky Runner",
	COMBAT[4]: "Neon Runner",
	COMBAT[5]: "Techno Randomness",
	COMBAT[6]: "Techno Dreaming",
	COMBAT[7]: "Future Funk",
	COMBAT[8]: "Snake Trance",
	COMBAT[9]: "Techno Gameplay",
	COMBAT[10]: "Steamtech Mayhem",
	CALM[0]: "Puzzle Game 3",
	CALM[1]: "Cryptic Dreams",
	CALM[2]: "Game Menu",
	BOSS[0]: "Techno Grunge",
	BOSS[1]: "Electric Rain",
	BOSS[2]: "Mayhem",
	VICTORY: "Techno Celebration",
}
const ARTIST := "Eric Matyas"
const WEBSITE := "www.soundimage.org"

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
