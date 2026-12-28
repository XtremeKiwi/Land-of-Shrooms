class_name WeaponPanel
extends HBoxContainer
## Shows the weapon in the hand and the one on the back, and what the mouse buttons do with them.

var _items: ItemHolderComponent = null
var _shown_held: Item = null
var _shown_stowed: Item = null

@onready var name_label: Label = %NameLabel
@onready var attack_label: Label = %AttackLabel
@onready var special_label: Label = %SpecialLabel
@onready var special_row: Control = %SpecialRow
@onready var held_slot: CooldownSlot = %HeldSlot
@onready var held_viewer: ModelViewer = %HeldViewer
@onready var stowed_slot: Control = %StowedSlot
@onready var stowed_viewer: ModelViewer = %StowedViewer


func track(player: Player) -> void:
	_items = player.items
	_update(true)


func _process(_delta: float) -> void:
	if _items:
		_update(false)


func _update(is_first: bool) -> void:
	var held := _items.held_item
	var stowed := _items.get_stowed_item()
	if held != _shown_held or is_first:
		_shown_held = held
		_show_model(held_viewer, held)
	if stowed != _shown_stowed or is_first:
		_shown_stowed = stowed
		_show_model(stowed_viewer, stowed)
	modulate.a = 1.0 if held else 0.0
	stowed_slot.visible = stowed != null
	if held == null:
		return
	name_label.text = held.item_name
	name_label.add_theme_color_override(&"font_color", held.label_color.lerp(Palette.CREAM, 0.25))
	attack_label.text = held.use_text
	special_row.visible = not held.special_text.is_empty()
	var wait := held.get_special_cooldown_left()
	special_label.text = "%s  %.1f" % [held.special_text, wait] if wait > 0.0 else held.special_text
	special_label.modulate.a = 0.6 if wait > 0.0 else 1.0
	held_slot.charge = 1.0
	if held is Weapon and wait > 0.0:
		held_slot.charge = 1.0 - wait / maxf(held.special_attack.get_cooldown_of(_items.body), 0.01)


## A fresh copy, so nothing that happens to the real one shows here.
func _show_model(viewer: ModelViewer, item: Item) -> void:
	viewer.show_model((load(item.scene_file_path) as PackedScene).instantiate() if item else null)
