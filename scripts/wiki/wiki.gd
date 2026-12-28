class_name Wiki
extends SubMenu
## Everything in the game with a picture and numbers. The pages are made from the game's own scenes,
## so the numbers are always right.

@export var categories: Array[WikiCategory] = []

var _entries: Dictionary[WikiCategory, Array] = {}

@onready var tabs: HBoxContainer = %Tabs
@onready var list: VBoxContainer = %List
@onready var scroll: ScrollContainer = %Scroll
@onready var picture: Control = %Picture
@onready var viewer: ModelViewer = %Viewer
@onready var title: Label = %PageTitle
@onready var text: Label = %PageText
@onready var stats: GridContainer = %Stats


func _ready() -> void:
	super()
	var group := ButtonGroup.new()
	for category in categories:
		var tab := _create_button(category.title, group)
		tabs.add_child(tab)
		tab.pressed.connect(_show_category.bind(category))


func open() -> void:
	super()
	(tabs.get_child(0) as Button).button_pressed = true
	_show_category(categories[0])


func close() -> void:
	viewer.show_model(null)
	super()


func _show_category(category: WikiCategory) -> void:
	if not _entries.has(category):
		_entries[category] = WikiEntry.collect(category)
	for button in list.get_children():
		list.remove_child(button)
		button.queue_free()
	var group := ButtonGroup.new()
	for entry: WikiEntry in _entries[category]:
		var button := _create_button(entry.title, group)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		list.add_child(button)
		button.pressed.connect(_show_entry.bind(entry))
		# Also with the arrow keys.
		button.focus_entered.connect(func() -> void: button.button_pressed = true; _show_entry(entry))
	scroll.scroll_vertical = 0
	(list.get_child(0) as Button).grab_focus()


func _show_entry(entry: WikiEntry) -> void:
	if title.text == entry.title and viewer.turntable.get_child_count() > 0:
		return
	title.text = entry.title
	text.text = entry.text
	viewer.show_model(entry.make_model.call() if entry.make_model.is_valid() else null)
	picture.visible = entry.make_model.is_valid()
	for label in stats.get_children():
		label.queue_free()
	for row in entry.stats:
		_add_label(row[0], Palette.FADED_INK, false)
		_add_label(row[1], Palette.INK, true)


func _add_label(content: String, color: Color, is_wide: bool) -> void:
	var label := Label.new()
	label.text = content
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 16)
	label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if is_wide:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.add_child(label)


func _create_button(caption: String, group: ButtonGroup) -> Button:
	var button := Button.new()
	button.text = caption
	button.toggle_mode = true
	button.button_group = group
	button.add_theme_font_size_override("font_size", 14)
	return button
