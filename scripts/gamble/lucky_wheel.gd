class_name LuckyWheel
extends StaticBody3D
## A tilted wheel that can be spun as often as somebody can pay for it. Every spin costs more
## than the last one. All fields are equally big, so what you see are the real chances.

signal spun
signal refused
signal stopped(prize: Prize)

enum Prize { NOTHING, GOLD, HEALTH, POWERUP, PASSIVE, WEAPON, JACKPOT }

## The fields in order.
const FIELDS: Array[Prize] = [
	Prize.JACKPOT, Prize.NOTHING, Prize.GOLD, Prize.NOTHING, Prize.POWERUP, Prize.NOTHING,
	Prize.HEALTH, Prize.NOTHING, Prize.PASSIVE, Prize.GOLD, Prize.NOTHING, Prize.WEAPON,
]
const LOOKS := {
	Prize.NOTHING: { "color": Color("4a3a2c"), "picture": RoomSymbols.NOTHING, "name": "Nothing" },
	Prize.GOLD: { "color": Color("dc9a2e"), "picture": RoomSymbols.GOLD, "name": "Gold" },
	Prize.HEALTH: { "color": Color("4fae62"), "picture": RoomSymbols.HEALTH, "name": "Health" },
	Prize.POWERUP: { "color": Color("3fae9f"), "picture": RoomSymbols.POWERUP, "name": "A powerup" },
	Prize.PASSIVE: { "color": Color("8a5bb5"), "picture": RoomSymbols.PASSIVE, "name": "A passive item" },
	Prize.WEAPON: { "color": Color("cf3b2b"), "picture": RoomSymbols.WEAPON, "name": "A weapon" },
	Prize.JACKPOT: { "color": Color("f3e6c8"), "picture": RoomSymbols.JACKPOT, "name": "JACKPOT!" },
}
const RADIUS := 1.65
const PICTURE_SIZE := 0.0085
## In front of the wheel, where prizes land.
const PRIZE_SPOT := Vector3(0.0, 0.35, 2.3)

@export var first_price := 35
## Every spin costs this many times the last one.
@export var price_growth := 1.3
@export var spin_time := 3.4
@export var full_turns := 5
## Gold prizes are worth this many times what the spin cost.
@export var gold_factor := 2.0
@export var jackpot_factor := 4.0
@export var heal_amount := 40
@export var powerups: LootPool
@export var passives: LootPool
@export var weapons: LootPool

var interact_text := ""
var rng := RandomNumberGenerator.new()
## Prizes lie in here, for example in the room. Next to the wheel if it is empty.
var prize_parent: Node = null

var _spins := 0
var _paid := 0
var _is_spinning := false
var _last_field := 0

@onready var wheel: Node3D = $Tilt/Wheel
@onready var pointer: Node3D = $Tilt/Pointer
@onready var price_label: Label3D = $PriceLabel


func _ready() -> void:
	rng.randomize()
	if prize_parent == null:
		prize_parent = get_parent()
	_build_fields()
	_get_ready()


func get_price() -> int:
	return roundi(first_price * pow(price_growth, _spins))


func interact(user: Node3D) -> void:
	var wallet: WalletComponent = Component.find(user, WalletComponent)
	if _is_spinning or wallet == null:
		return
	if not wallet.spend(get_price()):
		refused.emit()
		Sounds.play(Sounds.DENIED)
		return
	_paid = get_price()
	_spins += 1
	_is_spinning = true
	remove_from_group(InteractComponent.GROUP)
	spun.emit()
	_spin_to(rng.randi_range(0, FIELDS.size() - 1), user)


## Fast at first, then slower and slower, until the pointer is somewhere in the chosen field.
func _spin_to(field: int, user: Node3D) -> void:
	var step := TAU / FIELDS.size()
	var goal := (field + rng.randf_range(-0.38, 0.38)) * step
	var start := fposmod(wheel.rotation.z, TAU)
	wheel.rotation.z = start
	var tween := create_tween()
	tween.tween_method(_turn_to, start, start + fposmod(goal - start, TAU) + TAU * full_turns,
			spin_time).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.25)
	tween.tween_callback(_stop.bind(field, user))
	tween.tween_interval(0.5)
	tween.tween_callback(_get_ready)


## The pointer is flicked by every pin that passes.
func _turn_to(angle: float) -> void:
	wheel.rotation.z = angle
	var field := floori(angle / TAU * FIELDS.size() + 0.5)
	if field != _last_field:
		_last_field = field
		pointer.rotation.z = 0.4
		Sounds.play_at(Sounds.TICK, self)
	pointer.rotation.z = lerpf(pointer.rotation.z, 0.0, 0.18)


func _stop(field: int, user: Node3D) -> void:
	pointer.rotation.z = 0.0
	var prize := FIELDS[field]
	Shockwave.spawn(self, 2.0 if prize == Prize.NOTHING else 4.5, LOOKS[prize].color.lightened(0.2))
	_give(prize, user)
	match prize:
		Prize.NOTHING:
			Sounds.play_at(Sounds.CURSE, self)
		Prize.JACKPOT:
			Sounds.play_at(Sounds.JACKPOT, self)
		_:
			Sounds.play_at(Sounds.POWERUP, self)
	stopped.emit(prize)


func _give(prize: Prize, user: Node3D) -> void:
	var spot := global_transform * PRIZE_SPOT
	match prize:
		Prize.GOLD:
			GoldPickup.scatter(prize_parent, spot, roundi(_paid * gold_factor))
		Prize.HEALTH:
			if is_instance_valid(user):
				(Component.find(user, HealthComponent) as HealthComponent).heal(heal_amount)
		Prize.POWERUP:
			_drop(powerups, LootPool.Rarity.COMMON, user, spot)
		Prize.PASSIVE:
			_drop(passives, LootPool.Rarity.COMMON, user, spot)
		Prize.WEAPON:
			_drop(weapons, LootPool.Rarity.RARE, user, spot)
		Prize.JACKPOT:
			GoldPickup.scatter(prize_parent, spot, roundi(_paid * jackpot_factor), 1.6)
			_drop(powerups, LootPool.Rarity.EPIC, user, spot)


func _drop(pool: LootPool, rarity: LootPool.Rarity, user: Node3D, spot: Vector3) -> void:
	var thing := pool.create_loot(rng, rarity, user if is_instance_valid(user) else null)
	prize_parent.add_child(thing)
	thing.global_position = spot + Vector3(randf_range(-0.8, 0.8), 0.0, randf_range(0.0, 0.6))


func _get_ready() -> void:
	_is_spinning = false
	interact_text = "Spin the wheel (%d gold)" % get_price()
	price_label.text = "%d gold" % get_price()
	add_to_group(InteractComponent.GROUP)


## Colored slices with a picture on each, and a pin between them.
func _build_fields() -> void:
	var step := TAU / FIELDS.size()
	var slices := ShapeBuilder.new()
	for i in FIELDS.size():
		# The first field is at the top, the next ones follow against the way it turns.
		var middle := -i * step
		var points := PackedVector3Array([Vector3.ZERO])
		for k in 7:
			points.append(_on_rim(middle + (k / 6.0 - 0.5) * step, RADIUS))
		var indices := PackedInt32Array()
		for k in 6:
			indices.append_array([0, k + 2, k + 1])
		var normals := PackedVector3Array()
		normals.resize(points.size())
		normals.fill(Vector3.BACK)
		slices.add_triangles(points, normals, indices, Transform3D.IDENTITY, LOOKS[FIELDS[i]].color)
		var picture := Sprite3D.new()
		picture.texture = LOOKS[FIELDS[i]].picture
		picture.pixel_size = PICTURE_SIZE * 64.0 / picture.texture.get_width()
		picture.position = _on_rim(middle, RADIUS * 0.7) + Vector3.BACK * 0.02
		picture.rotation.z = middle
		wheel.add_child(picture)
		var pin := MeshInstance3D.new()
		pin.mesh = ShapeBuilder.ball(8, 4)
		pin.material_override = Materials.plain(Palette.GOLD, 0.4)
		pin.scale = Vector3.ONE * 0.05
		pin.position = _on_rim(middle + step / 2.0, RADIUS + 0.02) + Vector3.BACK * 0.05
		wheel.add_child(pin)
	var mesh := MeshInstance3D.new()
	var material := Materials.vertex_colored()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.mesh = slices.build(0.0, material)
	wheel.add_child(mesh)


## 0 is up, and it goes on to the left.
func _on_rim(angle: float, radius: float) -> Vector3:
	return Vector3(-sin(angle), cos(angle), 0.0) * radius
