class_name SoundPlayer
extends Node
## Plays all sounds with a fixed number of voices that are used again and again, so nothing is
## created during a fight. When all are busy, the one that started first is taken.
## Stays when the scene changes. Also gives every button in every menu its sounds.

## Voices for sounds in the world, for the player, and in menus.
const WORLD_VOICES := 14
const PLAYER_VOICES := 6
const MENU_VOICES := 3
## Sounds further away from the camera than this are not played at all.
const HEARING_DISTANCE := 45.0
## Within this distance everything is equally loud. Behind it, sounds get quieter.
const NEAR_DISTANCE := 9.0
## The last meters before a sound cannot be heard any more.
const FADE_DISTANCE := 10.0
## No sound is ever louder than this, in dB, whatever it is and however close.
const LOUDEST := -6.0
## With more voices than this at the same time, every new one is quieter, so a crowd
## is about as loud as a small fight.
const CALM_VOICES := 3
const CROWD_STEP := -1.2
const CROWD_LIMIT := -9.0
const MENU_KEYS: Array[StringName] = [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]

var _world: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
var _menu: Array[AudioStreamPlayer] = []
var _preview: Array[AudioStreamPlayer] = []
## When each voice started, in the order they were used.
var _started := {}
var _count := 0
var _hovered: Control = null


func _init() -> void:
	name = "SoundPlayer"
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in WORLD_VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.bus = Sounds.EFFECTS_BUS
		# Godot makes everything close to the camera up to 20 dB louder. When the camera is pushed
		# towards the player by a wall, that is deafening. So the distance is taken care of here.
		voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		voice.max_db = LOUDEST
		voice.panning_strength = 0.45
		# No muffling and no looking for special areas: both cost time for every voice.
		voice.attenuation_filter_cutoff_hz = 20500.0
		voice.area_mask = 0
		_add_voice(voice, _world, Node.PROCESS_MODE_PAUSABLE)
	for i in PLAYER_VOICES:
		_add_flat_voice(_flat, Sounds.EFFECTS_BUS, Node.PROCESS_MODE_PAUSABLE)
	for i in MENU_VOICES:
		_add_flat_voice(_menu, Sounds.MENU_BUS, Node.PROCESS_MODE_ALWAYS)
	_add_flat_voice(_preview, Sounds.EFFECTS_BUS, Node.PROCESS_MODE_ALWAYS)


func _ready() -> void:
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


func play_at(effect: SoundEffect, source: Node3D, pitch: float, volume: float) -> void:
	var camera := get_viewport().get_camera_3d()
	# Models in menus live in a world of their own.
	if camera == null or source.get_world_3d() != camera.get_world_3d():
		return
	var spot := source.global_position
	var distance := spot.distance_to(camera.global_position)
	if distance > HEARING_DISTANCE or not effect.try_start():
		return
	volume += _get_distance_volume(distance)
	var voice: AudioStreamPlayer3D = _pick(_world)
	voice.global_position = spot
	_start(voice, effect, pitch, volume)


func play(effect: SoundEffect, pitch: float, volume: float) -> void:
	if effect.try_start():
		_start(_pick(_flat), effect, pitch, volume)


func play_menu(effect: SoundEffect, pitch: float) -> void:
	if effect.try_start():
		_start(_pick(_menu), effect, pitch, 0.0)


func play_preview(effect: SoundEffect) -> void:
	_start(_preview[0], effect, 1.0, 0.0)


func _get_distance_volume(distance: float) -> float:
	var falloff := linear_to_db(NEAR_DISTANCE / maxf(distance, NEAR_DISTANCE))
	return falloff + linear_to_db(clampf((HEARING_DISTANCE - distance) / FADE_DISTANCE, 0.001, 1.0))


func _get_crowd_volume(next: Node) -> float:
	var busy := 0
	for voice in _world:
		busy += int(voice != next and voice.playing)
	for voice in _flat:
		busy += int(voice != next and voice.playing)
	return maxf((busy - CALM_VOICES) * CROWD_STEP, CROWD_LIMIT) if busy > CALM_VOICES else 0.0


## A free voice, or else the one that started first.
func _pick(voices: Array) -> Node:
	var oldest: Node = voices[0]
	for voice: Node in voices:
		if not voice.playing:
			return voice
		if _started[voice] < _started[oldest]:
			oldest = voice
	return oldest


## The voice is an AudioStreamPlayer or an AudioStreamPlayer3D, which share no base class.
func _start(voice: Node, effect: SoundEffect, pitch: float, volume: float) -> void:
	_count += 1
	_started[voice] = _count
	voice.stream = effect.stream
	voice.volume_db = minf(effect.volume + volume, LOUDEST) + _get_crowd_volume(voice)
	voice.pitch_scale = maxf(pitch * (1.0 + randf_range(-effect.variation, effect.variation)), 0.1)
	voice.play()


func _add_flat_voice(list: Array[AudioStreamPlayer], bus: StringName, mode: ProcessMode) -> void:
	var voice := AudioStreamPlayer.new()
	voice.bus = bus
	_add_voice(voice, list, mode)


func _add_voice(voice: Node, list: Array, mode: ProcessMode) -> void:
	voice.process_mode = mode
	_started[voice] = 0
	list.append(voice)
	add_child(voice)


# --- Menus ---

## A button gets the focus before it can be pressed, so this finds all of them,
## also those that menus create later.
func _on_focus_changed(control: Control) -> void:
	if control is BaseButton and not control.pressed.is_connected(_on_button_pressed):
		control.pressed.connect(_on_button_pressed)
	# Not when a menu selects its first button by itself.
	if MENU_KEYS.any(func(key: StringName) -> bool: return Input.is_action_pressed(key)):
		play_menu(Sounds.HOVER, 1.0)


func _on_button_pressed() -> void:
	play_menu(Sounds.CLICK, 1.0)


func _input(event: InputEvent) -> void:
	if event is not InputEventMouseMotion or Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		return
	var control := get_viewport().gui_get_hovered_control()
	if control == _hovered:
		return
	_hovered = control
	if control is BaseButton and not control.disabled:
		play_menu(Sounds.HOVER, 1.0)
