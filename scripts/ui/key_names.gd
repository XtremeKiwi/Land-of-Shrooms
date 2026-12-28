class_name KeyNames
extends RefCounted
## The names of keys as they are on this keyboard, read from the project's input map.

const MOUSE_NAMES := {
	MOUSE_BUTTON_LEFT: "Left click", MOUSE_BUTTON_RIGHT: "Right click", MOUSE_BUTTON_MIDDLE: "Middle click",
	MOUSE_BUTTON_WHEEL_UP: "Mouse wheel", MOUSE_BUTTON_WHEEL_DOWN: "Mouse wheel",
}


## The first key of an action. More keys for one action only make a list harder to read.
static func of_action(action: StringName) -> String:
	var events := InputMap.action_get_events(action)
	return of_event(events[0]) if events else ""


static func of_event(event: InputEvent) -> String:
	if event is InputEventMouseButton:
		return MOUSE_NAMES.get(event.button_index, "Mouse button %d" % event.button_index)
	if event is InputEventKey:
		# The key in this place can have another letter on this keyboard.
		var code: Key = DisplayServer.keyboard_get_keycode_from_physical(event.physical_keycode) if event.physical_keycode else event.keycode
		return OS.get_keycode_string(code if code else event.physical_keycode)
	return event.as_text()
