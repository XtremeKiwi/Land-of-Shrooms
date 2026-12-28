class_name CrystalBall
extends StaticBody3D
## The table of the fortune teller. Using it costs gold and draws a card, good or bad.
## The first card is free, and every next one costs more.

signal started
signal refused
signal revealed(fortune: Fortune)
signal emptied

const IDLE_COLOR := Color(0.7, 0.5, 1.0)
const GOOD_COLOR := Color(0.45, 1.0, 0.55)
const BAD_COLOR := Color(1.0, 0.3, 0.35)

@export var deck: FortuneDeck
@export var prices: Array[int] = [0, 20, 45]
@export var show_time := 1.7

var interact_text := ""
var rng := RandomNumberGenerator.new()

var _drawn: Array[Fortune] = []
var _is_busy := false
var _spin := 1.0

@onready var ball: Node3D = $Ball
@onready var smoke: Node3D = $Ball/Smoke
@onready var light: OmniLight3D = $Ball/Light
@onready var card_label: Label3D = $CardLabel


func _ready() -> void:
	card_label.modulate.a = 0.0
	rng.randomize()
	_get_ready()


func _process(delta: float) -> void:
	smoke.rotate_y(delta * _spin)
	smoke.rotate_x(delta * _spin * 0.6)


func interact(user: Node3D) -> void:
	var wallet: WalletComponent = Component.find(user, WalletComponent)
	if _is_busy or wallet == null:
		return
	if not wallet.spend(prices[_drawn.size()]):
		refused.emit()
		Sounds.play(Sounds.DENIED)
		return
	_is_busy = true
	remove_from_group(InteractComponent.GROUP)
	started.emit()
	Sounds.play_at(Sounds.MYSTIC, self)
	_play(deck.draw(rng, _drawn), user)


## The smoke whirls faster and changes between good and bad, so it stays exciting until the end.
func _play(fortune: Fortune, user: Node3D) -> void:
	_drawn.append(fortune)
	var tween := create_tween()
	tween.tween_property(self, "_spin", 14.0, show_time * 0.8)
	var flicker := create_tween()
	for i in 6:
		flicker.tween_callback(_set_color.bind(GOOD_COLOR if i % 2 else BAD_COLOR))
		flicker.tween_interval(show_time / 6.0)
	flicker.tween_callback(_reveal.bind(fortune, user))
	flicker.tween_interval(1.0)
	flicker.tween_callback(_get_ready)


func _reveal(fortune: Fortune, user: Node3D) -> void:
	var color := GOOD_COLOR if fortune.is_good else BAD_COLOR
	_spin = 1.0
	_set_color(color)
	var words := fortune.apply(user) if is_instance_valid(user) else ""
	card_label.text = "%s\n%s" % [fortune.title, words]
	card_label.modulate = color
	Shockwave.spawn(self, 4.0, color)
	Sounds.play_at(Sounds.POWERUP if fortune.is_good else Sounds.CURSE, self)
	Toast.announce(self, fortune.title, words)
	revealed.emit(fortune)


func _get_ready() -> void:
	_is_busy = false
	if _drawn.size() >= prices.size():
		interact_text = ""
		emptied.emit()
		return
	var price := prices[_drawn.size()]
	interact_text = "Hear your fortune (%s)" % ("%d gold" % price if price else "free")
	add_to_group(InteractComponent.GROUP)


func _set_color(color: Color) -> void:
	light.light_color = color
	for part: MeshInstance3D in smoke.get_children():
		part.material_override = Materials.glowing(color, 1.8)
