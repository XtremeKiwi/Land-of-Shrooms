class_name Palette
extends RefCounted
## The colors of all menus and texts, named after what they come from.

const CREAM := Color("f3e6c8")
const GOLD := Color("ffcf5a")
const MOSS := Color("8bae45")
const CAP_RED := Color("e9604a")
const BARK := Color("6a4830")
const DIM := Color("b3a888")
## On paper.
const INK := Color("3b2817")
const FADED_INK := Color("8a6a43")
const RED_INK := Color("8f2a1c")


## For texts with bbcode: "#f3e6c8".
static func hex(color: Color) -> String:
	return "#" + color.to_html(false)
