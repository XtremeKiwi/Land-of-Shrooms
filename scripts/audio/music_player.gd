class_name MusicPlayer
extends Node
## Plays the music. Stays when the scene changes, so a song goes on during a restart.
##
## Songs are mixed like a DJ does it, but quickly: on the next beat the new one fades in while the
## old one fades out, and halfway they swap basses. A song goes on where it was left, at the
## start of a bar, so its first beat falls on a beat of the old one.
## The first song slowly fades in from silence.

## Two of these play into the Music bus, one for each song in the mix. Each has a filter for the bass.
const DECKS: Array[StringName] = [&"DeckA", &"DeckB"]

## How long two songs are mixed.
const MIX_TIME := 1.4
## Without its bass, a song has nothing below this many Hz. The basses swap within this share of the mix.
const BASS_CUT := 330.0
const NO_CUT := 20.0
const SWAP_SHARE := 0.12

## For a song that starts by itself: seconds of silence, and then until it is at its full volume.
const INTRO_SILENCE := 0.2
const INTRO_TIME := 2.5
const HUSH_TIME := 0.5
## How loud the music is compared to the sound effects, in dB.
const VOLUME := -3.0
const SILENCE := -80.0
## The share of the volume that is left while the game is paused, and during a jingle.
const PAUSED_SHARE := 0.45
const HUSHED_SHARE := 0.15

## The song that should be playing. The mix gets there as soon as it can.
var song: AudioStream = null

var _voices: Dictionary[AudioStream, AudioStreamPlayer] = {}
## Where each song was left, at the start of a bar.
var _bookmarks: Dictionary[AudioStream, float] = {}
## The song that is playing now, and the one that is being mixed into it.
var _current: AudioStream = null
var _next: AudioStream = null
var _mix := 0.0
var _last_beat := -1
var _deck := 0
## The volume of the current song when it fades by itself, from 0 to 1.
var _level := 0.0
var _silence_left := INTRO_SILENCE
var _loudness := 1.0
var _hush_left := 0.0


func _init() -> void:
	name = "MusicPlayer"
	process_mode = Node.PROCESS_MODE_ALWAYS


func change_to(new_song: AudioStream) -> void:
	if new_song == song:
		return
	song = new_song


func hush(seconds: float) -> void:
	_hush_left = maxf(_hush_left, seconds)


func _process(delta: float) -> void:
	# Slow motion and long loading times should not be heard.
	delta = minf(delta / maxf(Engine.time_scale, 0.01), 0.1)
	_hush_left -= delta
	var goal := HUSHED_SHARE if _hush_left > 0.0 else PAUSED_SHARE if get_tree().paused else 1.0
	_loudness = move_toward(_loudness, goal, delta / HUSH_TIME)
	var is_new_beat := _count_beats()
	if _next:
		_continue_mix(delta)
	elif _current == null:
		_silence_left -= delta
		if song and _silence_left <= 0.0:
			_current = song
			_level = 0.0
			_start(_current, _bookmarks.get(_current, 0.0))
	else:
		_level = move_toward(_level, 1.0, delta / INTRO_TIME)
		# Slow at first, so that it seems to come from far away.
		_set_volume(_current, pow(_level, 1.5))
		if song != _current and is_new_beat:
			_start_mix()


## Returns whether the current song has reached another beat since the last frame.
func _count_beats() -> bool:
	var beat := floori(_voices[_current].get_playback_position() / _get_beat(_current)) if _current else -1
	var is_new := beat != _last_beat
	_last_beat = beat
	return is_new


## How many seconds one beat of this song takes. The tempo is in its import settings.
func _get_beat(stream: AudioStream) -> float:
	return 60.0 / maxf((stream as AudioStreamOggVorbis).bpm, 1.0)


func _start_mix() -> void:
	_next = song
	_mix = 0.0
	_deck = 1 - _deck
	_start(_next, _bookmarks.get(_next, 0.0))
	_set_bass(_next, false)


func _continue_mix(delta: float) -> void:
	_mix = minf(_mix + delta / MIX_TIME, 1.0)
	_set_volume(_next, sin(minf(_mix * 2.0, 1.0) * PI / 2.0))
	_set_volume(_current, minf(pow(_level, 1.5), cos(maxf(_mix * 2.0 - 1.0, 0.0) * PI / 2.0)))
	var swap := clampf((_mix - 0.5) / SWAP_SHARE + 0.5, 0.0, 1.0)
	_set_cut(_current, swap)
	_set_cut(_next, 1.0 - swap)
	if _mix >= 1.0:
		_stop(_current)
		_set_bass(_next, true)
		_current = _next
		_next = null
		_level = 1.0


func _start(stream: AudioStream, spot: float) -> void:
	if not _voices.has(stream):
		var voice := AudioStreamPlayer.new()
		voice.stream = stream
		add_child(voice)
		_voices[stream] = voice
	_voices[stream].bus = DECKS[_deck]
	_voices[stream].volume_db = SILENCE
	_voices[stream].play(spot)


func _stop(stream: AudioStream) -> void:
	var bar := 4.0 * _get_beat(stream)
	_bookmarks[stream] = floorf(_voices[stream].get_playback_position() / bar) * bar
	_voices[stream].stop()
	_set_bass(stream, true)


func _set_volume(stream: AudioStream, share: float) -> void:
	_voices[stream].volume_db = VOLUME + linear_to_db(_loudness) + linear_to_db(maxf(share, 0.001))


## The filter only runs during a mix.
func _set_bass(stream: AudioStream, is_full: bool) -> void:
	var bus := AudioServer.get_bus_index(_voices[stream].bus)
	if bus >= 0:
		AudioServer.set_bus_effect_enabled(bus, 0, not is_full)
	_set_cut(stream, 0.0 if is_full else 1.0)


## How much of the bass is taken away, from 0 to 1.
func _set_cut(stream: AudioStream, share: float) -> void:
	var bus := AudioServer.get_bus_index(_voices[stream].bus)
	if bus < 0:
		return
	if share > 0.0:
		AudioServer.set_bus_effect_enabled(bus, 0, true)
	(AudioServer.get_bus_effect(bus, 0) as AudioEffectHighPassFilter).cutoff_hz = NO_CUT * pow(BASS_CUT / NO_CUT, share)
