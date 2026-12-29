class_name Credits
extends SubMenu
## Names everyone whose work is in the game. The songs come from Music, so the list is always complete.

@onready var artist: Label = %Artist
@onready var songs: Label = %Songs


func open() -> void:
	artist.text = "Music by %s, %s" % [Music.ARTIST, Music.WEBSITE]
	songs.text = ", ".join(Music.TITLES.values())
	super()
	back_button.grab_focus()
