class_name StatsScreen
extends Control
## Shows all stats, weapons, passive items and companions of the player. Tab shows it and hides it again.
## The game goes on behind it.

## Tab is already the key for this action in every project, so it needs no setting of its own.
const TOGGLE_ACTION := &"ui_focus_next"
## The hints at the bottom make room for it.
signal toggled(is_shown: bool)

## More passive items than this are shown in three columns instead of two.
const FEW_ITEMS := 6
## More than this are written smaller, in four columns.
const MANY_ITEMS := 15
const SMALL_FONT := 11
const MANY_COMPANIONS := 4
const TITLE_FONT := "res://resources/ui/fonts/kavoon.ttf"

static var title_color := Palette.hex(Palette.GOLD)
static var dim_color := Palette.hex(Palette.DIM)

var _player: Player = null

@onready var stats_text: RichTextLabel = %StatsText
@onready var weapons_text: RichTextLabel = %WeaponsText
@onready var passives_text: RichTextLabel = %PassivesText
@onready var companions_text: RichTextLabel = %CompanionsText


func _ready() -> void:
	hide()


func track(player: Player) -> void:
	_player = player


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(TOGGLE_ACTION) and _player.controls_enabled:
		get_viewport().set_input_as_handled()
		visible = not visible
		toggled.emit(visible)


func _process(_delta: float) -> void:
	if not visible or _player == null:
		return
	stats_text.text = _describe_stats()
	weapons_text.text = _describe_weapons()
	passives_text.text = _describe_passives()
	companions_text.text = _describe_companions()


func _describe_stats() -> String:
	var lines := PackedStringArray([_title("You"),
		_row("Health", "%d / %d" % [_player.health.health, _player.health.max_health]),
		_row("Gold", str(_player.wallet.gold)), ""])
	for stat: StatsComponent.Stat in StatsComponent.STAT_NAMES:
		lines.append(_row(StatsComponent.STAT_NAMES[stat], _player.stats.get_text(stat)))
	return "\n".join(lines)


func _describe_weapons() -> String:
	var lines := PackedStringArray([_title("Weapons")])
	for item: Item in [_player.items.held_item, _player.items.get_stowed_item()]:
		if item is Weapon:
			lines.append("[b]%s[/b]%s" % [item.item_name, _dim(" (in hand)") if item == _player.items.held_item else ""])
			lines.append_array(item.get_stat_lines(_player))
			lines.append("")
	if lines.size() == 1:
		lines.append(_dim("None"))
	return "\n".join(lines)


func _describe_passives() -> String:
	var items := _player.passives.get_all()
	var title := "%s  %d" % [_title("Passive items"), items.size()]
	if items.is_empty():
		return "%s\n%s" % [title, _dim("None")]
	# Next to each other, to keep the panel low.
	var cells := PackedStringArray()
	for item: PassiveItem in items:
		cells.append("[cell expand=1 padding=0,0,22,3][b]%s[/b]%s\n%s[/cell]" % [
			item.kind, _dim(" level %d" % item.level), item.get_stat_line()])
	var columns := 2 if items.size() <= FEW_ITEMS else 3 if items.size() <= MANY_ITEMS else 4
	var table := "[table=%d]%s[/table]" % [columns, "".join(cells)]
	if items.size() > MANY_ITEMS:
		table = "[font_size=%d]%s[/font_size]" % [SMALL_FONT, table]
	return "%s\n%s" % [title, table]


func _describe_companions() -> String:
	var lines := PackedStringArray([_title("Companions")])
	var companions := _player.companions.get_all()
	for companion: Companion in companions:
		# A big crew only gets one line each.
		if companions.size() > MANY_COMPANIONS:
			lines.append("[b]%s[/b]%s  %s" % [companion.kind, _dim(" level %d" % companion.level), companion.get_stat_lines()[0]])
			continue
		lines.append("[b]%s[/b]%s" % [companion.kind, _dim(" level %d" % companion.level)])
		lines.append_array(companion.get_stat_lines())
		lines.append("")
	if lines.size() == 1:
		lines.append(_dim("None"))
	return "\n".join(lines)


func _title(text: String) -> String:
	return "[font=%s][color=%s][font_size=22]%s[/font_size][/color][/font]" % [TITLE_FONT, title_color, text]


func _row(stat_name: String, value: String) -> String:
	return "%s  %s" % [_dim(stat_name), value]


func _dim(text: String) -> String:
	return "[color=%s]%s[/color]" % [dim_color, text]
