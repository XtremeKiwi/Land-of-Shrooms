class_name Journal
extends RefCounted
## Writes the big moments of a run to the log. If the game ever stops,
## the last line tells what was going on.


static func note(text: String) -> void:
	print("[%.1f s] %s" % [Time.get_ticks_msec() / 1000.0, text])
