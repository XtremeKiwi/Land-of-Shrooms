class_name AbilityPanel
extends HBoxContainer
## Shows who is played, and whether their special ability is ready.

var _ability: CharacterAbility = null

@onready var slot: CooldownSlot = %Slot
@onready var viewer: ModelViewer = %Viewer
@onready var key_label: Label = %KeyLabel
@onready var title_label: Label = %TitleLabel
@onready var state_label: Label = %StateLabel


func track(player: Player) -> void:
	_ability = player.ability
	key_label.text = KeyNames.of_action(&"ability")
	title_label.text = _ability.title
	viewer.show_model((load(player.scene_file_path) as PackedScene).instantiate())


func _process(_delta: float) -> void:
	if _ability == null:
		return
	var wait := _ability.get_cooldown_left()
	slot.charge = 1.0 - wait / maxf(_ability.get_cooldown(), 0.01)
	state_label.text = "%d s" % ceili(wait) if wait > 0.0 else "Ready"
	state_label.modulate = Palette.GOLD if wait > 0.0 else Palette.MOSS.lightened(0.3)
	viewer.modulate = Color(0.6, 0.6, 0.6) if wait > 0.0 else Color.WHITE
