class_name SacrificeAltar
extends Node3D
## An old stone that wants a companion. In return it makes the weapons you carry stronger,
## more for a companion of a higher level. Every companion gets a stone to be offered from.

const OFFERING := preload("res://scenes/sacrifice/offering_stone.tscn")
const COLOR := Color(1.0, 0.12, 0.2)
## Where the stones for the companions stand: on an arc in front of the altar.
const ARC_RADIUS := 5.2
const ARC_STEP := 0.42

var _player: Player = null

@onready var speech: Label3D = $Speech
@onready var top: Marker3D = $Top
@onready var light: OmniLight3D = $Light


## Every time somebody comes in, companions may have changed.
func _enter_tree() -> void:
	refresh.call_deferred()


## Puts down a stone for every companion of the player.
func refresh() -> void:
	if not is_inside_tree():
		return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(&"player")
		if _player == null:
			return
		_player.companions.gained.connect(func(_title: String, _text: String) -> void: refresh.call_deferred())
	for child in get_children():
		if child is OfferingStone:
			child.free()
	var companions := _player.companions.get_all()
	for i in companions.size():
		var stone: OfferingStone = OFFERING.instantiate()
		add_child(stone)
		var angle := (i - (companions.size() - 1) / 2.0) * ARC_STEP
		stone.position = Vector3(sin(angle), 0.0, cos(angle)) * ARC_RADIUS
		stone.rotation.y = angle
		stone.show_companion(companions[i])
		stone.chosen.connect(_sacrifice)
	speech.text = "Give me a friend.\nI give you power." if companions else "You come alone.\nI want a friend."


func _sacrifice(companion: Companion) -> void:
	var weapons := _player.items.get_all()
	if weapons.is_empty():
		speech.text = "You carry no weapon.\nWhat should I make stronger?"
		return
	_player.companions.remove(companion.kind)
	_consume(companion)
	Sounds.play_at(Sounds.MYSTIC, self, 0.7)
	var names := PackedStringArray()
	for weapon in weapons:
		weapon.upgrade(companion.level)
		names.append(weapon.item_name)
	speech.text = "%s was delicious." % companion.kind
	Toast.announce(self, "%s is gone" % companion.kind,
			"%s: +%d %% damage" % [" and ".join(names), roundi(Weapon.UPGRADE_DAMAGE * companion.level * 100.0)])
	refresh.call_deferred()


## Lifts it above the altar, where it spins, shrinks and disappears.
func _consume(companion: Companion) -> void:
	companion.set_frozen(true)
	companion.process_mode = Node.PROCESS_MODE_DISABLED
	companion.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	companion.collision_layer = 0
	var tween := create_tween()
	tween.tween_property(companion, "global_position", top.global_position + Vector3.UP * 0.8,
			0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(light, "light_energy", 6.0, 0.7)
	tween.tween_property(companion, "rotation:y", TAU * 4.0, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(companion, "scale", Vector3.ONE * 0.02, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void:
		companion.queue_free()
		Shockwave.spawn(self, 7.0, COLOR)
		Sounds.play_at(Sounds.ROAR, self, 0.8))
	tween.tween_property(light, "light_energy", 1.6, 0.8)
