class_name OfferingStone
extends StaticBody3D
## Stands for one companion that can be given to the altar. It has to be used twice,
## because there is no way back.

signal chosen(companion: Companion)

## Seconds in which the second press counts.
const SURE_TIME := 4.0

var interact_text := ""

var _companion: Companion = null
var _time_left := 0.0

@onready var label: Label3D = $Label3D
@onready var display: Node3D = $Display


func show_companion(companion: Companion) -> void:
	_companion = companion
	var sample := (load(companion.scene_file_path) as PackedScene).instantiate()
	var looks: Node3D = sample.get_node("Model").duplicate()
	sample.free()
	display.add_child(looks)
	add_to_group(InteractComponent.GROUP)
	_ask()


func interact(_user: Node3D) -> void:
	if not is_instance_valid(_companion):
		return
	if _time_left > 0.0:
		remove_from_group(InteractComponent.GROUP)
		chosen.emit(_companion)
		# Still here if the altar did not want it.
		_time_left = 0.0
		add_to_group(InteractComponent.GROUP)
		_ask()
		return
	_time_left = SURE_TIME
	interact_text = "%s will be gone FOREVER. Press again" % _companion.kind
	label.modulate = SacrificeAltar.COLOR


func _process(delta: float) -> void:
	display.rotate_y(delta * 0.8)
	if _time_left > 0.0:
		_time_left -= delta
		if _time_left <= 0.0:
			_ask()


func _ask() -> void:
	interact_text = "Sacrifice %s (weapons +%d %% damage)" % [_companion.kind, roundi(Weapon.UPGRADE_DAMAGE * _companion.level * 100.0)]
	label.text = "%s\nlevel %d" % [_companion.kind, _companion.level]
	label.modulate = Color.WHITE
